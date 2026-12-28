---
name: dotfiles
description: Change this dotfiles repo. Use to add, upgrade or remove a tool; add or edit an app's config; give an app a home/work profile; switch this machine's profile; or edit bootstrap.sh and bin scripts.
---

# Working on the dotfiles

`bootstrap.sh` links each top-level directory whole with a plain symlink (`fish/` as `~/.config/fish`), so the repo **is** the live config: an edit here takes effect at once, and every file an app writes lands in the working tree. mise installs every dev tool. Fish is the only shell.

The environment is the source of truth for state; read it instead of guessing:

- `./bootstrap.sh status`: active profile, link state per package, missing tools.
- `./bootstrap.sh --help`: commands, packages, profile names.
- `mise config ls`: which mise files the active profile loads.

## 1. Orient

Run `./bootstrap.sh status` and `git status`. Done when you know the active **profile** and which changes in the tree were already there before you started; leave those alone.

## 2. Place the change

Config is **shared** by default. A change goes in a profile only when one machine needs it:

- `work`: anything tied to the employer (clusters, internal CLIs, company MCP servers, paths that differ on the office laptop).
- `home`: anything only the home laptop needs.

| change | shared | one profile |
|---|---|---|
| tool, or mise `[env]` var | `mise/config.toml` | `mise/config.<profile>.toml` |
| shell alias, env var, completion | `fish/config.fish`, `fish/completions/` | `fish/profiles/<profile>.fish`, `fish/profiles/<profile>/completions/` |
| other app config | `<app>/...` | `<app>/profiles/<profile>.<ext>` (see Profile an app) |

Secrets go in `fish/secrets.fish` (untracked) or 1Password, never in a tracked file. Done when every piece of the change has a file from this table.

## 3. Make the change

Follow the section for each branch the change touches.

### Add, upgrade or remove a tool

1. Pin an exact version in the mise file chosen in step 2. mise is the single install path, Go tools included (`"go:<module>" = "<version>"`); `go install`, `cargo install` and pnpm/bun globals are for throwaway experiments only. mise owns the Go paths: `GOPATH` is `~/.local/share/go`, and `GOBIN` is the active Go version's `bin`, so a `go install` binary goes away with that Go version.
2. Pick a fast backend: core, `aqua:`, `go:`, `github:` or `conda:`. vfox plugins run Lua on every mise call (~10ms); that is why neovim and eza name their backend.
3. `mise install`; after a removal or a version bump, `mise prune`. A gh extension is not a mise tool: add it to `GH_EXTENSIONS` in `bootstrap.sh`, then `./bootstrap.sh tools`.
4. Open a new shell (`fish -i -c 'command -s <tool>'`). Done when the path resolves under `~/.local/share/mise/installs/`, or nothing resolves after a removal.

A macOS app (GUI) goes in `[bootstrap.packages]` as `"brew-cask:<token>" = { os = "macos" }`, with no version pin. `./bootstrap.sh tools` installs it; `mise install` does not. Its CLI lands in `/opt/homebrew/bin`. Check with `mise bootstrap packages status`. After a removal, run `mise bootstrap packages prune --manager brew-cask --force`.

### Add or edit config in an existing app

Edit the file in `<app>/` (it is the live file). Then sort every new path in `git status` across the **boundary**: `.gitignore` separates config from app state.

- `fish`, `git`, `nvim`, `mise`, `rex`: tracked by default; state files are listed one by one.
- `gh`, `pi`, `claude`, `gemini`, `t3`, `zed`: allowlists (`dir/*`, then `!config-file`), because those apps keep logins, sessions, databases and caches next to config.

**Agent rules** for pi, Claude Code and Antigravity (agy) live in one file, `pi/agent/AGENTS.md`; `claude/CLAUDE.md` and `gemini/AGENTS.md` link to it (Claude reads only `CLAUDE.md` for global rules). Edit the rules there, never through a link.

**Global skills** for all three agents live in `agents/skills/<name>/`: `~/.agents` links to `agents/`, pi reads `~/.agents/skills`, and `claude/skills` and `gemini/config/skills` link to `agents/skills`. Antigravity has no config-dir variable, so `~/.gemini` itself links to `gemini/` (see `target_of` in `bootstrap.sh`). agy rereads rules and skills before each turn; check with `/skills` in agy. Claude's claude.ai skill and plugin sync stays off (`syncClaudeAiSkills`, `syncClaudeAiPlugins`), so synced skills never land in the shared folder. The Rex skill (from `rex skill setup`) is tracked like the others. A skill from a GitHub repo goes in with `gh skill install <repo> <skill> --dir ~/.agents/skills` and stays tracked; `gh skill update` refreshes it. `gh skill` records each source in `agents/.skill-lock.json`, which is tracked too.

