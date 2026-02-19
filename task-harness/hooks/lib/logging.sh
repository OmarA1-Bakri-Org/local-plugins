#!/bin/bash
# Task Harness - Logging Module
# Provides logging functions for all task harness scripts

#######################################
# Logging Configuration
#######################################

# Default log directory (can be overridden)
HARNESS_LOG_DIR="${HARNESS_LOG_DIR:-.claude/task-harness/logs}"

# Log levels
declare -A LOG_LEVELS=([DEBUG]=0 [INFO]=1 [WARN]=2 [ERROR]=3)
LOG_LEVEL="${LOG_LEVEL:-INFO}"

#######################################
# Core Logging Function
#######################################

# Log a message with level and optional session ID
# Usage: log <level> <message> [session_id]
log() {
  local level="$1"
  shift
  local msg="$*"
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  local session_id="${HARNESS_SESSION_ID:-default}"

  # Check log level threshold
  local level_num="${LOG_LEVELS[$level]:-1}"
  local threshold="${LOG_LEVELS[$LOG_LEVEL]:-1}"

  if [[ $level_num -lt $threshold ]]; then
    return 0
  fi

  # Ensure log directory exists
  mkdir -p "$HARNESS_LOG_DIR" 2>/dev/null || true

  # Write to session log file
  local log_file="${HARNESS_LOG_DIR}/${session_id}.log"
  echo "[$timestamp] [$level] $msg" >> "$log_file" 2>/dev/null || true

  # Also write errors to stderr if running interactively
  if [[ "$level" == "ERROR" ]] && [[ -t 2 ]]; then
    echo "[$timestamp] [$level] $msg" >&2
  fi
}

# Convenience functions for each log level
log_debug() { log "DEBUG" "$@"; }
log_info()  { log "INFO" "$@"; }
log_warn()  { log "WARN" "$@"; }
log_error() { log "ERROR" "$@"; }

#######################################
# Structured Logging
#######################################

# Log a JSON event for structured logging
# Usage: log_event <event_type> <json_data>
log_event() {
  local event_type="$1"
  local json_data="$2"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  local session_id="${HARNESS_SESSION_ID:-default}"

  local event_file="${HARNESS_LOG_DIR}/${session_id}-events.jsonl"
  mkdir -p "$HARNESS_LOG_DIR" 2>/dev/null || true

  echo "{\"timestamp\":\"$timestamp\",\"event\":\"$event_type\",\"data\":$json_data}" >> "$event_file" 2>/dev/null || true
}

#######################################
# Visual Output
#######################################

# Print a section header
# Usage: log_header <title>
log_header() {
  local title="$1"
  local width=50
  local line=$(printf '=%.0s' $(seq 1 $width))
  log_info "$line"
  log_info "$title"
  log_info "$line"
}

# Print a step in a process
# Usage: log_step <step_number> <total_steps> <description>
log_step() {
  local step=$1
  local total=$2
  local desc="$3"
  log_info "--- Step $step/$total: $desc ---"
}
