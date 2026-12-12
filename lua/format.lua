-- Tiny conform.nvim replacement: pipe the buffer through a CLI formatter if one
-- is configured and installed for the filetype, otherwise ask the LSP.
-- JS/TS tools resolve from the nearest node_modules/.bin (pnpm monorepos).
local M = {}
local platform = require("platform")

local function node_bin(file, name)
  for dir in vim.fs.parents(file) do
    local bin = platform.exe(dir .. "/node_modules/.bin/" .. name)
    if bin then return bin end
  end
  return vim.fn.exepath(name) ~= "" and vim.fn.exepath(name) or nil
end

-- oxfmt if the nearest package.json uses it, else prettier.
local function js(file)
  local pkg = vim.fs.find("package.json", { path = vim.fs.dirname(file), upward = true })[1]
  local uses_oxfmt = pkg and vim.fn.readblob(pkg):find("oxfmt", 1, true)
  local name = uses_oxfmt and "oxfmt" or "prettier"
  local bin = node_bin(file, name)
  return bin and { bin, "--stdin-filepath", file }
end

M.by_ft = {
  lua = function(file)
    return vim.fn.executable("stylua") == 1 and { "stylua", "--stdin-filepath", file, "-" } or nil
  end,
}
for _, ft in ipairs({
  "javascript", "javascriptreact", "typescript", "typescriptreact",
  "css", "html", "json", "jsonc", "yaml", "markdown",
}) do
  M.by_ft[ft] = js
end

function M.format(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local file = vim.api.nvim_buf_get_name(buf)
  local resolve = M.by_ft[vim.bo[buf].filetype]
  local cmd = resolve and resolve(file)
  if not cmd then return vim.lsp.buf.format({ bufnr = buf }) end

  local input = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local res = vim.system(cmd, { stdin = input, cwd = vim.fs.dirname(file) }):wait()
  if res.code ~= 0 then
    return vim.notify(vim.fs.basename(cmd[1]) .. ": " .. (res.stderr or ""), vim.log.levels.ERROR)
  end

  local lines = vim.split(res.stdout:gsub("\n$", ""), "\n", { plain = true })
  local view = vim.fn.winsaveview()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.fn.winrestview(view)
end

return M
