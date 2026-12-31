# SevenDreamer · Neovim

一套从零开始、逐步扩展的精简 Neovim 配置。

## 特性

- lazy.nvim 插件管理，锁定插件版本。
- Snacks.dashboard 中文首页；随窗口宽高切换双栏、单栏与紧凑布局。
- 可选的随机宝可梦彩色字符图案。
- 保留原生 Neovim 编辑体验，仅启用所需的 Snacks 模块。
- 当前行号使用主题强调色高亮，保留相对行号，不改变整行背景。
- Which-key：普通模式按空格 Leader 自动显示当前快捷键及中文说明，宽屏最多三列，缩放窗口时实时调整至两列或一列。
- 普通编辑模式禁用 `q` 宏录制及 `q:` 误触入口，保留 `:q` 和面板局部按键。
- Lualine：精简状态栏，显示英文首字母大写的编辑模式、Git 分支、文件与光标位置。
- Mini.icons：统一文件与其他图标，兼容 web-devicons 接口；终端需支持 Nerd Font 字形（WezTerm 自带 Symbols Nerd Font Mono 回退字体）。

## 主题

默认使用 Catppuccin Mocha（固定 v2.0.0），与 Snacks、Which-key、Mini.icons 和 Lualine 配色适配。临时试用其他已安装主题可执行 :colorscheme habamax，返回默认执行 :colorscheme catppuccin-mocha。主题管理器在路线图中，暂未实现。

## 目录结构

- init.lua：配置加载入口。
- lua/config/options.lua：编辑器原生选项。
- lua/config/keymaps.lua：Leader 与全局快捷键。
- lua/config/lazy.lua：插件管理。
- lua/plugins/：按功能拆分的插件声明和配置。
- lua/ui/：首页、主题、Which-key 等界面配置与渲染。
  - workspace/：三面板布局、文件资源管理器、AI 工作台与公共窗口判断。
  - pickers/：行号跳转、模糊文件查找。
  - components/：顶部标签布局、宝可梦图案等可复用组件。
- lua/tools/：独立工具安装、解析和校验，不耦合界面。
- lua/ai/：模型与 Agent 会话连接层，与 UI 分离。
- lua/lualine/components/：Lualine 自动加载的自定义适配组件。
- tests/：真实 Neovim 行为与跨平台回归测试。

## 安装

需要 Neovim 0.13、Git。推荐安装 ripgrep 和 fd。

在 Windows，将仓库克隆到 %LOCALAPPDATA%\nvim；在 macOS / Linux，克隆到 ~/.config/nvim。若已经有配置，请先备份，不要覆盖现有文件。

首次启动 Neovim 会自动下载安装 lazy.nvim 和所需插件，输入 :Lazy 可管理插件。

### 可选：宝可梦首页

