#!/usr/bin/env bash
# bootstrap - set up this machine from the dotfiles repo
# Installs mise, links app directories into ~/.config, installs tools with mise.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
PREFIX="$HOME/.local"
export PATH="$PREFIX/bin:$PATH"

# Machine profile (home, work), stored in the untracked .profile. MISE_ENV
# matches it, so `tools` and `status` see the same tools as the shell.
PROFILE_FILE="$DOTFILES/.profile"
current_profile() { [[ -f "$PROFILE_FILE" ]] && cat "$PROFILE_FILE" || true; }
PROFILE="$(current_profile)"
if [[ -n "$PROFILE" ]]; then export MISE_ENV="$PROFILE"; else unset MISE_ENV; fi

usage() {
    cat <<EOF
Usage: bootstrap.sh <command> [options] [packages...]

Commands:
  install [profile]   Full setup: profile, deps, link, tools (safe to re-run)
  profile [name]      Show the profile, or switch to <name> (home, work)
  deps                Install mise into ~/.local/bin
  link [pkg...]       Link packages (default: all)
  unlink [pkg...]     Remove package links (default: all)
  tools               Install mise tools, macOS apps, gh extensions and Claude MCP servers
  status              Show deps, link state per package, missing tools

Options:
  -n, --dry-run       Show what would change, change nothing
  -h, --help          Show this help

Packages: $(packages | tr '\n' ' ')
  <app> -> ~/.config/<app>, bin/* -> ~/.local/bin/*, agents -> ~/.agents,
  gemini -> ~/.gemini, launchd/* -> ~/Library/LaunchAgents/* (plain symlinks, relative to \$HOME)

Profiles: $(profiles | tr '\n' ' ')
  <app>/profiles/<profile>.<ext> is linked as <app>/profiles/active.<ext>;
  mise loads mise/config.<profile>.toml through MISE_ENV.

Examples:
  bootstrap.sh install work     # New office laptop
  bootstrap.sh install home     # New home laptop
  bootstrap.sh profile          # Which profile is active
  bootstrap.sh status           # What's linked, what's missing
  bootstrap.sh link fish nvim   # Re-link after adding files
  bootstrap.sh unlink -n gh     # Preview removing gh links
  bootstrap.sh tools -n         # Preview tool installs
EOF
}

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { echo "bootstrap: $*" >&2; exit 1; }

# Each top-level directory is a package: an app directory, bin, agents or gemini.
packages() {
    local dir
    for dir in "$DOTFILES"/*/; do basename "$dir"; done
}

# Echo the requested packages, or all of them; reject unknown names.
resolve_packages() {
    if [[ $# -eq 0 ]]; then
        packages
        return
    fi
    local pkg
    for pkg in "$@"; do
        [[ -d "$DOTFILES/$pkg" ]] || die "unknown package: $pkg (have: $(packages | tr '\n' ' '))"
        echo "$pkg"
    done
}

install_deps() {
    if command -v mise >/dev/null; then
        echo "mise: $(mise --version)"
    elif [[ -n "$DRY_RUN" ]]; then
        echo "would install mise -> $PREFIX/bin/mise"
    else
        log "installing mise"
        curl -fsSL https://mise.run | MISE_INSTALL_PATH="$PREFIX/bin/mise" sh
    fi
}

# Each package is one link to its whole directory, so the repo is the live
# config. FILE_PACKAGES are the exception: other installers or macOS share
# their target dir, so they get one link per file.
FILE_PACKAGES=(bin launchd)

# Where a package's directory (or, for FILE_PACKAGES, its files) lands.
target_of() {
    case "$1" in
        bin) echo "$HOME/.local/bin" ;;
        agents) echo "$HOME/.agents" ;;  # shared agent home: global skills
        gemini) echo "$HOME/.gemini" ;;  # Antigravity's fixed home
        launchd) echo "$HOME/Library/LaunchAgents" ;;  # macOS login env for GUI apps
        *) echo "$HOME/.config/$1" ;;
    esac
}

