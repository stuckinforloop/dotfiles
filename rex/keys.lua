-- Keybindings. Bindings here override the app's defaults; shortcuts set in the
-- app (Change Shortcut…) override these.
--   rex.bind(key, action, args)   rex.unbind(key[, action])
--   sequences: "ctrl+a>c"         modes: rex.mode(name), "name/key"
-- Actions: `rex -C <client> actions`. Result: `rex keymap`.
-- Kept as Rex defaults: cmd+k = session.switch (session picker).

-- Leader: ctrl+; starts a sequence, so it no longer reaches the terminal on its own.
local L = "ctrl+;>"

-- Press the leader twice to send a literal ctrl+; to programs that read it.
rex.bind(L .. "ctrl+;", "pane.send_key", { key = "ctrl+;" })

-- Windows and sessions
rex.bind(L .. "shift+n", "client.window.new")
rex.bind(L .. "shift+c", "session.new")
rex.bind(L .. "shift+r", "session.rename")

-- Tabs
rex.bind(L .. "c", "client.tab.new")
rex.bind(L .. "n", "client.tab.next")
rex.bind(L .. "p", "client.tab.previous")
rex.bind(L .. "r", "client.tab.rename")

-- Splits, named as in vim: vertical = side by side, horizontal = stacked
rex.bind(L .. "v", "pane.split.right")
rex.bind(L .. "h", "pane.split.down")

-- Config
rex.bind(L .. "ctrl+r", "client.config.reload")

-- Panes
rex.bind(L .. "z", "pane.zoom")

-- Custom actions (actions.lua)
rex.bind(L .. "s", "scratch")
