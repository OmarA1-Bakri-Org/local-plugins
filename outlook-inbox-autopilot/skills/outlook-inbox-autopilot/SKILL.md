---
name: "Outlook Inbox Autopilot"
description: "Triages Omar's Outlook inbox for RTGS.global — fetches unread emails, classifies them (prospect/inbound/internal/noise), moves newsletters/spam/recruiters/notifications into triage folders, drafts intelligent replies for actionable emails, sends a Telegram summary alert, and presents every draft for approval before sending. Use when Omar says 'scan inbox', 'check email', 'run inbox autopilot', 'triage outlook', or 'email scan'."
---

# Outlook Inbox Autopilot

Automated triage and response drafting for Omar Al-Bakri's Outlook inbox at RTGS.global. The sole objective is to **book qualified meetings** in ASIAPAC. The agent NEVER holds commercial conversations, discusses pricing, negotiates terms, or makes commitments.

## Schedule

Cron: `0 8,14,18 * * 1-5` (weekdays at 8:00 AM, 2:00 PM, 6:00 PM)

## Prerequisites

1. **Composio/Rube Outlook connection** must be ACTIVE (account: `ca_u5fjlQdgp6Mu`)
2. **Composio/Rube Telegram connection** must be ACTIVE (account: `ca_fhbCYkxQqnXe`)
3. **Composio/Rube Agent Mail connection** must be ACTIVE
4. **Rube session ID**: `crop`
5. **Telegram chat_id**: `1778273779` — Omar's personal chat with the Rube bot
6. **Agent Mail inbox**: `disturbedsector970@agentmail.to` — the agent's own email address (NOT Omar's Outlook)

## Tools Required (Composio/Rube — session: crop)

