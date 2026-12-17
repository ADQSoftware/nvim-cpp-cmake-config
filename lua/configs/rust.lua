local M = {}
local project = require "utils.project"
local cargo = require "utils.cargo"

local function set_package(ws, name)
  local s = ws.state
  if s.package ~= name then
    s.package, s.kind, s.target, s.args, s.features = name, nil, nil, {}, {}
  end
end

local function executable(ws, done)
  if #ws.targets == 0 then
    return vim.notify "No Cargo binaries or executable examples"
  end
  vim.ui.select(ws.targets, {
    prompt = "Cargo executable",
    format_item = function(t)
      return ("%s / %s [%s]"):format(t.package, t.name, t.kind)
    end,
  }, function(t)
    if not t then
      return
    end
    set_package(ws, t.package)
    local s = ws.state
    if s.kind ~= t.kind or s.target ~= t.name then
      s.args = {}
    end
    s.kind, s.target = t.kind, t.name
    project.save(ws.root)
    if done then
      done()
    end
  end)
end

local function profile(ws)
  vim.ui.select({ "dev", "release", "Custom…" }, { prompt = "Cargo profile" }, function(choice)
    local function save(name)
      if not name or name == "" then
        return
      end
      ws.state.profile = name
      project.save(ws.root)
    end
    if choice == "Custom…" then
      vim.ui.input({ prompt = "Profile name: " }, save)
    else
      save(choice)
    end
  end)
end

local function features(ws)
  local s = ws.state
  if not s.package then
    return vim.notify "Choose a package first (Space rt)"
  end
  local names = vim.fn.sort(vim.tbl_keys(ws.packages[s.package].features))
  if #names == 0 then
    return vim.notify "This package has no optional features"
  end
  vim.ui.input({
    prompt = "Additional features (" .. table.concat(names, ", ") .. "): ",
    default = table.concat(s.features, ","),
  }, function(value)
    if not value then
      return
    end
    local selected = vim.split(value, "[,%s]+", { trimempty = true })
    for _, name in ipairs(selected) do
      if not vim.tbl_contains(names, name) then
        return vim.notify("Unknown feature: " .. name)
      end
    end
    s.features = selected
    project.save(ws.root)
  end)
end

local commands = { b = "build", r = "run", d = "debug", k = "check", l = "clippy", T = "test", s = "stop", c = "clean" }

function M.action(key)
  if key == "s" then
    return cargo.stop()
  end
  require "telescope"
  cargo.workspace(function(ws)
    local s = ws.state
    if key == "p" then
      return profile(ws)
    end
    if key == "f" then
      return features(ws)
    end
    if key == "t" then
      local names = vim.fn.sort(vim.tbl_keys(ws.packages))
      table.insert(names, 1, "[workspace]")
      return vim.ui.select(names, { prompt = "Cargo package" }, function(name)
        if not name then
          return
        end
        set_package(ws, name ~= "[workspace]" and name or nil)
        s.target, s.kind, s.args = nil, nil, {}
        project.save(ws.root)
      end)
    end
    if key == "i" then
      return vim.notify(ws.root .. "\n" .. vim.inspect(s))
    end
    if key == "e" then
      return executable(ws)
    end
    if
      key == "c"
      and vim.fn.confirm("Clean " .. (s.package or ws.root) .. " (" .. s.profile .. ")?", "&Yes\n&No", 2) ~= 1
    then
      return
    end
    local function execute()
      if key == "A" then
        return project.arguments(s.args, function(args)
          s.args = args
          project.save(ws.root)
        end)
      end
      cargo.execute(ws, commands[key])
    end
    if (key == "r" or key == "d" or key == "A") and not s.target then
      return executable(ws, execute)
    end
    execute()
  end)
end

local function attach(buf)
  for dir in vim.fs.parents(vim.api.nvim_buf_get_name(buf)) do
    if vim.uv.fs_stat(dir .. "/Cargo.toml") and project.state(dir).cargo then
      vim.b[buf].cargo_root = dir
      break
    end
  end
  for key, command in pairs {
    u = "runnables",
    E = "explainError",
    m = "expandMacro",
    o = "openCargo",
    D = "openDocs",
    R = "run",
  } do
    vim.keymap.set("n", "<leader>r" .. key, function()
      require "telescope"
      vim.cmd("RustLsp " .. command)
    end, { buffer = buf, desc = "Rust " .. command })
  end
end

function M.mappings()
  for key, desc in
    pairs(vim.tbl_extend("force", commands, {
      p = "profile",
      t = "package",
      e = "executable",
      A = "arguments",
      f = "features",
      i = "project info",
    }))
  do
    vim.keymap.set("n", "<leader>r" .. key, function()
      M.action(key)
    end, { desc = "Cargo " .. desc })
  end
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "rust",
    callback = function(ev)
      attach(ev.buf)
    end,
  })
  -- NvChad schedules mappings after the first file can already be open.
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].filetype == "rust" then
      attach(buf)
    end
  end
end

return M
