-- Minimal Neovim 0.12 config. Built-ins first; see README.md for the why.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local platform = require("platform")

-- mise shims on PATH for GUI/Finder launches
platform.prepend_path(platform.mise_shims())

-- Windows: PowerShell 7 instead of cmd.exe for :terminal and :! (:help shell-powershell)
local pwsh = platform.is_win and platform.exepath("pwsh")
if pwsh then
  vim.o.shell = '"' .. pwsh .. '"' -- quoted: may contain spaces (Program Files)
  vim.o.shellcmdflag = "-NoLogo -NonInteractive -ExecutionPolicy RemoteSigned -Command "
    .. "[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();"
    .. "$PSDefaultParameterValues['Out-File:Encoding']='utf8';$PSStyle.OutputRendering='plaintext';"
    .. "Remove-Alias -Force -ErrorAction SilentlyContinue tee;"
  vim.o.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
  vim.o.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
  vim.o.shellquote = ""
  vim.o.shellxquote = ""
end

-- Experimental built-in message/cmdline UI: no "Press ENTER", highlighted cmdline.
require("vim._core.ui2").enable({})

--------------------------------------------------------------------------------
-- Options (only those differing from Neovim defaults)
--------------------------------------------------------------------------------
local o = vim.o
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 10
o.smoothscroll = true
o.splitright = true
o.splitbelow = true
o.splitkeep = "screen"
o.undofile = true
o.swapfile = false
o.ignorecase = true
o.smartcase = true
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.shiftround = true
o.virtualedit = "block"
o.list = true
o.listchars = "tab:» ,trail:·,nbsp:␣"
o.inccommand = "split"
o.exrc = true -- per-project .nvim.lua (asks before trusting)
o.winborder = "rounded"
o.pumborder = "rounded"
o.completeopt = "menuone,noselect,popup,fuzzy"
o.foldlevel = 99
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.grepprg = "rg --vimgrep --smart-case --hidden --glob=!.git"
vim.schedule(function() o.clipboard = "unnamedplus" end)

-- No remote plugins in use; disabling also avoids probing mise's node/python shims.
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_python3_provider = 0

vim.diagnostic.config({ virtual_text = true, severity_sort = true })

--------------------------------------------------------------------------------
-- Fuzzy finding without a picker plugin:
--   :find  -> rg --files + matchfuzzy (findfunc)
--   :b     -> fuzzy buffer names (wildoptions=fuzzy)
--   :grep  -> rg into the quickfix list (filter with :Cfilter)
-- The popup menu opens as you type (cmdline-autocompletion).
--------------------------------------------------------------------------------
o.wildmode = "noselect:lastused,full"
o.wildoptions = "pum,fuzzy"

local files_cache
function _G.RgFindFiles(arg, _)
  if not files_cache then
    files_cache = vim.fn.systemlist({ "rg", "--files", "--hidden", "--glob=!.git" })
  end
  return arg == "" and files_cache or vim.fn.matchfuzzy(files_cache, arg)
end
o.findfunc = "v:lua.RgFindFiles"

local group = vim.api.nvim_create_augroup("my_config", { clear = true })
local autocmd = function(ev, opts) vim.api.nvim_create_autocmd(ev, vim.tbl_extend("force", { group = group }, opts)) end

autocmd("CmdlineEnter", { pattern = ":", callback = function() files_cache = nil end })
autocmd("CmdlineChanged", { pattern = { ":", "/", "?" }, callback = function() vim.fn.wildtrigger() end })
-- Opt-in plugins shipped with Neovim
vim.cmd.packadd("cfilter") -- :Cfilter / :Lfilter
vim.cmd.packadd("nvim.undotree") -- :Undotree
vim.cmd.packadd("nvim.difftool") -- :DiffTool

autocmd("TextYankPost", { callback = function() vim.hl.on_yank() end })
autocmd("FileType", {
  pattern = { "markdown", "gitcommit", "text" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})
autocmd("QuickFixCmdPost", { pattern = "grep", command = "cwindow" })
autocmd("VimResized", { command = "tabdo wincmd = | tabnext #" })
-- q closes throwaway windows (built in only for checkhealth)
autocmd("FileType", {
  pattern = { "help", "qf", "man", "startuptime", "git", "gitblame" },
  callback = function(ev)
    vim.bo[ev.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buf = ev.buf, nowait = true, desc = "Close window" })
  end,
})

--------------------------------------------------------------------------------
-- Plugins (vim.pack, built in). Keep this list short and justified in README.
--------------------------------------------------------------------------------
vim.pack.add({
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/stevearc/oil.nvim",
  "https://github.com/folke/which-key.nvim",
  "https://github.com/nvim-mini/mini.pick",
  "https://github.com/nvim-mini/mini.extra",
  "https://github.com/nvim-mini/mini.ai",
  "https://github.com/nvim-mini/mini.surround",
})

