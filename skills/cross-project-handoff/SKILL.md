---
name: cross-project-handoff
description: >-
  Delegate non-trivial, project-specific tasks to a dedicated agent conversation running inside the target project's workspace and context.
  WHEN: a request requires code/config edits, deployments, migrations, or deep domain conventions in another repository/project outside the active workspace.
  WHEN NOT: performing quick read-only lookups (MCP queries, single-file reads) or delegating subtasks within the current workspace (use `invoke_subagent`).
---

# Cross-Project Agent Handoff

When working in Project A, avoid manually editing or guessing deployment/validation workflows for Project B—Project B's own `AGENTS.md`, local skills, and scripts live inside Project B's workspace. Hand off non-trivial Project B work to a dedicated conversation in Project B via `ConversationService`.

## Decision Rule: Borrow Locally vs. Hand Off

- **Handle locally (Borrow):** Read-only MCP queries, inspecting a single file, or gathering facts needed by the current conversation.
- **Hand off to Project B:** Creating/editing configs or code in another repo, running project-specific deployment/reload scripts, modifying automations/pipelines, or anything governed by another repo's `AGENTS.md` and local skills.

## Handoff Procedure

### 1. Discover Target `projectId`
Query `ConversationService/ListConversations` to locate an existing conversation in the target project and read its `metadata.projectId` (never guess project UUIDs):

```bash
curl -sS -X POST \
  "http://$ANTIGRAVITY_LS_ADDRESS/product.v1.ConversationService/ListConversations" \
  -H "Content-Type: application/json" \
  -H "Connect-Protocol-Version: 1" \
  -H "x-antigravity-csrf-token: $ANTIGRAVITY_CSRF_TOKEN" \
  -d '{"pageSize": 30, "includeArchived": false}'
```

*(If the terminal sandbox blocks localhost HTTP, rerun only that command outside the sandbox or ask the user to confirm.)*

### 2. Write a Self-Contained Handoff Brief
The new conversation starts with zero history from the current chat. Include:
- **Observed Facts:** Exact entity IDs, file paths, logs, timestamps, or measurements already verified.
- **Concrete Goal:** Specific behavior or change required, including edge cases.
- **Verification Expected:** Ask the target agent to validate, reload/test, and apply changes per its own workspace rules.

### 3. Spawn Target Conversation
Call `ConversationService/CreateConversation` with the target `projectId`:

```bash
curl -sS -X POST \
  "http://$ANTIGRAVITY_LS_ADDRESS/product.v1.ConversationService/CreateConversation" \
  -H "Content-Type: application/json" \
  -H "Connect-Protocol-Version: 1" \
  -H "x-antigravity-csrf-token: $ANTIGRAVITY_CSRF_TOKEN" \
  -d '{
    "projectId": "<TARGET_PROJECT_ID>",
    "title": "<Concise Handoff Title>",
    "model": "flash",
    "prompt": [{"text": "<Self-contained handoff brief>"}]
  }'
```

### 4. Link & Report
Confirm the returned `conversation.id` and `state.runState`, then include a clickable `conversation://<conversation-id>` markdown link in your reply so the user can open and monitor it directly.
