return {
	"L3MON4D3/LuaSnip",
	config = function()
		local ls = require("luasnip")
		ls.setup({})

		vim.keymap.set({ "i", "s" }, "<C-K>", function()
			if ls.expand_or_jumpable() then
				ls.expand_or_jump()
			end
		end, { silent = true, desc = "LuaSnip expand or jump forward" })

		vim.keymap.set({ "i", "s" }, "<C-J>", function()
			if ls.jumpable(-1) then
				ls.jump(-1)
			end
		end, { silent = true, desc = "LuaSnip jump backward" })

		vim.keymap.set({ "i", "s" }, "<C-E>", function()
			if ls.choice_active() then
				ls.change_choice(1)
			end
		end, { silent = true, desc = "LuaSnip cycle choice" })
	end,
}
