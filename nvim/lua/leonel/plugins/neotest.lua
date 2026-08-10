return {
	"nvim-neotest/neotest",

	dependencies = {
		"nvim-neotest/nvim-nio",
		"nvim-lua/plenary.nvim",
		"antoinemadec/FixCursorHold.nvim",
		"nvim-treesitter/nvim-treesitter",

		-- Make sure RustaceanVim is available before Neotest config runs.
		{
			"mrcjkb/rustaceanvim",
			version = "^5",
		},
	},

	keys = {
		{
			"<leader>tr",
			function()
				require("neotest").run.run()
			end,
			desc = "Run Nearest Test",
		},

		{
			"<leader>tt",
			function()
				require("neotest").run.run(vim.fn.expand("%"))
			end,
			desc = "Run File Tests",
		},

		{
			"<leader>ts",
			function()
				require("neotest").summary.toggle()
			end,
			desc = "Toggle Test Summary",
		},

		{
			"<leader>to",
			function()
				require("neotest").output.open({
					enter = true,
					auto_close = true,
				})
			end,
			desc = "Show Test Output",
		},

		{
			"<leader>tp",
			function()
				require("neotest").output_panel.toggle()
			end,
			desc = "Toggle Output Panel",
		},

		{
			"<leader>td",
			function()
				require("neotest").run.run({
					strategy = "dap",
				})
			end,
			desc = "Debug Nearest Test",
		},
	},

	config = function()
		local neotest = require("neotest")

		neotest.setup({
			log_level = vim.log.levels.DEBUG,
			adapters = {
				require("rustaceanvim.neotest"),
			},
			floating = {
				border = "rounded",
				max_height = 0.6,
				max_width = 0.6,
			},
			output = {
				enabled = true,
				open_on_run = false,
			},
			output_panel = {
				enabled = true,
				open_on_run = false,
			},
		})
		require("neotest.logging"):set_level(vim.log.levels.DEBUG)
	end,
}
