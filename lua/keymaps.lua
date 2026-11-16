-- Keymaps ported from the old snacks/trouble/which-key setup onto built-ins.
-- Neovim already maps: gc comment, grn/gra/grr/gri/grt/gO LSP, [d ]d diagnostics,
-- [q ]q quickfix, [b ]b buffers, an/in incremental selection, ZR restart.
local map = vim.keymap.set

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------
-- rg into the quickfix list (opens via the QuickFixCmdPost autocmd). Structured
-- :grep args so "|" in patterns isn't parsed as an Ex command separator.
local function grep(pattern)
  -- -e: patterns starting with "-" aren't read as rg flags
  vim.cmd.grep({ args = { "-e", vim.fn.shellescape(pattern) }, bang = true, mods = { silent = true } })
end

-- Prompt (prefilled) then grep; the old picker equivalent of a live grep.
local function grep_prompt(default, prompt)
  return function()
    vim.ui.input({ prompt = (prompt or "Grep") .. ": ", default = default }, function(p)
      if p and p ~= "" then grep(p) end
    end)
  end
end

-- Search only in buffers (current one -> loclist, all listed -> quickfix).
local function vimgrep_buffers(all)
  return function()
    vim.ui.input({ prompt = all and "Grep buffers: " or "Buffer lines: " }, function(p)
      if not p or p == "" then return end
      local pat = "/" .. vim.fn.escape(p, "/") .. "/j"
      if all then
        local files = vim.tbl_map(
          function(b) return vim.fn.fnameescape(vim.api.nvim_buf_get_name(b)) end,
          vim.tbl_filter(function(b) return vim.bo[b].buflisted and vim.api.nvim_buf_get_name(b) ~= "" end, vim.api.nvim_list_bufs())
        )
        pcall(vim.cmd, "vimgrep " .. pat .. " " .. table.concat(files, " "))
        vim.cmd("botright cwindow")
      else
        pcall(vim.cmd, "lvimgrep " .. pat .. " %")
        vim.cmd("lwindow")
      end
    end)
  end
end

-- Grep for language constructs of the current filetype (old <leader>sl/sf/sy).
local function ft_grep(patterns, what)
  return function()
    local pattern = patterns[vim.bo.filetype]
    if not pattern then
      return vim.notify("No " .. what .. " pattern for filetype: " .. vim.bo.filetype, vim.log.levels.WARN)
    end
    grep_prompt(pattern, "Grep " .. what)()
  end
end

local ts_pat = "function |class |interface |type |const |let "
local js_pat = "function |class |const |let "
local symbol_patterns = {
  python = "def |class ",
  javascript = js_pat,
  javascriptreact = js_pat,
  typescript = ts_pat,
  typescriptreact = ts_pat,
  lua = "function |local function ",
  go = "func |type |var |const ",
  rust = "fn |struct |enum |impl |trait ",
}
local function_patterns = {
  python = "def ",
  javascript = "function ",
  javascriptreact = "function ",
  typescript = "function ",
  typescriptreact = "function ",
  lua = "function ",
  go = "func ",
  rust = "fn ",
}
local type_patterns = {
  python = "class ",
  javascript = "class ",
  typescript = "class |interface |type ",
  typescriptreact = "class |interface |type ",
  go = "type ",
  rust = "struct |enum |trait ",
}

local function toggle(opt, a, b)
  return function()
    if a == nil then
      vim.opt_local[opt] = not vim.opt_local[opt]:get()
    else
      vim.opt_local[opt] = vim.opt_local[opt]:get() == a and b or a
    end
    vim.notify(opt .. " = " .. tostring(vim.opt_local[opt]:get()))
  end
end

local function term_tab(cmd)
  return function()
    if vim.fn.executable(cmd[1]) == 0 then return vim.notify(cmd[1] .. " not installed", vim.log.levels.WARN) end
    vim.cmd("tab terminal " .. table.concat(vim.tbl_map(vim.fn.shellescape, cmd), " "))
  end
end

local function git_root() return vim.fs.root(0, ".git") end
local function rel_path()
  local root = git_root()
  return root and vim.fs.relpath(root, vim.api.nvim_buf_get_name(0))
end

-- Toggleable bottom terminal (old <C-/> snacks terminal).
local term = { buf = nil, win = nil }
local function toggle_terminal()
  if term.win and vim.api.nvim_win_is_valid(term.win) then
    vim.api.nvim_win_close(term.win, false)
    term.win = nil
    return
  end
  vim.cmd("botright 15split")
  term.win = vim.api.nvim_get_current_win()
  if term.buf and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_win_set_buf(term.win, term.buf)
  else
    vim.cmd.terminal()
    term.buf = vim.api.nvim_get_current_buf()
    vim.bo[term.buf].buflisted = false
  end
  vim.cmd.startinsert()