# "<source>\t<link>" for each link a package makes.
links_of() {
    local pkg="$1" f
    if [[ " ${FILE_PACKAGES[*]} " == *" $pkg "* ]]; then
        for f in "$DOTFILES/$pkg"/*; do
            [[ -f "$f" ]] && printf '%s\t%s\n' "$f" "$(target_of "$pkg")/$(basename "$f")"
        done
    else
        printf '%s\t%s\n' "$DOTFILES/$pkg" "$(target_of "$pkg")"
    fi
}

# The text of a link to <source> at <link>: relative inside $HOME, such as
# ../workspaces/dotfiles/fish from ~/.config, else absolute.
link_text() {
    local src="$1" dir up=""
    [[ "$src" == "$HOME"/* ]] || { echo "$src"; return; }
    dir="$(dirname "$2")"
    dir="${dir#"$HOME"}"
    while [[ -n "$dir" ]]; do up+="../"; dir="${dir%/*}"; done
    echo "$up${src#"$HOME/"}"
}

is_our_link() { [[ -L "$2" && "$(readlink "$2")" == "$(link_text "$1" "$2")" ]]; }

# Remove links into the repo whose source is gone, such as a deleted script.
prune_links() {
    local dir link
    for dir in "$HOME" "$HOME/.config" "$HOME/.local/bin" "$HOME/Library/LaunchAgents"; do
        [[ -d "$dir" ]] || continue
        for link in "$dir"/* "$dir"/.[!.]*; do
            [[ -L "$link" && ! -e "$link" ]] || continue
            [[ "$(readlink "$link")" == "$(link_text "$DOTFILES" "$link")"/* ]] || continue
            echo "remove ${link/#$HOME/~} (source is gone)"
            [[ -n "$DRY_RUN" ]] || rm "$link"
        done
    done
}

# Link or unlink packages. link changes nothing when a target exists and is
# not our link; unlink removes only our links.
run_links() {
    local action="$1"; shift
    local pkgs pkg src link conflicts=()
    pkgs=($(resolve_packages "$@"))
    log "$action: ${pkgs[*]}"
    local pairs=()
    for pkg in "${pkgs[@]}"; do
        while IFS= read -r link; do pairs+=("$link"); done < <(links_of "$pkg")
    done

    if [[ "$action" == link ]]; then
        for link in "${pairs[@]}"; do
            src="${link%%$'\t'*}" link="${link#*$'\t'}"
            if [[ -e "$link" || -L "$link" ]] && ! is_our_link "$src" "$link"; then
                conflicts+=("${link/#$HOME/~}")
            fi
        done
        if [[ ${#conflicts[@]} -gt 0 ]]; then
            printf '  %s\n' "${conflicts[@]}" >&2
            die "these exist and are not links to the repo; move their contents into the repo, remove them, then link again"
        fi
        prune_links
    fi

    for link in "${pairs[@]}"; do
        src="${link%%$'\t'*}" link="${link#*$'\t'}"
        if [[ "$action" == unlink ]]; then
            is_our_link "$src" "$link" || continue
            if [[ "$link" == "$HOME/Library/LaunchAgents/"*.plist && "$(uname)" == Darwin ]]; then
                echo "bootout ${link/#$HOME/~}"
                [[ -n "$DRY_RUN" ]] || launchctl bootout "gui/$(id -u)" "$link" 2>/dev/null || true
            fi
            echo "remove ${link/#$HOME/~}"
            [[ -n "$DRY_RUN" ]] || rm "$link"
        else
            if ! is_our_link "$src" "$link"; then
                echo "${link/#$HOME/~} -> $(link_text "$src" "$link")"
                [[ -n "$DRY_RUN" ]] || { mkdir -p "$(dirname "$link")"; ln -s "$(link_text "$src" "$link")" "$link"; }
            fi
            if [[ "$link" == "$HOME/Library/LaunchAgents/"*.plist && "$(uname)" == Darwin ]]; then
                echo "bootstrap ${link/#$HOME/~}"
                if [[ -z "$DRY_RUN" ]]; then
                    launchctl bootout "gui/$(id -u)" "$link" 2>/dev/null || true
                    launchctl bootstrap "gui/$(id -u)" "$link"
                fi
            fi
        fi
    done
}

# Profile names: every <app>/profiles/<name>.<ext> and mise/config.<name>.toml.
profiles() {
    local f
    {
        for f in "$DOTFILES"/*/profiles/*.*; do
            [[ -e "$f" ]] || continue
            f="$(basename "$f")"
            echo "${f%%.*}"
        done
        for f in "$DOTFILES"/mise/config.*.toml; do
            [[ -e "$f" ]] && basename "$f" .toml | sed 's/^config\.//'
        done
    } | grep -vx active | sort -u
}

# Point every <app>/profiles/active.<ext> at <app>/profiles/<name>.<ext>, and
# record the profile in .profile. Apps without a file for <name> lose their link.
set_profile() {
    local name="$1" dir f link
    [[ "$name" =~ ^[a-z][a-z0-9-]*$ ]] || die "bad profile name: $name"
    profiles | grep -qx "$name" || die "unknown profile: $name (have: $(profiles | tr '\n' ' '))"
    log "profile: $name"
    for dir in "$DOTFILES"/*/profiles/; do
        for link in "$dir"active.*; do
            [[ -L "$link" ]] || continue
            [[ -n "$DRY_RUN" ]] && echo "would remove ${link#"$DOTFILES/"}" || rm "$link"
        done
        for f in "$dir$name".*; do
            [[ -f "$f" ]] || continue
            link="${dir}active.${f#"$dir$name".}"
            echo "${link#"$DOTFILES/"} -> $(basename "$f")"
            [[ -n "$DRY_RUN" ]] || ln -s "$(basename "$f")" "$link"
        done
    done
    if [[ -z "$DRY_RUN" ]]; then
        echo "$name" >"$PROFILE_FILE"
        PROFILE="$name"
        export MISE_ENV="$name"
    fi
}

