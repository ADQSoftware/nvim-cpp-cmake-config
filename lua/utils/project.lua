local M = {}
local cache = {}

function M.key(root)
  local path = vim.fs.normalize(root)
  return vim.fn.has "win32" == 1 and path:lower() or path
end

local function filename(root)
  return vim.fn.stdpath "state" .. "/project-" .. vim.fn.sha256(M.key(root)) .. ".json"
end

function M.state(root)
  local key = M.key(root)
  if not cache[key] then
    local path = filename(root)
    local ok, data = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
    end)
    cache[key] = ok and type(data) == "table" and data or {}
  end
  return cache[key]
end

function M.save(root)
  vim.fn.writefile({ vim.json.encode(M.state(root)) }, filename(root))
  vim.cmd.redrawstatus()
end

function M.arguments(current, save)
  vim.ui.input(
    { prompt = 'Arguments as JSON, e.g. ["--port","8080"]: ', default = vim.json.encode(current) },
    function(value)
      if not value then
        return
      end
      local ok, args = pcall(vim.json.decode, value == "" and "[]" or value)
      if
        not ok
        or not vim.islist(args)
        or not vim.iter(args):all(function(a)
          return type(a) == "string"
        end)
      then
        return vim.notify "Expected a JSON array of strings"
      end
      save(args)
    end
  )
end

-- Pass an argv list directly to the process, including on Windows.
function M.terminal(command, cwd, env, on_exit)
  if env and not next(env) then
    env = nil
  end
  vim.cmd "botright 12new"
  vim.bo.bufhidden = "wipe"
  local ok, id = pcall(vim.fn.jobstart, command, { term = true, cwd = cwd, env = env, on_exit = on_exit })
  if ok and id > 0 then
    return id
  end
  vim.cmd.close()
  vim.notify("Could not start " .. command[1] .. ": " .. tostring(id), vim.log.levels.ERROR)
end

function M.status()
  if vim.o.columns < 95 then
    return ""
  end
  local ft = vim.bo.filetype
  local label
  if ft == "rust" or vim.b.cargo_root then
    local state = vim.b.cargo_root and M.state(vim.b.cargo_root).cargo
    if state then
      label = "Cargo · " .. state.profile .. " · " .. (state.target or state.package or "workspace")
    end
  elseif package.loaded["cmake-tools"] and vim.tbl_contains({ "c", "cpp", "cmake", "qml", "json" }, ft) then
    local cfg = package.loaded["cmake-tools"].get_config()
    if cfg and cfg.cwd and vim.startswith(M.key(vim.api.nvim_buf_get_name(0)), M.key(cfg.cwd) .. "/") then
      label = table.concat(
        vim.tbl_filter(function(v)
          return v ~= ""
        end, {
          "CMake",
          cfg.build_preset or cfg.configure_preset or "",
          cfg.build_type or "",
          cfg.launch_target or "",
        }),
        " · "
      )
    end
  end
  return label and ("%#St_Lsp# " .. label:gsub("%%", "%%%%") .. " ") or ""
end

return M
