#!/usr/bin/env bash
# Grok Build 桌面端一键汉化（macOS）
# 自动检测应用、安装官方中文语言包、调用社区深度汉化脚本
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="${GROK_BUILD_APP:-/Applications/Grok Build.app}"
USER_DATA="${CURSOR_USER_DATA_DIR:-$HOME/Library/Application Support/Cursor}"
UPSTREAM_REPO="${ZH_TOOL_REPO:-https://github.com/vibepm666/cursor-localization-zh.git}"
TOOL_DIR="${ZH_TOOL_DIR:-$SCRIPT_DIR/.vendor/cursor-localization-zh}"
BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/backups/$(date +%Y%m%d-%H%M%S)}"

log()  { printf '\033[0;36m[信息]\033[0m %s\n' "$*"; }
ok()   { printf '\033[0;32m[完成]\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m[注意]\033[0m %s\n' "$*"; }
err()  { printf '\033[0;31m[错误]\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- 1. 环境检查 ----------
[[ "$(uname -s)" == "Darwin" ]] || err "本脚本仅支持 macOS"
[[ -d "$APP" ]] || err "未找到应用：$APP\n可用 GROK_BUILD_APP 指定路径"

CLI="$APP/Contents/Resources/app/bin/grok-build"
[[ -x "$CLI" ]] || CLI="$APP/Contents/Resources/app/bin/cursor"
[[ -x "$CLI" ]] || err "未找到应用 CLI：$APP/Contents/Resources/app/bin/"

command -v git >/dev/null || err "需要 git，请先安装"
PYTHON=""
for p in python3 python; do
  if command -v "$p" >/dev/null && "$p" --version 2>/dev/null | grep -qE 'Python 3\.[89]|Python 3\.1[0-9]'; then
    PYTHON="$p"; break
  fi
done
[[ -n "$PYTHON" ]] || err "需要 Python 3.8+"

VERSION=$(plutil -p "$APP/Contents/Info.plist" 2>/dev/null | grep CFBundleShortVersionString | sed 's/.*=> "\(.*\)".*/\1/')
log "应用：$APP"
log "版本：${VERSION:-未知}"
log "数据目录：$USER_DATA"

# ---------- 2. 完全退出应用 ----------
log "正在退出 Grok Build..."
if pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1; then
  PID=$(pgrep -f "^$APP/Contents/MacOS/" | head -1)
  kill -TERM "$PID" 2>/dev/null || true
  for _ in $(seq 1 10); do
    pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1 || break
    sleep 1
  done
  pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1 && err "应用仍在运行，请手动退出后重试"
fi
ok "应用已退出"

# ---------- 3. 备份关键文件 ----------
log "备份关键文件到 $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"
APP_RES="$APP/Contents/Resources/app"
for f in "package.json" \
         "out/vs/code/electron-sandbox/workbench/workbench.html" \
         "out/vs/code/electron-sandbox/workbench/workbench.js" \
         "out/vs/workbench/workbench.desktop.main.js" \
         "out/vs/workbench/workbench.glass.main.js" \
         "out/main.js"; do
  if [[ -f "$APP_RES/$f" ]]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$f")"
    cp -p "$APP_RES/$f" "$BACKUP_DIR/$f"
  fi
done
ok "备份完成"

# ---------- 4. 安装官方中文语言包 ----------
log "安装官方简体中文语言包..."
if "$CLI" --list-extensions 2>/dev/null | grep -qi 'ms-ceintl.vscode-language-pack-zh-hans'; then
  ok "语言包已安装，跳过"
else
  "$CLI" --install-extension MS-CEINTL.vscode-language-pack-zh-hans --force 2>&1 | tail -5
  ok "语言包安装完成"
fi

# ---------- 5. 写入 locale 配置 ----------
mkdir -p "$USER_DATA/User"
printf '{\n    "locale": "zh-cn"\n}\n' > "$USER_DATA/User/locale.json"
ARGV="$HOME/.cursor/argv.json"
if [[ -f "$ARGV" ]]; then
  if ! grep -q '"locale"' "$ARGV"; then
    "$PYTHON" - "$ARGV" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
i = s.find('{')
s = s[:i+1] + '\n\t"locale": "zh-cn",' + s[i+1:]
open(p, 'w', encoding='utf-8').write(s)
PY
    ok "已在 argv.json 写入 locale"
  else
    ok "argv.json 已有 locale 配置"
  fi
else
  printf '{\n\t"locale": "zh-cn"\n}\n' > "$ARGV"
  ok "已创建 argv.json"
fi

# ---------- 6. 准备社区汉化工具 ----------
if [[ ! -d "$TOOL_DIR/.git" ]]; then
  log "拉取社区汉化工具..."
  git clone --depth 1 "$UPSTREAM_REPO" "$TOOL_DIR"
else
  log "更新社区汉化工具..."
  git -C "$TOOL_DIR" pull --ff-only 2>/dev/null || warn "更新失败，使用现有版本"
fi
[[ -f "$TOOL_DIR/Cursor_Localization_Tool.py" ]] || err "社区工具不完整：$TOOL_DIR"

# ---------- 7. 执行深度汉化 ----------
log "执行深度汉化（词典注入 + bundle 替换）..."
cd "$TOOL_DIR"
CURSOR_INSTALL_DIR="$APP" \
CURSOR_USER_DATA_DIR="$USER_DATA" \
"$PYTHON" Cursor_Localization_Tool.py 2>&1 | tail -30

ok "汉化完成！请重新启动 Grok Build"
log "还原命令：$SCRIPT_DIR/restore.sh"
log "手动备份位于：$BACKUP_DIR"
