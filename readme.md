# Magical NeoVIM

A Neovim configuration for the discerning coder — featuring REPL-driven development, AI assistance, and rich documentation tooling.

📖 **[Full documentation site →](https://floatingman-ltd.github.io/arcane-centaur)**

## Quick Install

On Ubuntu or Debian (x86_64, including WSL):

```sh
sudo apt install -y git make
git clone https://github.com/floatingman-ltd/arcane-centaur ~/.config/nvim
cd ~/.config/nvim
make install
```

`make install` installs Neovim, the tree-sitter CLI and Node.js at their pinned versions through [mise](https://mise.jdx.dev), then the plugins at their `lazy-lock.json` commits and the treesitter parsers, so the first launch has nothing left to install. Then put the mise shims and `~/.local/bin` on your `PATH` (it prints the line to add) and open a new shell. Run `make` for the other targets, such as `make doctor`, `make outdated` and the per-language installs.

On other systems, install **Neovim ≥ 0.12** and the prerequisites by hand, as the Getting Started guide (below) describes, *before* first launch: a C compiler, the tree-sitter CLI and Node.js are used by build steps that run then.

Full setup instructions (Docker, LSP servers, REPLs, runtimes) are in the **[Getting Started guide](https://floatingman-ltd.github.io/arcane-centaur/arcane-centaur/getting-started.html)**.
