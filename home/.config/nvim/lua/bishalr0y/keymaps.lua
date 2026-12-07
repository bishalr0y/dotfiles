local map = vim.keymap.set

map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { desc = "Down", expr = true, silent = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { desc = "Up", expr = true, silent = true })

-- Split screen
map("n", "<leader>-", "<cmd>split<CR>", { desc = "Horizontal Split" })
map("n", "<leader>|", "<cmd>vsplit<CR>", { desc = "Vertical Split" })

-- Navigate between splits
map("n", "<leader>wh", "<C-w>h", { desc = "Move to Left Window" })
map("n", "<leader>wj", "<C-w>j", { desc = "Move to Lower Window" })
map("n", "<leader>wk", "<C-w>k", { desc = "Move to Upper Window" })
map("n", "<leader>wl", "<C-w>l", { desc = "Move to Right Window" })
map("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
map("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
map("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
map("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase Window Height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease Window Height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease Window Width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase Window Width" })

-- Delete (close) a split
map("n", "<leader>wd", "<C-w>c", { desc = "Close Window" })

-- Close Neovim
map("n", "<leader>qq", "<cmd>quit<CR>", { desc = "Exit" })

map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save File" })

map("n", "<leader>bb", "<cmd>e #<cr>", { desc = "Switch to Other Buffer" })

-- Clear highlights on search when pressing <Esc>
map({ "i", "n", "s" }, "<Esc>", function()
  vim.cmd("noh")
  return "<Esc>"
end, { expr = true, desc = "Escape and Clear hlsearch" })

map("n", "<leader>ld", vim.diagnostic.setloclist, { desc = "Diagnostics to loclist" })
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line Diagnostics" })

local function diagnostic_goto(next, severity)
  return function()
    vim.diagnostic.jump({
      count = (next and 1 or -1) * vim.v.count1,
      severity = severity and vim.diagnostic.severity[severity] or nil,
      float = true,
    })
  end
end
map("n", "]d", diagnostic_goto(true), { desc = "Next Diagnostic" })
map("n", "[d", diagnostic_goto(false), { desc = "Prev Diagnostic" })
map("n", "]e", diagnostic_goto(true, "ERROR"), { desc = "Next Error" })
map("n", "[e", diagnostic_goto(false, "ERROR"), { desc = "Prev Error" })
map("n", "]w", diagnostic_goto(true, "WARN"), { desc = "Next Warning" })
map("n", "[w", diagnostic_goto(false, "WARN"), { desc = "Prev Warning" })

map("n", "<leader>cm", "<cmd>Mason<CR>", { desc = "Mason" })

map({ "n", "x" }, "<leader>cf", function()
  require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format" })

-- Exit terminal mode in the builtin terminal with a shortcut that is a bit easier
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- Move lines up and down
map("n", "<A-j>", "<cmd>execute 'move .+' . v:count1<cr>==", { desc = "Move Line Down" })
map("n", "<A-k>", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", { desc = "Move Line Up" })
map("i", "<A-j>", "<esc><cmd>m .+1<cr>==gi", { desc = "Move Line Down" })
map("i", "<A-k>", "<esc><cmd>m .-2<cr>==gi", { desc = "Move Line Up" })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move Selection Down", silent = true })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move Selection Up", silent = true })

-- Reselect visual selection after indenting
map("v", ">", ">gv")
map("v", "<", "<gv")

map("n", "gco", "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Below" })
map("n", "gcO", "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", { desc = "Add Comment Above" })

-- Press "H" and "L" to jump to start and end of the line
map("n", "L", "$", { desc = "End of Line" })
map("n", "H", "^", { desc = "Start of Line" })

-- Press U for redo
map("n", "U", "<C-r>", { desc = "Redo" })

map("n", "[q", "<cmd>cprev<CR>", { desc = "Previous Quickfix" })
map("n", "]q", "<cmd>cnext<CR>", { desc = "Next Quickfix" })
map("n", "<leader>qo", "<cmd>copen<CR>", { desc = "Open Quickfix List" })
map("n", "<leader>qc", "<cmd>cclose<CR>", { desc = "Close Quickfix List" })

-- Delete all marks
map("n", "<leader>dm", "<cmd>delmarks!<CR>", { desc = "Delete All Marks" })

map("n", "<leader>rr", "<cmd>RustLsp runnables<CR>", { desc = "Rust Runnables" })
