return {
	"neovim/nvim-lspconfig",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = {
		"saghen/blink.cmp",
		{ "antosha417/nvim-lsp-file-operations", config = true },
		{
			"folke/lazydev.nvim",
			ft = "lua",
			opts = {
				library = {
					{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				},
			},
		},
	},
	config = function()
		local blink_cmp = require("blink.cmp")

		local capabilities = blink_cmp.get_lsp_capabilities()

		local on_attach = function(client, bufnr)
			local keymap = vim.keymap.set
			local function opts(desc)
				return { buffer = bufnr, silent = true, desc = desc }
			end

			keymap({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts("Code Action"))
			keymap("n", "<leader>rn", vim.lsp.buf.rename, opts("Rename Symbol"))
			keymap("n", "<leader>rs", ":LspRestart<CR>", opts("Restart LSP"))
			keymap("n", "<leader>xx", vim.diagnostic.open_float, opts("Show line diagnostics"))
		end

		local servers = {
			ts_ls = {
				cmd = { "typescript-language-server", "--stdio" },
				filetypes = { "javascript", "typescript", "javascriptreact", "typescriptreact" },
			},
			clangd = {
				cmd = { "clangd" },
				filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
			},
			cssls = {
				cmd = { "vscode-css-language-server", "--stdio" },
				filetypes = { "css", "scss", "less" },
			},
			html = {
				cmd = { "vscode-html-language-server", "--stdio" },
				filetypes = { "html" },
			},
			bashls = {
				cmd = { "bash-language-server", "start" },
				filetypes = { "sh", "bash" },
			},
			jsonls = {
				cmd = { "vscode-json-language-server", "--stdio" },
				filetypes = { "json", "jsonc" },
			},
			nil_ls = {
				cmd = { "nil" },
				filetypes = { "nix" },
			},
			tailwindcss = {
				cmd = { "tailwindcss-language-server", "--stdio" },
				filetypes = {
					"aspnetcorerazor",
					"astro",
					"astro-markdown",
					"blade",
					"clojure",
					"django-html",
					"htmldjango",
					"edge",
					"eelixir",
					"elixir",
					"ejs",
					"erb",
					"eruby",
					"gohtml",
					"gohtmltmpl",
					"haml",
					"handlebars",
					"hbs",
					"html",
					"html-eex",
					"heex",
					"jade",
					"leaf",
					"liquid",
					"markdown",
					"mdx",
					"mustache",
					"njk",
					"nunjucks",
					"php",
					"razor",
					"slim",
					"twig",
					"css",
					"less",
					"postcss",
					"sass",
					"scss",
					"stylus",
					"sugarss",
					"javascript",
					"javascriptreact",
					"reason",
					"rescript",
					"typescript",
					"typescriptreact",
					"vue",
					"svelte",
				},
			},
			lua_ls = {
				cmd = { "lua-language-server" },
				filetypes = { "lua" },
				settings = {
					Lua = {
						runtime = { version = "LuaJIT" },
						-- lazydev.nvim injects the Neovim runtime + only the plugins you require()
						workspace = { checkThirdParty = false },
						telemetry = { enable = false },
						hint = {
							enable = true,
						},
					},
				},
			},
			gopls = {
				cmd = { "gopls" },
				filetypes = { "go", "gomod", "gowork", "gotmpl" },
				settings = {
					gopls = {
						analyses = {
							unusedparams = true,
							nilness = true,
							unusedwrite = true,
							useany = true,
						},
						staticcheck = true,
					},
				},
			},
			pyright = {
				cmd = { "pyright-langserver", "--stdio" },
				filetypes = { "python" },
				settings = {
					python = {
						analysis = {
							autoSearchPaths = true,
							useLibraryCodeForTypes = true,
							diagnosticMode = "workspace",
							-- extraPaths = {
							-- 	"/home/oussama/dotfiles/.config/fabric/venv/lib/python3.11/site-packages",
							-- },
						},
					},
				},
			},
			sqls = {
				cmd = { "sqls" },
				filetypes = { "sql", "mysql" },
				root_dir = function(bufnr, on_dir)
					on_dir(vim.fs.root(bufnr, { ".sqls.yml", ".git" }) or vim.fn.getcwd())
				end,
				settings = {
					sqls = {
						connections = {
							-- Connections can also be configured here, or via .sqls.yml
							-- Example:
							-- {
							--   driver = "mysql",
							--   dataSourceName = "username:password@tcp(localhost:3306)/dbname",
							-- },
						},
					},
				},
			},
		}

		for server, config in pairs(servers) do
			vim.lsp.config(
				server,
				vim.tbl_deep_extend("force", {
					capabilities = capabilities,
					on_attach = on_attach,
				}, config)
			)
		end

		-- vim.lsp.enable handles root detection and reuses one client per root,
		-- instead of spawning a new server for every buffer.
		vim.lsp.enable(vim.tbl_keys(servers))

		vim.diagnostic.config({
			-- virtual_lines = true,
			virtual_text = true,
			signs = true,
			underline = true,
			update_in_insert = false,
			severity_sort = true,
		})

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "markdown",
			callback = function(args)
				vim.diagnostic.enable(false, { bufnr = args.buf })
			end,
		})
	end,
}
