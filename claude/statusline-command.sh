#!/bin/sh
# Claude Code status line: model | effort | tokens | context %
# Keep the layout and thresholds equal to pi/agent/extensions/statusline.ts.
# Uses plain ANSI 16-color codes so the terminal's Rex theme supplies the colors.
input=$(cat)

model=$(echo "$input" | jq -r '.model.display_name // empty')
effort=$(echo "$input" | jq -r '.effort.level // empty')
tokens=$(echo "$input" | jq -r '.context_window.total_input_tokens // empty')
# used_percentage is relative to the auto-compact window, so compute the share of
# the full context window here.
pct=$(echo "$input" | jq -r '.context_window | select((.context_window_size // 0) > 0) | (.total_input_tokens // 0) * 100 / .context_window_size')

sep=$(printf '\033[90m \342\224\202 \033[0m')
out=""

add() {
  if [ -z "$out" ]; then out="$1"; else out="$out$sep$1"; fi
}

if [ -n "$model" ]; then
  add "$(printf '\033[1;36m%s\033[0m' "$model")"
fi

if [ -n "$effort" ]; then
  add "$(printf '\033[35m%s\033[0m' "$effort")"
fi

if [ -n "$tokens" ]; then
  fmt=$(awk -v n="$tokens" 'BEGIN {
    if (n < 1000) { printf "%d", n }
    else { s = sprintf("%.1f", n / 1000); sub(/\.0$/, "", s); printf "%sk", s }
  }')
  add "$(printf '\033[34m%s\033[0m' "$fmt")"
fi

if [ -n "$pct" ]; then
  p=$(printf '%.0f' "$pct")
  if [ "$p" -ge 80 ]; then color='\033[31m'
  elif [ "$p" -ge 50 ]; then color='\033[33m'
  else color='\033[32m'
  fi
  add "$(printf "${color}%s%%\\033[0m" "$p")"
fi

printf '%s\n' "$out"
