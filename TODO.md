# TODO

## Open

- [ ] **Global skills** for pi and Claude Code.
- [ ] **pi extensions** and other agent add-ons.
- [ ] **Workflows:** `wt` with agents.
- [ ] Maybe: a git clean filter for pi state keys in `pi/agent/settings.json` (`lastChangelogVersion`, `extensionChangelogVersions`, `deviceId`).
- [ ] Before push: squash the history to one root commit.

## Done

- [x] Uninstalled Ghostty, OBS, and Streamlabs, and removed their leftovers.
- [x] Removed origin, codex, amp, devin, cursor, copilot, augment, vscode, and the Entire CLI with its skills and hooks.
- [x] Removed nix.
- [x] Reset pi and Claude Code to defaults (skills, extensions, settings, rules, MCP, plugins); kept logins, history and `pi-anthropic-auth`.
- [x] Agent foundation: Claude config in `claude/` via `CLAUDE_CONFIG_DIR`; one rules file, `pi/agent/AGENTS.md`, shared by pi and Claude Code. Skills and MCP servers are scoped per project.
- [x] Agent settings: pi restored (Opus 5.5, codemode, pi-web-access); Claude Code with bypass mode and no prompt, no bundled skills, telemetry or claude.ai connectors, Code Mode on; pele rule back; Rex skill and hook.
- [x] Shared skills home: `~/.agents` links to `agents/`; `claude/skills` links to `agents/skills`; claude.ai skill and plugin sync off.
- [x] Claude Code privacy and UX: medium effort, 1000-day transcripts, no telemetry or error reports, no Artifact tool, Remote Control or auto mode, no attribution trailers or built-in git instructions.
- [x] Git workflow: `gh` for GitHub, `gh stack` extension and skill, Conventional Branch names, `type(scope):` subjects with Ghostty-style bodies, ready PRs with `show-me` views, squash merge on request only. Global skills: `gh-stack`, `show-me` (model invocation on), `writing-for-agents`, `librarian`, `rex`.
- [x] Profiles (`home`, `work`): `bootstrap.sh profile <name>`; mise via `MISE_ENV`, other apps via `<app>/profiles/active.<ext>`.
