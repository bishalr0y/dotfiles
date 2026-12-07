local filtered_message = { "No information available" }

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  ---@type snacks.Config
  opts = {
    bigfile = { enabled = true },
    quickfile = { enabled = true },
    indent = { enabled = true },
    scope = { enabled = true },
    words = { enabled = true },
    notifier = {
      enabled = true,
      timeout = 3000,
      style = "fancy",
    },
    gitbrowse = { enabled = true },
    bufdelete = { enabled = true },
    dim = { enabled = true },
    rename = { enabled = true },
    input = { enabled = true },
    toggle = { enabled = true },
    statuscolumn = { enabled = true },
    lazygit = { enabled = true },
    picker = {
      enabled = true,
      ui_select = true,
      layout = { preset = "telescope" },
      sources = {
        files = { hidden = true, exclude = { "node_modules" } },
        grep = { hidden = true },
        grep_word = { hidden = true },
        explorer = { hidden = true },
      },
    },
  },
  init = function()
    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      callback = function()
        local notify = Snacks.notifier.notify
        ---@diagnostic disable-next-line: duplicate-set-field
        Snacks.notifier.notify = function(message, level, opts)
          for _, msg in ipairs(filtered_message) do
            if message == msg then
              return nil
            end
          end
          return notify(message, level, opts)
        end
      end,
    })

    vim.api.nvim_create_autocmd("User", {
      pattern = "OilActionsPost",
      callback = function(event)
        if event.data.actions.type == "move" then
          Snacks.rename.on_rename_file(event.data.actions.src_url, event.data.actions.dest_url)
        end
      end,
    })
  end,
  -- stylua: ignore
  keys = {
    { "<leader>ff", function() Snacks.picker.files() end, desc = "Find Files" },
    { "<leader>fg", function() Snacks.picker.grep() end, desc = "Find by Grep" },
    { "<leader>fw", function() Snacks.picker.grep_word() end, desc = "Find Current Word", mode = { "n", "x" } },
    { "<leader>fh", function() Snacks.picker.help() end, desc = "Find Help" },
    { "<leader>fk", function() Snacks.picker.keymaps() end, desc = "Find Keymaps" },
    { "<leader>fs", function() Snacks.picker.pickers() end, desc = "Find Picker" },
    { "<leader>fd", function() Snacks.picker.diagnostics() end, desc = "Find Diagnostics" },
    { "<leader>fR", function() Snacks.picker.recent() end, desc = "Find Recent" },
    { "<leader>fr", function() Snacks.picker.recent({ filter = { cwd = true } }) end, desc = "Find Recent (cwd)" },
    { "<leader>fb", function() Snacks.picker.buffers() end, desc = "Find Buffers" },
    { "<leader>f/", function() Snacks.picker.grep_buffers() end, desc = "Grep Open Buffers" },
    { "<leader>fn", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Find Neovim Config" },
    { "<leader>u", function() Snacks.picker.undo() end, desc = "Undo History" },
    { "<leader>cs", function() Snacks.picker.lsp_symbols() end, desc = "Symbols" },
    { "<leader>fc", function() Snacks.picker.resume() end, desc = "Resume Last Picker" },
    { "<leader>/", function() Snacks.picker.lines() end, desc = "Fuzzy Search Buffer" },

    { "<leader>lg", function() Snacks.lazygit() end, desc = "LazyGit" },
    { "<leader>gl", function() Snacks.lazygit.log() end, desc = "LazyGit Log" },
    { "<leader>gf", function() Snacks.lazygit.log_file() end, desc = "LazyGit File History" },
    { "<leader>og", function() Snacks.gitbrowse() end, desc = "Open in Git Remote", mode = { "n", "v" } },

    { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete Buffer" },
    { "<leader>bo", function() Snacks.bufdelete.other() end, desc = "Delete Other Buffers" },

    { "<leader>nd", function() Snacks.notifier.hide() end, desc = "Dismiss Notifications" },
    { "<leader>nh", function() Snacks.picker.notifications() end, desc = "Notification History" },

    { "<leader>zm", function() Snacks.toggle.dim():toggle() end, desc = "Toggle Dim Mode" },
    { "<leader>ln", function() Snacks.toggle.option("relativenumber", { name = "Relative Number" }):toggle() end, desc = "Toggle Relative Numbers" },
    { "<leader>cl", function() Snacks.toggle.option("cursorline", { name = "Cursor Line" }):toggle() end, desc = "Toggle Cursor Line" },
    { "<leader>tw", function() Snacks.toggle.option("wrap", { name = "Wrap" }):toggle() end, desc = "Toggle Line Wrap" },
    { "<leader>ts", function() Snacks.toggle.option("spell", { name = "Spelling" }):toggle() end, desc = "Toggle Spelling" },
    { "<leader>ih", function() Snacks.toggle.inlay_hints():toggle() end, desc = "Toggle Inlay Hints" },
  },
}
