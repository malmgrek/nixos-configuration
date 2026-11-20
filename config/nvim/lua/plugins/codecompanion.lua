-- Chat on the editor LLM server only.
local h = require("herostratos")

return {
	{
		"olimorris/codecompanion.nvim",
		dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
		cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
		keys = {
			{ "<leader>aa", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v" }, desc = "AI chat" },
		},
		opts = {
			adapters = {
				http = {
					herostratos = function()
						return require("codecompanion.adapters").extend("openai_compatible", {
							name = "herostratos",
							env = {
								url = h.base_url:gsub("/v1/?$", ""),
								chat_url = "/v1/chat/completions",
								-- Resolved per request; the key never enters the environment.
								api_key = "cmd:cat " .. vim.fn.shellescape(vim.env.HEROSTRATOS_API_KEY_FILE or ""),
							},
							schema = { model = { default = h.model } },
						})
					end,
					-- The shipped adapters are cloud services; hiding them leaves this one.
					opts = { show_presets = false },
				},
				acp = { opts = { show_presets = false } },
			},
			-- Rules would attach AGENTS.md, CLAUDE.md and ~/.claude/CLAUDE.md to every
			-- prompt unasked; /rules still adds them by hand.
			rules = {
				opts = {
					chat = { enabled = false },
					inline = { autoload = {} },
				},
			},
			-- Every interaction defaults to a cloud adapter, background included.
			interactions = {
				chat = {
					adapter = "herostratos",
					-- The tools that reach other hosts ship with no approval setting.
					tools = {
						["fetch_webpage"] = { opts = { require_approval_before = true } },
						["web_search"] = { opts = { require_approval_before = true } },
						-- Pinned rather than inherited, as for gptel: no tool unless added.
						opts = { default_tools = {} },
					},
				},
				inline = { adapter = "herostratos" },
				cmd = { adapter = "herostratos" },
				background = { adapter = "herostratos" },
			},
		},
	},
}
