-- Git blame in a scroll-bound split to the left of the file (fugitive-style).
-- <CR> on a line shows that commit, q closes. Blames the buffer's current
-- contents, so lines still line up with unsaved edits.
local M = {}

local function blame_lines(file, contents)
  local res = vim.system(
    { "git", "blame", "--date=short", "--abbrev=8", "--contents", "-", "--", file },
    { cwd = vim.fs.dirname(file), stdin = contents }
  ):wait()
  if res.code ~= 0 then return nil, vim.trim(res.stderr or "") end
  local out = {}
  for line in vim.gsplit(vim.trim(res.stdout), "\n") do
    -- "abcd1234 (Author Name 2026-01-02  12) code" -> "abcd1234 2026-01-02 Author Name"
    local hash, author, date = line:match("^%^?(%x+)%s+.-%((.-)%s+(%d%d%d%d%-%d%d%-%d%d)%s+%d+%)")
    if hash and hash:match("^0+$") then
      table.insert(out, "-------- (not committed yet)")
    else
      table.insert(out, string.format("%s %s %s", hash or "?", date or "", vim.trim(author or "")))
    end
  end
  return out
end

local function show_commit(hash, cwd)
  if not hash or hash:match("^%-") or hash == "?" then return end
  local res = vim.system({ "git", "show", "--stat", "--patch", hash }, { cwd = cwd }):wait()
  vim.cmd("tabnew")
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(res.stdout or "", "\n"))
  vim.bo[buf].buftype, vim.bo[buf].bufhidden, vim.bo[buf].filetype = "nofile", "wipe", "git"
  vim.bo[buf].modifiable = false
  vim.keymap.set("n", "q", "<cmd>tabclose<cr>", { buf = buf })
end

function M.toggle()
  local src_win, src_buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()

  -- toggle off: close any blame window attached to this buffer
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[w].blame_for == src_buf then return vim.api.nvim_win_close(w, true) end
  end

  local file = vim.api.nvim_buf_get_name(src_buf)
  if file == "" or vim.bo[src_buf].buftype ~= "" then return vim.notify("Not a file buffer", vim.log.levels.WARN) end
  local contents = table.concat(vim.api.nvim_buf_get_lines(src_buf, 0, -1, false), "\n") .. "\n"
  local lines, err = blame_lines(file, contents)
  if not lines then return vim.notify("git blame: " .. err, vim.log.levels.ERROR) end

  local width = 0
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  local top = vim.fn.line("w0")
  local cursor = vim.api.nvim_win_get_cursor(src_win)

  vim.cmd("leftabove " .. math.min(width + 1, 60) .. "vnew")
  local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].buftype, vim.bo[buf].bufhidden, vim.bo[buf].modifiable = "nofile", "wipe", false
  vim.bo[buf].filetype = "gitblame"
  vim.w[win].blame_for = src_buf
  for _, o in ipairs({ "number", "relativenumber", "list", "wrap", "spell", "cursorline" }) do
    vim.wo[win][o] = o == "cursorline"
  end
  vim.wo[win].signcolumn, vim.wo[win].foldcolumn, vim.wo[win].winfixwidth = "no", "0", true

  -- highlight: hash | date | author
  vim.fn.matchadd("Identifier", [[^\x\+]])
  vim.fn.matchadd("Number", [[\d\{4}-\d\d-\d\d]])
  vim.fn.matchadd("Comment", [[^-\+ (not committed yet)]])

  -- align and bind scrolling with the source window
  vim.fn.winrestview({ topline = top })
  vim.api.nvim_win_set_cursor(win, { cursor[1], 0 })
  for _, w in ipairs({ win, src_win }) do
    vim.wo[w].scrollbind, vim.wo[w].cursorbind = true, true
  end
  vim.cmd("syncbind")

  local cwd = vim.fs.dirname(file)
  vim.keymap.set("n", "<CR>", function() show_commit(vim.api.nvim_get_current_line():match("^(%S+)"), cwd) end,
    { buf = buf, desc = "Show commit" })
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buf = buf, desc = "Close blame" })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      if vim.api.nvim_win_is_valid(src_win) then
        vim.wo[src_win].scrollbind, vim.wo[src_win].cursorbind = false, false
      end
    end,
  })
  vim.api.nvim_set_current_win(src_win)
end

return M
