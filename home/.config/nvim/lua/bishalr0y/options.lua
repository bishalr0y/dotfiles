vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt

opt.number = true
opt.relativenumber = true

-- Enable mouse mode, can be useful for resizing splits for example!
opt.mouse = "a"

-- Don't show the mode, since it's already in the status line
opt.showmode = false
opt.ruler = false

opt.laststatus = 3

-- Sync clipboard between OS and Neovim.
--  Schedule the setting after `UiEnter` because it can increase startup-time.
vim.schedule(function()
  opt.clipboard = "unnamedplus"
end)

opt.smartindent = true
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.shiftround = true

opt.wrap = false
opt.linebreak = true
opt.breakindent = true

opt.undofile = true
opt.undolevels = 10000

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
opt.ignorecase = true
opt.smartcase = true

opt.grepformat = "%f:%l:%c:%m"
opt.grepprg = "rg --vimgrep"

-- Keep signcolumn on by default
opt.signcolumn = "yes"

-- Decrease update time
opt.updatetime = 200

-- Decrease mapped sequence wait time
opt.timeoutlen = 300

opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"
opt.winminwidth = 5

opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.fillchars = { foldopen = "", foldclose = "", fold = " ", foldsep = " ", diff = "╱", eob = " " }

-- Preview substitutions live, as you type!
opt.inccommand = "split"

-- Show which line your cursor is on
opt.cursorline = true

opt.scrolloff = 10
opt.sidescrolloff = 8
opt.smoothscroll = true

opt.confirm = true

-- Disable swapfile and backup
opt.swapfile = false
opt.backup = false

-- Place a column line
opt.colorcolumn = "80"

opt.completeopt = "menu,menuone,noselect"
opt.pumheight = 10
opt.wildmode = "longest:full,full"

opt.virtualedit = "block"

opt.jumpoptions = "view"

opt.formatoptions = "jcroqlnt"

opt.foldlevel = 99
opt.foldmethod = "expr"
opt.foldtext = ""

opt.spelllang = { "en" }

vim.api.nvim_set_hl(0, "SnippetTabStop", { fg = "NONE", bg = "NONE" })
