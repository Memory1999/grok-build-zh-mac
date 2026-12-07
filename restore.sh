#!/usr/bin/env bash
# Grok Build 桌面端汉化还原（macOS）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="${GROK_BUILD_APP:-/Applications/Grok Build.app}"
USER_DATA="${CURSOR_USER_DATA_DIR:-$HOME/Library/Application Support/Cursor}"
TOOL_DIR="${ZH_TOOL_DIR:-$SCRIPT_DIR/.vendor/cursor-localization-zh}"

log()  { printf '\033[0;36m[信息]\033[0m %s\n' "$*"; }
ok()   { printf '\033[0;32m[完成]\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m[注意]\033[0m %s\n' "$*"; }
err()  { printf '\033[0;31m[错误]\033[0m %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || err "本脚本仅支持 macOS"
[[ -d "$TOOL_DIR" ]] || err "未找到社区工具：$TOOL_DIR（请先运行 install.sh）"

log "正在退出 Grok Build..."
if pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1; then
  PID=$(pgrep -f "^$APP/Contents/MacOS/" | head -1)
  kill -TERM "$PID" 2>/dev/null || true
  for _ in $(seq 1 10); do
    pgrep -f "$APP/Contents/MacOS/" >/dev/null 2>&1 || break
    sleep 1
  done
fi
ok "应用已退出"

PYTHON=""
for p in python3 python; do
  if command -v "$p" >/dev/null && "$p" --version 2>/dev/null | grep -qE 'Python 3\.[89]|Python 3\.1[0-9]'; then
    PYTHON="$p"; break
  fi
done
[[ -n "$PYTHON" ]] || err "需要 Python 3.8+"

log "调用社区工具还原..."
cd "$TOOL_DIR"
CURSOR_INSTALL_DIR="$APP" \
CURSOR_USER_DATA_DIR="$USER_DATA" \
"$PYTHON" Cursor_Localization_Tool.py --restore 2>&1 | tail -20

# 询问是否一并还原语言设置
printf '是否将界面语言一并恢复为英文？[y/N] '
read -r answer || true
if [[ "${answer,,}" == "y" ]]; then
  printf '{\n    "locale": "en"\n}\n' > "$USER_DATA/User/locale.json"
  ARGV="$HOME/.cursor/argv.json"
  if [[ -f "$ARGV" ]]; then
    "$PYTHON" - "$ARGV" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
s = s.replace('"locale": "zh-cn"', '"locale": "en"')
open(p, 'w', encoding='utf-8').write(s)
PY
  fi
  ok "界面语言已恢复为英文"
else
  warn "保留官方中文语言包（菜单/通用设置仍为中文）"
fi

ok "还原完成，请重新启动 Grok Build"