show_profile() {
    echo "${PROFILE:-none (run: bootstrap.sh profile <$(profiles | paste -sd '|' -)>)}"
}

# gh extensions, installed after mise provides gh.
GH_EXTENSIONS=(github/gh-stack)

# Print the GH_EXTENSIONS that gh doesn't have.
missing_gh_extensions() {
    local installed ext
    installed="$(gh extension list 2>/dev/null | awk '{print $3}')"
    for ext in "${GH_EXTENSIONS[@]}"; do
        grep -qx "$ext" <<<"$installed" || echo "$ext"
    done
}

# Claude Code MCP servers, "<name> <command...>". Claude keeps user-scope
# servers in claude/.claude.json, next to its state (git-ignored), so `tools`
# registers them. pi and agy read MCP servers from tracked files.
CLAUDE_MCP_SERVERS=("bypane bypane mcp")
CLAUDE_JSON="$DOTFILES/claude/.claude.json"

# Print the CLAUDE_MCP_SERVERS entries that Claude doesn't have.
missing_claude_mcp() {
    local entry
    for entry in "${CLAUDE_MCP_SERVERS[@]}"; do
        plutil -extract "mcpServers.${entry%% *}" json -o /dev/null "$CLAUDE_JSON" 2>/dev/null ||
            echo "$entry"
    done
}

