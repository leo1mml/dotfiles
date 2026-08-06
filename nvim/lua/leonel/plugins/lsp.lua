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

		-- 1. Apply global capabilities to all LSP configs via wildcard
		vim.lsp.config("*", {
			capabilities = capabilities,
		})

		-- Diagnostic signs configuration
		vim.diagnostic.config({
			signs = {
				text = {
					[vim.diagnostic.severity.ERROR] = " ",
					[vim.diagnostic.severity.WARN]  = " ",
					[vim.diagnostic.severity.HINT]  = "󰠠 ",
					[vim.diagnostic.severity.INFO]  = " ",
				},
			},
		})

		-- Global LspAttach autocmd
		vim.api.nvim_create_autocmd("LspAttach", {
			group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
			callback = function(ev)
				local opts = { buffer = ev.buf, remap = false }
				local keymap = vim.keymap

				opts.desc = "Go to implementations"
				keymap.set("n", "gi", "<cmd>Telescope lsp_implementations<CR>", opts)

				opts.desc = "Go to type definitions"
				keymap.set("n", "gt", "<cmd>Telescope lsp_type_definitions<CR>", opts)

				opts.desc = "Go to Telescope diagnostics for buffer"
				keymap.set("n", "<leader>D", "<cmd>Telescope diagnostics bufnr=0<CR>", opts)

				opts.desc = "Show line diagnostics"
				keymap.set("n", "<leader>E", vim.diagnostic.open_float, opts)

				opts.desc = "Go to previous diagnostic"
				keymap.set("n", "[d", vim.diagnostic.goto_prev, opts)

				opts.desc = "Go to next diagnostic"
				keymap.set("n", "]d", vim.diagnostic.goto_next, opts)

				opts.desc = "Restart LSP"
				keymap.set("n", "<leader>rs", ":LspRestart<CR>", opts)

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
			automatic_installation = true,
		})

		--- Native Neovim LSP Configurations ---

		-- Swift / Sourcekit (Using native xcrun lookup without blocking shell execution)
		vim.lsp.config["sourcekit"] = {
			cmd = { "xcrun", "sourcekit-lsp" },
			filetypes = { "swift", "objc", "objcpp", "c", "cpp" },
		}

		-- Enable configured LSP servers natively
		vim.lsp.enable({ "lua_ls", "omnisharp", "sourcekit", "gdscript" })
	end,
}
