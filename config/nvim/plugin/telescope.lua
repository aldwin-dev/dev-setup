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
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Find files" })
vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Search text" })
vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Open buffers" })
vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "Diagnostics" })
vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Help" })
