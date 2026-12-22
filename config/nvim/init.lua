-- This is the main configuration file for Neovim.

-- Set leader key early
vim.g.mapleader = ","

-- ui2: message/cmdline UI (defaults are fine)
require("vim._core.ui2").enable({})
vim.opt.messagesopt:append("timeout:4000")

-- Load config + plugins
require("options")
require("keymaps")
require("autocmds")
require("filetype")
require("lazy_setup")
require("lsp") -- after lazy_setup: the keymaps use Snacks
