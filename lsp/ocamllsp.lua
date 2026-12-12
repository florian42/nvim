-- OCaml. Prefers the project's local opam switch (_opam/bin), else ocamllsp on PATH.
-- The switch's bin goes on PATH so ocamllsp finds ocamlformat and dune from it too.
local platform = require("platform")
local function switch_bin(root) return root and platform.exe(root .. "/_opam/bin/ocamllsp") and root .. "/_opam/bin" end

return {
  cmd = function(dispatchers, config)
    local bin = switch_bin(config.root_dir)
    local cmd = bin and platform.exe(bin .. "/ocamllsp") or "ocamllsp"
    local env = bin and { PATH = bin .. platform.path_sep .. vim.env.PATH } or nil
    return vim.lsp.rpc.start({ cmd }, dispatchers, { cwd = config.root_dir, env = env })
  end,
  filetypes = { "ocaml", "ocamlinterface", "menhir", "ocamllex", "dune" },
  root_dir = function(buf, on_dir)
    local root = vim.fs.root(buf, { "dune-project", "dune-workspace", function(name) return name:match("%.opam$") end })
    if root and (switch_bin(root) or vim.fn.executable("ocamllsp") == 1) then on_dir(root) end
  end,
}
