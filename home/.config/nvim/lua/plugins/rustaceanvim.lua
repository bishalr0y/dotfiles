return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    lazy = false,
    init = function()
      vim.g.rustaceanvim = function()
        return {
          server = {
            capabilities = require("blink.cmp").get_lsp_capabilities(),
            default_settings = {
              ["rust-analyzer"] = {
                checkOnSave = true,
                check = {
                  command = "clippy",
                },
                diagnostics = {
                  enable = true,
                },
                cargo = {
                  allFeatures = false,
                },
                procMacro = {
                  enable = true,
                },
                inlayHints = {
                  chainingHints = { enable = true },
                  parameterHints = { enable = true },
                  typeHints = { enable = true },
                },
              },
            },
          },
        }
      end
    end,
  },
}
