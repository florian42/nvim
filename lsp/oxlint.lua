-- oxlint diagnostics + fixes (code actions). Uses the package's own binary;
-- no client starts where oxlint isn't installed.
-- On Windows the runnable shim is node_modules/.bin/oxlint.cmd (platform.exe).
local function bin(dir) return require("platform").exe(dir .. "/node_modules/.bin/oxlint") end

return {
  cmd = function(dispatchers, config)
    return vim.lsp.rpc.start({ bin(config.root_dir), "--lsp" }, dispatchers, { cwd = config.root_dir })
  end,
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
  root_dir = function(buf, on_dir)
    local root = vim.fs.root(buf, { ".oxlintrc.json", "oxlintrc.json", "package.json" })
    if root and bin(root) then on_dir(root) end
  end,
}
