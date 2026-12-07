return {
  {
    "pmizio/typescript-tools.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "neovim/nvim-lspconfig",
      "saghen/blink.cmp",
    },
    ft = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
    config = function()
      require("typescript-tools").setup({
        capabilities = require("blink.cmp").get_lsp_capabilities(),
        on_attach = function(_, bufnr)
          local function map(keys, cmd, desc)
            vim.keymap.set("n", keys, cmd, { buffer = bufnr, desc = "TS: " .. desc })
          end
          map("<leader>co", "<cmd>TSToolsOrganizeImports<CR>", "Organize Imports")
          map("<leader>cM", "<cmd>TSToolsAddMissingImports<CR>", "Add Missing Imports")
          map("<leader>cu", "<cmd>TSToolsRemoveUnusedImports<CR>", "Remove Unused Imports")
          map("<leader>cD", "<cmd>TSToolsFixAll<CR>", "Fix All Diagnostics")
          map("<leader>cR", "<cmd>TSToolsRenameFile<CR>", "Rename File")
          map("gS", "<cmd>TSToolsGoToSourceDefinition<CR>", "Goto Source Definition")
        end,
        settings = {
          separate_diagnostic_server = true,
          publish_diagnostic_on = "insert_leave",
          jsx_close_tag = { enable = false },
          tsserver_file_preferences = {
            includeInlayParameterNameHints = "all",
            includeInlayParameterNameHintsWhenArgumentMatchesName = true,
            includeInlayVariableTypeHints = true,
            includeInlayVariableTypeHintsWhenTypeMatchesName = true,
            includeInlayPropertyDeclarationTypeHints = true,
            includeInlayFunctionParameterTypeHints = true,
            includeInlayEnumMemberValueHints = true,
            includeInlayFunctionLikeReturnTypeHints = true,
            includeCompletionsForModuleExports = true,
            includeCompletionsForImportStatements = true,
          },
          tsserver_format_options = {
            insertSpaceAfterOpeningAndBeforeClosingEmptyBraces = true,
            semicolons = "insert",
          },
          complete_function_calls = true,
          include_completions_with_insert_text = true,
          code_lens = "off",
          disable_member_code_lens = true,
          tsserver_max_memory = 12288,
        },
      })
    end,
  },
}
