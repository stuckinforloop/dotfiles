-- Runs when the Rex server loads this config: at server start, and again on
-- every reload. Rex has no startup hook, so each task here must be idempotent.
-- `rex config check` and `rex do` load this file too; is_server() keeps
-- startup tasks out of those.

local home = os.getenv("HOME")

-- PID of the process running this file, and whether it is the Rex server.
-- rex.exec has no shell, so sh's parent is this process.
local function self_process()
  local r = rex.exec({ "/bin/sh", "-c", 'echo "$PPID"; ps -o args= -p "$PPID"' }, { timeout = 5 })
  if not r or not r.ok then return nil, false end
  local pid, args = r.stdout:match("^(%d+)\n(.*)")
  return pid, args ~= nil and args:find("rex server run", 1, true) ~= nil
end

local server_pid, is_server = self_process()
if not is_server then return end

-- coffee (dotfiles bin/coffee): keep the Mac awake while the Rex server runs.
-- Leaves an active session alone, so a reload or a manual `coffee start 2h`
-- isn't replaced. caffeinate -w ends with the server.
local coffee = home .. "/.local/bin/coffee"
local status = rex.exec({ coffee, "status" }, { timeout = 5 })
if status and not status.ok then
  local _, err = rex.exec.start({ coffee, "pid", server_pid }, { detach = true, stdout = false, stderr = false })
  if err then rex.log("warn", "coffee: " .. err) end
end
