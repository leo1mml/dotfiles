-- [[ Basic Keymaps ]]
-- Set <space> as the leader key
-- See `:help mapleader`
--  NOTE: Must happen before plugins are required (otherwise wrong leader will be used)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

if vim.fn.executable("/usr/bin/godot-mono") == 1 then
	vim.g.godot_executable = "/usr/bin/godot-mono"
elseif vim.fn.executable("godot-mono") == 1 then
	vim.g.godot_executable = vim.fn.exepath("godot-mono")
elseif vim.fn.executable("godot") == 1 then
	vim.g.godot_executable = vim.fn.exepath("godot")
end

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
vim.keymap.set("n", "<leader>rr", "<cmd>Ex<CR>")

-- Default remapping
vim.keymap.set("n", "gd", "<C-]>", { noremap = true, silent = true })

-- Diagnostic keymaps
local function jump_diagnostic(count)
	return function()
		if vim.diagnostic.jump then
			vim.diagnostic.jump({ count = count })
		elseif count < 0 then
			vim.diagnostic.goto_prev()
		else
			vim.diagnostic.goto_next()
		end
	end
end

vim.keymap.set("n", "[d", jump_diagnostic(-1), { desc = "Previous diagnostic" })
vim.keymap.set("n", "]d", jump_diagnostic(1), { desc = "Next diagnostic" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic quickfix list" })
vim.diagnostic.config({
	virtual_text = {
		spacing = 4,
		source = true,
	},
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = " ",
			[vim.diagnostic.severity.WARN] = " ",
			[vim.diagnostic.severity.HINT] = "󰠠 ",
			[vim.diagnostic.severity.INFO] = " ",
		},
	},
	underline = true,
})

-- Window resizing
vim.keymap.set("n", "<C-Up>", "<cmd>resize -2<CR>")
vim.keymap.set("n", "<C-Down>", "<cmd>resize +2<CR>")
vim.keymap.set("n", "<C-Left>", "<cmd>vertical resize -2<CR>")
vim.keymap.set("n", "<C-Right>", "<cmd>vertical resize +2<CR>")

local uv = vim.uv or vim.loop

--- Collect the current working directory plus any ~/Projects/Modules/*/dev worktrees.
local function get_module_search_paths()
	local search_paths = { vim.fn.getcwd() }
	local modules_dir = vim.fn.expand("~/Projects/Modules")

	local handle = uv.fs_scandir(modules_dir)
	if handle then
		while true do
			local name, entry_type = uv.fs_scandir_next(handle)
			if not name then
				break
			end
			if entry_type == "directory" then
				local dev_path = modules_dir .. "/" .. name .. "/dev"
				if vim.fn.isdirectory(dev_path) == 1 then
					table.insert(search_paths, dev_path)
				end
			end
		end
	end

	return search_paths
end

vim.keymap.set("n", "<leader>smg", function()
	local search_paths = get_module_search_paths()
	vim.notify(
		"Searching in " .. #search_paths .. " paths (App + " .. (#search_paths - 1) .. " modules)",
		vim.log.levels.INFO
	)
	Snacks.picker.grep({
		title = "Grep App + Module Worktrees",
		dirs = search_paths,
		follow = true,
	})
end, { desc = "Grep App and Local Modules" })

vim.keymap.set("n", "<leader>smf", function()
	local search_paths = get_module_search_paths()
	vim.notify(
		"Finding files in " .. #search_paths .. " paths (App + " .. (#search_paths - 1) .. " modules)",
		vim.log.levels.INFO
	)
	Snacks.picker.files({
		title = "Find Files (App + Module Worktrees)",
		dirs = search_paths,
		follow = true,
	})
end, { desc = "Find Files in App and Local Modules" })

vim.keymap.set("n", "<leader>ss", function()
	Snacks.picker.projects()
end, { desc = "Switch Project Workspace" })
