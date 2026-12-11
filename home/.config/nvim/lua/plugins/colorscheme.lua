-- Active scheme: tokyonight-moon. Others load on demand via :colorscheme <name>.
return {
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "moon",
      styles = {
        comments = { italic = true },
        keywords = { italic = true },
        floats = "normal", -- floats share the editor bg; rounded borders separate them
      },
      on_highlights = function(hl, c)
        hl.Pmenu = { fg = c.fg, bg = c.bg }
        hl.PmenuSel = { bg = c.bg_visual }
        hl.FloatBorder = { fg = c.border_highlight, bg = c.bg } -- soft blue, stands out on the shared bg
        hl.FloatTitle = { fg = c.blue, bg = c.bg, bold = true }
        hl.ColorColumn = { link = "CursorLine" }
        hl.BlinkCmpMenu = { link = "Pmenu" }
        hl.BlinkCmpMenuBorder = { link = "FloatBorder" }
        hl.BlinkCmpDoc = { link = "NormalFloat" }
        hl.BlinkCmpDocBorder = { link = "FloatBorder" }
        hl.BlinkCmpSignatureHelp = { link = "NormalFloat" }
        hl.BlinkCmpSignatureHelpBorder = { link = "FloatBorder" }
        hl.WhichKeyNormal = { link = "NormalFloat" }
      end,
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      -- styles: moon, storm, night, day
      vim.cmd.colorscheme("tokyonight-moon")

      -- underline only, no background
      -- vim.api.nvim_set_hl(0, "LspReferenceText", { underline = true, bg = "NONE" })
      -- vim.api.nvim_set_hl(0, "LspReferenceRead", { underline = true, bg = "NONE" })
      -- vim.api.nvim_set_hl(0, "LspReferenceWrite", { underline = true, bg = "NONE" })
    end,
  },
  {
    -- :colorscheme catppuccin-macchiato
    "catppuccin/nvim",
    lazy = true,
    name = "catppuccin",
    opts = {
      flavour = "macchiato",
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
    },
  },
}