install_tools() {
    command -v mise >/dev/null || die "mise not installed (run: bootstrap.sh deps)"
    log "tools"
    mise install --yes ${DRY_RUN:+--dry-run}
    mise bootstrap packages apply --yes ${DRY_RUN:+--dry-run}
    local ext entry
    if command -v gh >/dev/null; then
        for ext in $(missing_gh_extensions); do
            echo "gh extension: $ext"
            [[ -n "$DRY_RUN" ]] || gh extension install "$ext"
        done
    fi
    if command -v claude >/dev/null; then
        while IFS= read -r entry; do
            [[ -n "$entry" ]] || continue
            echo "claude mcp: $entry"
            # shellcheck disable=SC2086 # entry is "<name> <command...>"
            [[ -n "$DRY_RUN" ]] || CLAUDE_CONFIG_DIR="$DOTFILES/claude" \
                claude mcp add -s user ${entry%% *} -- ${entry#* } >/dev/null
        done < <(missing_claude_mcp)
    fi
}

show_status() {
    local pkg file target linked total missing
    echo "Deps:"
    printf '  %-6s %s\n' mise "$(command -v mise >/dev/null && mise --version || echo 'not installed')"

    echo "Profile:"
    echo "  $(show_profile)"
    local link
    for link in "$DOTFILES"/*/profiles/active.*; do
        [[ -L "$link" ]] && echo "  ${link#"$DOTFILES/"} -> $(readlink "$link")"
    done

    echo "Packages:"
    for pkg in $(packages); do
        linked=0 total=0
        # Count files git would track; app state inside linked dirs is ignored.
        while IFS= read -r file; do
            target="$(target_of "$pkg")/${file#"$pkg/"}"
            total=$((total + 1))
            # A file link (bin/*) resolves to the repo file; a file inside a linked
            # directory may itself be a link (claude/CLAUDE.md), so also resolve its directory.
            if [[ "$(realpath "$target" 2>/dev/null)" == "$DOTFILES/$file" ||
                "$(cd "$(dirname "$target")" 2>/dev/null && pwd -P)/$(basename "$target")" == "$DOTFILES/$file" ]]; then
                linked=$((linked + 1))
            fi
        done < <(git -C "$DOTFILES" ls-files --cached --others --exclude-standard -- "$pkg")
        printf '  %-6s %d/%d linked\n' "$pkg" "$linked" "$total"
    done

    echo "Tools:"
    if ! command -v mise >/dev/null; then
        echo "  mise not installed"
    else
        missing="$(mise ls --missing --no-header 2>/dev/null || true)"
        [[ -z "$missing" ]] && echo "  all installed" || sed 's/^/  missing: /' <<<"$missing"
    fi
    if command -v gh >/dev/null; then
        missing="$(missing_gh_extensions)"
        [[ -z "$missing" ]] || sed 's/^/  missing gh extension: /' <<<"$missing"
    fi
    if command -v claude >/dev/null; then
        missing="$(missing_claude_mcp)"
        [[ -z "$missing" ]] || sed 's/^/  missing claude mcp: /' <<<"$missing"
    fi
}

# Parse options anywhere; everything else is the command and its arguments.
DRY_RUN=""
ARGS=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
        *)
            ARGS+=("$1")
            shift
            ;;
    esac
done
set -- ${ARGS[@]+"${ARGS[@]}"}

cmd="${1:-}"
shift || true

case "$cmd" in
    install)
        [[ $# -le 1 ]] || die "install takes only a profile (use: bootstrap.sh link <pkg...>)"
        if [[ $# -eq 1 ]]; then
            set_profile "$1"
        elif [[ -z "$PROFILE" ]]; then
            die "no profile set (run: bootstrap.sh install <$(profiles | paste -sd '|' -)>)"
        fi
        install_deps
        run_links link
        install_tools
        log "done; open a new fish shell"
        ;;
    deps)
        install_deps
        ;;
    link|unlink)
        run_links "$cmd" "$@"
        ;;
    tools)
        install_tools
        ;;
    profile)
        [[ $# -le 1 ]] || die "profile takes one name"
        if [[ $# -eq 0 ]]; then
            show_profile
        else
            set_profile "$1"
            log "next: bootstrap.sh tools, mise prune (drops the old profile's tools), new fish shell"
        fi
        ;;
    status)
        show_status
        ;;
    "")
        usage
        exit 1
        ;;
    *)
        echo "Unknown command: $cmd"
        usage
        exit 1
        ;;
esac
