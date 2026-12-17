require("nvchad.configs.lspconfig").defaults()

vim.lsp.config("clangd", {
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--completion-style=detailed",
    "--header-insertion=iwyu",
    "--inlay-hints",
  },
  root_markers = {
    { "CMakePresets.json", "CMakeUserPresets.json" },
    ".clangd",
    "compile_commands.json",
    "compile_flags.txt",
    ".git",
    "CMakeLists.txt",
  },
  before_init = function(params, config)
    if not config.root_dir then return end
    local dir = require("utils.project").state(config.root_dir).compile_dir
    if dir and vim.uv.fs_stat(dir .. "/compile_commands.json") then
      params.initializationOptions = params.initializationOptions or {}
      params.initializationOptions.compilationDatabasePath = dir
    end
  end,
})

local servers = { "html", "cssls", "clangd" }

-- qmlls ships with Qt 6. It activates automatically once Qt's bin directory is on PATH.
if vim.fn.executable "qmlls" == 1 then
  table.insert(servers, "qmlls")
end

vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers
