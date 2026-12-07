# Grok Build 桌面端汉化（macOS）

一键把 Grok Build 桌面端（Cursor 内核）汉化为简体中文。解决官方设置只能汉化「底座」、专有界面仍为英文的问题。

## 原理

Grok Build 桌面端本质是 Cursor 换皮应用（VS Code 内核），界面分两层：

| 层次 | 官方语言包 | 本工具 |
|------|-----------|--------|
| 菜单栏、命令面板、通用设置 | ✅ 覆盖 | ✅ 自动安装 |
| 侧边栏、Agent、专有设置页、插件市场 | ❌ 写死在 JS bundle | ✅ 社区脚本注入 |

工具做三件事：

1. 安装官方 `MS-CEINTL.vscode-language-pack-zh-hans` 并配置 `zh-cn`
2. 自动备份应用关键文件
3. 拉取并运行 [vibepm666/cursor-localization-zh](https://github.com/vibepm666/cursor-localization-zh)，注入运行时词典并替换 bundle 字面量

## 使用

### 一键汉化

```bash
git clone https://github.com/Memory1999/grok-build-zh-mac.git
cd grok-build-zh-mac
chmod +x install.sh restore.sh
./install.sh
```

完成后重新启动 Grok Build。全程约 1–2 分钟，需要网络（拉取语言包和社区工具）。

### 还原

```bash
./restore.sh
```

脚本会调用社区工具的还原功能，并询问是否把界面语言一并恢复为英文。

### 自定义路径

应用不在默认位置时：

```bash
GROK_BUILD_APP="/Applications/Grok Build Beta.app" ./install.sh
```

其他可选环境变量：

| 变量 | 用途 | 默认值 |
|------|------|--------|
| `GROK_BUILD_APP` | 应用路径 | `/Applications/Grok Build.app` |
| `CURSOR_USER_DATA_DIR` | 用户数据目录 | `~/Library/Application Support/Cursor` |
| `ZH_TOOL_DIR` | 社区工具目录 | `./.vendor/cursor-localization-zh` |
| `ZH_TOOL_REPO` | 社区工具仓库地址 | 官方仓库 |
| `BACKUP_DIR` | 备份目录 | `./backups/<时间戳>` |

## 环境要求

- macOS
- Python 3.8+
- Git
- Grok Build 桌面端（本文实测版本 3.33.23 / VS Code 1.147.0）

## 验证效果

汉化后应看到：

- 菜单栏：文件 / 编辑 / 查看 / 窗口 / 帮助
- 侧边栏：新对话 / 自动化 / 自定义 / 项目 / 仓库 / 开始使用 / 连接 Slack

少量动态文案（如 `Tasks`、`Send follow-up` 占位符）可能仍为英文，属社区词典未覆盖，不影响使用。

## 备份与安全

- `install.sh` 会在修改前备份 `workbench.html`、`workbench.js`、`package.json`、`main.js` 等文件到 `backups/<时间戳>/`
- 修改应用包内文件会破坏代码签名，实测仍可正常启动；若 macOS 拦截，请在「系统设置 → 隐私与安全性」中允许打开
- 应用更新会覆盖注入文件，重新运行 `./install.sh` 即可

## 目录结构

```
grok-build-zh-mac/
├── install.sh    # 一键汉化
├── restore.sh    # 一键还原
├── .gitignore    # 忽略 .vendor/ 和 backups/
└── .vendor/      # 社区工具（首次运行自动拉取）
```

## 常见问题

**Q：脚本报「应用仍在运行」**
A：手动退出 Grok Build（Cmd+Q），或在终端执行 `pkill -f "Grok Build.app/Contents/MacOS/"` 后重试。

**Q：顶部菜单仍是英文**
A：确认 `~/.cursor/argv.json` 含 `"locale": "zh-cn"`，然后用 `Cmd+Shift+P` → `Configure Display Language` → 选中文(简体)，完全重启。

**Q：更新应用后中文消失**
A：正常，重跑 `./install.sh`。

**Q：和命令行 grok-zh 冲突吗**
A：不冲突。命令行版走 `~/.grok`，桌面端走 `~/.cursor`，数据目录独立。

## 致谢

- [vibepm666/cursor-localization-zh](https://github.com/vibepm666/cursor-localization-zh) — 核心汉化引擎
- [MS-CEINTL/vscode-loc](https://github.com/Microsoft/vscode-loc) — 官方中文语言包

## 许可

MIT License
