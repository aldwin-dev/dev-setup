-- Python types, completion and navigation.
return {
  cmd = { "basedpyright-langserver", "--stdio" },
  filetypes = { "python" },
  root_markers = { "pyrightconfig.json", "pyproject.toml", "setup.py", "requirements.txt", ".git" },
  settings = {
    python = {},
    basedpyright = {
      disableOrganizeImports = true, -- ruff does this
      analysis = {
        typeCheckingMode = "standard",
        diagnosticMode = "openFilesOnly",
      },
    },
  },
  -- Use the project's .venv when there is one.
  before_init = function(_, config)
    local python = config.root_dir and vim.fs.joinpath(config.root_dir, ".venv/bin/python")
    if python and vim.fn.executable(python) == 1 then
      config.settings.python.pythonPath = python
    end
  end,
}
