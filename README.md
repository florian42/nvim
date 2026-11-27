# nvim

Minimal Neovim 0.12 config. **Built-ins over plugins**; every plugin must justify itself below.

```
init.lua        options, autocmds, plugin list, LSP enable
lua/keymaps.lua all keymaps (old snacks/trouble maps ported to built-ins + mini.pick)
lua/blame.lua   git blame split (<leader>gb), <CR> shows the commit
lua/format.lua  ~30-line formatter runner (CLI formatter or LSP fallback)
lsp/*.lua       native vim.lsp server configs (no nvim-lspconfig)
nvim-pack-lock.json  vim.pack lockfile — commit it
```

## What replaced the old plugins

Based on `:help news` for 0.12 (`$VIMRUNTIME/doc/news.txt`).

| Old plugin | Built-in replacement |
|---|---|
| lazy.nvim / pack manager | `vim.pack` (`:lua vim.pack.update()`) |
| nvim-lspconfig | `lsp/*.lua` + `vim.lsp.enable()`, `:lsp` command |
| blink/nvim-cmp | `vim.lsp.completion` (autotrigger), `'autocomplete'`, `vim.snippet` |
| trouble.nvim | quickfix/loclist, `vim.diagnostic.setqflist()` |
| fidget / mini.statusline | default statusline shows diagnostics + LSP progress |
| ts-comments / Comment.nvim | `gc` / `gcc` |
| treesitter-textobjects (partly) | `an` / `in` / `]n` / `[n` incremental selection |
| conform.nvim | `lua/format.lua`: oxfmt or prettier from the nearest `node_modules/.bin` (picked per package.json), stylua, else LSP |
| nvim-lint | language servers: `oxlint --lsp` (project-local), `ruff server` |
| vim-sleuth | `.editorconfig` support (built in) |
| undotree | `:Undotree` (via `packadd nvim.undotree`) |
| gitsigns diff view | `:DiffTool` |
| noice-ish message UI | `ui2` (experimental, enabled in init.lua) |
| snacks.lazygit / terminal | `:terminal` (`<leader>gg` → lazygit in a tab) |
| gruvbox/tokyonight + dark-notify | default colorscheme; `'background'` auto-detected from the terminal |

## Plugins (keep this list short)

| Plugin | Why it stays |
|---|---|
| nvim-treesitter (`main`) | Neovim bundles parsers only for c, lua, markdown, query, vim, vimdoc. This installs the rest (TS, Go, Python, …) so highlighting, folds and `an`/`in` work there. Needs `brew install tree-sitter-cli` + a C compiler. |
| oil.nvim | Edit the filesystem as a buffer (rename/move/delete with normal motions, `:w` to apply), with LSP-aware renames that update imports. netrw can browse but not do this. `-` opens the parent dir. |
| which-key.nvim | Popup listing what follows a prefix key. Nothing built in shows pending-key continuations; without it, pausing past `'timeoutlen'` cancels a leader sequence. |
| mini.pick + mini.extra | Fuzzy picker with preview (files, live grep, buffers, help, LSP, diagnostics, git, history). Built-in `:find`/`:b` fuzzy completion (still configured) has no live grep or preview. Standalone repos, not all of mini.nvim. Also provides `vim.ui.select`. |

| mini.ai | Built-in `ib`/`iq`-style objects are fixed to one delimiter (`ib` is only `()`) and need the cursor inside. mini.ai makes `b` any bracket, `q` any quote, adds `a` (argument) and `f` (call), and seeks forward on the line. |
| mini.surround | Add/delete/replace surrounding pairs (`sa`, `sd`, `sr`). Nothing built in does this. Takes over `s`; use `cl` instead. |

Candidates if a gap really hurts (add one at a time, note why here): gitsigns.nvim (gutter hunks).

## External tools

`rg` (required for find/grep), `tree-sitter` + C compiler (parsers). Optional, enabled only if on PATH: `lua-language-server`, `typescript-language-server`, `gopls`, `basedpyright`, `ruff`, `yaml-language-server`, `stylua`, `lazygit`. oxlint/oxfmt/prettier come from the project's `node_modules`.
