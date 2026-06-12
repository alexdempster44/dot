local alpha = require("alpha")

local quotes = {
	'"Talk is cheap. Show me the code." - Linus Torvalds',
	'"Programs must be written for people to read." - Harold Abelson',
	'"Simplicity is the soul of efficiency." - Austin Freeman',
	'"First, solve the problem. Then, write the code." - John Johnson',
	'"Code is like humor. When you have to explain it, it\'s bad." - Cory House',
	'"Make it work, make it right, make it fast." - Kent Beck',
	'"The best error message is the one that never shows up." - Thomas Fuchs',
	'"Any fool can write code that a computer can understand." - Martin Fowler',
	'"Premature optimization is the root of all evil." - Donald Knuth',
	'"Deleted code is debugged code." - Jeff Sickel',
	'"Testing shows the presence, not the absence of bugs." - Edsger Dijkstra',
	'"Controlling complexity is the essence of programming." - Brian Kernighan',
	'"It works on my machine." - Every developer',
	'"It\'s not a bug, it\'s a feature." - Anonymous',
	'"How do I exit Vim?" - Everyone, at least once',
	'"I use NixOS, btw."',
	'"sudo make me a sandwich." - xkcd',
	'"Have you tried turning it off and on again?" - The IT Crowd',
	'"This is fine." - Dog in a burning room',
	'"// TODO: fix this later" - You, three years ago',
	'"99 bugs in the code. Patch one down, 127 bugs in the code."',
	'"git push --force and pray." - Ancient proverb',
}

math.randomseed(os.time())
local quote = quotes[math.random(#quotes)]

local menu = {
	{ key = "f", label = "find", command = "<cmd>Telescope find_files<cr>" },
	{ key = "r", label = "recent", command = "<cmd>Telescope oldfiles<cr>" },
	{ key = "q", label = "quit", command = "<cmd>quit<cr>" },
}

local function padding(lines)
	return { type = "padding", val = lines }
end

local function greeting()
	local hour = tonumber(os.date("%H"))
	local period = "evening"
	if hour >= 5 and hour < 12 then
		period = "morning"
	elseif hour >= 12 and hour < 18 then
		period = "afternoon"
	end

	return ("good %s, %s"):format(period, vim.env.USER or "friend")
end

local function mascot()
	local rows = {
		{ art = [[ /\_/\ ]], art_hl = "Keyword" },
		{ art = "( o.o )", art_hl = "Function", note = greeting(), note_hl = "Normal" },
		{ art = [[ > ^ < ]], art_hl = "Character", note = os.date("%A, %d %B"), note_hl = "Comment" },
	}

	local lines, highlights = {}, {}
	for _, row in ipairs(rows) do
		local line = row.art
		local spans = { { row.art_hl, 0, #row.art } }
		if row.note then
			line = line .. "    " .. row.note
			table.insert(spans, { row.note_hl, #line - #row.note, #line })
		end
		table.insert(lines, line)
		table.insert(highlights, spans)
	end

	return { type = "text", val = lines, opts = { hl = highlights, position = "center" } }
end

local function menu_line()
	local line, spans = "", {}
	for _, item in ipairs(menu) do
		if line ~= "" then
			line = line .. "   "
		end
		local key = "[" .. item.key .. "]"
		table.insert(spans, { "Number", #line, #line + #key })
		line = line .. key .. " "
		table.insert(spans, { "Comment", #line, #line + #item.label })
		line = line .. item.label
	end

	return { type = "text", val = line, opts = { hl = spans, position = "center" } }
end

local function build_layout(window)
	local header = mascot()
	local body_height = #header.val + 2
	local screen = vim.api.nvim_win_get_height(window)
	local top = math.max(0, math.floor((screen - body_height) / 2))
	local gap = math.max(1, screen - top - body_height - 2)

	return {
		padding(top),
		header,
		padding(1),
		menu_line(),
		padding(gap),
		{ type = "text", val = quote, opts = { hl = "Comment", position = "center" } },
		padding(1),
	}
end

local config = { layout = build_layout(0) }

local function alpha_window()
	for _, window in ipairs(vim.api.nvim_list_wins()) do
		local buffer = vim.api.nvim_win_get_buf(window)
		if vim.bo[buffer].filetype == "alpha" then
			return window
		end
	end
	return nil
end

local function refresh_layout()
	local window = alpha_window()
	if not window then
		return
	end

	config.layout = build_layout(window)
	vim.api.nvim_win_call(window, function()
		pcall(alpha.redraw)
	end)
end

local group = vim.api.nvim_create_augroup("user.alpha", { clear = true })

vim.api.nvim_create_autocmd("User", {
	group = group,
	pattern = "AlphaReady",
	callback = function()
		for _, item in ipairs(menu) do
			vim.keymap.set("n", item.key, item.command, { buffer = 0, nowait = true })
		end
	end,
})

vim.api.nvim_create_autocmd({ "WinResized", "VimResized", "BufWinEnter" }, {
	group = group,
	callback = function()
		vim.schedule(refresh_layout)
	end,
})

alpha.setup(config)
