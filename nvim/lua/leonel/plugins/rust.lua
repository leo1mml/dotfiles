return {
	-- Extend auto-completion for crates.nvim
	{
		"Saecki/crates.nvim",
		event = { "BufRead Cargo.toml" },
		opts = {
			completion = {
				crates = { enabled = true },
			},
			lsp = {
				enabled = true,
				actions = true,
				completion = true,
				hover = true,
			},
		},
	},

	-- Configure rustaceanvim
	{
		"mrcjkb/rustaceanvim",
		version = "^5",
		ft = { "rust" },
		opts = {
			-- Floating window UI configuration for hovers & popups
			tools = {
				nextest = true,
				float_win_config = {
					border = "rounded",
					max_width = 85,
					max_height = 25,
				},
			},
			server = {
				on_attach = function(_, bufnr)
					local opts = { buffer = bufnr, silent = true }

					-- Hover action window (displays types + docs with rounded borders)
					vim.keymap.set("n", "K", function()
						vim.cmd.RustLsp({ "hover", "actions" })
					end, vim.tbl_extend("force", opts, { desc = "Rust Hover Actions" }))

					-- Code Actions, Testables & Debuggables
					vim.keymap.set("n", "<leader>ca", function()
						vim.cmd.RustLsp("codeAction")
					end, vim.tbl_extend("force", opts, { desc = "Rust Code Action" }))

					vim.keymap.set("n", "<leader>tR", function()
						vim.cmd.RustLsp("testables")
					end, vim.tbl_extend("force", opts, { desc = "Rust Testables" }))

					vim.keymap.set("n", "<leader>dR", function()
						vim.cmd.RustLsp("debuggables")
					end, vim.tbl_extend("force", opts, { desc = "Rust Debuggables" }))
				end,
				default_settings = {
					["rust-analyzer"] = {
						cargo = {
							allFeatures = true,
							loadOutDirsFromCheck = true,
							buildScripts = { enable = true },
						},
						-- Run Clippy lints on save
						checkOnSave = true,
						procMacro = { enable = true },
						files = {
							exclude = { ".direnv", ".git", "target" },
						},
					},
				},
			},
		},
		config = function(_, opts)
			-- Setup for Debugging (DAP via Mason codelldb)
			local uv = vim.uv or vim.loop
			local package_path = vim.fn.stdpath("data") .. "/mason/packages/codelldb/extension/"
			local codelldb_path = package_path .. "adapter/codelldb"
			local liblldb_path = package_path .. "lldb/lib/liblldb"
			local this_os = uv.os_uname().sysname

			if this_os:find("Windows") then
				codelldb_path = package_path .. "adapter\\codelldb.exe"
				liblldb_path = package_path .. "lldb\\bin\\liblldb.dll"
			elseif this_os:find("Darwin") then
				liblldb_path = liblldb_path .. ".dylib"
			else
				liblldb_path = liblldb_path .. ".so"
			end

			if uv.fs_stat(codelldb_path) then
				opts.dap = {
					adapter = require("rustaceanvim.config").get_codelldb_adapter(codelldb_path, liblldb_path),
				}
			end

			vim.g.rustaceanvim = vim.tbl_deep_extend("keep", vim.g.rustaceanvim or {}, opts or {})
		end,
	},
}
