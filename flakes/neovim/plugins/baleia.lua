local baleia = require("baleia").setup()

vim.api.nvim_create_autocmd({ "BufReadPost" }, {
	pattern = "*.log",
	callback = function()
		local buf = vim.api.nvim_get_current_buf()
		baleia.once(buf)
		baleia.automatically(buf)
	end,
})