end

--------------------------------------------------------------------------------
-- Editing / windows / buffers / tabs
--------------------------------------------------------------------------------
map({ "n", "i" }, "<Esc>", "<cmd>nohlsearch<cr><Esc>", { desc = "Escape and clear hlsearch" })
map({ "n", "i", "x", "s" }, "<C-s>", "<cmd>w<cr><Esc>", { desc = "Save file" })
map("n", "<C-c>", "<cmd>%y+<cr>", { desc = "Copy whole file" })

map("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })
map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })

map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Other buffer" })
map("n", "<leader>bv", "<cmd>vsplit<cr>", { desc = "Vertical split" })
map("n", "<leader>bh", "<cmd>split<cr>", { desc = "Horizontal split" })
map("n", "<leader>bq", "<cmd>q<cr>", { desc = "Quit window" })
map("n", "<leader>bs", "<cmd>wa<cr>", { desc = "Write all buffers" })
map("n", "<leader>bd", function()
  local buf = vim.api.nvim_get_current_buf()
  vim.cmd("silent! bprevious")
  if vim.api.nvim_get_current_buf() == buf then vim.cmd.enew() end
  pcall(vim.cmd.bdelete, buf)
end, { desc = "Delete buffer (keep window)" })
map("n", "<leader>fn", "<cmd>enew<cr>", { desc = "New file" })
map("n", "<leader>.", "<cmd>enew | setlocal buftype=nofile bufhidden=hide noswapfile<cr>", { desc = "Scratch buffer" })
map("n", "<leader>Z", "<cmd>tab split<cr>", { desc = "Zoom window (tab; :tabclose to undo)" })
map("n", "<leader>qq", "<cmd>qa<cr>", { desc = "Quit all" })

map("n", "<leader><tab>l", "<cmd>tablast<cr>", { desc = "Last tab" })
map("n", "<leader><tab>o", "<cmd>tabonly<cr>", { desc = "Close other tabs" })
map("n", "<leader><tab>f", "<cmd>tabfirst<cr>", { desc = "First tab" })
map("n", "<leader><tab><tab>", "<cmd>tabnew<cr>", { desc = "New tab" })
map("n", "<leader><tab>]", "<cmd>tabnext<cr>", { desc = "Next tab" })
map("n", "<leader><tab>d", "<cmd>tabclose<cr>", { desc = "Close tab" })
map("n", "<leader><tab>[", "<cmd>tabprevious<cr>", { desc = "Previous tab" })

map({ "n", "t" }, "<C-/>", toggle_terminal, { desc = "Toggle terminal" })
map({ "n", "t" }, "<C-_>", toggle_terminal, { desc = "Toggle terminal" })
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Leave terminal mode" })

--------------------------------------------------------------------------------
-- Find (:find / :b / oldfiles)
--------------------------------------------------------------------------------
map("n", "<leader><space>", ":find ", { desc = "Find file" })
map("n", "<leader>ff", ":find ", { desc = "Find file" })
map("n", "<leader>fg", ":find ", { desc = "Find file (rg respects .gitignore)" })
map("n", "<leader>,", ":b ", { desc = "Switch buffer" })
map("n", "<leader>fb", ":b ", { desc = "Switch buffer" })
map("n", "<leader>fr", "<cmd>browse oldfiles<cr>", { desc = "Recent files" })
map("n", "<leader>fc", function() vim.cmd.Oil(vim.fn.stdpath("config")) end, { desc = "Config files" })
map("n", "<leader>of", "<cmd>Oil<cr>", { desc = "Open oil" })
map("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory (oil)" })

--------------------------------------------------------------------------------
-- Search (rg -> quickfix; refine with :Cfilter, :colder/:cnewer for history)
--------------------------------------------------------------------------------
map("n", "<leader>/", grep_prompt(""), { desc = "Grep" })
map("n", "<leader>sg", grep_prompt(""), { desc = "Grep" })
map("n", "<leader>sw", function() grep(vim.fn.expand("<cword>")) end, { desc = "Grep word" })
map("x", "<leader>sw", function()
  local text = table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos(".")), "\n")
  vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  grep(vim.pesc(text):gsub("%%", "\\")) -- literal-ish: escape Lua magic as regex escapes
