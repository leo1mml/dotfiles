return {
	"williamboman/mason-lspconfig.nvim",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"mfussenegger/nvim-dap",
		"neovim/nvim-lspconfig",
		{
			"williamboman/mason.nvim",
			build = ":MasonUpdate",
		},
		"hrsh7th/cmp-nvim-lsp",
		"hrsh7th/nvim-cmp",
		{ "antosha417/nvim-lsp-file-operations", config = true },
		"L3MON4D3/LuaSnip",
		"Hoffs/omnisharp-extended-lsp.nvim",
	},
	config = function()
		require("mason").setup()

		local cmp_nvim_lsp = require("cmp_nvim_lsp")
		local capabilities = cmp_nvim_lsp.default_capabilities()

		-- Global LspAttach autocmd
		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
			callback = function(ev)
				local opts = { buffer = ev.buf, remap = false }
				local keymap = vim.keymap

				opts.desc = "Go to implementations"
				keymap.set("n", "gi", function()
					Snacks.picker.lsp_implementations()
				end, opts)

				opts.desc = "Go to type definitions"
				keymap.set("n", "gt", function()
					Snacks.picker.lsp_type_definitions()
				end, opts)

				opts.desc = "Buffer diagnostics"
				keymap.set("n", "<leader>D", function()
					Snacks.picker.diagnostics_buffer()
				end, opts)

				opts.desc = "Show line diagnostics"
				keymap.set("n", "<leader>E", vim.diagnostic.open_float, opts)

				opts.desc = "Restart LSP"
				keymap.set("n", "<leader>rs", "<cmd>LspRestart<CR>", opts)

				-- Godot didClose workaround
				local client = vim.lsp.get_client_by_id(ev.data.client_id)
				if client and client.name == "gdscript" then
					local _notify = client.notify
					client.notify = function(method, params)
						if method == "textDocument/didClose" then
							return
						end
						_notify(method, params)
					end
				end
			end,
		})

		-- Configure Mason auto-installation
		require("mason-lspconfig").setup({
			ensure_installed = { "lua_ls", "omnisharp" },
		})

		local servers = { "lua_ls", "omnisharp", "gdscript" }
		local has_xcrun = vim.fn.executable("xcrun") == 1
		if has_xcrun then
			table.insert(servers, "sourcekit")
		end

		-- Use native 0.11+ vim.lsp.config/enable with 0.10 lspconfig fallback
		if vim.lsp.config and vim.lsp.enable then
			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			if has_xcrun then
				vim.lsp.config("sourcekit", {
					cmd = { "xcrun", "sourcekit-lsp" },
					filetypes = { "swift", "objc", "objcpp", "c", "cpp" },
				})
			end

			vim.lsp.enable(servers)
		else
			local lspconfig = require("lspconfig")
			for _, server in ipairs(servers) do
				local server_opts = { capabilities = capabilities }
				if server == "sourcekit" then
					server_opts.cmd = { "xcrun", "sourcekit-lsp" }
					server_opts.filetypes = { "swift", "objc", "objcpp", "c", "cpp" }
				end
				lspconfig[server].setup(server_opts)
			end
		end
	end,
}
