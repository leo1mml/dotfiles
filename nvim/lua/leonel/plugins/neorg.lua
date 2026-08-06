return {
    "nvim-neorg/neorg",
    lazy = false,
    version = "*",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-treesitter/nvim-treesitter",
        { "nvim-neorg/tree-sitter-norg",      build = ":TSUpdate" },
        { "nvim-neorg/tree-sitter-norg-meta", build = ":TSUpdate" },
    },
    keys = {
        { "<Leader>nt", "<cmd>Neorg journal today<cr>",  { desc = "Today personal note" } },
        { "<Leader>nC", "<cmd>Neorg journal custom<cr>", { desc = "Select date personal note" } },
    },
    config = function()
        require("neorg").setup({
            load = {
                ["core.defaults"] = {}, -- Loads default behaviour
                ["core.concealer"] = {}, -- Adds pretty icons to your documents
                ["core.export"] = {}, -- Enables document exports
                ["core.integrations.treesitter"] = {
                    config = {
                        configure_parsers = false,
                        warn_missing_parsers = false, -- Silences false-positive missing parser warnings
                    },
                },
                ["core.dirman"] = { -- Manages Neorg workspaces
                    config = {
                        workspaces = {
                            notes = "~/notes/personal",
                            work = "~/notes/work",
                        },
                        default_workspace = "notes",
                    },
                },
            },
        })
    end,
}
