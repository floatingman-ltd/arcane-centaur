local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
  -- The clone is whatever `stable` points at today. Check out the commit
  -- pinned in lazy-lock.json so a fresh install matches the lockfile:
  -- `Lazy restore` does not move lazy.nvim itself, and otherwise rewrites
  -- the pin to the newer commit.
  local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"
  local ok, lock = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))
  end)
  local pin = ok and lock["lazy.nvim"] and lock["lazy.nvim"].commit
  if pin then
    vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", pin })
    if vim.v.shell_error ~= 0 then
      vim.notify("lazy.nvim: could not check out pinned commit " .. pin .. "; using stable", vim.log.levels.WARN)
    end
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
  checker = { enabled = true },
})
