#!/usr/bin/env bash
# ag-switch 제거 (키링에 저장된 계정은 'ag-switch remove 이름'으로 먼저 지우세요)
set -uo pipefail
if [ "$(uname)" = "Darwin" ]; then
  for l in com.ag-switch.watch com.ag-switch.keyring-guard; do
    launchctl bootout "gui/$(id -u)/$l" 2>/dev/null
    rm -f "$HOME/Library/LaunchAgents/$l.plist"
  done
  rm -f "$HOME/.local/bin/ag-switch"
  echo "제거했습니다. 메타데이터 폴더(~/.local/share/ag-switch)와 기록(~/Library/Logs/ag-switch)은 직접 지우세요."
  exit 0
fi
systemctl --user disable --now ag-switch-watch ag-switch-keyring-guard.path 2>/dev/null
rm -f "$HOME/.config/systemd/user/ag-switch-watch.service" "$HOME/.local/bin/ag-switch" \
  "$HOME/.config/systemd/user/ag-switch-keyring-guard.path" "$HOME/.config/systemd/user/ag-switch-keyring-guard.service"
systemctl --user daemon-reload
echo "제거했습니다. 메타데이터 폴더(~/.local/share/ag-switch)는 직접 지우세요."
