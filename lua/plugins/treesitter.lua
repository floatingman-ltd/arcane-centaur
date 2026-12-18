local LISP_FILETYPES = { "lisp", "clojure", "scheme", "fennel", "janet" }

-- Filetypes with an installed parser that get treesitter highlight + indent.
-- markdown is handled in after/ftplugin/markdown.lua instead of here (the
-- master-branch nil-range crash on its injection parser does not reproduce
-- on main, but it stays separate so preview tooling can override it easily).
local HIGHLIGHT_FILETYPES = {
  "lisp",
  "clojure",
  "scheme",
  "fennel",
  "janet",
  "lua",
  "fsharp",
  "vim",
  "http",
  "cs",
  "haskell",
  "yaml",
  -- Ansible YAML (lua/config/ansible.lua). The FileType pattern matches the
  -- whole filetype, so "yaml" above does not cover it; get_lang resolves it
  -- to the yaml parser.
  "yaml.ansible",
}

-- Filetypes that keep Neovim's runtime indentexpr even though nvim-treesitter
-- ships an indents.scm for them, because the runtime one indents better.
-- yaml: the query begins an indent only for a mapping pair that already has a
-- block value, so `o` on a bare `key:` lands at column 0, where the runtime's
-- GetYAMLIndent(v:lnum) indents it. A local query extension that fixed `key:`
-- broke `o` after `items:` instead. Drop the entry once upstream fixes it.
-- yaml.ansible: the same parser and query, so the same gap.
local KEEP_RUNTIME_INDENT = { yaml = true, ["yaml.ansible"] = true }

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- main branch explicitly does not support lazy-loading
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.setup()
      ts.install(require("config.treesitter_parsers"))

      -- Treesitter indenting is only usable where nvim-treesitter ships an
      -- indents.scm for the language. Setting indentexpr without one is worse
      -- than leaving it alone: the expression answers 0, and indentexpr
      -- outranks 'lisp', cindent, smartindent and autoindent -- so it does not
      -- add treesitter indenting, it *removes* whatever the filetype had
      -- arranged. That is how newline came to drop the cursor to column 0 in
      -- C#, and how the Lisp ftplugins' 'lisp' + lispwords tuning was silently
      -- discarded.
      --
      -- The check is computed rather than a hardcoded { lua, markdown } list:
      -- a list is correct today and silently wrong the moment upstream adds a
      -- query, which is the exact failure mode that produced the defect.
      -- Filetype and language names differ (lisp -> commonlisp, janet ->
      -- janet_simple, cs -> c_sharp), so resolve before looking up.
      local function has_indent_query(ft)
        local ok, lang = pcall(vim.treesitter.language.get_lang, ft)
        if not ok or not lang then
          return false
        end
        return #vim.api.nvim_get_runtime_file("queries/" .. lang .. "/indents.scm", true) > 0
      end

      vim.api.nvim_create_autocmd("FileType", {
        pattern = HIGHLIGHT_FILETYPES,
        callback = function(args)
          -- On a fresh machine nvim-treesitter installs parsers in the background,
          -- so the first FileType can fire before the parser exists, and
          -- vim.treesitter.start() throws. Skip until the parser is there; the
          -- buffer keeps regex syntax, and the next open gets treesitter.
          local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
          if not lang or not vim.treesitter.language.add(lang) then
            return
          end
          vim.treesitter.start(args.buf, lang)
          local ft = vim.bo[args.buf].filetype
          if not KEEP_RUNTIME_INDENT[ft] and has_indent_query(ft) then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    lazy = false,
    init = function()
      -- Disable Neovim's built-in ftplugin text-object mappings to avoid
      -- conflicts with the ones set up below.
      vim.g.no_plugin_maps = true
    end,
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
      })

      local select = require("nvim-treesitter-textobjects.select")
      local move = require("nvim-treesitter-textobjects.move")

      local function select_textobject(query)
        return function()
          select.select_textobject(query, "textobjects")
        end
      end

      local function goto_next_start(query)
        return function()
          move.goto_next_start(query, "textobjects")
        end
      end

      local function goto_previous_start(query)
        return function()
          move.goto_previous_start(query, "textobjects")
        end
      end

      local function goto_next_end(query)
        return function()
          move.goto_next_end(query, "textobjects")
        end
      end

      local function desc(opts, text)
        return vim.tbl_extend("force", opts, { desc = text })
      end

      local function goto_previous_end(query)
        return function()
          move.goto_previous_end(query, "textobjects")
        end
      end

      -- vim-sexp remains authoritative for structural text objects in Lisp
      -- buffers (see lua/plugins/lisp.lua) — skip attaching treesitter's
      -- af/if/ac/ic/aa/ia and ]f/[f/]F/[F there entirely.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "*",
        callback = function(args)
          if vim.tbl_contains(LISP_FILETYPES, vim.bo[args.buf].filetype) then
            return
          end
          local opts = { buffer = args.buf }
          vim.keymap.set({ "x", "o" }, "af", select_textobject("@function.outer"), desc(opts, "Around function"))
          vim.keymap.set({ "x", "o" }, "if", select_textobject("@function.inner"), desc(opts, "Inside function"))
          vim.keymap.set({ "x", "o" }, "ac", select_textobject("@class.outer"), desc(opts, "Around class"))
          vim.keymap.set({ "x", "o" }, "ic", select_textobject("@class.inner"), desc(opts, "Inside class"))
          vim.keymap.set({ "x", "o" }, "aa", select_textobject("@parameter.outer"), desc(opts, "Around parameter"))
          vim.keymap.set({ "x", "o" }, "ia", select_textobject("@parameter.inner"), desc(opts, "Inside parameter"))

          -- ]c/[c intentionally NOT mapped — that's diff-mode change navigation.
          vim.keymap.set({ "n", "x", "o" }, "]f", goto_next_start("@function.outer"), desc(opts, "Next function start"))
          vim.keymap.set({ "n", "x", "o" }, "[f", goto_previous_start("@function.outer"), desc(opts, "Previous function start"))
          vim.keymap.set({ "n", "x", "o" }, "]F", goto_next_end("@function.outer"), desc(opts, "Next function end"))
          vim.keymap.set({ "n", "x", "o" }, "[F", goto_previous_end("@function.outer"), desc(opts, "Previous function end"))
        end,
      })
    end,
  },
}
