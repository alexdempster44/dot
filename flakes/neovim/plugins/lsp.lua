vim.opt.completeopt = { "menu", "menuone", "noselect", "noinsert" }

vim.api.nvim_create_autocmd("LspAttach", {
	callback = function(arguments)
		local buffer = arguments.buf
		local client = vim.lsp.get_client_by_id(arguments.data.client_id)

		if client:supports_method("textDocument/formatting") then
			if vim.b[buffer].format_client_id == nil then
				vim.b[buffer].format_client_id = client.id
				vim.api.nvim_create_autocmd("BufWritePre", {
					group = vim.api.nvim_create_augroup("user.lsp.format", { clear = false }),
					buffer = buffer,
					callback = function()
						local format_client = vim.lsp.get_client_by_id(vim.b[buffer].format_client_id)
						if format_client == nil then
							local clients = vim.lsp.get_clients({ buffer = buffer, method = "textDocument/formatting" })
							if #clients == 0 then
								return
							end
							table.sort(clients, function(left, right)
								return left.id < right.id
							end)
							format_client = clients[1]
							vim.b[buffer].format_client_id = format_client.id
						end

						vim.lsp.buf.format({ buffer = buffer, id = format_client.id })
					end,
				})
			end
		end
		if client:supports_method("textDocument/completion") then
			local completion_provider = client.server_capabilities.completionProvider
			if completion_provider == nil then
				return
			end

			local characters = completion_provider.triggerCharacters or {}
			local existing = {}
			for _, character in ipairs(characters) do
				existing[character] = true
			end

			for byte = string.byte("a"), string.byte("z") do
				local character = string.char(byte)
				if not existing[character] then
					table.insert(characters, character)
					existing[character] = true
				end
			end
			for byte = string.byte("A"), string.byte("Z") do
				local character = string.char(byte)
				if not existing[character] then
					table.insert(characters, character)
					existing[character] = true
				end
			end
			completion_provider.triggerCharacters = characters
			vim.lsp.completion.enable(true, client.id, buffer, { autotrigger = true })
		end
	end,
})

vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
	callback = function()
		vim.diagnostic.open_float(nil, { focusable = false })

		local cursor = vim.api.nvim_win_get_cursor(0)
		local diagnostics = vim.diagnostic.get(0, { lnum = cursor[1] - 1 })
		if #diagnostics > 0 then
			return
		end

		if next(vim.lsp.get_clients({ bufnr = 0, method = "textDocument/hover" })) and vim.fn.mode() ~= "i" then
			vim.lsp.buf.hover({ focusable = false })
		end
	end,
})

vim.keymap.set("i", "<Down>", function()
	return vim.fn.pumvisible() == 1 and "<C-e><Down>" or "<Down>"
end, { expr = true })
vim.keymap.set("i", "<Up>", function()
	return vim.fn.pumvisible() == 1 and "<C-e><Up>" or "<Up>"
end, { expr = true })

vim.lsp.config("*", {
	root_markers = { ".git" },
})

vim.lsp.config("dartls", {
	cmd = { "dart", "language-server", "--protocol=lsp" },
	filetypes = { "dart" },
	root_markers = { "pubspec.yaml", "analysis_options.yaml" },
})

vim.lsp.config("denols", {
	cmd = { "deno", "lsp" },
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
	root_dir = function(bufnr, on_dir)
		local root = vim.fs.root(bufnr, { "deno.json", "deno.jsonc" })
		if root then
			on_dir(root)
		end
	end,
})

vim.lsp.config("gopls", {
	cmd = { "gopls" },
	filetypes = { "go", "gomod", "gowork", "gotmpl" },
	root_markers = { "go.work", "go.mod" },
})

vim.lsp.config("lua_ls", {
	cmd = { "lua-language-server" },
	filetypes = { "lua" },
	root_markers = { ".luarc.json", ".luarc.jsonc" },
	settings = {
		Lua = {
			diagnostics = { globals = { "vim" } },
			workspace = { checkThirdParty = false },
		},
	},
})

vim.lsp.config("nil_ls", {
	cmd = { "nil" },
	filetypes = { "nix" },
	root_markers = { "flake.nix" },
})

vim.lsp.config("rust_analyzer", {
	cmd = { "rust-analyzer" },
	filetypes = { "rust" },
	root_markers = { "Cargo.toml" },
})

vim.lsp.config("svelte", {
	cmd = { "svelteserver", "--stdio" },
	filetypes = { "svelte" },
	root_markers = { "svelte.config.js", "svelte.config.ts", "package.json" },
})

local function nearest_typescript_ships_tsserver(bufnr)
	for directory in vim.fs.parents(vim.api.nvim_buf_get_name(bufnr)) do
		local typescript = directory .. "/node_modules/typescript"
		if vim.uv.fs_stat(typescript .. "/package.json") then
			return vim.uv.fs_stat(typescript .. "/lib/tsserver.js") ~= nil
		end
	end
	return false
end

local function typescript_root_dir(bufnr, on_dir)
	if vim.fs.root(bufnr, { "deno.json", "deno.jsonc" }) then
		return
	end
	local root = vim.fs.root(bufnr, { "tsconfig.json", "jsconfig.json", "package.json" })
	on_dir(root or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
end

vim.lsp.config("ts_ls", {
	cmd = { "typescript-language-server", "--stdio" },
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
	root_dir = function(bufnr, on_dir)
		if nearest_typescript_ships_tsserver(bufnr) then
			typescript_root_dir(bufnr, on_dir)
		end
	end,
})

vim.lsp.config("tsgo", {
	cmd = { "tsc", "--lsp", "--stdio" },
	filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
	root_dir = function(bufnr, on_dir)
		if not nearest_typescript_ships_tsserver(bufnr) then
			typescript_root_dir(bufnr, on_dir)
		end
	end,
})

vim.lsp.config("vimls", {
	cmd = { "vim-language-server", "--stdio" },
	filetypes = { "vim" },
	root_markers = { ".git" },
})

vim.lsp.enable({
	"dartls",
	"denols",
	"gopls",
	"lua_ls",
	"nil_ls",
	"rust_analyzer",
	"svelte",
	"ts_ls",
	"tsgo",
	"vimls",
})
