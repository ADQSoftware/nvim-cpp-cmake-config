local M = {}
local project = require "utils.project"

local function update_clangd(cfg)
  local dir = vim.fs.normalize(vim.fn.fnamemodify(cfg:build_directory_path(), ":p"))
  local state = project.state(cfg.cwd)
  if not vim.uv.fs_stat(dir .. "/compile_commands.json") then
    dir = nil
  end
  if state.compile_dir == dir then
    return
  end
  state.compile_dir = dir
  project.save(cfg.cwd)
  for _, client in ipairs(vim.lsp.get_clients { name = "clangd" }) do
    if client.root_dir and project.key(client.root_dir) == project.key(cfg.cwd) then
      local buf = next(client.attached_buffers)
      if buf then
        vim.api.nvim_buf_call(buf, function()
          vim.cmd "lsp restart clangd"
        end)
      end
    end
  end
end

local function generate(cm, done)
  local cfg = cm.get_config()
  cm.generate({}, function(result)
    if result:is_ok() and cfg == cm.get_config() then
      update_clangd(cfg)
      if cfg.launch_target and not cfg:check_launch_target():is_ok() then
        cfg.launch_target = nil
      end
      if done then
        vim.schedule(done)
      end
    end
  end)
end

local function select_config(cm)
  local cfg = cm.get_config()
  local previous = cfg.configure_preset
  cm.select_configure_preset(function(result)
    if not result:is_ok() or cm.get_config() ~= cfg then
      return
    end
    if previous ~= cfg.configure_preset then
      cfg.build_preset, cfg.build_target, cfg.test_preset = nil, nil, nil
    end
    generate(cm)
  end)
end

-- Restrict build presets to the active configure preset. CMake Tools otherwise
-- silently switches the configure preset when picking an unrelated build.
local function with_preset(cm, force, done)
  local cfg = cm.get_config()
  if not cm.has_cmake_preset() then
    return done()
  end
  local presets = require("cmake-tools.presets"):parse(cfg.cwd)
  local names = vim.tbl_filter(function(name)
    local preset = presets:get_build_preset(name)
    return preset:is_valid() and (not preset.configurePreset or preset.configurePreset == cfg.configure_preset)
  end, presets:get_build_preset_names { include_disabled = false })
  if not force and vim.tbl_contains(names, cfg.build_preset) then
    return done()
  end
  if #names == 0 then
    cfg.build_preset = "None" -- CMake Tools' built-in directory build option.
    if force then
      return vim.notify "No build presets for this configuration"
    end
    return done()
  end
  local function choose(name)
    if not name or cm.get_config() ~= cfg then
      return
    end
    if cfg.build_preset and name ~= cfg.build_preset then
      cfg.build_target = nil
    end
    cfg.build_preset = name
    cfg:update_build_type()
    cfg:update_build_target()
    done()
  end
  if #names == 1 and not force then
    return choose(names[1])
  end
  vim.ui.select(names, {
    prompt = "Build preset",
    format_item = function(name)
      local label = presets:get_build_preset(name).displayName
      return label and (name .. " · " .. label) or name
    end,
  }, choose)
end

local running
local function run(cm)
  if running then
    return vim.notify "Stop the running executable first (Space cs)"
  end
  local cfg, target = cm.get_config(), cm.get_launch_target()
  cm.build({ target = target }, function(result)
    if not result:is_ok() or cm.get_config() ~= cfg or cm.get_launch_target() ~= target then
      return
    end
    local exe = cm.get_launch_target_path()
    if not exe then
      return vim.notify("Could not locate " .. target, vim.log.levels.ERROR)
    end
    local command = vim.list_extend({ exe }, cm.get_launch_args())
    running = project.terminal(command, cm.get_launch_path(target), cm.get_run_environment(target), function(job)
      if running == job then
        running = nil
      end
    end)
  end)
end

local function launch(cm, key)
  local cfg = cm.get_config()
  local function selected()
    if key == "e" then
      return
    end
    if key == "a" then
      return project.arguments(cm.get_launch_args(), function(args)
        cm.launch_args { fargs = args }
      end)
    end
    with_preset(cm, false, function()
      if key == "r" then
        run(cm)
      else
        cm.debug { fargs = {} }
      end
    end)
  end
  if key ~= "e" and cfg:check_launch_target():is_ok() then
    return selected()
  end
  local result = cm.get_launch_targets()
  if not result:is_ok() or #result.data.targets == 0 then
    return vim.notify("No executable targets in this configuration", vim.log.levels.WARN)
  end
  vim.ui.select(result.data.display_targets, { prompt = "Executable" }, function(_, idx)
    if idx and cfg == cm.get_config() then
      cfg.launch_target = result.data.targets[idx]
      selected()
    end
  end)
end

function M.action(key)
  if key == "s" then
    if running then
      return vim.fn.jobstop(running)
    end
    local cm = require "cmake-tools"
    cm.stop_executor()
    return cm.stop_runner()
  end
  local root = vim.fs.root(0, { "CMakePresets.json", "CMakeUserPresets.json" }) or vim.fs.root(0, ".git")
  if root and vim.uv.fs_stat(root .. "/CMakeLists.txt") and project.key(root) ~= project.key(vim.uv.cwd()) then
    -- CMake Tools stores sessions by Neovim's working directory.
    vim.api.nvim_set_current_dir(root)
  end
  local cm = require "cmake-tools"
  local cfg = cm.get_config()
  if key == "p" then
    return select_config(cm)
  end
  if key == "g" then
    return generate(cm)
  end
  if key == "c" then
    return vim.cmd "CMakeClean"
  end
  if key == "i" then
    return vim.notify(table.concat({
      "Root: " .. cfg.cwd,
      "Directory: " .. cfg:build_directory_path(),
      "Configure: " .. (cfg.configure_preset or "-"),
      "Build: " .. (cfg.build_preset or "-"),
      "Targets: " .. table.concat(cfg.build_target or { "default" }, ", "),
      "Executable: " .. (cfg.launch_target or "-"),
      "Arguments: " .. table.concat(cm.get_launch_args(), " "),
    }, "\n"))
  end
  local function ready()
    if cm.get_config() ~= cfg then
      return
    end
    if key == "P" then
      return with_preset(cm, true, function()
        generate(cm)
      end)
    end
    if key == "t" then
      return with_preset(cm, false, function()
        cm.select_build_target(false)
      end)
    end
    if key == "T" then
      return vim.cmd "CMakeRunTest"
    end
    if key == "b" then
      local target = cfg.build_target and #cfg.build_target == 1 and cfg.build_target[1] or nil
      return with_preset(cm, false, function()
        cm.build { target = target }
      end)
    end
    launch(cm, key)
  end
  if (cm.has_cmake_preset() and not cfg.configure_preset) or not cfg:get_codemodel_targets():is_ok() then
    return generate(cm, ready)
  end
  ready()
end

function M.mappings()
  for key, desc in pairs {
    p = "Configure preset",
    P = "Build preset",
    g = "Generate",
    b = "Build",
    t = "Build target",
    e = "Executable",
    a = "Launch arguments",
    r = "Build and run",
    d = "Build and debug",
    c = "Clean",
    T = "Run tests",
    s = "Stop",
    i = "Project info",
  } do
    vim.keymap.set("n", "<leader>c" .. key, function()
      M.action(key)
    end, { desc = "CMake " .. desc })
  end
end

return M
