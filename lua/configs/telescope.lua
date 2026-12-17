local M = {}

function M.options(opts)
  opts.defaults.path_display = { "truncate" }
  opts.defaults.preview = { filesize_limit = 1 }
  opts.extensions.fzf = {
    fuzzy = true,
    override_generic_sorter = true,
    override_file_sorter = true,
    case_mode = "smart_case",
  }
  opts.extensions["ui-select"] = require("telescope.themes").get_dropdown { previewer = false }
  vim.list_extend(opts.extensions_list, { "fzf", "ui-select" })
  return opts
end

function M.search(picker, scope)
  local path = vim.api.nvim_buf_get_name(0)
  local dir = vim.bo.buftype == "" and path ~= "" and vim.fs.dirname(path) or vim.uv.cwd()
  local root = vim.fs.root(dir, ".git") or vim.fs.root(dir, { "CMakePresets.json", "Cargo.toml" })
  local opts = { cwd = scope == "folder" and dir or root or vim.uv.cwd() }
  local args = { "--hidden", "--glob=!.git/" }
  if scope == "all" then
    table.insert(args, "--no-ignore")
  else
    for _, name in ipairs { "build", "out", "target", "cmake-build-*", "CMakeFiles" } do
      table.insert(args, "--glob=!" .. name .. "/")
    end
  end
  if picker == "find_files" then
    opts.find_command = vim.list_extend({ "rg", "--files", "--color=never" }, args)
  else
    opts.additional_args = args
  end
  require("telescope.builtin")[picker](opts)
end

return M
