-- The editor LLM server, declared once in home/default.nix (see the README's
-- Editor AI section). Nothing in this configuration names a host, model or key.
local M = {}

-- Stand-ins when unset: a request then fails here, instead of a plugin falling
-- back to its own cloud default for a missing option.
M.base_url = vim.env.HEROSTRATOS_BASE_URL or "http://unset.invalid/v1"
M.model = vim.env.HEROSTRATOS_MODEL or "unset"

function M.missing()
	for _, var in ipairs({ "HEROSTRATOS_BASE_URL", "HEROSTRATOS_MODEL", "HEROSTRATOS_API_KEY_FILE" }) do
		if not vim.env[var] then
			return var
		end
	end
end

-- Read on every request, so the key never sits in the environment. nil when
-- unreadable, which minuet reports as a missing key instead of raising.
function M.key()
	local file = io.open(vim.env.HEROSTRATOS_API_KEY_FILE or "", "r")
	if not file then
		return nil
	end
	local key = file:read("*a")
	file:close()
	return vim.trim(key)
end

return M
