return {
	"sindrets/diffview.nvim",
	cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
	keys = {
		-- Compare current working file directly against HEAD (latest commit)
		{
			"<leader>gfh",
			function()
				local file = vim.fn.expand("%")
				if file ~= "" then
					vim.cmd("DiffviewOpen HEAD -- " .. vim.fn.fnameescape(file))
				end
			end,
			desc = "Diffview: Working Copy vs HEAD",
		},
		{ "<leader>gdv", "<cmd>DiffviewOpen<cr>", desc = "Diffview: Open (HEAD vs Working Repo)" },
		{ "<leader>gfH", "<cmd>DiffviewFileHistory<cr>", desc = "Diffview: Branch History" },
		{ "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Diffview: Close View" },
	},
	opts = {
		enhanced_diff_hl = true,
		use_icons = true,
		view = {
			default = { layout = "diff2_horizontal" },
			file_history = { layout = "diff2_horizontal" },
		},
		hooks = {
			diff_buf_read = function()
				vim.opt_local.wrap = false
				vim.opt_local.list = false
			end,
		},
		keymaps = {
			file_history_panel = {
				{
					"n",
					"<C-o>",
					function()
						local lib = require("diffview.lib")
						local view = lib.get_current_view()
						if not view or not view.panel then
							return
						end

						local item = view.panel:get_item_at_cursor()
						if not item then
							return
						end

						local commit = item.commit or item
						local hash = commit and commit.hash

						local file_path = item.path
							or (item.file and item.file.path)
							or (view.file_entry and view.file_entry.path)

						if not file_path and view.ctx and view.ctx.args then
							for _, arg in ipairs(view.ctx.args) do
								if arg ~= "%" and not arg:find("^%-") then
									file_path = arg
									break
								end
							end
						end

						if hash then
							local target = (file_path and file_path ~= "") and vim.fn.fnameescape(file_path) or ""
							vim.cmd("DiffviewClose")
							vim.cmd("DiffviewOpen " .. hash .. " -- " .. target)
						end
					end,
					{ desc = "Open editable working diff against selected commit" },
				},
			},
			option_panel = {
				{ "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
			},
		},
	},
}
