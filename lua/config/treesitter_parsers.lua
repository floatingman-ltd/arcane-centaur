-- Treesitter parsers installed for this config. Shared by
-- lua/plugins/treesitter.lua (async install at startup) and the Makefile's
-- `parsers` target (blocking install), so the two cannot drift.
--
-- Common Lisp's parser is "commonlisp" (not "lisp"); Janet's is
-- "janet_simple" (there is no "janet" parser — it maps to the janet
-- filetype); plantuml has no tree-sitter parser. nvim-treesitter registers
-- the filetype<->language mapping for these automatically.
return {
  "commonlisp",
  "clojure",
  "scheme",
  "fennel",
  "janet_simple",
  "lua",
  "fsharp",
  "vim",
  "markdown",
  "markdown_inline",
  "http",
  "c_sharp",
  "haskell",
  "yaml",
}
