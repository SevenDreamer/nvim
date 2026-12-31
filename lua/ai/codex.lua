-- AgentSDK 只负责连接与会话；UI 既不读取密钥，也不依赖 ACP 私有实现。
local M = {}

function M.new(handlers, opts)
  opts = opts or {}
  local sdk_module = require("agentsdk")
  local sdk = sdk_module.use({ plugin = "sevendreamer-nvim", version = "0.2" })
  local adapter = opts.adapter
  if not adapter then
    local runtime = require("tools.codex_acp")
    local command, err = runtime.commands()
    if not command then return nil, err end
    sdk_module.setup({
      log_level = "warn",
      adapters = {
        codex = {
          base = "acp",
          commands = { default = command },
          env = runtime.env(),
          defaults = { timeout = 300000, mcpServers = {} },
          parameters = { mode = "read-only" },
        },
      },
    })
    adapter, err = sdk.adapter("codex")
    if not adapter then return nil, err end
  end

  local callbacks = vim.tbl_extend("force", {}, handlers)
  callbacks.request = {
    permission = function(data)
      -- 首版明确拒绝任何升级工具权限的请求；文件修改和执行需以后单独授权。
      for _, option in ipairs(data.options or {}) do
        if option.kind == "reject_once" then data.respond(option.id); return end
      end
      data.respond(nil)
    end,
  }
  return sdk.session({
    adapter = adapter,
    mode = "read-only",
    system_prompt = "请以中文为主进行普通对话。默认不主动读取项目文件，不运行命令，不写入任何文件；只有用户明确要求才考虑只读分析。",
    on = callbacks,
    tools = {},
    mcp_servers = {},
  })
end

return M
