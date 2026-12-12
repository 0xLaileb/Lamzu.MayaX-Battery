# Project assistance

`../AGENTS.md` contains the project map, behavioral constraints and verification commands. Start there in any coding assistant.

`agents/` defines three optional Codex roles: `maya_implementation`, `maya_reviewer` and `maya_docs`. Codex reads project configuration for trusted projects; this repository does not change trust, credentials, tool servers or the user's main model and effort settings. Start a new session if an existing session does not show newly added roles.

The two existing `skills/` procedures are linked explicitly from `AGENTS.md`. Codex CLI 0.177.3 returned both through `skills/list` on Windows. The documented path for new repository skills is `.agents/skills/`. Use the explicit links if a client does not discover these procedures. Avoid duplicate installations.

References: [custom agents](https://learn.chatgpt.com/docs/agent-configuration/subagents), [project configuration](https://learn.chatgpt.com/docs/config-file/config-reference), [skill discovery](https://learn.chatgpt.com/docs/build-skills).