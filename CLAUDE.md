# Maintaining this config

- Target: latest stable Neovim (`nvim --version`). Read `$VIMRUNTIME/doc/news.txt` before suggesting anything; prefer a built-in over a plugin.
- Adding a plugin requires a row in README.md's "Plugins" table saying what gap no built-in covers. Removing one when Neovim catches up is preferred.
- Only set options that differ from defaults (`:help vim_diff`).
- Verify with `nvim --headless "+lua print(vim.v.errmsg)" +qa` after edits. Commit `nvim-pack-lock.json` with plugin changes.
