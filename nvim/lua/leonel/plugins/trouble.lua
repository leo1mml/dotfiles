return {
  "folke/trouble.nvim",
  branch = "main",
  opts = {}, -- for default options, refer to the configuration section for custom setup.
  cmd = "Trouble",
  init = function()
    -- Compatibility shim if trouble.nvim is still on a pre-0.12 lockfile commit
    -- before :Lazy update (Neovim 0.12 replaced _on_line with _on_range).
    local ts_hl = vim.treesitter and vim.treesitter.highlighter
    if ts_hl and not ts_hl._on_line and ts_hl._on_range then
      ts_hl._on_line = function(name, win, buf, row)
        return ts_hl._on_range(name, win, buf, row, 0, row + 1, 0)
      end
    end
  end,
  keys = {
    {
      "<leader>xx",
      "<cmd>Trouble diagnostics toggle<cr>",
      desc = "Diagnostics (Trouble)",
    },
    {
      "<leader>xX",
      "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
      desc = "Buffer Diagnostics (Trouble)",
    },
    {
      "<leader>cs",
      "<cmd>Trouble symbols toggle focus=false<cr>",
      desc = "Symbols (Trouble)",
    },
    {
      "<leader>cl",
      "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
      desc = "LSP Definitions / references / ... (Trouble)",
    },
    {
      "<leader>xL",
      "<cmd>Trouble loclist toggle<cr>",
      desc = "Location List (Trouble)",
    },
    {
      "<leader>xQ",
      "<cmd>Trouble qflist toggle<cr>",
      desc = "Quickfix List (Trouble)",
    },
  },
}
