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

-- Ctrl+F, then Shift+Left or Shift+Up: split with the new pane on the left or above.
rex.bind("ctrl+f>shift+left", "pane.split", { direction = "left" })
rex.bind("ctrl+f>shift+up", "pane.split", { direction = "up" })

-- Ctrl+F, then |: add a full-height pane to the right of the current column,
-- which is every pane stacked with the current one. | is Shift+\ on a US keyboard.
local function find_column(node, block_id, column)
  if node.block_id == block_id then return column or block_id end
  local split = node.split
  if not split then return nil end
  -- Stacked splits inside each other are one column. Side by side starts a new one.
  local inner = split.direction == "vertical" and (column or split.split_id) or nil
  return find_column(split.before, block_id, inner) or find_column(split.after, block_id, inner)
end
rex.action{
  name = "split_column_right",
  title = "Split Column Right",
  run = function(ctx)
    local view, err = rex.call("session.view", { session_id = ctx.session_id })
    if err ~= nil then error(err, 0) end
    local anchor
    for _, window in ipairs(view.windows) do
      for _, layer in ipairs(window.layers) do
        anchor = anchor or (layer.kind == "tiled" and find_column(layer.layout, ctx.block_id))
      end
    end
    if not anchor then error("the current pane is not in a column", 0) end
    -- Start in the current pane's folder. Without one, Rex uses the home folder.
    local process = rex.block.call("com.superlogical.terminal", "process")
    local cwd = process and process.foreground and process.foreground.cwd
    local _, split_err = rex.session.new_split{
      anchor_id = anchor,
      direction = "horizontal",
      side = "after",
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = { cwd = cwd },
      },
    }
    if split_err ~= nil then error(split_err, 0) end
  end,
}
rex.bind("ctrl+f>shift+\\", "split_column_right")

require("rexdiff")

-- Ctrl+F, then R: rename the pane.
rex.bind("ctrl+f>r", "pane.rename")

-- Ctrl+F, then $: rename the session, as in tmux. $ is Shift+4 on a US keyboard.
rex.bind("ctrl+f>shift+4", "session.rename")

-- Ctrl+F, then S: pick a session from a pop-up list, as in tmux.
-- Lists this server's sessions. Rex's own picker is session.switch.
rex.action{
  name = "session_picker",
  title = "Pick Session…",
  run = function(ctx)
    local result, err = rex.call("session.list")
    if err ~= nil then error(err, 0) end
    local items = {}
    for _, session in ipairs(result.sessions) do
      local label = session.label
      items[#items + 1] = {
        id = session.session_id,
        title = (label ~= nil and label ~= "") and label or session.session_id,
        icon = "terminal",
        detail = session.session_id == ctx.session_id and "current" or nil,
      }
    end
    local id = rex.ui.pick{ title = "Switch session", placeholder = "Filter sessions", items = items }
    if id ~= nil then rex.client.queue("session.select", { session_id = id }) end
  end,
}
rex.bind("ctrl+f>s", "session_picker")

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

-- Cmd+P: jump to any pane, tab or session. The docs list this as a default,
-- but it did not work in Rex 1.0.2 without this line.
rex.bind("cmd+p", "pane.go_to")