end, { desc = "Grep selection" })
map("n", "<leader>sb", vimgrep_buffers(false), { desc = "Buffer lines" })
map("n", "<leader>sB", vimgrep_buffers(true), { desc = "Grep open buffers" })
map("n", "<leader>sl", ft_grep(symbol_patterns, "symbols"), { desc = "Grep language symbols" })
map("n", "<leader>sf", ft_grep(function_patterns, "functions"), { desc = "Grep functions" })
map("n", "<leader>sy", ft_grep(type_patterns, "types"), { desc = "Grep types/classes" })
map("n", "<leader>st", function() grep("TODO|FIXME|FIX|HACK|NOTE|PERF|WARN|XXX|BUG") end, { desc = "Todo comments" })
map("n", "<leader>sT", function() grep("TODO|FIX|FIXME") end, { desc = "Todo/Fix/Fixme" })

map("n", '<leader>s"', "<cmd>registers<cr>", { desc = "Registers" })
map("n", "<leader>s/", "q/", { desc = "Search history" })
map("n", "<leader>:", "q:", { desc = "Command history" })
map("n", "<leader>sc", "q:", { desc = "Command history" })
map("n", "<leader>sC", "<cmd>command<cr>", { desc = "Commands" })
map("n", "<leader>sa", "<cmd>autocmd<cr>", { desc = "Autocmds" })
map("n", "<leader>sh", ":help ", { desc = "Help pages" })
map("n", "<leader>sH", "<cmd>highlight<cr>", { desc = "Highlights" })
map("n", "<leader>sj", "<cmd>jumps<cr>", { desc = "Jumps" })
map("n", "<leader>sk", "<cmd>nmap <leader><cr>", { desc = "Leader keymaps" })
map("n", "<leader>?", function() require("which-key").show({ global = false }) end, { desc = "Buffer-local keymaps" })
map("n", "<leader>sM", ":Man ", { desc = "Man pages" })
map("n", "<leader>sR", "<cmd>botright copen<cr>", { desc = "Resume (quickfix)" })
map("n", "<leader>sq", "<cmd>botright copen<cr>", { desc = "Quickfix list" })
map("n", "<leader>su", "<cmd>Undotree<cr>", { desc = "Undo tree" })
map("n", "<leader>sd", function() vim.diagnostic.setqflist() end, { desc = "Diagnostics" })
map("n", "<leader>uC", ":colorscheme ", { desc = "Colorschemes" })
map("n", "<leader>n", "<cmd>messages<cr>", { desc = "Message history" })
map("n", "<leader>N", "<cmd>help news<cr>", { desc = "Neovim news" })

--------------------------------------------------------------------------------
-- Diagnostics / quickfix (old trouble maps)
--------------------------------------------------------------------------------
local function jump(count, severity)
  return function() vim.diagnostic.jump({ count = count, severity = severity and vim.diagnostic.severity[severity] }) end
end
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", "]e", jump(1, "ERROR"), { desc = "Next error" })
map("n", "[e", jump(-1, "ERROR"), { desc = "Prev error" })
map("n", "]w", jump(1, "WARN"), { desc = "Next warning" })
map("n", "[w", jump(-1, "WARN"), { desc = "Prev warning" })
map("n", "<leader>xx", function() vim.diagnostic.setqflist() end, { desc = "Diagnostics (quickfix)" })
map("n", "<leader>xX", function() vim.diagnostic.setloclist() end, { desc = "Buffer diagnostics (loclist)" })
map("n", "<leader>xq", "<cmd>botright copen<cr>", { desc = "Quickfix list" })
map("n", "<leader>xQ", "<cmd>botright copen<cr>", { desc = "Quickfix list" })
map("n", "<leader>xl", "<cmd>lopen<cr>", { desc = "Location list" })
map("n", "<leader>xL", "<cmd>lopen<cr>", { desc = "Location list" })
map(
  "n",
  "<leader>xa",
  '<cmd>caddexpr expand("%") .. ":" .. line(".") .. ":" .. getline(".")<cr>',
  { desc = "Quickfix add current line" }
)

