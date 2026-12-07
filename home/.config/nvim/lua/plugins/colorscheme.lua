return {
  {
    "catppuccin/nvim",
    lazy = false,
    priority = 1000,
    name = "catppuccin",
    config = function()
      require("catppuccin").setup({
        flavour = "macchiato",
        -- transparent_background = true,
        -- no_bold = false,
        -- no_italic = false,
        -- no_underline = false,
        styles = {
          comments = { "italic" },
        },
        lsp_styles = {
          underlines = {
            errors = { "undercurl" },
            hints = { "undercurl" },
            warnings = { "undercurl" },
            information = { "undercurl" },
          },
        },
      })
      vim.cmd.colorscheme("catppuccin-macchiato")

      -- underline only, no background
      -- vim.api.nvim_set_hl(0, "LspReferenceText", { underline = true, bg = "NONE" })
      -- vim.api.nvim_set_hl(0, "LspReferenceRead", { underline = true, bg = "NONE" })
      -- vim.api.nvim_set_hl(0, "LspReferenceWrite", { underline = true, bg = "NONE" })
    end,
  },
}
