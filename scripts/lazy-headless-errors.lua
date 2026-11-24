-- Loaded with `nvim --headless --cmd "luafile scripts/lazy-headless-errors.lua"`
-- by the Makefile's `plugins` target, before init.lua runs.
--
-- In headless mode lazy.nvim streams a task's process output but never records
-- a non-zero exit as an error (Task:spawn only logs at ERROR in the non-headless
-- branch). A failed `build` therefore leaves no trace that
-- require("lazy.core.plugin").has_errors() can see. This wraps Task:spawn so a
-- failed process is recorded as an error, while output still streams.
--
-- It hooks the module loader rather than requiring lazy here because on a
-- fresh machine lazy.nvim is not cloned until init.lua's bootstrap runs.
local NAME = "lazy.manage.task"
local wrapped = false

table.insert(package.loaders, 1, function(name)
  if name ~= NAME or wrapped then
    return nil
  end
  wrapped = true
  local Task = require(NAME) -- falls through to the normal loaders
  local spawn = Task.spawn
  function Task:spawn(cmd, opts)
    local ok = spawn(self, cmd, opts)
    if not ok then
      local args = opts and opts.args and table.concat(opts.args, " ") or ""
      self:error(("process failed: %s %s"):format(cmd, args))
    end
    return ok
  end
  return function()
    return Task
  end
end)
