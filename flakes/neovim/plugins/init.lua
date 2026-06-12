vim.g.mapleader = " "
vim.keymap.set("n", ";", ":")
vim.keymap.set("n", ":", ";")

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = "yes"
vim.opt.updatetime = 500
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.wrap = false
vim.opt.colorcolumn = { "80", "100", "120" }
vim.opt.list = true
vim.opt.listchars = {
	tab = "→ ",
	trail = "·",
	extends = "»",
	precedes = "«",
	nbsp = "␣",
}
