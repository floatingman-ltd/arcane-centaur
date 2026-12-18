return {
  "stevearc/conform.nvim",
  -- yaml.ansible is listed by name: lazy's ft handler matches the whole
  -- filetype, so "yaml" alone does not load conform for an Ansible buffer
  -- (measured; add-ansible-support D6). formatters_by_ft needs no entry for
  -- it, because conform resolves a dotted filetype to its parts.
  ft = { "lisp", "clojure", "scheme", "fennel", "fsharp", "janet", "lua", "yaml", "yaml.ansible" },
  opts = {
    formatters_by_ft = {
      lisp = { lsp_format = "prefer" },
      clojure = { lsp_format = "prefer" },
      scheme = { lsp_format = "prefer" },
      fennel = { lsp_format = "prefer" },
      fsharp = { lsp_format = "prefer" },
      janet = { lsp_format = "prefer" },
      lua = { "stylua" },
      yaml = { "yamlfmt" },
    },
    formatters = {
      -- yamlfmt's defaults delete every blank line, add a !!merge tag to
      -- `<<:` keys and rewrap folded `>` scalars. These options leave a
      -- whitespace-only diff (measured; add-yaml-support design D2). A
      -- project's own .yamlfmt still applies: -formatter overrides only the
      -- keys it names, and cwd lets yamlfmt find that file from the buffer's
      -- directory rather than from wherever Neovim was started.
      yamlfmt = {
        prepend_args = {
          "-formatter",
          "retain_line_breaks_single=true",
          "-formatter",
          "drop_merge_tag=true",
          "-formatter",
          "scan_folded_as_literal=true",
        },
        cwd = function(_, ctx)
          return vim.fs.dirname(ctx.filename)
        end,
      },
    },
    format_on_save = {
      timeout_ms = 2000,
    },
  },
  keys = {
    {
      "<leader>f",
      function()
        require("conform").format({ async = true })
      end,
      mode = { "n", "v" },
      desc = "Format buffer (or selection)",
    },
  },
}
