-- Tiny conform.nvim replacement: pipe the buffer through a CLI formatter if one
-- is configured and installed for the filetype, otherwise ask the LSP.
local M = {}

local prettier = { "prettier", "--stdin-filepath", "$FILENAME" }

M.by_ft = {
  lua = { "stylua", "--stdin-filepath", "$FILENAME", "-" },
  javascript = prettier,
  javascriptreact = prettier,
  typescript = prettier,
  typescriptreact = prettier,
  vue = prettier,
  css = prettier,
  html = prettier,
  json = prettier,
  yaml = prettier,
  markdown = prettier,
}

function M.format(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local cmd = M.by_ft[vim.bo[buf].filetype]
  if not cmd or vim.fn.executable(cmd[1]) == 0 then return vim.lsp.buf.format({ bufnr = buf }) end

  local file = vim.api.nvim_buf_get_name(buf)
  cmd = vim.tbl_map(function(a) return (a:gsub("%$FILENAME", file)) end, cmd)
  local input = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local res = vim.system(cmd, { stdin = input, cwd = vim.fs.dirname(file) }):wait()
  if res.code ~= 0 then return vim.notify(cmd[1] .. ": " .. (res.stderr or ""), vim.log.levels.ERROR) end

  local lines = vim.split(res.stdout:gsub("\n$", ""), "\n", { plain = true })
  local view = vim.fn.winsaveview()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.fn.winrestview(view)
end

return M
