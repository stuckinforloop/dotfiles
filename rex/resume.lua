-- Program resume rules. After a Rex server restart, agents come back in the
-- same pane and conversation.
-- Docs: https://www.superlogical.com/rex/docs/customize/resume-rules
-- Check: `rex config check` (rules in force), and in a pane:
--   rex block call -b "$REX_BLOCK" program_resume_records

-- Claude Code: the built-in `claude` rule (`claude --resume <uuid>`, keeps
-- CLAUDE_CONFIG_DIR). Claude reports through the SessionStart hook from
-- `rex skill setup` (claude/settings.json); the hook needs `rex` on PATH,
-- which fish/config.fish puts first.

-- pi reports for itself. PI_CODING_AGENT_DIR is not the default, so pi reports
-- `pi --agent-dir <dir> --session <uuid>`, which the built-in `pi` rule
-- (`pi --session <uuid>`) doesn't match. Each flag combination needs its own
-- rule: Node hides the real command line, so a `flags` table doesn't work.
rex.set("resume.trust.pi_config", {
  command = { "pi", "--agent-dir", os.getenv("HOME") .. "/.config/pi/agent", "--session", rex.match.uuid },
})
