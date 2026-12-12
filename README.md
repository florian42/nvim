# nvim

Minimal Neovim 0.12 config. **Built-ins over plugins**; every plugin must justify itself below.

```
init.lua        options, autocmds, plugin list, LSP enable
lua/keymaps.lua all keymaps (old snacks/trouble maps ported to built-ins + mini.pick)
lua/blame.lua   git blame split (<leader>gb), <CR> shows the commit
lua/format.lua  ~30-line formatter runner (CLI formatter or LSP fallback)
lua/platform.lua  macOS/Linux/Windows differences (PATH sep, .cmd shims)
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
| nvim-treesitter (`main`) | Neovim bundles parsers only for c, lua, markdown, query, vim, vimdoc. This installs the rest (TS, Go, Python, …) so highlighting, folds and `an`/`in` work there. Needs the `tree-sitter` CLI + a C compiler (see Platforms). |
| oil.nvim | Edit the filesystem as a buffer (rename/move/delete with normal motions, `:w` to apply), with LSP-aware renames that update imports. netrw can browse but not do this. `-` opens the parent dir. |
| which-key.nvim | Popup listing what follows a prefix key. Nothing built in shows pending-key continuations; without it, pausing past `'timeoutlen'` cancels a leader sequence. |
| mini.pick + mini.extra | Fuzzy picker with preview (files, live grep, buffers, help, LSP, diagnostics, git, history). Built-in `:find`/`:b` fuzzy completion (still configured) has no live grep or preview. Standalone repos, not all of mini.nvim. Also provides `vim.ui.select`. |

| mini.ai | Built-in `ib`/`iq`-style objects are fixed to one delimiter (`ib` is only `()`) and need the cursor inside. mini.ai makes `b` any bracket, `q` any quote, adds `a` (argument) and `f` (call), and seeks forward on the line. |
| mini.surround | Add/delete/replace surrounding pairs (`sa`, `sd`, `sr`). Nothing built in does this. Takes over `s`; use `cl` instead. |

Candidates if a gap really hurts (add one at a time, note why here): gitsigns.nvim (gutter hunks).

## External tools

`rg` (required for find/grep), `tree-sitter` + C compiler (parsers). Optional, enabled only if on PATH: `lua-language-server`, `typescript-language-server`, `gopls`, `basedpyright`, `ruff`, `yaml-language-server`, `stylua`, `lazygit`. oxlint/oxfmt/prettier come from the project's `node_modules`.

## Platforms

Works unchanged on macOS, Linux and Windows. OS differences live in `lua/platform.lua` (PATH separator, `.exe`/`.cmd` launchers in `node_modules/.bin`, mise shims dir).

| | Config dir | Required tools |
|---|---|---|
| macOS | `~/.config/nvim` | `brew install neovim ripgrep tree-sitter-cli` (Xcode CLT for `cc`) |
| Linux | `~/.config/nvim` | neovim ≥ 0.12, `ripgrep`, `tree-sitter-cli`, `gcc`; clipboard: `wl-clipboard` or `xclip` |
| Windows | `%LOCALAPPDATA%\nvim` | `scoop install neovim ripgrep tree-sitter mingw` (clipboard via bundled `win32yank`) |

Windows specifics, handled in `init.lua`: `:terminal`/`:!` use `pwsh` when installed (`:help shell-powershell`), and parsers build with gcc/clang (`$CC`) when MSVC's `cl.exe` isn't on PATH. After installing mingw, open a new terminal so `gcc` is on PATH. `.gitattributes` keeps LF line endings on every OS.
