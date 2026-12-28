# dotfiles

Dotfiles linked into place with plain symlinks from `bootstrap.sh`. Tools managed by [mise](https://mise.jdx.dev), with no shell hook.

Each call through a mise shim takes ~15ms, because mise has to start. So `config.fish` caches mise's bin dirs and env vars in `~/.cache/mise/env.fish` and puts the real binaries first on `PATH`. The shims stay as a fallback. The cache rebuilds automatically when a config file is newer than it; `rm ~/.cache/mise/env*.fish` forces a rebuild.

## Setup

```sh
git clone git@github.com:stuckinforloop/dotfiles.git ~/workspaces/dotfiles
~/workspaces/dotfiles/bootstrap.sh install home   # or: install work
```

Then, in a new fish shell inside Rex: log in to Claude Code (`claude`, then `/login`), pi (`pi`, then `/login`) and Antigravity (`agy`). The Rex skill and Claude Code hook are tracked; run `rex skill setup` only after a Rex update changes them.

`bootstrap.sh --help` lists the other commands (`deps`, `link`, `unlink`, `tools`, `profile`, `status`); `-n` previews any of them. `tools` also installs the macOS apps in `[bootstrap.packages]` of `mise/config.toml` (Zed, from its Homebrew cask, without Homebrew), installs the gh extensions listed in `GH_EXTENSIONS` (`gh stack`) and registers the Claude Code MCP servers listed in `CLAUDE_MCP_SERVERS` (`bypane`).

## Profiles

One repo serves both laptops. Each machine has a **profile**, `home` or `work`, stored in the untracked `.profile`. Shared config is the default; a profile adds files on top of it:

| file | adds |
|---|---|
| `mise/config.<profile>.toml` | tools and env overrides, on top of `mise/config.toml` (through `MISE_ENV`) |
| `<app>/profiles/<profile>.<ext>` | app config; `bootstrap.sh profile` links it as `<app>/profiles/active.<ext>`, which the base config loads if present |

The `work` profile today: containers, kubectl, kubelogin and aws-cli (`mise/config.work.toml`); the devstack aliases and the docker, colima, limactl and devstackctl completions (`fish/profiles/work.fish`, `fish/profiles/work/completions/`).

```sh
bootstrap.sh profile              # which profile is active
bootstrap.sh profile work         # switch: relink, then `bootstrap.sh tools`, `mise prune`, new shell
```

## Layout

Each top-level directory is an app's config directory, linked whole: `fish/` becomes `~/.config/fish`, `bin/*` goes into `~/.local/bin`, `agents/` becomes `~/.agents`, `gemini/` becomes `~/.gemini`, and `launchd/*` goes into `~/Library/LaunchAgents`.

| package | links | tracked |
|---|---|---|
| `fish` | `~/.config/fish` | everything except `fish_variables`, `secrets.fish` |
| `git`  | `~/.config/git`  | everything |
| `nvim` | `~/.config/nvim` | everything |
| `mise` | `~/.config/mise` | everything |
| `rex`  | `~/.config/rex`  | everything (state lives in `~/Library/Application Support/rex`); `rex config reload` after edits; `resume.lua` lets pi and Claude Code resume after a server restart |
| `gh`   | `~/.config/gh`   | `config.yml` only |
| `pi`   | `~/.config/pi`   | `agent/settings.json`, `agent/AGENTS.md` (global agent rules), `agent/mcp.json`, `agent/extensions/` (`statusline.ts` is the footer) |
| `claude` | `~/.config/claude` (fish sets `CLAUDE_CONFIG_DIR`) | `settings.json` (with the bypane activity hooks); `statusline-command.sh` (same layout as the pi footer); MCP servers live in the git-ignored `.claude.json`, so `bootstrap.sh tools` registers them; `CLAUDE.md` links to `pi/agent/AGENTS.md` (one rules file) and `skills` links to `agents/skills` (one skills folder) |
| `gemini` | `~/.gemini` (Antigravity has no config-dir variable) | `antigravity-cli/settings.json`, `antigravity-cli/keybindings.json`, `config/mcp_config.json`, `config/hooks.json` (bypane MCP server and activity hooks); `AGENTS.md` links to `pi/agent/AGENTS.md` and `config/skills` links to `agents/skills`, for agy and the Antigravity app |
| `bypane` | `~/.config/bypane` | `config.json` (pane layout; activity auto-open is off, so the pane opens only on request). [bypane](https://github.com/vladzima/bypane) is a companion pane for coding agents: its skill is in `agents/skills/bypane/`, pi, Claude Code and agy get its MCP server, and Claude Code and agy also get its activity hooks (pi has no bypane hooks). `pi/agent/AGENTS.md` tells agents to use bypane only when the user asks |
| `bin`  | `~/.local/bin/*` | personal scripts (file links; the directory holds other binaries) |
| `launchd` | `~/Library/LaunchAgents/*` | macOS login LaunchAgent that exports `T3CODE_HOME`, `CLAUDE_CONFIG_DIR`, and `PI_CODING_AGENT_DIR` for GUI apps |
| `t3`   | `~/.config/t3` (fish + LaunchAgent set `T3CODE_HOME`) | `userdata/client-settings.json`, `userdata/keybindings.json` (allowlist; `userdata/settings.json` holds MCP credentials, so it is git-ignored with runtime, SQLite DBs, secrets, caches, and worktrees are git-ignored) |
| `zed`  | `~/.config/zed` | `settings.json`, `keymap.json`, `tasks.json`, `debug.json`, `snippets/`, `themes/` |
| `agents` | `~/.agents` | global agent skills in `agents/skills/`, read by pi, (through `claude/skills`) Claude Code and (through `gemini/config/skills`) Antigravity |

Every visible top-level directory is a package; repo files (README, `bootstrap.sh`) and repo-only agent config (`.agents/`, `.claude/`) stay out. `target_of` in `bootstrap.sh` maps each package to its target. The links are relative to `$HOME` (`~/.config/fish -> ../workspaces/dotfiles/fish`). `link` changes nothing when a target exists and is not a link to the repo, and it removes links whose source is gone (a deleted script); `unlink` removes only links to the repo. App state and secrets written into linked directories live in the repo folder but are git-ignored (see `.gitignore`). `~/.config` and `~/.local/bin` stay real directories, shared with other apps and installers.

## Working with agents

The `dotfiles` skill (`.agents/skills/dotfiles/`, linked for Claude Code from `.claude/skills/`) holds the procedure for changing this repo: adding tools and config, profiles, scripts, and checks. pi, Claude Code and agy load it only when started inside the repo (agy reads `.agents/skills/` directly).

## Worktrees

`wt` keeps one git worktree per task on a shared bare repository. A task holds a single branch or a whole [gh stack](https://github.com/github/gh-stack) (layers are branches in the same worktree, navigated with `gh stack up|down`). Large monorepos clone blobless and sparse; the patterns apply to every worktree.

```sh
wt clone git@github.com:acme/api.git   # api/.bare + api/main
wt clone --filter blob:none --sparse charts/api git@github.com:acme/manifests.git
wt -C api new fix-login                # api/fix-login on branch fix-login
wt -C api ls                           # branch, changes, stack layers
wt -C manifests sparse add prod/api
```

`wt rm` removes a clean task whose branches merged (a merged PR counts, so squash merges do too); `wt drop` discards a task's worktree, local branches and stack tracking after showing what it will delete, and with `--remote` also closes its PRs, deletes its origin branches and unstacks it on GitHub.

## Common tasks

```sh
./bootstrap.sh status     # link state per package, missing tools
./bootstrap.sh link fish  # link a package (new packages, or bin/ scripts)
./bootstrap.sh unlink gh  # remove a package's links
./bootstrap.sh tools      # install tools and macOS apps
mise install              # install tools after editing config.toml or config.work.toml
mise prune                # remove tools the active profile no longer lists
mise outdated             # check for updates
mise upgrade --bump       # upgrade and rewrite pins
```