**MCP servers and hooks** for an agent tool go in each agent's tracked config: pi in `pi/agent/mcp.json` (`pi mcp add <name> -- <command>` writes it, and `pi mcp list` checks it), agy in `gemini/config/mcp_config.json` and `gemini/config/hooks.json`, Claude hooks in `claude/settings.json`. Claude keeps user MCP servers in the git-ignored `claude/.claude.json`, so add them to `CLAUDE_MCP_SERVERS` in `bootstrap.sh` and run `./bootstrap.sh tools`. A tool's own setup command (such as `bypane setup`) writes to `~/.claude`, not `CLAUDE_CONFIG_DIR`, so write these files by hand.

### Bring a new app under the repo

1. Move `~/.config/<app>` to `<app>/` in the repo, then `./bootstrap.sh link <app>`. An app that defaults to a dotdir in `$HOME` moves to `~/.config/<app>` through its own config-dir variable, set in `fish/config.fish` (Claude Code: `CLAUDE_CONFIG_DIR`, T3 Code: `T3CODE_HOME`, also exported for macOS GUI apps via `launchd/`). An app with no such variable keeps its dotdir: add the package to `target_of` in `bootstrap.sh` (Antigravity: `gemini` -> `~/.gemini`).
2. Sort every new path across the boundary. Use an allowlist when the app stores logins, sessions or caches.
3. Every visible top-level directory is a package, and `bootstrap.sh` links it. Keep repo files that are not app config (docs, scripts) as top-level files or in a hidden directory, such as `.agents/`.

Done when `./bootstrap.sh status` shows the package fully linked and `git status` lists only hand-edited config.

### Profile an app

The profile name is one rule across apps:

- mise reads `mise/config.<profile>.toml` through `MISE_ENV`. `fish/profiles/<profile>.fish` sets `MISE_ENV` to the profile name, and `bootstrap.sh` exports it from `.profile`; keep the two equal.
- Every other app keeps `<app>/profiles/<profile>.<ext>`. `./bootstrap.sh profile <name>` links the active one as `<app>/profiles/active.<ext>` (git-ignored).

To profile an app for the first time:

1. Add one optional load of `profiles/active.<ext>` to the app's base config, with the app's own include:
   - fish: `source` behind a `test -f` (already in `config.fish`)
   - git: `[include] path = profiles/active` (git skips a missing file)
   - Lua (rex, nvim): `pcall(require, "profiles.active")`
   - ssh: `Include`
2. Put the settings in `<app>/profiles/<profile>.<ext>`.
3. `./bootstrap.sh profile <current>` to create the link.

An app with no include support (JSON configs such as pi's `mcp.json`) has no profile mechanism yet. Stop and ask the user how to handle it.

### Switch this machine's profile

`./bootstrap.sh profile <name>`, then `./bootstrap.sh tools`, `mise prune` (drops the old profile's tools), and a new shell.

### Edit bootstrap.sh or a bin script

Keep the CLI shape of `bin/coffee`: a usage heredoc with examples, `-h`, `case` dispatch, usage plus exit 1 on an empty or unknown command, options parsed in any position. Check with `bash -n` and a `-n` dry run of each changed command.

## 4. Verify

- **Both profiles.** When the change touches a profile, test the other profile too: `./bootstrap.sh profile <other>`, check in a new shell (`fish -i -c '...'`), then `./bootstrap.sh profile <current>`. Setting `MISE_ENV` by hand tests nothing: `profiles/active.fish` resets it to the linked profile.
- **Startup budget.** When the change touches `fish/` or a mise file, measure with `hyperfine -N --warmup 3 'fish -i -c exit'`; interactive startup stays under 50ms. The cost model: anything that starts the `mise` binary costs ~15ms, so `config.fish` caches `mise env` and `mise bin-paths` in `~/.cache/mise/env.<profile>.fish` and rebuilds the cache only when a mise file is newer. Keep shell init hook-free: a static PATH and cached output, and no `mise activate` or per-start `<tool> init | source` (zoxide is the one accepted).

Done when `./bootstrap.sh status` shows every package linked and every tool installed, fish starts within budget, and both profiles behave as placed in step 2.

## 5. Finish

Commit the change (git signs it through 1Password). Leave out unrelated changes that were in the tree before you started, and tell the user about them. Pushing is the user's call.

When a change affects how the repo works, update `README.md` for the human-facing summary and this skill for the procedure.
