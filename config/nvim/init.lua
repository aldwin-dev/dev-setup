-- Neovim config (needs 0.12 or newer).
--
--   init.lua      options and general behavior
--   lsp/*.lua     one file per language server
--   plugin/*.lua  one file per plugin, loaded automatically after this file
--
-- To add a plugin, create plugin/<name>.lua:
--
--   vim.pack.add({ "https://github.com/owner/name" }, { confirm = false })
--   require("name").setup({})
--
-- Update with `:lua vim.pack.update()`, then `:w` to accept. Commit
-- nvim-pack-lock.json afterwards: it pins the versions for every machine.
-- To remove one, delete its file, restart, then `:lua vim.pack.del({ "name" })`.
--
-- Language server keys are Neovim's defaults. See `:help lsp-defaults`.

-- Leader is Space. Set this before any <leader> mapping.
vim.g.mapleader = " "
vim.keymap.set({ "n", "x" }, "<Space>", "<Nop>") -- don't move the cursor
vim.keymap.set("n", "<leader>n", "<cmd>enew<cr>", { desc = "New buffer" })
vim.keymap.set("n", "<leader>q", "<cmd>q!<cr>", { desc = "Quit without saving" })
vim.keymap.set("n", "<leader>wq", "<cmd>wq<cr>", { desc = "Save and quit" })

local o = vim.opt

-- Look
o.termguicolors = true
o.background = "dark" -- Catppuccin Mocha; "light" gives Latte
vim.cmd.colorscheme("catppuccin")
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 8

-- Editing: Tab inserts 4 spaces. Some filetypes override this, such as Makefiles,
-- which need real tabs. `:retab` converts tabs already in a file.
o.expandtab = true
o.tabstop = 4
o.shiftwidth = 4
o.softtabstop = 4
o.undofile = true
o.splitright = true
o.splitbelow = true

-- Search
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"

-- Over SSH, leave this unset so "+y uses the terminal's clipboard support.
if not vim.env.SSH_TTY then
  o.clipboard = "unnamedplus"
end

-- `:find name` fuzzy-matches project files.
if vim.fn.executable("fd") == 1 then
  function _G.FindFiles(arg)
    local files = vim.fn.systemlist({ "fd", "--type", "f", "--hidden", "--exclude", ".git" })
    return arg == "" and files or vim.fn.matchfuzzy(files, arg)
  end
  o.findfunc = "v:lua.FindFiles"
else
  o.path = { ".", "**" }
end

if vim.fn.executable("rg") == 1 then
  -- Skips ignored files, unlike Neovim's default.
  o.grepprg = "rg --vimgrep --smart-case --hidden --glob '!.git'"
end

-- Language servers: settings are in lsp/<name>.lua
o.completeopt = { "menuone", "noselect", "popup", "fuzzy" }
vim.diagnostic.config({ virtual_text = true, severity_sort = true, float = { border = "rounded" } })

for _, name in ipairs({ "basedpyright", "ruff" }) do
  if vim.fn.executable(vim.lsp.config[name].cmd[1]) == 1 then
    vim.lsp.enable(name)
  end
end

local group = vim.api.nvim_create_augroup("dev-setup", {})

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(ev)
    vim.keymap.set("n", "K", function()
      vim.lsp.buf.hover({ border = "rounded" })
    end, { buffer = ev.buf, desc = "Show documentation" })
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  callback = function()
    vim.hl.on_yank()
  end,
})
