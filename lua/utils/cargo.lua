local M = {}
local project = require "utils.project"
local jobs = {}

local function error_msg(msg)
  vim.notify(msg, vim.log.levels.ERROR, { title = "Cargo" })
end

function M.workspace(callback)
  local buf = vim.api.nvim_get_current_buf()
  local dir = vim.fs.root(buf, "Cargo.toml") or vim.fs.root(vim.uv.cwd(), "Cargo.toml")
  if not dir then
    return error_msg "No Cargo.toml found"
  end
  vim.system(
    { "cargo", "metadata", "--no-deps", "--format-version", "1" },
    { cwd = dir, text = true },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return error_msg(result.stderr)
      end
      if buf ~= vim.api.nvim_get_current_buf() then
        return
      end
      local meta = vim.json.decode(result.stdout)
      local root = vim.fs.normalize(meta.workspace_root)
      local packages, targets = {}, {}
      for _, pkg in ipairs(meta.packages) do
        packages[pkg.name] = pkg
        for _, target in ipairs(pkg.targets) do
          local kind = target.kind[1]
          if (kind == "bin" or kind == "example") and vim.tbl_contains(target.crate_types, "bin") then
            table.insert(targets, { package = pkg.name, kind = kind, name = target.name })
          end
        end
      end
      local state = project.state(root)
      state.cargo = state.cargo or { profile = "dev", args = {}, features = {} }
      local s = state.cargo
      if not packages[s.package] then
        s.package = #meta.packages == 1 and meta.packages[1].name or nil
        s.features = {}
      end
      local valid = false
      for _, t in ipairs(targets) do
        if t.package == s.package and t.kind == s.kind and t.name == s.target then
          valid = true
        end
      end
      if not valid then
        s.kind, s.target, s.args = nil, nil, {}
      end
      vim.b[buf].cargo_root = root
      callback { root = root, packages = packages, targets = targets, state = s }
    end)
  )
end

local function terminal(root, command)
  jobs[root] = project.terminal(command, root, nil, function(job)
    if jobs[root] == job then
      jobs[root] = nil
    end
  end)
  if jobs[root] then
    vim.b.cargo_root = root
  end
end

local function diagnostics(root, result, state)
  local items, exe = {}, nil
  for line in result.stdout:gmatch "[^\n]+" do
    local ok, msg = pcall(vim.json.decode, line)
    if ok and msg.reason == "compiler-message" then
      local m = msg.message
      for _, span in ipairs(m.spans) do
        if span.is_primary then
          local path = span.file_name
          if not path:match "^[/\\]" and not path:match "^%a:[/\\]" then
            path = vim.fs.joinpath(root, path)
          end
          table.insert(items, {
            filename = path,
            lnum = span.line_start,
            col = span.column_start,
            type = m.level == "error" and "E" or "W",
            text = m.message,
          })
        end
      end
    elseif
      ok
      and msg.reason == "compiler-artifact"
      and msg.executable ~= vim.NIL
      and msg.target.name == state.target
      and msg.target.kind[1] == state.kind
    then
      exe = msg.executable
    end
  end
  if result.code ~= 0 then
    for line in result.stderr:gmatch "[^\n]+" do
      table.insert(items, { text = line })
    end
  end
  vim.fn.setqflist({}, " ", { title = "Cargo · " .. root, items = items })
  if result.code ~= 0 then
    vim.cmd "botright copen"
  end
  return exe
end

function M.stop()
  local root = vim.b.cargo_root
  if not root and vim.tbl_count(jobs) == 1 then
    root = next(jobs)
  end
  local job = jobs[root]
  if not job then
    return vim.notify "No Cargo job running for this buffer"
  end
  if type(job) == "number" then
    vim.fn.jobstop(job)
  else
    job:kill(15)
  end
  jobs[root] = nil
end

function M.execute(ws, action)
  local root, s = ws.root, vim.deepcopy(ws.state)
  if jobs[root] then
    return error_msg "A Cargo job is already running (Space rs to stop)"
  end
  local cmd = { "cargo", action == "debug" and "build" or action, "--profile", s.profile }
  if s.package then
    vim.list_extend(cmd, { "--package", s.package })
  elseif action ~= "clean" then
    table.insert(cmd, "--workspace")
  end
  if action ~= "clean" then
    if #s.features > 0 then
      vim.list_extend(cmd, { "--features", table.concat(s.features, ",") })
    end
    if s.target and (action == "debug" or action == "run" or action == "build") then
      vim.list_extend(cmd, { "--" .. s.kind, s.target })
    end
  end
  if action == "run" or action == "test" then
    if action == "run" then
      table.insert(cmd, "--")
      vim.list_extend(cmd, s.args)
    end
    return terminal(root, cmd)
  end
  if action ~= "clean" then
    table.insert(cmd, "--message-format=json")
  end
  local process
  process = vim.system(
    cmd,
    { cwd = root, text = true },
    vim.schedule_wrap(function(result)
      if jobs[root] ~= process then
        return
      end
      jobs[root] = nil
      local exe = diagnostics(root, result, s)
      if result.code ~= 0 then
        return error_msg("Cargo " .. action .. " failed")
      end
      if action ~= "debug" then
        return vim.notify("Cargo " .. action .. " succeeded")
      end
      if not exe then
        return error_msg "Cargo returned no executable"
      end
      require("dap").run {
        name = s.target,
        type = "codelldb",
        request = "launch",
        program = exe,
        cwd = root,
        args = s.args,
        runInTerminal = true,
      }
    end)
  )
  jobs[root] = process
end

return M
