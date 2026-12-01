return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local ts = require("nvim-treesitter")

    -- Force nvim-treesitter to clone parser sources via git instead of downloading tarballs
    ts.setup({
      prefer_git = true,
    })

    -- Auto-install missing parsers (requires tree-sitter CLI)
    local parsers = { "lua", "vim", "vimdoc", "query", "rust", "ron", "toml", "python", "typescript", "json", "markdown" }
    local installed = require("nvim-treesitter.config").get_installed()
    local to_install = vim.iter(parsers)
        :filter(function(p) return not vim.tbl_contains(installed, p) end)
        :totable()

    if #to_install > 0 and vim.fn.executable("tree-sitter") == 1 then
      ts.install(to_install)
    end

    -- Native highlighting autocmd (only apply TS indent when a parser attaches)
    vim.api.nvim_create_autocmd("FileType", {
      callback = function()
        if pcall(vim.treesitter.start) then
          vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
