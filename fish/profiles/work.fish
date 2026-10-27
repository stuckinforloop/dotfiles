# Office laptop. config.fish sources this through profiles/active.fish,
# a link that `bootstrap.sh profile work` creates.

# mise: also load mise/config.work.toml
set -gx MISE_ENV work

# devstack
alias devstack devstackctl
alias dsl "devstackctl --config ~/.devstack-rsl/config.yaml" # RSL cell (rsl-inai-st02)
set -p fish_complete_path $__fish_config_dir/profiles/work/completions
