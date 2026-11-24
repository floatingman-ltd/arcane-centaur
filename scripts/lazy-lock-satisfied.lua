-- Run by the Makefile's `plugins` target before `Lazy! restore`:
--   nvim --headless "+luafile scripts/lazy-lock-satisfied.lua"
-- Exits 0 if every enabled plugin is installed at the commit lazy-lock.json
-- pins, so a re-run can skip the restore (which fetches every plugin) and
-- stay a true no-op. Exits 1 otherwise. Plugins disabled by `cond` are skipped.
--
-- On a fresh machine lazy installs missing plugins (and runs their builds)
-- during startup, before this file runs. Exit 2 if any of those tasks failed:
-- a later restore would not re-run the build, so this is the only session
-- that can see the failure.
local Git = require("lazy.manage.git")
local lock = require("lazy.manage.lock")
local LazyPlugin = require("lazy.core.plugin")

local failed = {}
for _, p in ipairs(require("lazy").plugins()) do
  if p._.cond ~= false and LazyPlugin.has_errors(p) then
    failed[#failed + 1] = p.name
  end
end
if #failed > 0 then
  io.stderr:write("task failed during startup install (see :Lazy for the log): " .. table.concat(failed, " ") .. "\n")
  vim.cmd("cquit 2")
end

local behind = {}
for _, p in ipairs(require("lazy").plugins()) do
  if p._.cond ~= false and not p._.is_local then
    local want = lock.get(p)
    local info = p._.installed and Git.info(p.dir) or nil
    if not (info and want and info.commit == want.commit) then
      behind[#behind + 1] = p.name
    end
  end
end

if #behind > 0 then
  print(#behind .. " plugin(s) not at the lockfile commit: " .. table.concat(behind, " "))
  vim.cmd("cquit 1")
end
vim.cmd("qall!")
