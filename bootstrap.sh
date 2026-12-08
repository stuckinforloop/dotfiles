#!/usr/bin/env bash
# bootstrap - set up this machine from the dotfiles repo
# Installs mise + stow, links app directories into ~/.config, installs tools with mise.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
PREFIX="$HOME/.local"
STOW_VERSION="2.4.1"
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
  deps                Install mise and GNU stow into ~/.local/bin
  link [pkg...]       Link packages (default: all)
  unlink [pkg...]     Remove package links (default: all)
  tools               Install tools from mise/config.toml + config.<profile>.toml
  status              Show deps, link state per package, missing tools

Options:
  -n, --dry-run       Show what would change, change nothing
  -h, --help          Show this help

Packages: $(packages | tr '\n' ' ')
  <app> -> ~/.config/<app>, bin/* -> ~/.local/bin/*, agents -> ~/.agents,
  gemini -> ~/.gemini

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

    if command -v stow >/dev/null; then
        echo "stow: $(stow --version)"
    elif [[ -n "$DRY_RUN" ]]; then
        echo "would build GNU stow $STOW_VERSION -> $PREFIX/bin/stow"
    else
        # stow is not in mise's registry; build it from GNU source.
        log "installing GNU stow $STOW_VERSION"
        local tmp
        tmp="$(mktemp -d)"
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL "https://ftp.gnu.org/gnu/stow/stow-$STOW_VERSION.tar.gz" | tar -xz -C "$tmp"
        (cd "$tmp/stow-$STOW_VERSION" && ./configure --prefix="$PREFIX" >/dev/null && make install >/dev/null)
    fi
}

# Directories that must stay real. stow links a whole directory when the target
# doesn't exist yet; these are shared with other apps and installers.
SHARED_DIRS=("$HOME/.config" "$HOME/.local/bin")

# Packages with their own target directory; every other package is an app.
OWN_TARGET_PACKAGES=(bin)

# Packages linked whole as their target: ~/.agents is the shared agent home
# (global skills) that pi and Claude Code (through claude/skills) read.
# ~/.gemini is Antigravity's fixed home (agy and the Antigravity app).
DIR_PACKAGES=(agents gemini)

# Where a package's files land.
target_of() {
    case "$1" in
        bin) echo "$HOME/.local/bin" ;;
        agents) echo "$HOME/.agents" ;;
        gemini) echo "$HOME/.gemini" ;;
        *) echo "$HOME/.config/$1" ;;
    esac
}

# stow invocations:
#   - the repo itself is one stow package targeting ~/.config, so each app
#     directory becomes ~/.config/<app> (.stow-local-ignore skips repo files);
#     a subset is selected by ignoring the other app directories.
#   - bin is a normal package targeting ~/.local/bin, which other installers share.
#   - DIR_PACKAGES are plain links (stow can't link its own target directory).
run_stow() {
    local action="$1"; shift
    command -v stow >/dev/null || die "stow not installed (run: bootstrap.sh deps)"
    local pkgs pkg p apps=() own=() dirs=() skip=() flags=()
    pkgs=($(resolve_packages "$@"))
    log "$action: ${pkgs[*]}"
    [[ -n "$DRY_RUN" ]] || mkdir -p "${SHARED_DIRS[@]}"

    case "$action" in
        link)   flags+=(--restow) ;;
        unlink) flags+=(--delete) ;;
    esac
    [[ -n "$DRY_RUN" ]] && flags+=(--simulate --verbose)

    for pkg in "${pkgs[@]}"; do
        if [[ " ${OWN_TARGET_PACKAGES[*]} " == *" $pkg "* ]]; then
            own+=("$pkg")
        elif [[ " ${DIR_PACKAGES[*]} " == *" $pkg "* ]]; then
            dirs+=("$pkg")
        else
            apps+=("$pkg")
        fi
    done

    if [[ ${#apps[@]} -gt 0 ]]; then
        for p in $(packages); do
            [[ " ${apps[*]} " == *" $p "* ]] || skip+=(--ignore="^$p\$")  # stow matches names, not paths
        done
        stow --dir="$(dirname "$DOTFILES")" --target="$HOME/.config" \
            "${flags[@]}" ${skip[@]+"${skip[@]}"} "$(basename "$DOTFILES")"
    fi
    for pkg in ${own[@]+"${own[@]}"}; do
        stow --dir="$DOTFILES" --target="$(target_of "$pkg")" "${flags[@]}" "$pkg"
    done
    for pkg in ${dirs[@]+"${dirs[@]}"}; do
        link_dir "$action" "$pkg"
    done
}

# Link (or unlink) a DIR_PACKAGES entry as its whole target directory.
link_dir() {
    local action="$1" pkg="$2" target src
    target="$(target_of "$pkg")"
    src="${DOTFILES#"$HOME/"}/$pkg"  # relative to $HOME, like stow's links
    if [[ "$action" == unlink ]]; then
        [[ -L "$target" && "$(readlink "$target")" == "$src" ]] || return 0
        echo "remove ${target/#$HOME/~}"
        [[ -n "$DRY_RUN" ]] || rm "$target"
    elif [[ -L "$target" && "$(readlink "$target")" == "$src" ]]; then
        return 0
    elif [[ -e "$target" || -L "$target" ]]; then
        die "${target/#$HOME/~} exists; move its contents into $pkg/, remove it, then link again"
    else
        echo "${target/#$HOME/~} -> $src"
        [[ -n "$DRY_RUN" ]] || ln -s "$src" "$target"
    fi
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

install_tools() {
    command -v mise >/dev/null || die "mise not installed (run: bootstrap.sh deps)"
    log "tools"
    mise install --yes ${DRY_RUN:+--dry-run}
    command -v gh >/dev/null || return 0
    local ext
    for ext in $(missing_gh_extensions); do
        echo "gh extension: $ext"
        [[ -n "$DRY_RUN" ]] || gh extension install "$ext"
    done
}

show_status() {
    local pkg file target linked total missing
    echo "Deps:"
    printf '  %-6s %s\n' mise "$(command -v mise >/dev/null && mise --version || echo 'not installed')"
    printf '  %-6s %s\n' stow "$(command -v stow >/dev/null && stow --version || echo 'not installed')"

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
        run_stow link
        install_tools
        log "done; open a new fish shell"
        ;;
    deps)
        install_deps
        ;;
    link|unlink)
        run_stow "$cmd" "$@"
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
