# SevenDreamer · Neovim

一套从零开始、逐步扩展的精简 Neovim 配置。

## 特性

- lazy.nvim 插件管理，锁定插件版本。
- Snacks.dashboard 中文首页；随窗口宽高切换双栏、单栏与紧凑布局。
- 可选的随机宝可梦彩色字符图案。
- 保留原生 Neovim 编辑体验，不默认开启其他 Snacks 模块。

## 安装

需要 Neovim 0.13、Git。推荐安装 ripgrep 和 fd。

在 Windows，将仓库克隆到 %LOCALAPPDATA%\nvim；在 macOS / Linux，克隆到 ~/.config/nvim。若已经有配置，请先备份，不要覆盖现有文件。

首次启动 Neovim 会自动下载安装 lazy.nvim 和所需插件，输入 :Lazy 可管理插件。

### 可选：宝可梦首页

配置不会自动下载或执行未安装的外部程序。

Windows 用户可从 [pokemon-go-colorscripts v0.3.1](https://github.com/scottmckendry/pokemon-go-colorscripts/releases/tag/v0.3.1) 下载适合系统架构的官方 ZIP，校验发布页 SHA-256 后，将 pokemon-go-colorscripts.exe 放到 Neovim 数据目录下的 tools/pokemon-go-colorscripts-v0.3.1/。数据目录可通过 :echo stdpath("data") 查看。也可以安装该工具并加入 PATH。

macOS / Linux 用户可选择官网发布的对应平台程序并加入 PATH。没有安装该工具时，首页依旧正常工作。

## 首页快捷键

| 按键 | 功能 |
| --- | --- |
| n | 新建文件 |
| e | 浏览文件 |
| r | 最近文件 |
| c | 编辑配置 |
| l | 插件管理 |
| q | 退出 |

## 许可证

本仓库的配置代码采用 MIT 许可证。第三方插件、工具与宝可梦图案归各自权利人所有，不随本仓库分发。