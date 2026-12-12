-- OS differences in one place, so the rest of the config stays portable
-- (macOS, Linux, Windows).
local M = {}

M.is_win = vim.fn.has("win32") == 1

-- $PATH list separator.
M.path_sep = M.is_win and ";" or ":"

-- Executable file for an extensionless path. On Windows, node_modules/.bin/foo
-- is a sh script (not runnable); the real launchers are foo.cmd / foo.exe.
function M.exe(path)
  local exts = M.is_win and { ".exe", ".cmd", ".bat", "" } or { "" }
  for _, ext in ipairs(exts) do
    local stat = vim.uv.fs_stat(path .. ext)
    if stat and stat.type == "file" then return path .. ext end
  end
end

-- Full path of an executable, or nil. Also resolves Windows "app execution
-- aliases" (Microsoft Store installs like pwsh: 0-byte reparse points in
-- WindowsApps that executable()/jobstart()/:terminal reject) to the real exe.
function M.exepath(name)
  local path = vim.fn.exepath(name)
  if path ~= "" then return path end
  if not (M.is_win and vim.env.LOCALAPPDATA) then return nil end
  local target = vim.uv.fs_readlink(vim.env.LOCALAPPDATA .. "/Microsoft/WindowsApps/" .. name .. ".exe")
  return target and vim.fn.executable(target) == 1 and target or nil
end

-- Prepend a directory to $PATH (if it exists and isn't already there).
function M.prepend_path(dir)
  if not dir or not vim.uv.fs_stat(dir) then return end
  local norm = vim.fs.normalize(dir)
  for entry in vim.gsplit(vim.env.PATH or "", M.path_sep, { plain = true }) do
    if entry ~= "" and vim.fs.normalize(entry) == norm then return end
  end
  vim.env.PATH = dir .. M.path_sep .. (vim.env.PATH or "")
end

-- mise's shims dir (for GUI launches that don't inherit a mise-activated shell).
function M.mise_shims()
  if vim.env.MISE_DATA_DIR then return vim.env.MISE_DATA_DIR .. "/shims" end
  if M.is_win then return vim.env.LOCALAPPDATA and vim.env.LOCALAPPDATA .. "/mise/shims" end
  local data = vim.env.XDG_DATA_HOME or vim.fn.expand("~/.local/share")
  return data .. "/mise/shims"
end

return M
