local telescope = require("telescope")
local actions = require("telescope.actions")
local themes = require("telescope.themes")
local previewers = require("telescope.previewers")

local default_maker = previewers.buffer_previewer_maker
local hidden_previewer = function(filepath, bufnr, opts)
	local basename = vim.fn.fnamemodify(filepath, ":t")
	if basename:match("^%.") then
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(bufnr) then
				vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, { "  (preview hidden for dotfiles)" })
			end
		end)
		return
	end
	return default_maker(filepath, bufnr, opts)
end

telescope.setup({
	defaults = {
		buffer_previewer_maker = hidden_previewer,
		vimgrep_arguments = {
			"rg",
			"--color=never",
			"--no-heading",
			"--with-filename",
			"--line-number",
			"--column",
			"--smart-case",
			"--hidden",
			"--no-ignore",
			"--glob=!.git/",
		},
		mappings = {
			i = {
				["<Esc>"] = actions.close,
			},
		},
	},
	pickers = {
		find_files = {
			find_command = { "fd", "--type", "f", "--strip-cwd-prefix", "--hidden", "--no-ignore", "--exclude", ".git" },
		},
	},
	extensions = {
		["ui-select"] = themes.get_dropdown({}),
	},
})
telescope.load_extension("ui-select")

vim.api.nvim_create_autocmd("User", {
	pattern = "TelescopePreviewerLoaded",
	callback = function()
		vim.wo.number = true
		vim.wo.relativenumber = false
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = "TelescopePreview",
	callback = function()
		vim.wo.number = true
		vim.wo.relativenumber = false
	end,
})
