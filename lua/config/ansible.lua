-- Ansible support (openspec add-ansible-support).
--
-- Neovim has no Ansible detection, so this module decides which YAML is
-- Ansible and gives it the filetype `yaml.ansible`. The YAML ftplugin, syntax
-- and indent still apply, because Neovim splits a dotted filetype for those;
-- treesitter and conform need `yaml.ansible` listed by name (design D2, D6).
-- `ansiblels` attaches to `yaml.ansible` only and `yamlls` never does, so an
-- Ansible buffer has one language server.
local M = {}

-- Role subdirectories holding YAML that Ansible reads (design D1). `files/`
-- and `templates/` are left out: they hold arbitrary content.
local ROLE_DIRS = { "tasks", "handlers", "defaults", "vars", "meta" }

-- A YAML file whose own directory holds an ansible.cfg is a playbook or an
-- inventory at a project root, as laid out in docs other/ansible.adoc. Only
-- the file's directory is checked, not its parents, so a CI file deeper in
-- an Ansible repository stays plain YAML.
local function beside_ansible_cfg(path)
  local cfg = vim.fs.joinpath(vim.fs.dirname(path), "ansible.cfg")
  if vim.uv.fs_stat(cfg) then
    return "yaml.ansible"
  end
end

-- Path rules. Not matched on purpose: a file name containing "playbook"
-- (antora-playbook.yml is Antora's), and a tasks/ directory outside a role.
-- The path rules take priority 1 so they decide without the stat. The
-- ansible.cfg rule keeps priority 0: Neovim tries negative-priority patterns
-- only after the extension table, which has already made a .yml file `yaml`
-- (measured), so a negative priority would never run it.
local PATH_RULE = { "yaml.ansible", { priority = 1 } }

function M.filetype_patterns()
  local patterns = {
    [".*/playbooks/.*%.ya?ml"] = PATH_RULE,
    [".*/group_vars/.*%.ya?ml"] = PATH_RULE,
    [".*/host_vars/.*%.ya?ml"] = PATH_RULE,
    [".*%.ya?ml"] = beside_ansible_cfg,
  }
  for _, dir in ipairs(ROLE_DIRS) do
    patterns[".*/roles/[^/]+/" .. dir .. "/.*%.ya?ml"] = PATH_RULE
  end
  return patterns
end

-- The pinned execution-environment image, read from docker/ansible/image so
-- the tag lives in one place; the Makefile reads the same file (design D4).
function M.image()
  local file = vim.fs.joinpath(vim.fn.stdpath("config"), "docker", "ansible", "image")
  local ok, lines = pcall(vim.fn.readfile, file, "", 1)
  if ok and lines[1] and lines[1] ~= "" then
    return vim.trim(lines[1])
  end
end

function M.setup()
  vim.filetype.add({ pattern = M.filetype_patterns() })
end

return M
