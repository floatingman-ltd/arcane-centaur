-- Run by the Makefile's `plugins` target after a headless `Lazy! restore`:
--   nvim --headless "+Lazy! restore" "+luafile scripts/lazy-restore-check.lua" +qa
-- Exits non-zero, naming the plugins, if any plugin is not installed or any of
-- its tasks (clone, checkout, build) failed. Plugins disabled by `cond` (e.g.
-- the AI agent not selected on this machine) are skipped.
local LazyPlugin = require("lazy.core.plugin")

local missing, failed = {}, {}
for _, p in ipairs(require("lazy").plugins()) do
  if p._.cond ~= false then
    if not p._.installed then
      missing[#missing + 1] = p.name
    elseif LazyPlugin.has_errors(p) then
      failed[#failed + 1] = p.name
    end
  end
end

if #missing > 0 then
  io.stderr:write("not installed: " .. table.concat(missing, " ") .. "\n")
end
if #failed > 0 then
  io.stderr:write("task failed (see :Lazy for the log): " .. table.concat(failed, " ") .. "\n")
end
if #missing + #failed > 0 then
  vim.cmd("cquit 1")
end
