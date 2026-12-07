return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    preset = "helix",
    spec = {
      {
        mode = { "n", "x" },
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>d", group = "delete/marks" },
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>gh", group = "hunks" },
        { "<leader>i", group = "inlay hints" },
        { "<leader>l", group = "lazygit/lines/loclist" },
        { "<leader>n", group = "notifications" },
        { "<leader>o", group = "open" },
        { "<leader>q", group = "quit/quickfix" },
        { "<leader>r", group = "rust" },
        { "<leader>s", group = "surround" },
        { "<leader>t", group = "toggle" },
        { "<leader>w", group = "window" },
        { "<leader>z", group = "zen/dim" },
        { "[", group = "prev" },
        { "]", group = "next" },
        { "g", group = "goto" },
        { "gr", group = "lsp" },
      },
    },
  },
  keys = {
    {
      "<leader>?",
      function()
        require("which-key").show({ global = false })
      end,
      desc = "Buffer Local Keymaps (which-key)",
    },
  },
}
