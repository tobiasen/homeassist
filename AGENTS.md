# Home Assistant instructions

Before starting any Home Assistant task, read `home-assistant-knowledge-base.md`
in the project root. If you cannot read it, stop and tell the user. Verify
current device states with read-only queries before relying on them. If the
knowledge base and live data disagree, flag the discrepancy before acting.

## Edit automations in this repository

- Create and edit automations in YAML files in the project root. Update the
  existing file when available. For a new file, follow the property-prefixed
  naming convention and keep one automation per file.
- Whenever an automation YAML file is added, changed, renamed, or removed,
  update `home-assistant-knowledge-base.md` in the same task. Keep file links,
  behavior, and deployment status accurate, including any affected summaries.
- Distinguish repository changes from the verified live configuration. Mark
  pending changes as such until a read-only check confirms deployment. Update
  the knowledge base when deployment is verified.
- Editing local files does not authorize applying them to Home Assistant.
  Follow the approval rules below for every live change.

## Require explicit permission for every change

Home Assistant access is read-only by default. This applies to every instance
and every access method, including MCP, APIs, scripts, and the UI.

- Before each action that could change Home Assistant or affect a device,
  state the instance, target, exact action, and expected effect. Ask for
  explicit approval for that single step and wait for the user's confirmation.
- This includes device commands, service calls, broadcasts, list edits,
  configuration changes, automation edits, reloads, and restarts. If unsure
  whether an action has side effects, treat it as a change.
- A general request, approval of a plan, or permission for an earlier step
  does not authorize another change. Never batch changes under one approval.
- Perform only the approved step, verify the result with a read-only check
  where possible, and report it. Obtain fresh approval before any further
  change, including a retry or rollback.
