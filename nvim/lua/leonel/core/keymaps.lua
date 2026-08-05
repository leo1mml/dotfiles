-- [[ Basic Keymaps ]]
-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are required (otherwise wrong leader will be used)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.g.godot_executable = "/usr/bin/godot-mono"

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
vim.keymap.set("n", "<leader>rr", "<cmd>Ex<CR>")

-- Default remapping
vim.keymap.set("n", "gd", "<C-]>", { noremap = true, silent = true })

-- Diagnostic keymaps
vim.keymap.set("n", "[d", vim.diagnostic.goto_prev)
vim.keymap.set("n", "]d", vim.diagnostic.goto_next)
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist)
vim.diagnostic.config({
	virtual_text = {
		spacing = 4,
		source = true,
	},
	signs = true,
	underline = true,
})

-- Window resizing
vim.keymap.set("n", "<C-Up>", "<cmd>resize -2<CR>")
vim.keymap.set("n", "<C-Down>", "<cmd>resize +2<CR>")
vim.keymap.set("n", "<C-Left>", "<cmd>vertical resize -2<CR>")
vim.keymap.set("n", "<C-Right>", "<cmd>vertical resize +2<CR>")

-- ~/.config/nvim/lua/leonel/core/keymaps.lua

vim.keymap.set("n", "<leader>smg", function()
	local builtin = require("telescope.builtin")

	local cwd = vim.fn.getcwd()
	local search_paths = { cwd }

	-- Expand home path properly
	local modules_dir = vim.fn.expand("~/Projects/Modules")

	-- Scan ~/Projects/Modules directory for worktree paths
	local handle = vim.loop.fs_scandir(modules_dir)
	if handle then
		while true do
			local name, type = vim.loop.fs_scandir_next(handle)
			if not name then
				break
			end

			if type == "directory" then
				local dev_path = modules_dir .. "/" .. name .. "/dev"
				-- Check if /dev worktree directory actually exists
				if vim.fn.isdirectory(dev_path) == 1 then
					table.insert(search_paths, dev_path)
				end
			end
		end
	end

	vim.notify(
		"Searching in " .. #search_paths .. " paths (App + " .. (#search_paths - 1) .. " modules)",
		vim.log.levels.INFO
	)

	builtin.live_grep({
		prompt_title = "Grep App + Module Worktrees",
		search_dirs = search_paths,
		additional_args = function()
			return { "--follow" }
		end,
	})
end, { desc = "Grep App and Local Modules" })

-- Find Files across App + Local Module Worktrees
vim.keymap.set("n", "<leader>smf", function()
	local builtin = require("telescope.builtin")

	local cwd = vim.fn.getcwd()
	local search_paths = { cwd }

	local modules_dir = vim.fn.expand("~/Projects/Modules")

	-- Scan ~/Projects/Modules for valid /dev worktree paths
	local handle = vim.loop.fs_scandir(modules_dir)
	if handle then
		while true do
			local name, type = vim.loop.fs_scandir_next(handle)
			if not name then
				break
			end

			if type == "directory" then
				local dev_path = modules_dir .. "/" .. name .. "/dev"
				if vim.fn.isdirectory(dev_path) == 1 then
					table.insert(search_paths, dev_path)
				end
			end
		end
	end

	vim.notify(
		"Finding files in " .. #search_paths .. " paths (App + " .. (#search_paths - 1) .. " modules)",
		vim.log.levels.INFO
	)

	builtin.find_files({
		prompt_title = "Find Files (App + Module Worktrees)",
		search_dirs = search_paths,
		follow = true,
	})
end, { desc = "Find Files in App and Local Modules" })

-- Keymap to search and switch projects instantly
vim.keymap.set("n", "<leader>ss", function()
	local telescope = require("telescope")

	-- Ensure extension is loaded if it hasn't been already
	pcall(telescope.load_extension, "projects")

	if telescope.extensions.projects and telescope.extensions.projects.projects then
		telescope.extensions.projects.projects({})
	else
		vim.notify("Telescope 'projects' extension is not available yet.", vim.log.levels.ERROR)
	end
end, { desc = "Switch Project Workspace" })
