local last_diff_file = nil

-- Helper to get relative path strictly from the Git repository root
local function get_git_relative_path(file)
	if not file or file == "" or file:find("^diffview:") then
		return nil
	end

	local git_prefix = vim.fn.trim(vim.fn.system("git rev-parse --show-prefix 2>/dev/null"))
	local full_rel_path = vim.fn.fnamemodify(file, ":.")

	if git_prefix ~= "" and not full_rel_path:find("^" .. vim.pesc(git_prefix)) then
		full_rel_path = git_prefix .. full_rel_path
	end

	return full_rel_path
end

return {
	"sindrets/diffview.nvim",
	cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
	dependencies = { "nvim-telescope/telescope.nvim" },
	keys = {
		-- 1-Click Working Copy vs HEAD (Latest Commit)
		{
			"<leader>gfh",
			function()
				local file = vim.fn.expand("%")
				if file ~= "" and not file:find("^diffview:") then
					last_diff_file = get_git_relative_path(file)
					if last_diff_file then
						vim.cmd("DiffviewOpen HEAD -- " .. vim.fn.fnameescape(last_diff_file))
					end
				end
			end,
			desc = "Diffview: Working Copy vs HEAD",
		},
		-- Switch Left Pane revision via Telescope fuzzy picker
		{
			"<leader>gps",
			function()
				local lib = require("diffview.lib")
				local view = lib.get_current_view()
				local file_path = last_diff_file

				-- Fallback 1: Extract from active view target files
				if not file_path and view and view.target_files and #view.target_files > 0 then
					file_path = view.target_files[1].path
				end

				-- Fallback 2: Active file if called outside Diffview
				if not file_path or file_path == "" then
					local current_buf = vim.fn.expand("%")
					if current_buf ~= "" and not current_buf:find("^diffview:") then
						file_path = get_git_relative_path(current_buf)
					end
				end

				if not file_path or file_path == "" then
					vim.notify("Could not resolve workspace file path for Git history", vim.log.levels.WARN)
					return
				end

				local rel_path = get_git_relative_path(file_path) or file_path

				-- Use git_commits with explicit git_command targeted at the file path
				require("telescope.builtin").git_commits({
					prompt_title = "Set Left Pane Commit (" .. rel_path .. ")",
					git_command = {
						"git",
						"log",
						"--pretty=oneline",
						"--abbrev-commit",
						"--follow",
						"--",
						rel_path,
					},
					attach_mappings = function(prompt_bufnr, map)
						local actions = require("telescope.actions")
						local action_state = require("telescope.actions.state")

						map({ "i", "n" }, "<CR>", function()
							local selection = action_state.get_selected_entry()
							actions.close(prompt_bufnr)

							if selection and selection.value then
								vim.cmd("DiffviewClose")
								vim.cmd("DiffviewOpen " .. selection.value .. " -- " .. vim.fn.fnameescape(rel_path))
							end
						end)
						return true
					end,
				})
			end,
			desc = "Diffview: Pick left commit via Telescope",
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
