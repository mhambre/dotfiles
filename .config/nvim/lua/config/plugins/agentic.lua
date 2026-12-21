local acp_providers = {}
local tools_server = vim.env.TOOLS_ZT_SERVER
local tools_session = vim.env.TOOLS_ZT_SESSION

if tools_server and tools_server ~= "" and tools_session and tools_session ~= "" then
	local tools_command = "zip-ties-client"
	local tools_args = {
		"acp",
		"serve",
		"--server",
		tools_server,
		"--agent",
		tools_session,
	}

	if vim.uv.fs_stat("/.dockerenv") then
		tools_command = "node"
		table.insert(tools_args, 1, vim.fn.stdpath("config") .. "/acp-devcontainer.mjs")
	end

	acp_providers["tools-acp"] = {
		name = "Tools ACP",
		command = tools_command,
		args = tools_args,
	}
end

return {
	"carlos-algms/agentic.nvim",
	opts = {
		provider = "claude-agent-acp",
		acp_providers = acp_providers,
		keymaps = {
			widget = {
				switch_model = "<leader>am",
				switch_provider = "<leader>ap",
				change_thought_level = "<leader>at",
				open_options = "<leader>ao",
				select_session = "<leader>as",
				destroy_session = "<leader>ad",
			},
		},
	},
	keys = {
		{
			"<leader>aa",
			function()
				require("agentic").toggle()
			end,
			mode = { "n", "v" },
			desc = "Agentic toggle chat",
		},
		{
			"<leader>ac",
			function()
				require("agentic").add_selection_or_file_to_context()
			end,
			mode = { "n", "v" },
			desc = "Agentic add file/selection to context",
		},
		{
			"<leader>an",
			function()
				require("agentic").new_session()
			end,
			mode = { "n", "v" },
			desc = "Agentic new session",
		},
		{
			"<leader>ap",
			function()
				require("agentic").switch_provider()
			end,
			mode = { "n", "v" },
			desc = "Agentic switch provider",
		},
	},
}