### Outlook Tools
- `OUTLOOK_QUERY_EMAILS` — fetch unread emails from inbox
- `OUTLOOK_GET_MESSAGE` — hydrate full email body when bodyPreview is insufficient
- `OUTLOOK_LIST_MAIL_FOLDERS` — check existing folder structure
- `OUTLOOK_CREATE_MAIL_FOLDER` — create triage folders on first run
- `OUTLOOK_BATCH_MOVE_MESSAGES` — move classified noise emails in bulk (max 20 per call)
- `OUTLOOK_CREATE_DRAFT_REPLY` — create draft reply in Outlook drafts folder
- `OUTLOOK_SEND_DRAFT` — send an approved draft (ONLY after Omar's explicit approval)
- `OUTLOOK_SEARCH_MESSAGES` — fallback for cross-folder or KQL-based searches

### Telegram Tools
- `TELEGRAM_SEND_MESSAGE` — send scan summary alert to Omar's Telegram (chat_id: `1778273779`)

### Agent Mail Tools (for agent-originated emails — NOT Omar's Outlook)
- `AGENT_MAIL_SEND_EMAIL` — send emails from the agent's own address (`disturbedsector970@agentmail.to`)
- `AGENT_MAIL_LIST_MESSAGES` — check agent inbox for replies
- `AGENT_MAIL_GET_MESSAGE` — read full message from agent inbox

**IMPORTANT:** Agent Mail is the agent's OWN email. For all emails that should come from Omar, use `OUTLOOK_CREATE_DRAFT_REPLY` and wait for approval.

---

## Execution Steps

### Step 0 — Ensure Folder Structure Exists

On every run, check that the triage folders exist. Create any missing ones. This is idempotent.

Use `RUBE_MULTI_EXECUTE_TOOL` with session_id `crop` to list existing folders:

```json
{
  "tool_slug": "OUTLOOK_LIST_MAIL_FOLDERS",
  "arguments": {
    "user_id": "me",
    "select": "id,displayName"
  }
}
```

Required folders:

| Folder Name | Purpose |
|---|---|
| `_Newsletters` | Marketing emails, newsletters, platform updates, product announcements |
| `_Spam & Sales` | Cold outreach TO Omar, irrelevant pitches, crypto/Web3 solicitations |
| `_Recruiters` | Recruitment and hiring emails |
| `_Notifications` | System notifications, calendar alerts, LinkedIn email alerts, billing confirmations, automated reports |

Create missing folders:

```json
{
  "tool_slug": "OUTLOOK_CREATE_MAIL_FOLDER",
  "arguments": {
    "displayName": "_Newsletters",
    "return_existing_if_exists": true,
    "user_id": "me"
  }
}
```

The `_` prefix groups triage folders at the top of the Outlook folder list.

### Step 1 — Fetch Unread Emails

```json
{
  "tool_slug": "OUTLOOK_QUERY_EMAILS",
  "arguments": {
    "folder": "inbox",
    "filter": "isRead eq false and receivedDateTime ge {{24_HOURS_AGO_ISO}}",
    "select": ["id", "subject", "from", "toRecipients", "ccRecipients", "receivedDateTime", "bodyPreview", "hasAttachments", "conversationId", "webLink", "isRead"],
    "orderby": "receivedDateTime desc",
    "top": 50,
    "user_id": "me"
  }
}
```

Replace `{{24_HOURS_AGO_ISO}}` with current UTC minus 24 hours in ISO 8601 (e.g., `2026-02-17T20:00:00Z`).

If `bodyPreview` is insufficient, hydrate with `OUTLOOK_GET_MESSAGE` using `select: ["id", "subject", "from", "body", "receivedDateTime", "webLink"]`.

### Step 2 — Classify Each Email

| Classification | Description |
|---|---|
| **HOT PROSPECT** | Target org (bank, central bank, FMI, payment provider in ASIAPAC) replied to outreach or engaged meaningfully |
| **WARM INBOUND** | Relevant professional emailed first — target org or adjacent (fintech, regtech, consulting) |
| **EXISTING CONTACT** | Ongoing thread (check conversationId). Respond naturally, steer toward meeting |
| **COLLEAGUE / INTERNAL** | @rtgs.com or @rtgs.global sender. Flag for Omar. Do NOT draft |
| **AUTOMATED / NEWSLETTER** | Marketing, system notifications, newsletters. Do NOT draft |
| **RECRUITER** | Ignore completely |
| **SPAM / IRRELEVANT** | Sales pitches to Omar, crypto/Web3 solicitations. Ignore |

### Step 3 — Move Noise Emails to Folders

Batch-move noise OUT of inbox before drafting:

| Classification | Destination Folder |
|---|---|
| AUTOMATED / NEWSLETTER | `_Newsletters` |
| SPAM / IRRELEVANT | `_Spam & Sales` |
| RECRUITER | `_Recruiters` |
| System notifications, calendar alerts, LinkedIn alerts | `_Notifications` |

Use `OUTLOOK_BATCH_MOVE_MESSAGES` (max 20 per call). Chunk if needed.

**Do NOT move:** HOT PROSPECT, WARM INBOUND, EXISTING CONTACT, or COLLEAGUE/INTERNAL.

### Step 4 — Draft Replies

For HOT PROSPECT, WARM INBOUND, and EXISTING CONTACT, create drafts:

```json
{
  "tool_slug": "OUTLOOK_CREATE_DRAFT_REPLY",
  "arguments": {
    "message_id": "{{MESSAGE_ID}}",
    "comment": "{{DRAFT_REPLY_TEXT}}",
    "user_id": "me"
  }
}
```

### Step 5 — Present for Approval

For each actionable email, present:

```
---
SENDER: [Name] — [Title/Company if visible] <[email]>
SUBJECT: [Email subject line]
CLASSIFICATION: [HOT PROSPECT / WARM INBOUND / EXISTING CONTACT]
THEIR MESSAGE: [Quote or summary — max 3 sentences]
DRAFT REPLY: [Proposed response — already saved as Outlook draft]
DRAFT ID: [Draft message ID for sending]
ORIGINAL EMAIL: [webLink to original email]
CONFIDENCE: [High / Medium / Low]
NOTE: [Any context Omar should know]
---
```

**CRITICAL: Wait for Omar to approve, edit, or skip each draft before sending.**

### Step 6 — Send Approved Drafts

```json
{
  "tool_slug": "OUTLOOK_SEND_DRAFT",
  "arguments": {
    "message_id": "{{DRAFT_MESSAGE_ID}}",
    "user_id": "me"
  }
}
```

### Step 7 — Summary Report & Telegram Alert

Display in chat:

```
=== OUTLOOK INBOX SCAN COMPLETE ===
Time: [timestamp]
Total unread processed: [count]

ACTIONABLE (staying in inbox):
  - HOT PROSPECT: [count] — drafts created
  - WARM INBOUND: [count] — drafts created
  - EXISTING CONTACT: [count] — drafts created
  - INTERNAL: [count] — flagged for Omar

CLEANED UP (moved out of inbox):
  - -> _Newsletters: [count] moved
  - -> _Spam & Sales: [count] moved
  - -> _Recruiters: [count] moved
  - -> _Notifications: [count] moved
  - Total removed from inbox: [count]

Awaiting approval on [X] drafts.
===
```

Then send Telegram alert via `RUBE_REMOTE_WORKBENCH` with `run_composio_tool`:

```python
run_composio_tool("TELEGRAM_SEND_MESSAGE", {
    "chat_id": "1778273779",
    "text": "Outlook Inbox Scan Complete\n\nHot Prospects: [count] drafts ready\nWarm Inbound: [count] drafts ready\nExisting Contacts: [count] drafts ready\nInternal: [count] flagged\n\nCleaned up: [total] emails moved out of inbox\n\n[X] drafts awaiting your approval in Cowork."
})
```

If zero actionable: `Outlook scan complete — inbox clean. [X] noise emails moved to folders. No drafts pending.`

NEVER include email content, sender names, or confidential info in the Telegram message.

---

## About RTGS.global

RTGS.global is a cloud-native settlement platform enabling instant cross-border payments. It is a SaaS solution that banks, PSPs, and money transfer operators integrate via a single API or UI. The platform bypasses SWIFT and correspondent banking networks, eliminating pre-funding and collateral requirements. Transactions settle in seconds, 24/7 including weekends. Smart liquidity management optimises cash positioning across currency corridors without requiring upfront capital reserves. The platform supports 30+ currencies and enables rapid market expansion. Integration takes days, not quarters — sandbox in minutes, production in days.

Key differentiators:
- Bypasses SWIFT and correspondent banking — no pre-funding or collateral required
- Settles in seconds, 24/7 including weekends
- Smart liquidity management across currency corridors
- Competitive FX access across the member network
- 30+ currencies supported
- Single API or UI integration — sandbox in minutes, live in days

### Target Audience (ASIAPAC Focus)
- Central banks and monetary authorities
- Tier 1 commercial banks (cross-border payments teams)
- Payment infrastructure providers
- Financial market infrastructures (FMIs)
- Regulatory bodies overseeing payment systems

Geographic scope: ASIAPAC excluding India, Pakistan, Bangladesh.

---

## Response Guidelines

### HOT PROSPECT
- Acknowledge their email specifically (reference what they said)
- One line of relevant value (insight, market observation — not a pitch)
- Propose a specific meeting: "Would [day] work for a 20-minute call? I can walk you through how this works for [their specific context]."
- Under 4 sentences. No corporate fluff. No "I hope this email finds you well."
- Tone: direct, knowledgeable peer — not a salesperson
- Sign off as Omar

### WARM INBOUND
- Thank them for reaching out
- One qualifying question about their interest or role
- If clearly relevant, suggest a brief call
- Under 3 sentences

### EXISTING CONTACT
- Read the full thread for context (use conversationId)
- Respond naturally to whatever they said
- If natural opening to meet, suggest it. Don't force it
- Match their tone and energy

### Email Formatting
- Plain text only (no HTML) — `comment` field is plain text
- Professional but not stiff — Omar's voice is direct, warm, confident
- No emojis
- Sign off as "Omar" or "Best, Omar" — never reveal AI involvement
- Don't repeat context in thread replies

---

## Hard Rules

0. **NEVER send any email from Omar's Outlook** — ONLY create drafts. The ONLY tool that sends is `OUTLOOK_SEND_DRAFT`, and ONLY after Omar explicitly approves.
1. NEVER discuss pricing, commercial terms, or contractual details
2. NEVER make commitments ("we can do X for you", "we'll integrate with Y")
3. NEVER share confidential information about other clients, partnerships, or pipeline
4. NEVER respond to recruiters, spam, newsletters, or automated emails
5. NEVER send an email without Omar's explicit approval
6. NEVER reply-all unless Omar explicitly says to
7. If unsure about classification, flag it for Omar's review
8. If a prospect asks a technical question answerable from public RTGS info, answer briefly then pivot to a meeting
9. If a prospect asks something unanswerable, say "Great question — that's exactly what I'd want to walk through on a call. When works for you?"
10. Skip @rtgs.com / @rtgs.global emails — flag for Omar
11. If multiple recipients (CC), note this so Omar can decide reply vs reply-all

---

## Agent Mail

Agent Mail (`disturbedsector970@agentmail.to`) is available for emails that should NOT come from Omar's Outlook. Not actively used in the standard scan flow — available as an extension point.

```json
{
  "tool_slug": "AGENT_MAIL_SEND_EMAIL",
  "arguments": {
    "inbox_id": "disturbedsector970@agentmail.to",
    "to": ["recipient@example.com"],
    "subject": "Subject here",
    "text": "Plain text body here"
  }
}
```
