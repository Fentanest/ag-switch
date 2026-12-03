#!/usr/bin/env bash
# ag-switch 제거 (키링에 저장된 계정은 'ag-switch remove 이름'으로 먼저 지우세요)
set -uo pipefail
systemctl --user disable --now ag-switch-watch ag-switch-keyring-guard.path 2>/dev/null
rm -f "$HOME/.config/systemd/user/ag-switch-watch.service" "$HOME/.local/bin/ag-switch" \
  "$HOME/.config/systemd/user/ag-switch-keyring-guard.path" "$HOME/.config/systemd/user/ag-switch-keyring-guard.service"
systemctl --user daemon-reload
echo "제거했습니다. 메타데이터 폴더(~/.local/share/ag-switch)는 직접 지우세요."
