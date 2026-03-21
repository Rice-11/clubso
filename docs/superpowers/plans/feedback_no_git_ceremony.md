---
name: No git ceremony for simple file writes
description: User explicitly said not to use subagent+review+commit cycles for straightforward file writing tasks
type: feedback
---

Don't use subagent-driven-development or per-task git commit workflows when the task is just writing/updating static files (e.g. UI catalogue previews). Just write the files directly with Write/Edit tools. One commit at the end if needed, not after every file.

**Why:** User found the process of repeated subagent dispatch + spec review + quality review + individual commits excessive for simple copy-paste-style work. It consumed a full context window just to complete 1 of 18 tasks.

**How to apply:** For tasks that are essentially "write these files to match this spec" with no logic complexity, skip the ceremony and just write them. Reserve subagent-driven-development for genuinely complex, multi-system tasks.
