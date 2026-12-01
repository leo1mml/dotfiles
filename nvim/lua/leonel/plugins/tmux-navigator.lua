local herdr_nvim = vim.fn.expand("~/vim-herdr-navigation/editor/nvim.lua")
local has_herdr = (vim.uv or vim.loop).fs_stat(herdr_nvim) ~= nil

return {
	"christoomey/vim-tmux-navigator",
	lazy = false,
	init = function()
		if has_herdr then
			vim.g.tmux_navigator_no_mappings = 1
		end
	end,
	config = function()
		if has_herdr then
			dofile(herdr_nvim)
		end
	end,
}
