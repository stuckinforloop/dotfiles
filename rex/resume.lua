-- Program resume rules. Docs: https://www.superlogical.com/rex/docs/customize/resume-rules
-- Claude Code: covered by the built-in `claude` rule (reported via the hook from `rex skill setup`).

-- Pi reports `pi --agent-dir <dir> --session <uuid>` because PI_CODING_AGENT_DIR is non-default.
-- This Rex build has no built-in `pi` rule, so trust that exact command.
rex.set("resume.trust.pi", {
  command = { "pi", "--agent-dir", os.getenv("HOME") .. "/.config/pi/agent", "--session", rex.match.uuid },
})
