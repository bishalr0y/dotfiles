return {
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "snacks.nvim", words = { "Snacks" } },
      },
    },
  },

  { "b0o/SchemaStore.nvim", lazy = true, version = false },

  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    cmd = { "LspInfo", "LspInstall", "LspUninstall", "Mason" },
    dependencies = {
      { "williamboman/mason.nvim", opts = {} },
      { "williamboman/mason-lspconfig.nvim" },
      { "WhoIsSethDaniel/mason-tool-installer.nvim" },
      { "saghen/blink.cmp" },
      { "b0o/SchemaStore.nvim" },
    },
    config = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user-lsp-attach", { clear = true }),
        callback = function(event)
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          local map = function(keys, func, desc)
            vim.keymap.set("n", keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
          end

          map("grn", vim.lsp.buf.rename, "Rename")
          map("gra", vim.lsp.buf.code_action, "Code Action")
          map("grr", function()
            Snacks.picker.lsp_references()
          end, "Goto References")
          map("gri", function()
            Snacks.picker.lsp_implementations()
          end, "Goto Implementation")
          map("gd", function()
            Snacks.picker.lsp_definitions()
          end, "Goto Definition")
          map("gy", function()
            Snacks.picker.lsp_type_definitions()
          end, "Goto Type Definition")
          map("gD", vim.lsp.buf.declaration, "Goto Declaration")
          map("gl", vim.diagnostic.open_float, "Line Diagnostics")
          map("K", function()
            vim.lsp.buf.hover({ border = "rounded" })
          end, "Hover")

          if not client then
            return
          end

          if client.name == "eslint" then
            map("<leader>ce", "<cmd>LspEslintFixAll<CR>", "ESLint Fix All")
          end

          if client.name == "ruff" then
            client.server_capabilities.hoverProvider = false
          end
        end,
      })

      vim.diagnostic.config({
        severity_sort = true,
        virtual_text = { spacing = 2, prefix = "●" },
        float = { border = "rounded", source = true },
      })

      local servers = {
        gopls = {
          settings = {
            gopls = {
              gofumpt = true,
              staticcheck = true,
              usePlaceholders = true,
              completeUnimported = true,
              semanticTokens = true,
              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },
            },
          },
        },
        tailwindcss = {
          filetypes = { "typescriptreact", "javascriptreact", "html", "css", "svelte", "astro" },
        },
        html = {},
        cssls = {},
        astro = {},
        pyright = {},
        ruff = {},
        bashls = {},
        prismals = {},
        taplo = {},
        marksman = {},
        dockerls = {},
        docker_compose_language_service = {},
        lua_ls = {
          settings = {
            Lua = {
              workspace = { checkThirdParty = false },
              completion = { callSnippet = "Replace" },
              hint = { enable = true },
            },
          },
        },
        jsonls = {
          before_init = function(_, config)
            config.settings.json.schemas = config.settings.json.schemas or {}
            vim.list_extend(config.settings.json.schemas, require("schemastore").json.schemas())
          end,
          settings = { json = { format = { enable = true }, validate = { enable = true } } },
        },
        yamlls = {
          before_init = function(_, config)
            config.settings.yaml.schemas =
              vim.tbl_deep_extend("force", config.settings.yaml.schemas or {}, require("schemastore").yaml.schemas())
          end,
          settings = {
            redhat = { telemetry = { enabled = false } },
            yaml = {
              keyOrdering = false,
              format = { enable = true },
              validate = true,
              schemaStore = { enable = false, url = "" },
            },
          },
        },
        eslint = { settings = { format = false } },
        oxlint = { root_markers = { ".oxlintrc.json" } },
        biome = {},
      }

      local ensure_installed = vim.tbl_keys(servers)
      vim.list_extend(ensure_installed, {
        "stylua",
        "prettierd",
        "shfmt",
        "gofumpt",
        "goimports",
        "oxfmt",
        "typescript-language-server",
      })

      require("mason").setup({ ui = { border = "rounded" } })
      require("mason-lspconfig").setup({ automatic_enable = false })
      require("mason-tool-installer").setup({ ensure_installed = ensure_installed })

      for name, config in pairs(servers) do
        vim.lsp.config(name, config)
        vim.lsp.enable(name)
      end
    end,
  },
}
