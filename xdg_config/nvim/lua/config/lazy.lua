-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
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
end

vim.opt.rtp:prepend(lazypath)

-- Work machines without GitHub access: plugins unpacked from archives live in
-- <data>/offline-plugins/<name>. lazy treats any plugin found there as local
-- (no git operations); every other plugin falls back to its normal git checkout.
-- Inactive unless PC_TYPE=work AND that directory exists.
local offline_plugins = vim.fn.stdpath("data") .. "/offline-plugins"
local has_offline = vim.fn.isdirectory(offline_plugins) == 1
local dev, lockfile = nil, nil
if vim.env.PC_TYPE == "work" and has_offline then
  dev = { path = offline_plugins, patterns = { "" }, fallback = true }
end
if has_offline then
  -- lazy drops local plugins whenever it rewrites the lockfile, so keep its writes
  -- in a machine-local copy and leave the pinned dotfiles lazy-lock.json untouched.
  -- Gated on the directory alone so a session without PC_TYPE can't shrink it either.
  lockfile = vim.fn.stdpath("state") .. "/lazy-lock.offline.json"
end

-- Setup lazy.nvim
require("lazy").setup({
  spec = {
    -- import your plugin directories
    { import = "plugins" },
  },
  -- automatically check for plugin updates
  checker = {
    enabled = true,
    notify = false,
  },
  change_detection = {
    notify = false,
  },
  dev = dev,
  lockfile = lockfile, -- nil keeps lazy's default (<config>/lazy-lock.json)
})
