vim.api.nvim_create_user_command("ConformDisable", function(args)
  if args.bang then
    vim.b.disable_autoformat = true
  else
    vim.g.disable_autoformat = true
  end
end, {
  desc = "Disable conform-autoformat-on-save",
  bang = true,
})

vim.api.nvim_create_user_command("ConformEnable", function()
  vim.b.disable_autoformat = false
  vim.g.disable_autoformat = false
end, {
  desc = "Re-enable conform-autoformat-on-save",
})

local js = { "oxfmt", "biome", "prettierd", stop_after_first = true }

local js_filetypes = {
  javascript = true,
  javascriptreact = true,
  typescript = true,
  typescriptreact = true,
  astro = true,
  svelte = true,
}

local function has_config(ctx, names)
  return vim.fs.find(names, {
    path = ctx.filename,
    upward = true,
    stop = vim.uv.os_homedir(),
  })[1] ~= nil
end

local prettier_configs = {
  ".prettierrc",
  ".prettierrc.json",
  ".prettierrc.json5",
  ".prettierrc.yaml",
  ".prettierrc.yml",
  ".prettierrc.toml",
  ".prettierrc.js",
  ".prettierrc.cjs",
  ".prettierrc.mjs",
  ".prettierrc.ts",
  "prettier.config.js",
  "prettier.config.cjs",
  "prettier.config.mjs",
  "prettier.config.ts",
}

local function has_prettier_config(ctx)
  if has_config(ctx, prettier_configs) then
    return true
  end
  local pkg = vim.fs.find("package.json", { path = ctx.filename, upward = true, stop = vim.uv.os_homedir() })[1]
  if not pkg then
    return false
  end
  local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(pkg), "\n"))
  return ok and type(data) == "table" and data.prettier ~= nil
end

return { -- Autoformat
  "stevearc/conform.nvim",
  event = { "BufWritePre" },
  cmd = { "ConformInfo" },
  opts = {
    notify_on_error = false,
    default_format_opts = {
      async = true,
      timeout_ms = 500,
      lsp_format = "fallback",
    },
    format_after_save = function(buffer_number)
      if vim.g.disable_autoformat or vim.b[buffer_number].disable_autoformat then
        return
      end
      return {
        async = true,
        timeout_ms = 500,
        lsp_format = "fallback",
      }
    end,
    formatters_by_ft = {
      lua = { "stylua" },
      javascript = js,
      javascriptreact = js,
      typescript = js,
      typescriptreact = js,
      astro = js,
      svelte = { "oxfmt", "prettierd", stop_after_first = true },
      json = { "biome", "prettierd", stop_after_first = true },
      jsonc = { "biome", "prettierd", stop_after_first = true },
      css = { "biome", "prettierd", stop_after_first = true },
      html = { "prettierd" },
      yaml = { "prettierd" },
      markdown = { "prettierd" },
      go = { "goimports", "gofumpt" },
      python = { "ruff_fix", "ruff_format", "ruff_organize_imports" },
      sh = { "shfmt" },
      bash = { "shfmt" },
      zsh = { "shfmt" },
      toml = { "taplo" },
    },
    formatters = {
      goimports = {
        command = vim.fn.stdpath("data") .. "/mason/bin/goimports",
        stdin = true,
      },
      gofumpt = {
        command = vim.fn.stdpath("data") .. "/mason/bin/gofumpt",
        stdin = true,
      },
      oxfmt = {
        condition = function(_, ctx)
          return has_config(ctx, { ".oxfmtrc.json", ".oxfmtrc.jsonc", "oxfmt.config.ts", "oxfmt.config.mts" })
        end,
      },
      biome = {
        condition = function(_, ctx)
          return has_config(ctx, { "biome.json", "biome.jsonc" })
        end,
      },
      prettierd = {
        condition = function(_, ctx)
          if not js_filetypes[vim.bo[ctx.buf].filetype] then
            return true
          end
          return has_prettier_config(ctx)
        end,
      },
      shfmt = {
        prepend_args = { "-i", "2", "-ci" },
      },
    },
  },
}
