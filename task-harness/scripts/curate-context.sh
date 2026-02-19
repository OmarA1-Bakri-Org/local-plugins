#!/bin/bash
# Context Curator Script for Task Harness v2.1
# Curates focused, relevant context for each task (< 2000 tokens)

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

MAX_CONTEXT_TOKENS=${MAX_CONTEXT_TOKENS:-2000}
MAX_CODE_SNIPPETS=${MAX_CODE_SNIPPETS:-5}
MAX_SNIPPET_LINES=${MAX_SNIPPET_LINES:-30}
HARNESS_DIR="${HARNESS_DIR:-.claude/task-harness}"

# ============================================================================
# LOGGING
# ============================================================================

log() {
  local level=$1
  shift
  echo "[context-curator] [$level] $*" >&2
}

# ============================================================================
# KEYWORD EXTRACTION
# ============================================================================

extract_keywords() {
  local objective="$1"

  # Extract meaningful keywords from objective text
  # Remove common words and keep technical terms
  echo "$objective" | \
    tr '[:upper:]' '[:lower:]' | \
    tr -cs '[:alnum:]' '\n' | \
    grep -v -E '^(the|and|for|with|this|that|from|into|will|should|must|can|are|was|were|been|have|has|had|does|did|would|could|might|may|shall|need|want|make|get|set|use|add|new|all|any|some|each|every|both|few|more|most|other|such|only|own|same|than|too|very|just|also|now|then|when|where|what|which|who|how|why|not|but|yet|still|even|much|many|well|back|over|here|there|still|about|after|before|under|above|below|between|through|during|without|within|among|along|across|behind|beyond|against|upon|onto|off|out|up|down|away|around|near|far|next|last|first|second|third|once|twice|again|always|never|often|sometimes|usually|already|almost|enough|quite|rather|really|simply|actually|finally|recently|currently|previously|subsequently|meanwhile|otherwise|however|therefore|moreover|furthermore|nevertheless|nonetheless|accordingly|consequently|specifically|particularly|especially|generally|typically|usually|normally|commonly|frequently|occasionally|rarely|seldom|hardly|barely|merely|only|just|simply|exactly|precisely|certainly|definitely|probably|possibly|perhaps|maybe|likely|unlikely|apparently|obviously|clearly|surely|truly|really|actually|indeed|fact|since|because|although|though|unless|until|while|whereas|whereby|wherein|whereupon|whenever|wherever|whatever|whichever|whoever|whomever|whose|whether|if|else|so|as|or|a|an|is|it|be|to|of|in|on|at|by)$' | \
    sort -u | \
    head -20 | \
    tr '\n' ' '
}

# ============================================================================
# SERENA MCP INTEGRATION
# ============================================================================

serena_available() {
  # Check if Serena MCP server is available
  # This would need to check MCP connection status
  # For now, check if serena config exists
  if [[ -f "$HOME/.claude/mcp_servers.json" ]]; then
    if grep -q "serena" "$HOME/.claude/mcp_servers.json" 2>/dev/null; then
      return 0
    fi
  fi
  return 1
}

