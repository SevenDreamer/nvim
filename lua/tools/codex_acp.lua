-- Codex ACP 的本地工具与独立认证目录；不在公开配置中保存凭据。
local M = {}
local uv = vim.uv

local function portable()
  local base = vim.fs.joinpath(vim.fn.stdpath("data"), "tools")
  local node = vim.fs.joinpath(base, "node-v24.22.3-win-x64", "node.exe")
  local package_root = vim.fs.joinpath(base, "codex-acp-2.18.0", "node_modules")
  local acp = vim.fs.joinpath(package_root, "@agentclientprotocol/codex-acp/dist/index.js")
  local cli = vim.fs.joinpath(package_root, "@openai/codex/bin/codex.js")
  if uv.fs_stat(node) and uv.fs_stat(acp) and uv.fs_stat(cli) then
    return { node, acp }, { node, cli }
  end
end

function M.commands()
  local acp, cli = portable()
  if acp then return acp, cli end
  local custom = vim.g.personal_codex_acp_command
  if type(custom) == "table" and #custom > 0 then
    local cmd = vim.deepcopy(custom)
    return cmd, vim.list_extend(vim.deepcopy(cmd), { "cli" })
  end
  local exe = vim.fn.exepath("codex-acp")
  -- Windows npm 的 .cmd 不能直接用 uv.spawn；优先使用便携 node + JavaScript。
  if exe ~= "" and not (vim.fn.has("win32") == 1 and exe:lower():match("%.cmd$")) then
    return { exe }, { exe, "cli" }
  end
  return nil, "未找到 Codex ACP，请安装后参考 README 配置启动命令。"
end

function M.env()
  local home = vim.fs.joinpath(vim.fn.stdpath("data"), "ai", "codex-home")
  vim.fn.mkdir(home, "p")
  local config = vim.fs.joinpath(home, "config.toml")
  if not uv.fs_stat(config) then
    vim.fn.writefile({
      'cli_auth_credentials_store = "file"',
      'sandbox_mode = "read-only"',
      'approval_policy = "on-request"',
    }, config)
  end
  return {
    CODEX_HOME = home,
    INITIAL_AGENT_MODE = "read-only",
    CODEX_CONFIG = vim.json.encode({ sandbox_mode = "read-only", approval_policy = "on-request", cli_auth_credentials_store = "file" }),
    CODEX_API_KEY = "",
    OPENAI_API_KEY = "",
  }
end

local logging_in = false
function M.login()
  if logging_in then vim.notify("登录正在进行，请在浏览器确认。"); return end
  local command, cli = M.commands()
  if not command then vim.notify(cli, vim.log.levels.WARN); return end
  logging_in = true
  local env = M.env()
  -- 先检测已有登录，避免每次打开工作台都重新认证。只展示结果，不展示凭据。
  vim.system(vim.list_extend(vim.deepcopy(cli), { "login", "status" }), { text = true, env = env }, function(result)
    if result.code == 0 and (result.stdout or ""):lower():find("chatgpt", 1, true) then
      logging_in = false
      vim.schedule(function() vim.notify("Codex 已使用 ChatGPT 账号登录。") end)
      return
    end
    vim.schedule(function()
      vim.notify("请在浏览器完成 ChatGPT 登录。")
      vim.system(vim.list_extend(vim.deepcopy(cli), { "login" }), { text = true, env = env }, function(login_result)
        logging_in = false
        vim.schedule(function()
          vim.notify(login_result.code == 0 and "Codex 登录成功，请打开 AI 工作台。" or "Codex 登录未完成，可再次执行 :AICodexLogin。",
            login_result.code == 0 and vim.log.levels.INFO or vim.log.levels.WARN)
        end)
      end)
    end)
  end)
end

return M
