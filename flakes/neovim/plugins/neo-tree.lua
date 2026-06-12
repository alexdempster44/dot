require("neo-tree").setup({
	close_if_last_window = true,
	popup_border_style = "rounded",
	enable_git_status = true,
	enable_diagnostics = true,
	default_component_configs = {
		indent = {
			with_expanders = true,
			expander_collapsed = ">",
			expander_expanded = "v",
		},
		git_status = {
			symbols = {
				added = "+",
				modified = "~",
				deleted = "x",
				renamed = "r",
				untracked = "?",
				ignored = "i",
				unstaged = "!",
				staged = "s",
				conflict = "c",
			},
		},
	},
	filesystem = {
		bind_to_cwd = true,
		filtered_items = {
			hide_dotfiles = false,
			hide_gitignored = false,
			visible = true,
		},
		follow_current_file = {
			enabled = true,
			leave_dirs_open = true,
		},
		use_libuv_file_watcher = true,
		window = {
			width = 36,
			mappings = {
				["<space>"] = "none",
				["l"] = "open",
				["h"] = "close_node",
				["H"] = "close_all_nodes",
				["/"] = "fuzzy_finder",
				["."] = "toggle_hidden",
				["a"] = "add",
				["A"] = "add_directory",
				["d"] = "delete",
				["r"] = "rename",
				["y"] = "copy_to_clipboard",
				["x"] = "cut_to_clipboard",
				["p"] = "paste_from_clipboard",
				["R"] = "refresh",
			},
		},
	},
	event_handlers = {
		{
			handler = function()
				if not vim.g.neo_tree_pinned then
					require("neo-tree.command").execute({ action = "close" })
				end
			end,
			event = "file_opened",
		},
	},
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = "neo-tree",
	callback = function(event)
		vim.schedule(function()
			for _, win in ipairs(vim.api.nvim_list_wins()) do
				local buf = vim.api.nvim_win_get_buf(win)
				if vim.bo[buf].filetype == "neo-tree" then
					vim.wo[win].winbar = vim.g.neo_tree_pinned and " 󰐃 Pinned" or ""
				end
			end
		end)
		local opts = { buffer = event.buf, remap = true, silent = true }
		vim.keymap.set("n", "<left>", "h", opts)
		vim.keymap.set("n", "<down>", "j", opts)
		vim.keymap.set("n", "<up>", "k", opts)
		vim.keymap.set("n", "<right>", "l", opts)
	end,
})
