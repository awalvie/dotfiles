-- This is the main configuration file for Neovim.

-- Set leader key early
vim.g.mapleader = ","

-- Enable the experimental Neovim 0.12 message/cmdline UI when available.
do
	local ok, ui2 = pcall(require, "vim._core.ui2")
	if ok then
		ui2.enable({
			enable = true,
			msg = {
				targets = "cmd",
				msg = {
					height = 0.5,
				},
				pager = {
					height = 1.0,
				},
			},
		})
		-- 0.13 moved the message timeout into 'messagesopt'
		pcall(function() vim.opt.messagesopt:append("timeout:4000") end)
	end
end

-- Load config + plugins
require("options")
require("keymaps")
require("autocmds")
require("filetype")
require("lazy_setup")
require("lsp") -- after lazy_setup: the keymaps use Snacks
