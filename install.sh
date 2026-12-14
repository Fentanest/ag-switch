#!/usr/bin/env bash
# ag-switch 설치: 명령어 연결 + (선택) 백그라운드 감시 서비스 등록
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$HOME/.local/bin"
chmod +x "$DIR/ag-switch"
ln -sf "$DIR/ag-switch" "$HOME/.local/bin/ag-switch"

if [ "$(uname)" = "Darwin" ]; then
  # macOS: Keychain은 기본 도구(/usr/bin/security), 감시는 launchd 에이전트
  command -v python3 >/dev/null || { echo "python3가 필요합니다: xcode-select --install"; exit 1; }
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *)
    echo "참고: ~/.local/bin이 PATH에 없습니다. ~/.zshrc에 추가하세요: export PATH=\"\$HOME/.local/bin:\$PATH\"";;
  esac
  echo "설치 완료: ag-switch 명령을 쓸 수 있습니다."
  echo "계정 등록이 끝나면 감시를 켜세요: ag-switch service on"
  echo "(선택) agy가 갑자기 로그인을 요구하는 문제 대비: ag-switch guard on"
  exit 0
fi

python3 -c 'import gi; gi.require_version("Secret", "1")' 2>/dev/null || {
  echo "필요한 패키지가 없습니다: sudo apt install python3-gi gir1.2-secret-1"; exit 1; }
command -v notify-send >/dev/null || echo "참고: 알림을 쓰려면 sudo apt install libnotify-bin"

mkdir -p "$HOME/.config/systemd/user"
cp "$DIR/systemd/ag-switch-watch.service" "$DIR/systemd/ag-switch-keyring-guard.path" \
   "$DIR/systemd/ag-switch-keyring-guard.service" "$HOME/.config/systemd/user/"
systemctl --user daemon-reload

echo "설치 완료: ag-switch 명령을 쓸 수 있습니다."
echo "계정 등록이 끝나면 감시를 켜세요: ag-switch service on"
echo "(선택) agy가 갑자기 로그인을 요구하는 문제 대비: ag-switch guard on"
