return {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  -- package.json first: one server per monorepo package, using its own typescript.
  root_markers = { "package.json", { "tsconfig.json", "jsconfig.json" } },
  workspace_required = true,
  init_options = { hostInfo = "neovim" },
}
