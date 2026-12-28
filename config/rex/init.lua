-- Rex configuration: https://www.superlogical.com/rex/docs/customize/config
-- Check with `rex config check`, apply with `rex config reload`.
-- Themes and fonts are app settings: see scripts/rex-settings.sh.

-- Ctrl+F, then an arrow key: focus the pane in that direction.
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("ctrl+f>" .. direction, "pane.focus", { direction = direction })
end

-- Ctrl+F twice sends one Ctrl+F to the terminal (page down in Neovim and less).
rex.bind("ctrl+f>ctrl+f", "pane.send_key", { key = "ctrl+f" })

-- Ctrl+F, then C: create a session.
rex.bind("ctrl+f>c", "session.new")

-- Ctrl+F, then % or ": split the pane side by side or top and bottom, as in tmux.
-- Rex names these keys by their unshifted key on a US keyboard.
rex.bind("ctrl+f>shift+5", "pane.split", { direction = "right" })
rex.bind("ctrl+f>shift+'", "pane.split", { direction = "down" })
require("rexdiff")

-- Ctrl+F, then R: rename the pane.
rex.bind("ctrl+f>r", "pane.rename")

-- Ctrl+F, then [: enter copy mode, to scroll and select with the keyboard.
rex.bind("ctrl+f>[", "pane.copy_mode.enter")

-- Turn off the default Shift+Cmd+arrow pane splits. Naming the action keeps
-- these keys working in copy mode, where they extend the selection.
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  rex.unbind("shift+cmd+" .. direction, "pane.split." .. direction)
end

-- Ctrl+F, then Z: resize mode. Arrow keys move the divider, Escape leaves.
-- Each press moves it 2% of the split (the Rex default is 5).
-- Exclusive, so other keys are ignored instead of typed into the terminal.
rex.mode("resize", { exclusive = true })
rex.bind("ctrl+f>z", "client.mode.enter", { name = "resize" })
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  rex.bind("resize/" .. direction, "pane.resize", { direction = direction, amount = 2 })
end

-- Ctrl+F, then =: make all splits even.
rex.bind("ctrl+f>=", "pane.balance")
