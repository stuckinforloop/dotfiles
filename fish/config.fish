set fish_greeting ""

# machine profile (home, work): profiles/active.fish links to profiles/<profile>.fish.
# `bootstrap.sh profile <name>` sets the link. The profile sets MISE_ENV, so it
# runs before the mise cache below.
if test -f $__fish_config_dir/profiles/active.fish
    source $__fish_config_dir/profiles/active.fish
end

# aliases
alias ls "eza -l --git -s type"
alias ll ls
alias vim nvim
alias vi nvim
alias ca "claude --dangerously-skip-permissions"
alias ag "agy --dangerously-skip-permissions"

# env vars
## xdg base variables (https://specifications.freedesktop.org/basedir/latest/)
set -gx XDG_BIN_HOME "$HOME/.local/bin"
set -gx XDG_CACHE_HOME "$HOME/.cache"
set -gx XDG_CONFIG_HOME "$HOME/.config"
set -gx XDG_DATA_HOME "$HOME/.local/share"

set -gx EDITOR nvim
set -gx PI_CODING_AGENT_DIR "$XDG_CONFIG_HOME/pi/agent"
set -gx CLAUDE_CONFIG_DIR "$XDG_CONFIG_HOME/claude"
# gh never prompts or pages (agents run it)
set -gx GH_PROMPT_DISABLED 1
set -gx GH_PAGER cat
# bypane: a short workspace key in Rex. Its default, rex-window_<uuid>, makes a
# socket path under macOS's $TMPDIR longer than the 104-byte limit (EINVAL).
# Agents, their hooks and MCP servers inherit it; bypane passes it to its pane.
if set -q REX_BLOCK
    set -gx BYPANE_SESSION rex-(string sub -s -12 -- $REX_BLOCK)
end

## tool homes (binaries come from mise; these are for globally installed packages)
## GOPATH and GOBIN come from mise (mise/config.toml)
set -gx PNPM_HOME "$HOME/Library/pnpm"
set -gx BUN_INSTALL "$HOME/.bun"

# PATH
# ~/.local/bin comes from universal fish_user_paths.
# Global package bins (pnpm/bun add -g, cargo install); `go install` lands in mise's Go bin.
fish_add_path -g "$HOME/.cargo/bin" "$PNPM_HOME/bin" "$BUN_INSTALL/bin"
# mise shims: fallback for anything missing from the cache below.
fish_add_path -gm "$XDG_DATA_HOME/mise/shims"

## mise env cache
# Every shim call starts mise (~15ms), and so does `mise activate`'s per-prompt hook.
# Instead, cache the tool bin dirs + env (GOROOT, RUSTUP_TOOLCHAIN, ...) once and put
# the real binaries ahead of the shims. Each profile has its own cache (env.fish, or
# env.<MISE_ENV>.fish), rebuilt when one of its config files is newer;
# run `rm ~/.cache/mise/env*.fish` to force a rebuild.
set -l mise_configs "$XDG_CONFIG_HOME/mise/config.toml"
set -l mise_cache "$XDG_CACHE_HOME/mise/env.fish"
if test -n "$MISE_ENV"
    set -a mise_configs "$XDG_CONFIG_HOME/mise/config.$MISE_ENV.toml"
    set mise_cache "$XDG_CACHE_HOME/mise/env.$MISE_ENV.fish"
end
if not test -f $mise_cache; or test (math "max("(string join , (path mtime $mise_configs))")") -gt (path mtime $mise_cache)
    mkdir -p (path dirname $mise_cache)
    begin
        mise env -s fish | string match -rv '^set -gx PATH '
        # ~/.cargo/bin goes last so stale `cargo install`ed binaries don't shadow mise tools
        set -l bins (mise bin-paths)
        set -l cargo_bin (string match -- "$HOME/.cargo/bin" $bins)
        echo set -gx PATH (string escape -- (string match -v -- "$HOME/.cargo/bin" $bins) $cargo_bin) '$PATH'
    end >$mise_cache
end
source $mise_cache

# source secrets.fish if present (not tracked in git)
if test -f "$HOME/.config/fish/secrets.fish"
    source "$HOME/.config/fish/secrets.fish"
end

if status is-interactive
    zoxide init fish | source
end

# Rex: its rex binary first on PATH, also for commands Rex starts (`rex run -- claude`),
# so agent hooks that call `rex` work. Must stay last: the PATH changes above prepend.
if set -q REX_BIN_DIR
    fish_add_path --path --prepend --move $REX_BIN_DIR
end
