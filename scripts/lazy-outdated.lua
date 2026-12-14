-- Run by the Makefile's `outdated` target:
--   nvim --headless "+luafile scripts/lazy-outdated.lua"
-- Fetches every plugin and prints "name locked newest" for each one with a
-- pending update, without checking anything out or writing lazy-lock.json.
-- lazy's per-plugin headless output is switched off; a plugin whose fetch
-- failed is named on stderr instead. Plugins disabled by `cond` are skipped.
-- Always exits 0, like `make doctor`.
local Config = require("lazy.core.config")
local LazyPlugin = require("lazy.core.plugin")

Config.options.headless = { process = false, log = false, task = false, colors = false }

require("lazy").check({ wait = true, show = false })

local short = function(info)
  return info and info.commit and info.commit:sub(1, 7) or "?"
end

local pending, failed = {}, {}
for _, p in ipairs(require("lazy").plugins()) do
  if p._.cond ~= false then
    if LazyPlugin.has_errors(p) then
      failed[#failed + 1] = p.name
    elseif p._.updates then
      pending[#pending + 1] = ("%s %s %s"):format(p.name, short(p._.updates.from), short(p._.updates.to))
    end
  end
end

table.sort(pending)
for _, line in ipairs(pending) do
  io.write(line, "\n")
end
if #failed > 0 then
  io.stderr:write("could not check: " .. table.concat(failed, " ") .. "\n")
end
vim.cmd("qall!")
