-- Minimal Neovim 0.12 config. Built-ins first; see README.md for the why.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- mise shims on PATH for GUI/Finder launches
vim.env.PATH = vim.fn.expand("~/.local/share/mise/shims") .. ":" .. vim.env.PATH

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
o.timeoutlen = 300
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

--------------------------------------------------------------------------------
-- Keymaps (Neovim already maps: gc comment, grn/gra/grr/gri/grt/gO LSP,
-- [d ]d diagnostics, [q ]q quickfix, [b ]b buffers, an/in incremental select)
--------------------------------------------------------------------------------
local map = vim.keymap.set
map("n", "<Esc>", "<cmd>nohlsearch<cr>")
map("n", "<C-h>", "<C-w>h")
map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k")
map("n", "<C-l>", "<C-w>l")
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Leave terminal mode" })

map("n", "<leader><space>", ":find ", { desc = "Find file" })
map("n", "<leader>,", ":b ", { desc = "Switch buffer" })
map("n", "<leader>/", ":silent grep! ", { desc = "Grep (quickfix)" })
map("n", "<leader>sw", "<cmd>silent grep! <cword> | copen<cr>", { desc = "Grep word" })
map("n", "<leader>fr", "<cmd>browse oldfiles<cr>", { desc = "Recent files" })
map("n", "<leader>fc", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/init.lua") end, { desc = "Edit config" })
map("n", "<leader>u", "<cmd>Undotree<cr>", { desc = "Undo tree" })
map("n", "<leader>xq", "<cmd>copen<cr>", { desc = "Quickfix list" })
map("n", "<leader>xx", function() vim.diagnostic.setqflist() end, { desc = "Diagnostics (quickfix)" })
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "<leader>cf", function() require("format").format() end, { desc = "Format buffer" })
map("n", "<leader>gg", "<cmd>tab terminal lazygit<cr>", { desc = "Lazygit" })

autocmd("TextYankPost", { callback = function() vim.hl.on_yank() end })
autocmd("FileType", {
  pattern = { "markdown", "gitcommit", "text" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})
autocmd("QuickFixCmdPost", { pattern = "grep", command = "cwindow" })

--------------------------------------------------------------------------------
-- Plugins (vim.pack, built in). Keep this list short and justified in README.
--------------------------------------------------------------------------------
vim.pack.add({
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/stevearc/oil.nvim",
})

-- Parsers beyond the ones bundled with Neovim (c, lua, markdown, query, vim, vimdoc).
-- Installing needs the tree-sitter CLI and a C compiler.
-- stylua: ignore
local parsers = {
  "bash", "css", "diff", "go", "html", "javascript", "json", "python",
  "toml", "tsx", "typescript", "yaml", "gitcommit", "git_rebase", "sql", "prisma",
}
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
map("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory (oil)" })
map("n", "<leader>of", "<cmd>Oil<cr>", { desc = "Open oil" })

--------------------------------------------------------------------------------
-- LSP: server configs live in lsp/<name>.lua; only enable what is installed.
--------------------------------------------------------------------------------
local servers = { "lua_ls", "ts_ls", "oxlint", "gopls", "basedpyright", "ruff", "yamlls" }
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
