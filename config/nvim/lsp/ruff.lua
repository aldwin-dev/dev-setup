-- Python linting, import sorting and formatting (gq, or :lua vim.lsp.buf.format()).
return {
  cmd = { "ruff", "server" },
  filetypes = { "python" },
  root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
  -- basedpyright gives better hover text.
  on_init = function(client)
    client.server_capabilities.hoverProvider = false
  end,
}
