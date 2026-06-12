local which_key = require("which-key")
which_key.setup()

vim.keymap.set("n", "<leader>?", function()
	which_key.show("")
end, { desc = "Show all keymaps" })

local function keygroup(prefix, name, keys, buffer)
	which_key.add({ prefix, group = name })
	for _, key in ipairs(keys) do
		local left, right, description = key[1], key[2], key[3]
		local output = buffer and { buffer = buffer, desc = description } or { desc = description }
		vim.keymap.set("n", prefix .. left, right, output)
	end
end

vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Window left" })
vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Window down" })
vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Window up" })
vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Window right" })

keygroup("<leader>s", "Split", {
	{ "v", "<cmd>vsplit<cr>", "Vertical" },
	{ "h", "<cmd>split<cr>", "Horizontal" },
	{ "t", "<cmd>terminal<cr>i", "Terminal" },
	{ "q", "<cmd>close<cr>", "Close" },
})
vim.keymap.set("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

local telescope = require("telescope.builtin")
keygroup("<leader>f", "Find", {
	{ "f", telescope.find_files, "Files" },
	{ "g", telescope.live_grep, "Grep" },
	{ "b", telescope.buffers, "Buffers" },
	{ "h", telescope.help_tags, "Help tags" },
})

keygroup("<leader>e", "Explorer", {
	{
		"e",
		function()
			vim.g.neo_tree_pinned = false
			vim.cmd("Neotree toggle filesystem reveal left")
		end,
		"Toggle tree",
	},
	{
		"E",
		function()
			vim.cmd("Neotree focus filesystem left")
			vim.g.neo_tree_pinned = not vim.g.neo_tree_pinned
			vim.schedule(function()
				for _, win in ipairs(vim.api.nvim_list_wins()) do
					local buf = vim.api.nvim_win_get_buf(win)
					if vim.bo[buf].filetype == "neo-tree" then
						vim.wo[win].winbar = vim.g.neo_tree_pinned and " 󰐃 Pinned" or ""
					end
				end
			end)
		end,
		"Focus & pin tree",
	},
	{ "b", "<cmd>Neotree toggle buffers right<cr>", "Buffers" },
	{ "g", "<cmd>Neotree toggle git_status right<cr>", "Git status" },
	{ "r", "<cmd>Neotree focus filesystem reveal reveal_force_cwd<cr>", "Reveal file" },
})

keygroup("<leader>c", "Code", {
	{ "a", vim.lsp.buf.code_action, "Actions" },
	{ "r", vim.lsp.buf.rename, "Rename" },
})

keygroup("<leader>g", "Go To", {
	{ "d", vim.lsp.buf.definition, "Definition" },
	{ "D", vim.lsp.buf.declaration, "Declaration" },
	{ "r", vim.lsp.buf.references, "References" },
	{ "i", vim.lsp.buf.implementation, "Implementation" },
	{
		"h",
		function()
			vim.lsp.buf.hover({ focusable = false })
		end,
		"Hover docs",
	},
	{ "s", vim.lsp.buf.signature_help, "Signature help" },
})

local gitsigns = require("gitsigns")
keygroup("<leader>v", "Version Control", {
	{ "s", gitsigns.stage_hunk, "Stage hunk" },
	{ "S", gitsigns.undo_stage_hunk, "Undo stage hunk" },
	{ "r", gitsigns.reset_hunk, "Reset hunk" },
	{ "R", gitsigns.reset_buffer, "Reset buffer" },
	{ "b", gitsigns.blame_line, "Blame line" },
	{ "B", gitsigns.stage_buffer, "Stage buffer" },
	{ "p", gitsigns.preview_hunk, "Preview hunk" },
	{ "d", gitsigns.diffthis, "Diff" },
	{ "n", gitsigns.next_hunk, "Next hunk" },
	{ "N", gitsigns.prev_hunk, "Previous hunk" },
})
