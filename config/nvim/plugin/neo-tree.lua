-- File explorer sidebar: https://github.com/nvim-neo-tree/neo-tree.nvim
vim.pack.add({
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/MunifTanjim/nui.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
  { src = "https://github.com/nvim-neo-tree/neo-tree.nvim", version = vim.version.range("3") },
}, { confirm = false })

require("neo-tree").setup({
  close_if_last_window = true,
  filesystem = {
    follow_current_file = { enabled = true },
    use_libuv_file_watcher = true, -- show outside changes right away
    filtered_items = {
      hide_dotfiles = false,
      hide_gitignored = true,
      never_show = { ".git", ".DS_Store" },
    },
  },
})

vim.keymap.set("n", "<leader><Bslash>", "<cmd>Neotree toggle<cr>", { desc = "File explorer" })
