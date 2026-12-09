# dotfiles

Config for two macOS laptops, home and office, linked into `~/.config` with plain symlinks from `bootstrap.sh`; mise installs every dev tool, and fish is the only shell. Each machine runs one profile (`home` or `work`) on top of the shared config.

Use the `dotfiles` skill (`.agents/skills/dotfiles/`) for every change to this repo.

Two skill directories, two scopes: `.agents/skills/` holds skills for this repo only, and `agents/skills/` holds global skills for every project (`~/.agents` links to `agents/`).
