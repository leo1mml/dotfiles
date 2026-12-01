-- ~/.config/nvim/lua/plugins/sync_modules.lua

return {
	"sync_modules.nvim",
	dir = vim.fn.stdpath("config"),
	lazy = false,
	config = function()
		local M = {}
		local MODULES_DIR = vim.fn.expand("~/Projects/Modules")

		local ui = {
			buf = nil,
			win = nil,
		}

		local is_aborted = false

		local function create_float_win(title)
			if ui.win and vim.api.nvim_win_is_valid(ui.win) then
				vim.api.nvim_win_close(ui.win, true)
			end

			local width = math.floor(vim.o.columns * 0.75)
			local height = math.floor(vim.o.lines * 0.65)
			local row = math.floor((vim.o.lines - height) / 2)
			local col = math.floor((vim.o.columns - width) / 2)

			ui.buf = vim.api.nvim_create_buf(false, true)
			vim.bo[ui.buf].buftype = "nofile"
			vim.bo[ui.buf].filetype = "text"

			local opts = {
				relative = "editor",
				width = width,
				height = height,
				row = row,
				col = col,
				style = "minimal",
				border = "rounded",
				title = " " .. (title or "Syncing Module Worktrees") .. " ",
				title_pos = "center",
			}

			ui.win = vim.api.nvim_open_win(ui.buf, true, opts)
			vim.wo[ui.win].cursorline = true

			vim.keymap.set("n", "<C-c>", function()
				is_aborted = true
			end, { buffer = ui.buf, silent = true, desc = "Abort Sync Process" })

			vim.keymap.set("n", "a", function()
				is_aborted = true
			end, { buffer = ui.buf, silent = true, desc = "Abort Sync Process" })
		end

		local function log_line(text)
			if not ui.buf or not vim.api.nvim_buf_is_valid(ui.buf) then
				return
			end

			local lines = type(text) == "table" and text or { text }
			local current_lines = vim.api.nvim_buf_get_lines(ui.buf, 0, -1, false)

			if #current_lines == 1 and current_lines[1] == "" then
				vim.api.nvim_buf_set_lines(ui.buf, 0, -1, false, lines)
			else
				vim.api.nvim_buf_set_lines(ui.buf, -1, -1, false, lines)
			end

			if ui.win and vim.api.nvim_win_is_valid(ui.win) then
				local line_count = vim.api.nvim_buf_line_count(ui.buf)
				vim.api.nvim_win_set_cursor(ui.win, { line_count, 0 })
			end
			vim.cmd("redraw")
		end

		local function exec(cmd, cwd)
			local output = vim.fn.systemlist(cmd, cwd)
			return output, vim.v.shell_error
		end

		local function resolve_remote_branch(dev_path)
			local tracking = exec("git rev-parse --abbrev-ref --symbolic-full-name @{u}", dev_path)
			if tracking[1] and tracking[1] ~= "" and not tracking[1]:match("fatal") then
				return tracking[1]
			end

			for _, branch in ipairs({ "origin/develop", "origin/dev", "origin/main", "origin/master" }) do
				local res = exec("git rev-parse --verify --quiet " .. branch, dev_path)
				if res[1] and res[1] ~= "" then
					exec("git branch -u " .. branch, dev_path)
					return branch
				end
			end

			return "origin/develop"
		end

		local function show_diff_in_float(worktree_path)
			local diff_output = exec("git diff HEAD", worktree_path)

			log_line("--------------------------------------------------")
			log_line("⚠️ UNCOMMITTED EDITS DETECTED - DIFF PREVIEW:")
			log_line("--------------------------------------------------")
			log_line(diff_output)
			log_line("--------------------------------------------------")
		end

		local function sync_single_module(module_name, dev_path, callback)
			if is_aborted then
				if callback then
					callback(true)
				end
				return
			end

			log_line("🔍 Checking " .. module_name .. "...")

			-- Fetch latest remote refs
			exec("git fetch --all --prune --quiet", dev_path)

			local tracking_branch = resolve_remote_branch(dev_path)
			local status_out = exec("git status --porcelain", dev_path)
			local is_dirty = #status_out > 0

			local remote_name, branch_name = tracking_branch:match("([^/]+)/(.*)")
			remote_name = remote_name or "origin"
			branch_name = branch_name or "develop"

			if not is_dirty then
				-- 1. Try fast-forward pull
				local _, err =
					exec(string.format("git pull --ff-only %s %s --quiet", remote_name, branch_name), dev_path)

				if err == 0 then
					log_line("  ✓ Fast-forwarded cleanly against " .. tracking_branch)
				else
					-- 2. Fallback: Reset hard to remote branch if history diverged
					log_line("  🔄 Diverged history detected. Resetting hard to " .. tracking_branch .. "...")
					exec(string.format("git reset --hard %s", tracking_branch), dev_path)
					log_line("  ✓ Synced to match " .. tracking_branch)
				end
				log_line("")
				if callback then
					callback(false)
				end
				return
			end

			-- Uncommitted changes found: Prompt user
			show_diff_in_float(dev_path)

			local choices = "&Stash changes\n&Discard/Reset changes\n&Skip this module\n&Abort sync process"
			local prompt =
				string.format("Local edits in '%s/dev'. Proceed with sync against %s?", module_name, tracking_branch)

			local choice = vim.fn.confirm(prompt, choices, 1)

			if choice == 1 then
				exec('git stash push -u -m "Auto-stashed by Neovim before sync"', dev_path)
				exec(string.format("git reset --hard %s", tracking_branch), dev_path)
				log_line("  📦 Stashed changes & reset to " .. tracking_branch)
			elseif choice == 2 then
				exec("git reset --hard HEAD", dev_path)
				exec("git clean -fd", dev_path)
				exec(string.format("git reset --hard %s", tracking_branch), dev_path)
				log_line("  🗑️ Discarded local edits & reset to " .. tracking_branch)
			elseif choice == 3 then
				log_line("  ⏭️ Skipped syncing " .. module_name)
			else
				is_aborted = true
				log_line("  🛑 Aborting sync process...")
			end
			log_line("")

			if callback then
				callback(is_aborted)
			end
		end

		function M.sync_all_modules()
			is_aborted = false
			local uv = vim.uv or vim.loop
			local search_paths = {}
			local handle = uv.fs_scandir(MODULES_DIR)

			if handle then
				while true do
					local name, type = uv.fs_scandir_next(handle)
					if not name then
						break
					end
					if type == "directory" then
						local dev_path = MODULES_DIR .. "/" .. name .. "/dev"
						if vim.fn.isdirectory(dev_path) == 1 then
							table.insert(search_paths, dev_path)
						end
					end
				end
			end

			if #search_paths == 0 then
				vim.notify("No /dev worktrees found in " .. MODULES_DIR, vim.log.levels.WARN)
				return
			end

			create_float_win("Syncing " .. #search_paths .. ' Module Worktrees (Press "a" or "<C-c>" to Abort)')
			log_line("Starting synchronization sequence...")
			log_line("")

			local function process_queue(index)
				if is_aborted then
					log_line("==================================================")
					log_line("🛑 SYNC PROCESS ABORTED BY USER.")
					log_line("Press <Esc> or 'q' to close this window.")

					vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ui.buf, silent = true })
					vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = ui.buf, silent = true })
					return
				end

				if index > #search_paths then
					log_line("==================================================")
					log_line("✅ All module worktrees synchronized!")
					log_line("Press <Esc> or 'q' to close this window.")

					vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = ui.buf, silent = true })
					vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = ui.buf, silent = true })
					return
				end

				local dev_path = search_paths[index]
				local module_name = vim.fn.fnamemodify(dev_path, ":h:t")

				sync_single_module(module_name, dev_path, function(aborted)
					if not aborted then
						process_queue(index + 1)
					else
						process_queue(#search_paths + 1)
					end
				end)
			end

			process_queue(1)
		end

		vim.api.nvim_create_user_command("SyncModules", function()
			M.sync_all_modules()
		end, { desc = "Fetch and pull primary commits across local module worktrees" })

		vim.keymap.set("n", "<leader>um", ":SyncModules<CR>", { desc = "Update All Module Worktrees" })
	end,
}