query_serena() {
  local keywords="$1"
  local explore_paths="${2:-}"

  # Build search patterns from keywords
  local patterns=""
  for kw in $keywords; do
    if [[ ${#kw} -gt 3 ]]; then
      patterns="$patterns $kw"
    fi
  done

  # Output placeholder - actual Serena queries would be done via MCP
  # This generates a JSON structure that the agent can use
  cat <<EOF
{
  "source": "serena",
  "keywords": "$keywords",
  "status": "mcp_required",
  "message": "Serena MCP queries must be executed by the agent using find_symbol and search_for_pattern tools",
  "suggested_queries": [
    {"tool": "find_symbol", "pattern": "${keywords%% *}"},
    {"tool": "search_for_pattern", "pattern": "$(echo $keywords | tr ' ' '|')"}
  ]
}
EOF
}

# ============================================================================
# GREP FALLBACK
# ============================================================================

grep_fallback() {
  local keywords="$1"
  local search_paths="${2:-.}"
  local results=""

  log "INFO" "Using grep fallback for code search"

  # Build grep pattern from keywords (OR match)
  local pattern=$(echo "$keywords" | tr ' ' '|' | sed 's/^|//;s/|$//')

  if [[ -z "$pattern" ]]; then
    echo '{"source": "grep", "results": [], "message": "No keywords to search"}'
    return 0
  fi

  # Search for matches
  local matches=""
  if command -v rg &>/dev/null; then
    # Use ripgrep if available (faster)
    matches=$(rg -l -i "$pattern" --type js --type ts --type py \
      --max-count 10 \
      --ignore-file .gitignore \
      $search_paths 2>/dev/null | head -$MAX_CODE_SNIPPETS || true)
  else
    # Fall back to grep
    matches=$(grep -rl -i -E "$pattern" \
      --include="*.js" --include="*.ts" --include="*.py" \
      $search_paths 2>/dev/null | head -$MAX_CODE_SNIPPETS || true)
  fi

  # Build results JSON
  local json_results="[]"
  if [[ -n "$matches" ]]; then
    local arr="["
    local first=true
    while IFS= read -r file; do
      [[ -z "$file" ]] && continue
      [[ "$first" != "true" ]] && arr="$arr,"
      first=false

      # Get a snippet around the first match
      local snippet=""
      if command -v rg &>/dev/null; then
        snippet=$(rg -i -m 1 -C 3 "$pattern" "$file" 2>/dev/null | head -$MAX_SNIPPET_LINES || true)
      else
        snippet=$(grep -i -m 1 -C 3 -E "$pattern" "$file" 2>/dev/null | head -$MAX_SNIPPET_LINES || true)
      fi

      # Escape for JSON
      snippet=$(echo "$snippet" | jq -Rs '.')

      arr="$arr{\"file\": \"$file\", \"snippet\": $snippet}"
    done <<< "$matches"
    arr="$arr]"
    json_results="$arr"
  fi

  cat <<EOF
{
  "source": "grep",
  "pattern": "$pattern",
  "results": $json_results
}
EOF
}

# ============================================================================
# PRIOR TASK SUMMARY
# ============================================================================

summarize_prior_tasks() {
  local state_file="$1"
  local current_index="$2"

  if [[ ! -f "$state_file" ]]; then
    echo '{"completedTasks": [], "keyChanges": [], "patterns": []}'
    return 0
  fi

  # Get completed tasks before current index
  local completed_tasks=$(jq -r "
    .tasks[:$current_index] |
    map(select(.status == \"completed\")) |
    map({
      id: .id,
      name: .name,
      commit: (.commit.hash // null),
      outputs: (.outputs // {})
    })
  " "$state_file" 2>/dev/null || echo "[]")

  # Extract key changes from commits
  local key_changes="[]"
  if command -v git &>/dev/null && git rev-parse --git-dir &>/dev/null 2>&1; then
    # Get recent commit messages from this session
    local session_id=$(jq -r '.sessionId // ""' "$state_file" 2>/dev/null)
    if [[ -n "$session_id" ]]; then
      key_changes=$(git log --oneline -10 --grep="$session_id" 2>/dev/null | \
        jq -Rs 'split("\n") | map(select(length > 0))' || echo "[]")
    fi
  fi

  # Identify patterns from task outputs
  local patterns="[]"
  # This would analyze outputs to find common patterns
  # For now, extract any "patterns" or "learnings" fields
  patterns=$(jq -r "
    .tasks[:$current_index] |
    map(.outputs.patterns // .outputs.learnings // []) |
    flatten |
    unique
  " "$state_file" 2>/dev/null || echo "[]")

  cat <<EOF
{
  "completedTasks": $completed_tasks,
  "keyChanges": $key_changes,
  "patterns": $patterns
}
EOF
}

# ============================================================================
# ANTI-DUPLICATION CHECK
# ============================================================================

check_existing_implementations() {
  local keywords="$1"
  local search_paths="${2:-.}"

  # Look for existing implementations that might conflict
  local existing="[]"

  # Search for class/function definitions matching keywords
  for kw in $keywords; do
    [[ ${#kw} -lt 4 ]] && continue

    # Search for definitions
    local defs=""
    if command -v rg &>/dev/null; then
      defs=$(rg -l -i "(class|function|def|const|let|var)\s+.*$kw" \
        --type js --type ts --type py \
        $search_paths 2>/dev/null | head -3 || true)
    else
      defs=$(grep -rl -i -E "(class|function|def|const|let|var)\s+.*$kw" \
        --include="*.js" --include="*.ts" --include="*.py" \
        $search_paths 2>/dev/null | head -3 || true)
    fi

    if [[ -n "$defs" ]]; then
      while IFS= read -r file; do
        [[ -z "$file" ]] && continue
        existing=$(echo "$existing" | jq --arg f "$file" --arg k "$kw" '. + [{file: $f, keyword: $k}]')
      done <<< "$defs"
    fi
  done

  echo "$existing"
}

# ============================================================================
# CONTEXT BUNDLE BUILDER
# ============================================================================

build_context_bundle() {
  local state_file="$1"
  local task_index="$2"
  local output_file="$3"

  log "INFO" "Building context bundle for task $task_index"

  # Load task details
  local task=$(jq ".tasks[$task_index]" "$state_file" 2>/dev/null)
  local objective=$(echo "$task" | jq -r '.objective // ""')
  local task_name=$(echo "$task" | jq -r '.name // "Unknown"')
  local hints=$(echo "$task" | jq '.hints // {}')
  local relevant_files=$(echo "$hints" | jq -r '.relevant_files // []')

  # Extract keywords from objective
  local keywords=$(extract_keywords "$objective")
  log "DEBUG" "Extracted keywords: $keywords"

  # Get search paths from hints or use defaults
  local search_paths="."
  if [[ -n "$(echo "$hints" | jq -r '.explore_paths // [] | .[]')" ]]; then
    search_paths=$(echo "$hints" | jq -r '.explore_paths | join(" ")' 2>/dev/null || echo ".")
  fi

  # Search for relevant code
  local code_results=""
  if serena_available; then
    code_results=$(query_serena "$keywords" "$search_paths")
  else
    code_results=$(grep_fallback "$keywords" "$search_paths")
  fi

  # Summarize prior tasks
  local prior_summary=$(summarize_prior_tasks "$state_file" "$task_index")

  # Check for existing implementations (anti-duplication)
  local existing=$(check_existing_implementations "$keywords" "$search_paths")

  # Build final context bundle
  local bundle=$(jq -n \
    --arg taskName "$task_name" \
    --arg objective "$objective" \
    --arg keywords "$keywords" \
    --argjson hints "$hints" \
    --argjson codeSearch "$code_results" \
    --argjson priorWork "$prior_summary" \
    --argjson existingImpl "$existing" \
    --argjson maxTokens "$MAX_CONTEXT_TOKENS" \
    '{
      version: "1.0",
      task: {
        name: $taskName,
        objective: $objective,
        keywords: ($keywords | split(" ") | map(select(length > 0)))
      },
      hints: $hints,
      relevantCode: $codeSearch,
      priorWorkSummary: $priorWork,
      antiDuplication: {
        existingImplementations: $existingImpl,
        warning: (if ($existingImpl | length) > 0 then "Check these files before creating new implementations" else null end)
      },
      metadata: {
        maxTokens: $maxTokens,
        generatedAt: (now | strftime("%Y-%m-%dT%H:%M:%SZ"))
      }
    }')

  # Output to file or stdout
  if [[ -n "$output_file" ]]; then
    echo "$bundle" > "$output_file"
    log "INFO" "Context bundle written to: $output_file"
  else
    echo "$bundle"
  fi
}

# ============================================================================
# MAIN
# ============================================================================

usage() {
  cat <<EOF
Usage: $0 <session-id> <task-index> [output-file]

Curates focused context for a task harness task.

Arguments:
  session-id    The harness session ID
  task-index    0-based index of the current task
  output-file   Optional: write output to file instead of stdout

Environment:
  MAX_CONTEXT_TOKENS  Maximum tokens for context (default: 2000)
  MAX_CODE_SNIPPETS   Maximum code snippets to include (default: 5)
  HARNESS_DIR         Harness directory (default: .claude/task-harness)

Example:
  $0 1234567890-12345 0
  $0 1234567890-12345 2 /tmp/context.json
EOF
  exit 1
}

main() {
  local session_id="${1:-}"
  local task_index="${2:-}"
  local output_file="${3:-}"

  if [[ -z "$session_id" ]] || [[ -z "$task_index" ]]; then
    usage
  fi

  # Validate task index is a number
  if ! [[ "$task_index" =~ ^[0-9]+$ ]]; then
    log "ERROR" "Task index must be a number: $task_index"
    exit 1
  fi

  # Find state file
  local state_file="$HARNESS_DIR/sessions/${session_id}.json"
  if [[ ! -f "$state_file" ]]; then
    log "ERROR" "Session state file not found: $state_file"
    exit 1
  fi

  # Validate task index
  local total_tasks=$(jq '.totalTasks // 0' "$state_file" 2>/dev/null)
  if [[ "$task_index" -ge "$total_tasks" ]]; then
    log "ERROR" "Task index $task_index out of range (total: $total_tasks)"
    exit 1
  fi

  # Build context bundle
  build_context_bundle "$state_file" "$task_index" "$output_file"
}

# Run if executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