-- Parsers beyond the ones bundled with Neovim (c, lua, markdown, query, vim, vimdoc).
-- Installing needs the tree-sitter CLI and a C compiler.
-- stylua: ignore
local parsers = {
  "bash", "css", "diff", "go", "html", "javascript", "json", "python",
  "toml", "tsx", "typescript", "yaml", "gitcommit", "git_rebase", "sql", "prisma",
  "ocaml", "ocaml_interface",
}
-- Windows: the tree-sitter CLI defaults to MSVC's cl.exe; use gcc/clang
-- (e.g. `scoop install mingw`) when that's what is installed.
if platform.is_win and not vim.env.CC and vim.fn.executable("cl") == 0 then
  for _, cc in ipairs({ "gcc", "clang" }) do
    if vim.fn.executable(cc) == 1 then
      vim.env.CC = cc
      break
    end
  end
end
if vim.fn.executable("tree-sitter") == 1 then
  local installed = require("nvim-treesitter").get_installed()
  local missing = vim.tbl_filter(function(p) return not vim.list_contains(installed, p) end, parsers)
  if #missing > 0 then require("nvim-treesitter").install(missing) end
end
autocmd("FileType", { callback = function() pcall(vim.treesitter.start) end })

-- oil: edit the filesystem like a buffer; replaces netrw. Only non-defaults here.
require("oil").setup({
  columns = {}, -- no icon plugin; directories already end in "/"
  delete_to_trash = true,
  skip_confirm_for_simple_edits = true,
  watch_for_changes = true,
  lsp_file_methods = { timeout_ms = 60000 }, -- ts_ls import updates on rename are slow in big repos
  view_options = { show_hidden = true },
  keymaps = {
    ["g~"] = false,
    ["~"] = { "actions.cd", opts = { scope = "tab" }, mode = "n" },
    ["gy"] = { "actions.yank_entry", mode = "n" },
  },
})

-- mini.ai: `b` = any bracket, `q` = any quote, `a` = argument, `f` = call;
-- seeks forward on the line. mini.surround: sa/sd/sr (replaces built-in `s`).
require("mini.ai").setup()
require("mini.surround").setup()

-- mini.pick: fuzzy picker (files, grep, buffers, help, ...); mini.extra adds
-- LSP/diagnostic/git/history pickers. Also becomes vim.ui.select.
-- Wide, centered window so grep matches show more of each line. A function
-- so it re-reads the screen size each time a picker opens.
require("mini.pick").setup({
  window = {
    config = function()
      local height, width = math.floor(0.7 * vim.o.lines), math.floor(0.9 * vim.o.columns)
      return {
        anchor = "NW",
        height = height,
        width = width,
        row = math.floor(0.5 * (vim.o.lines - height)),
        col = math.floor(0.5 * (vim.o.columns - width)),
      }
    end,
  },
})
-- mini.pick's prompt isn't real insert mode and "hides" the cursor, which
-- terminals show as a block. Use the insert-mode bar instead.
autocmd("User", { pattern = "MiniPickStart", callback = function() vim.o.guicursor = "a:ver25" end })

-- Terminals send clipboard pastes (Cmd+V) in chunks; mini.pick only accepts
-- one-shot pastes. Collect the chunks and hand mini.pick the whole text.
do
  local mini_paste, acc = vim.paste, ""
  vim.paste = function(lines, phase)
    if phase == -1 or not MiniPick.is_picker_active() then return mini_paste(lines, phase) end
    if phase == 1 then acc = "" end
    acc = acc .. table.concat(lines, "\n") -- chunk boundaries split lines, so join directly
    if phase == 3 then mini_paste(vim.split(acc, "\n"), -1) end
    return true
  end
end
require("mini.extra").setup()

-- which-key: popup of what follows a prefix (groups from the old config).
require("which-key").setup({
  preset = "helix",
  icons = { mappings = false }, -- no icon plugin
  spec = {
    {
      mode = { "n", "x" },
      { "<leader><tab>", group = "tabs" },
      { "<leader>b", group = "buffer" },
      { "<leader>c", group = "code" },
      { "<leader>f", group = "file/find" },
      { "<leader>g", group = "git" },
      { "<leader>o", group = "oil" },
      { "<leader>q", group = "quit" },
      { "<leader>s", group = "search" },
      { "<leader>u", group = "ui toggles" },
      { "<leader>x", group = "diagnostics/quickfix" },
      { "<leader>w", group = "windows", proxy = "<c-w>" },
      { "[", group = "prev" },
      { "]", group = "next" },
      { "g", group = "goto" },
      { "z", group = "fold" },
    },
  },
})

--------------------------------------------------------------------------------
-- LSP: server configs live in lsp/<name>.lua; only enable what is installed.
--------------------------------------------------------------------------------
local servers = { "lua_ls", "ts_ls", "oxlint", "gopls", "basedpyright", "ruff", "yamlls", "ocamllsp" }
for _, name in ipairs(servers) do
  local cmd = (vim.lsp.config[name] or {}).cmd
  -- function cmds resolve per project (e.g. node_modules/.bin) and guard themselves
  if type(cmd) == "function" or vim.fn.executable(cmd[1]) == 1 then vim.lsp.enable(name) end
end

autocmd("LspAttach", {
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})

require("keymaps")
