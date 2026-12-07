local parser_languages = {
  "astro",
  "bash",
  "c",
  "css",
  "diff",
  "dockerfile",
  "git_config",
  "gitcommit",
  "gitignore",
  "go",
  "gomod",
  "gosum",
  "html",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "markdown",
  "markdown_inline",
  "prisma",
  "python",
  "query",
  "regex",
  "rust",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "yaml",
}

local function install_missing_parsers()
  local treesitter = require("nvim-treesitter")
  local installed = {}

  for _, language in ipairs(treesitter.get_installed()) do
    installed[language] = true
  end

  local missing = vim.tbl_filter(function(language)
    return not installed[language]
  end, parser_languages)

  if #missing > 0 then
    treesitter.install(missing)
  end
end

local select_maps = {
  { "af", "@function.outer", "outer function" },
  { "if", "@function.inner", "inner function" },
  { "ac", "@class.outer", "outer class" },
  { "ic", "@class.inner", "inner class" },
  { "aa", "@parameter.outer", "outer argument" },
  { "ia", "@parameter.inner", "inner argument" },
}

local move_maps = {
  { "]f", "goto_next_start", "@function.outer", "Next Function Start" },
  { "]F", "goto_next_end", "@function.outer", "Next Function End" },
  { "[f", "goto_previous_start", "@function.outer", "Prev Function Start" },
  { "[F", "goto_previous_end", "@function.outer", "Prev Function End" },
  { "]c", "goto_next_start", "@class.outer", "Next Class Start" },
  { "]C", "goto_next_end", "@class.outer", "Next Class End" },
  { "[c", "goto_previous_start", "@class.outer", "Prev Class Start" },
  { "[C", "goto_previous_end", "@class.outer", "Prev Class End" },
  { "]a", "goto_next_start", "@parameter.inner", "Next Argument" },
  { "[a", "goto_previous_start", "@parameter.inner", "Prev Argument" },
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = function()
      local treesitter = require("nvim-treesitter")
      treesitter.install(parser_languages):wait(300000)
      treesitter.update(parser_languages):wait(300000)
    end,
    config = function()
      require("nvim-treesitter").setup({})
      install_missing_parsers()

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("bishalr0y_treesitter", { clear = true }),
        callback = function(args)
          if not pcall(vim.treesitter.start, args.buf) then
            return
          end
          vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "VeryLazy",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
        move = { set_jumps = true },
      })

      local select = require("nvim-treesitter-textobjects.select")
      for _, m in ipairs(select_maps) do
        vim.keymap.set({ "x", "o" }, m[1], function()
          select.select_textobject(m[2], "textobjects")
        end, { desc = m[3] })
      end

      local move = require("nvim-treesitter-textobjects.move")
      for _, m in ipairs(move_maps) do
        vim.keymap.set({ "n", "x", "o" }, m[1], function()
          if vim.wo.diff and m[1]:find("[cC]") then
            return vim.cmd.normal({ m[1], bang = true })
          end
          move[m[2]](m[3], "textobjects")
        end, { desc = m[4] })
      end
    end,
  },
}
