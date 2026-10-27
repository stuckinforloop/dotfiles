-- Custom actions: appear in the command palette, bindable in keys.lua,
-- runnable with `rex do <name>`. Try before reloading:
--   rex do ~/.config/rex/actions.lua --action <name>
--   rex.action{ name = "...", title = "...", run = function(ctx, args) ... end }

local terminal = "com.superlogical.terminal"
local shell = terminal .. ".shell"
local home = os.getenv("HOME")

-- Working directory of a terminal block, as a plain path. The terminal reports
-- it as a file://host/path URL (OSC 7); nil when the shell hasn't reported one.
local function block_cwd(block_id)
  local r = rex.block.call(terminal, "pwd", { block_id = block_id })
  if not r or not r.pwd or r.pwd == "" then return nil end
  local path = r.pwd:gsub("^file://[^/]*", "")
  return (path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

rex.action{
  name = "scratch",
  title = "Scratch Shell",
  description = "Open a floating shell in the focused pane's directory.",
  category = "Panes",
  keywords = "scratch floating shell popup",
  run = function(ctx, args)
    local layer, err = rex.session.new_layer{
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      focus = true,
      layout = rex.layout.block{
        flavor = shell,
        label = "scratch",
        options = { cwd = block_cwd(ctx.block_id) or home },
      },
    }
    if err then error(err, 0) end
    return layer
  end,
}