--------------------------------------------------------------------------------
-- Code
--------------------------------------------------------------------------------
map("n", "<leader>cf", function() require("format").format() end, { desc = "Format buffer" })
map("n", "<leader>cS", vim.lsp.buf.document_symbol, { desc = "LSP symbols" })
map("n", "<leader>cs", vim.lsp.buf.document_symbol, { desc = "LSP symbols" })
map("n", "<leader>cw", vim.lsp.buf.workspace_symbol, { desc = "LSP workspace symbols" })

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("my_lsp_keymaps", { clear = true }),
  callback = function(ev)
    local function bmap(lhs, rhs, desc, mode, opts)
      map(mode or "n", lhs, rhs, vim.tbl_extend("force", { buf = ev.buf, desc = "LSP: " .. desc }, opts or {}))
    end
    bmap("<leader>cr", vim.lsp.buf.rename, "Rename")
    bmap("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
    bmap("gd", vim.lsp.buf.definition, "Goto definition")
    -- nowait: shadows the default gr* prefix in LSP buffers, as in the old config
    bmap("gr", vim.lsp.buf.references, "References", "n", { nowait = true })
    bmap("gI", vim.lsp.buf.implementation, "Goto implementation")
    bmap("gy", vim.lsp.buf.type_definition, "Goto type definition")

    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client.name == "ts_ls" then
      bmap("<leader>co", function()
        vim.lsp.buf.code_action({
          apply = true,
          context = {
            only = { "source.removeUnused.ts", "source.organizeImports.ts" },
            diagnostics = {},
          },
        })
      end, "Organize imports / remove unused")
    end
  end,
})

--------------------------------------------------------------------------------
-- Git (terminal tools instead of snacks git/lazygit/gh pickers)
--------------------------------------------------------------------------------
map("n", "<leader>gg", term_tab({ "lazygit" }), { desc = "Lazygit" })
map("n", "<leader>gl", term_tab({ "lazygit", "log" }), { desc = "Lazygit log" })
map("n", "<leader>gc", term_tab({ "lazygit", "log" }), { desc = "Git log" })
map("n", "<leader>gs", term_tab({ "lazygit", "status" }), { desc = "Git status" })
map("n", "<leader>gf", function() term_tab({ "lazygit", "-f", vim.api.nvim_buf_get_name(0) })() end, { desc = "Lazygit file history" })
map("n", "<leader>gi", term_tab({ "gh", "issue", "list" }), { desc = "GitHub issues (open)" })
map("n", "<leader>gI", term_tab({ "gh", "issue", "list", "--state", "all" }), { desc = "GitHub issues (all)" })
map("n", "<leader>gp", term_tab({ "gh", "pr", "list" }), { desc = "GitHub PRs (open)" })
map("n", "<leader>gP", term_tab({ "gh", "pr", "list", "--state", "all" }), { desc = "GitHub PRs (all)" })
map("n", "<leader>gb", function()
  local file, line = vim.api.nvim_buf_get_name(0), vim.fn.line(".")
  local res = vim.system({ "git", "blame", "-L", line .. "," .. line, "--", file }, { cwd = vim.fs.dirname(file) }):wait()
  vim.notify(vim.trim(res.code == 0 and res.stdout or res.stderr))
end, { desc = "Git blame line" })

local function gh_browse(copy)
  return function()
    local path = rel_path()
    if not path then return vim.notify("Not in a git repo", vim.log.levels.WARN) end
    local cmd = { "gh", "browse", path .. ":" .. vim.fn.line(".") }
    if copy then table.insert(cmd, "--no-browser") end
    vim.system(cmd, { cwd = git_root(), text = true }, vim.schedule_wrap(function(res)
      if res.code ~= 0 then return vim.notify(res.stderr, vim.log.levels.ERROR) end
      if copy then
        vim.fn.setreg("+", vim.trim(res.stdout))
        vim.notify("Copied " .. vim.trim(res.stdout))
      end
    end))
  end
end
map({ "n", "x" }, "<leader>gB", gh_browse(false), { desc = "Git browse" })
map("n", "<leader>gY", gh_browse(true), { desc = "Git browse (copy URL)" })

--------------------------------------------------------------------------------
-- UI toggles (old snacks toggles)
--------------------------------------------------------------------------------
map("n", "<leader>us", toggle("spell"), { desc = "Toggle spelling" })
map("n", "<leader>uw", toggle("wrap"), { desc = "Toggle wrap" })
map("n", "<leader>uL", toggle("relativenumber"), { desc = "Toggle relative number" })
map("n", "<leader>ul", toggle("number"), { desc = "Toggle line numbers" })
map("n", "<leader>uc", toggle("conceallevel", 0, 2), { desc = "Toggle conceal" })
map("n", "<leader>ub", function()
  vim.o.background = vim.o.background == "dark" and "light" or "dark"
end, { desc = "Toggle dark background" })
map("n", "<leader>ud", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics" })
map("n", "<leader>uh", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, { desc = "Toggle inlay hints" })
map("n", "<leader>uT", function()
  if vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] then
    vim.treesitter.stop()
  else
    pcall(vim.treesitter.start)
  end
end, { desc = "Toggle treesitter highlight" })

vim.api.nvim_create_user_command("InsertToday", function()
  vim.api.nvim_put({ os.date("%Y-%m-%d") }, "l", true, true)
end, { desc = "Insert today's date" })
