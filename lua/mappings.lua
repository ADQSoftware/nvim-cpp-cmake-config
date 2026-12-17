require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

local function search(key, picker, scope, desc)
  map("n", "<leader>f" .. key, function()
    require("configs.telescope").search(picker, scope)
  end, { desc = desc })
end

search("f", "find_files", "repo", "Repository files")
search("F", "find_files", "all", "Repository files including ignored")
search("d", "find_files", "folder", "Files under current file's directory")
search("w", "live_grep", "repo", "Search repository")
search("g", "live_grep", "folder", "Search under current file's directory")
search("c", "grep_string", "repo", "Search word under cursor")
map("n", "<leader>fr", "<cmd>Telescope resume<cr>", { desc = "Resume search" })
map("n", "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", { desc = "File symbols" })
map("n", "<leader>fS", "<cmd>Telescope lsp_dynamic_workspace_symbols<cr>", { desc = "Workspace symbols" })
map("n", "grr", "<cmd>Telescope lsp_references<cr>", { desc = "References" })
map("n", "gri", "<cmd>Telescope lsp_implementations<cr>", { desc = "Implementations" })
map("n", "<leader>oh", "<cmd>LspClangdSwitchSourceHeader<cr>", { desc = "Switch source/header" })

require("configs.cmake_actions").mappings()
require("configs.rust").mappings()

map("n", "<leader>gg", "<cmd>LazyGit<cr>", { desc = "Git LazyGit" })
map("n", "<leader>gb", "<cmd>Telescope git_branches<cr>", { desc = "Git branches" })
map("n", "<leader>gc", "<cmd>Telescope git_commits<cr>", { desc = "Git commits" })
map("n", "<leader>gs", "<cmd>Telescope git_status<cr>", { desc = "Git status" })

map({ "n", "t" }, "<leader>tf", function()
  require("nvchad.term").toggle { pos = "float", id = "userFloatTerm" }
end, { desc = "Terminal floating" })
map({ "n", "t" }, "<leader>ts", function()
  require("nvchad.term").toggle { pos = "sp", id = "userHorizontalTerm" }
end, { desc = "Terminal horizontal split" })
map({ "n", "t" }, "<leader>tv", function()
  require("nvchad.term").toggle { pos = "vsp", id = "userVerticalTerm" }
end, { desc = "Terminal vertical" })

map({ "n", "t" }, "<leader>aa", function()
  require("nvchad.term").toggle {
    pos = "float",
    id = "claudeTerm",
    cmd = "claude",
    float_opts = {
      width = 0.9,
      height = 0.9,
      row = 0.05,
      col = 0.05,
    },
  }
end, { desc = "AI Claude terminal" })

map("n", "<leader>db", function()
  require("dap").toggle_breakpoint()
end, { desc = "Debug breakpoint" })
map("n", "<leader>dc", function()
  require("dap").continue()
end, { desc = "Debug continue" })
map("n", "<leader>di", function()
  require("dap").step_into()
end, { desc = "Debug step into" })
map("n", "<leader>do", function()
  require("dap").step_over()
end, { desc = "Debug step over" })
map("n", "<leader>du", function()
  require("dapui").toggle()
end, { desc = "Debug UI" })
