-- Inline completion: not loaded at startup; <leader>aC turns it on for the session.
local h = require("herostratos")
local on = false

local function set(buf, enable)
	if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
		vim.api.nvim_buf_call(buf, function()
			vim.cmd("Minuet virtualtext " .. (enable and "enable" or "disable"))
		end)
	end
end

local function toggle()
	local missing = h.missing()
	if missing then
		return vim.notify(missing .. " is unset; see the README's Editor AI section", vim.log.levels.ERROR)
	end
	require("lazy").load({ plugins = { "minuet-ai.nvim" } })
	on = not on
	local group = vim.api.nvim_create_augroup("MinuetSession", { clear = true })
	if on then
		vim.api.nvim_create_autocmd("BufEnter", {
			group = group,
			callback = function(ev)
				set(ev.buf, true)
			end,
		})
	end
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		set(buf, on)
	end
	vim.notify("AI completion " .. (on and "on" or "off") .. " for this session")
end

return {
	{
		"milanglacier/minuet-ai.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		cmd = "Minuet",
		init = function()
			vim.keymap.set("n", "<leader>aC", toggle, { desc = "AI completion (session)" })
		end,
		opts = {
			provider = "openai_compatible",
			provider_options = {
				openai_compatible = {
					name = "Herostratos",
					end_point = h.base_url .. "/chat/completions",
					model = h.model,
					api_key = h.key,
					-- Reasoning would spend a suggestion's small token budget before any code.
					-- Engines differ in which switch they honour (MTPLX only the second).
					optional = { reasoning_effort = "none", chat_template_kwargs = { enable_thinking = false } },
				},
			},
			virtualtext = {
				auto_trigger_ft = {},
				-- No next/prev: those also request a completion by hand, which would
				-- still work after the session toggle is turned off.
				keymap = {
					accept = "<M-l>",
					accept_line = "<M-j>",
					dismiss = "<C-]>",
				},
			},
		},
	},
}
