-- Fuzzy finder: https://github.com/nvim-telescope/telescope.nvim
vim.pack.add({
  "https://github.com/nvim-lua/plenary.nvim", -- required by telescope
  { src = "https://github.com/nvim-telescope/telescope.nvim", version = vim.version.range("*") },
}, { confirm = false })

require("telescope").setup({
  defaults = {
    file_ignore_patterns = { "^%.git/" },
  },
  pickers = {
    find_files = { hidden = true },
    live_grep = { additional_args = { "--hidden" } },
  },
})

local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>f", builtin.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>/", builtin.live_grep, { desc = "Search text" })
vim.keymap.set("n", "<leader>b", builtin.buffers, { desc = "Open buffers" })
vim.keymap.set("n", "<leader>d", builtin.diagnostics, { desc = "Diagnostics" })
vim.keymap.set("n", "<leader>h", builtin.help_tags, { desc = "Help" })