首次打开首页时，如果本机尚未安装该工具，会在后台检测 Windows、macOS 或 Linux 与 CPU 架构，下载官方 [pokemon-go-colorscripts v0.3.1](https://github.com/scottmckendry/pokemon-go-colorscripts/releases/tag/v0.3.1) 对应发布包，校验固定 SHA-256 后只解包可执行文件，安装到 Neovim 数据目录的 tools/pokemon-go-colorscripts-v0.3.1/。不会改动系统 PATH。

安装成功后自动刷新首页。缺少 curl、tar 或系统 SHA-256 工具、网络失败、校验不通过、不支持的平台时，仍能正常使用中文首页；下次启动会重试。已经安装在 PATH 上的版本也可以直接使用。

如不想自动安装，请在 init.lua 中加载插件管理之前设置：

```lua
vim.g.pokemon_auto_install = false
```


### 自定义 Maple Mono 字体（可选）

`fonts/maple-mono.json` 保存自定义字形与 Nerd Font 3.4.0、中文参数。字体与 Neovim 配置分离：GitHub Actions 固定使用 Maple Mono v7.9 源码构建、检查中文等宽与图标、打包全部字重，并按配置 SHA-256 发布独立 Release。构建不触发 Neovim 启动安装，不需要在每台设备装 Python。

首次安装（从仓库根目录运行）：

- Windows PowerShell：`& .\fonts\install.ps1`
- macOS / Linux：`bash fonts/install.sh`

脚本校验 ZIP 和各字体 SHA-256、只在用户目录安装；已安装同版本则跳过，不覆盖其他同名版本。
终端中选择字体族 `Maple Mono NF CN`（WezTerm：`config.font = wezterm.font("Maple Mono NF CN")`），重开终端生效。
配置变更后重新构建；卸载旧同名字体再安装新版本。未安装字体时 Neovim 仍可正常运行。

字形与字体本身仍遵循 SIL OFL 1.1；字体发行包附官方授权、作者信息和实际构建配置，仓库其余配置代码保留 MIT。

## 首页快捷键

| 按键 | 功能 |
| --- | --- |
| n | 新建文件 |
| e | 资源管理器（打开并聚焦文件树） |
| r | 最近文件 |
| c | 编辑配置 |
| l | 插件管理 |
| q | 退出 |


## 快速跳转

普通模式按 `Space g l`，在顶部居中的单行浮窗输入正整数行号（例如 `15`），编辑区实时预览该行；Enter 确认，Esc 取消并恢复跳转前的光标和滚动位置。超出文件范围时跳至文件末尾。Which-key 中归入「跳转」分组。

已实现的模糊文件搜索暂不绑定快捷键，Ctrl+P 恢复 Neovim 原生行为。搜索优先使用 fd/rg；两者都未安装时，Git 项目使用 Git 文件列表，普通目录使用 Neovim 原生遍历（默认跳过隐藏文件）。不调用 Windows 系统 find.exe。

## 面板布局

开启左侧资源管理器时，顶部为其保留等宽标题区域，文件标签与中央编辑区对齐；底部统一使用全局状态栏。顶部仅显示编辑文件标签（真正新建的未命名缓冲区仍显示），命令历史、辅助栏和跳转浮窗不进入标签栏。顶部右侧三个图标可点击，分别切换左侧边栏、底部栏、右侧边栏。开启时使用主题强调色，关闭时为灰色。普通模式按空格进入 Which-key：

| 按键 | 功能 |
| --- | --- |
| Space p | 面板分组 |
| Space p l | 左侧边栏 |
| Space p r | 右侧边栏 |
| Space p d | 底部栏 |

再次点击或使用快捷键即可关闭对应区域；左侧为文件资源管理器，右侧及底部仍为布局占位。 左右侧栏保留宽度，底部栏保留高度。关闭最后一个普通编辑窗口时，辅助面板一并关闭；未保存内容仍由 Neovim 检查，并在退出被拒后恢复面板。

## 文件资源管理器

左侧栏使用已有的 Snacks.explorer，不新增插件。按 Space e 打开并聚焦文件树，Space p l 或顶部左侧栏图标切换开关；优先显示当前文件所在 Git 项目根目录。文件在编辑区打开，目录树支持实时监控和 Git 状态。侧栏仅显示文件树，不显示内置搜索框。默认显示隐藏文件和 Git 忽略文件（不改变其他搜索器的过滤规则）；Which-key 中 H/I 带实际显示状态的切换图标。

| 按键 | 功能 |
| --- | --- |
| Enter / l / 双击 | 打开文件或展开目录 |
| h / Backspace | 折叠目录 / 上一级 |
| a / r / d | 新建 / 重命名 / 删除（确认后执行） |
| c / m | 复制 / 移动 |
| Tab | 选择多个文件 |
| y / p | 复制路径 / 粘贴文件 |
| u / H / I | 刷新 / 切换隐藏文件 / 切换 Git 忽略文件 |
| q | 关闭资源管理器 |

焦点在文件树时，按 Space 打开 Which-key，局部操作优先于全局键位显示；支持 Space a/r/d/c/m/y/u/H/I/Z 对应原生文件树操作。粘贴使用 Space v（保留全局 Space p 面板分组）；Space / 搜索目录内容，Space q 关闭资源管理器。回到编辑区后这些局部键位自动消失；原生单键始终保留。

删除优先使用系统回收站（可用时），否则为永久删除，请核对确认提示。

## AI 工作台（Codex ACP）

运行 `:AIWorkspace` 打开/关闭基于 Snacks.win 和 Snacks.layout 的四区对话工作台；狭窄窗口重新打开时只显示对话和输入。AgentSDK.nvim 锁定 v0.2.2，首次使用时通过 Codex ACP 接入 ChatGPT 账号。Tab/Shift-Tab 切换区域；输入区 Ctrl-s（或普通模式 Enter）发送，Ctrl-c 停止；模型设置 l 先连接、m 选择账号提供的模型；会话区 n 新建对话。普通模式 q/Esc 关闭并终止当前连接，恢复编辑窗口。历史会话列表暂未接入。

在 PC4 已验证的版本为 Codex ACP 2.18.0 + Codex CLI 0.180.0。Windows x64 可在仓库根目录运行 & .\tools\install-codex-acp.ps1，将固定版本、校验通过的便携 Node 和 Codex ACP 安装到 Neovim 数据目录，不修改系统 PATH；其他系统可自行用 npm 安装 `@agentclientprotocol/codex-acp@2.18.0` 并确保可执行文件位于 PATH，或设置 `vim.g.personal_codex_acp_command` 为实际启动命令的字符串数组。未安装 ACP 时只提示，不自动下载。运行 `:AICodexLogin` 使用官方浏览器授权，认证目录位于 Neovim 数据目录 ai/codex-home，不复制桌面 Codex 凭据、不提交密钥。

默认只读模式，拒绝工具权限升级，不自动附加编辑缓冲区；Codex 仍具备读取文件的能力，不应在敏感项目中发送私密内容。打开界面不发送模型请求；只在用户发送后调用模型，会消耗 ChatGPT/Codex 额度。测试使用 AgentSDK 脚本适配器，不需要账号或网络。

## 路线图与测试

未来方向见 [ROADMAP.md](ROADMAP.md)。每次提交和 Pull Request 触发 [跨平台校验流水线](https://github.com/SevenDreamer/nvim/actions/workflows/validate.yml)。

在仓库目录运行 `nvim --headless -u NONE -l tests/pokemon_install.lua`，检查平台匹配和 SHA-256 校验逻辑。需要实际下载验证时，设置环境变量 NVIM_POKEMON_TEST_DOWNLOAD=1；测试使用独立临时目录。

## 许可证

本仓库的配置代码采用 MIT 许可证。第三方插件、工具与宝可梦图案归各自权利人所有，不随本仓库分发。
