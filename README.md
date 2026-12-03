# ag-switch

여러 개의 Antigravity 계정을 **로그아웃·로그인 없이 명령어 한 줄로 바꿔 쓰는** 리눅스용 도구입니다.
남은 한도(5시간·주간)를 주기적으로 확인하다가 거의 다 쓰면 알림을 띄우고, 버튼을 누르면 다음 계정으로 바꿉니다.

- 대상: Antigravity **데스크톱 앱**과 **`agy` CLI** (두 프로그램은 로그인 정보를 함께 쓰므로 한 번에 바뀝니다)
- IDE(`antigravity-ide`)는 대상이 아닙니다
- 모든 로그인 정보는 **내 PC의 시스템 키링 안에만** 저장되고, 외부 서버나 프록시를 쓰지 않습니다

> Google과 무관한 비공식 도구입니다. 본인이 정당하게 가진 계정끼리 전환하는 용도로만 쓰세요.
> Antigravity 업데이트로 로그인 저장 방식이 바뀌면 동작하지 않을 수 있습니다.

## 어떻게 동작하나요?

Antigravity는 로그인하면 시스템 키링(GNOME Keyring 등)에 **"로그인 항목" 하나**를 만듭니다.
데스크톱 앱과 `agy`는 둘 다 이 항목을 읽어서 "지금 누구로 로그인했는지"를 판단합니다.

```
            시스템 키링
 ┌─────────────────────────────────────┐
 │  [로그인 항목]  ← 앱과 agy가 읽는 곳   │
 │                                     │
 │  [ag-switch 보관함]                  │
 │    울트라  (계정 A의 로그인 정보 사본) │
 │    폴드1   (계정 B의 로그인 정보 사본) │
 │    폴드2   (계정 C의 로그인 정보 사본) │
 └─────────────────────────────────────┘
```

- **저장(`save`)**: 지금 로그인 항목을 복사해서 보관함에 이름을 붙여 넣어 둡니다.
- **전환(`use`/`next`)**: 실행 중인 앱과 `agy`를 끈 뒤, 보관함의 사본을 로그인 항목 자리에 덮어씁니다.
  다음에 앱이나 `agy`를 켜면 그 계정으로 로그인된 상태가 됩니다.

게임 세이브 파일을 슬롯별로 저장해 두고 불러오는 것과 같은 원리입니다.
계정마다 **처음 한 번만** 실제로 로그인하면, 그다음부터는 다시 로그인할 필요가 없습니다.

## 설치

```bash
sudo apt install python3-gi gir1.2-secret-1 libnotify-bin   # 대부분 이미 설치돼 있음
git clone https://github.com/Fentanest/ag-switch.git
cd ag-switch
./install.sh
```

`~/.local/bin/ag-switch` 명령이 생기고, 감시 서비스 파일이 등록됩니다(아직 켜지지는 않음).

## 처음 설정: 계정 등록

계정마다 한 번씩 로그인해서 저장합니다. 예: 계정 3개

```bash
# 1) 지금 로그인된 계정을 저장
ag-switch save 울트라

# 2) 이 PC의 로그인 정보만 지움 (저장한 사본은 그대로)
ag-switch clear
#    → 데스크톱 앱이나 agy를 켜서 두 번째 계정으로 로그인
ag-switch save 폴드1

# 3) 세 번째 계정도 같은 방법으로
ag-switch clear
#    → 세 번째 계정으로 로그인
ag-switch save 폴드2

# 4) 확인
ag-switch list
```

> **계정을 바꿀 때 앱의 "로그아웃" 버튼은 쓰지 마세요.** 로그아웃이 서버 쪽 로그인까지 끊으면
> 저장해 둔 사본도 못 쓰게 될 수 있습니다. 대신 `ag-switch clear`를 쓰세요(이 PC에서만 지웁니다).

## 사용법

| 명령 | 하는 일 |
|---|---|
| `ag-switch list` | 저장된 계정 목록 (`*` = 지금 로그인된 계정) |
| `ag-switch usage` | 지금 계정의 남은 한도와 리셋 시각 |
| `ag-switch next` | 저장한 순서대로 다음 계정으로 전환 (`--dry-run`: 미리 보기) |
| `ag-switch use 이름` | 특정 계정으로 전환 |
| `ag-switch save 이름` | 지금 로그인된 계정을 저장(같은 이름이면 갱신) |
| `ag-switch clear` | 이 PC의 로그인만 지움 (새 계정 등록용) |
| `ag-switch remove 이름` | 저장한 계정 삭제 |
| `ag-switch watch` | 한도를 주기적으로 확인하며 알림 (아래 참고) |

### 전환할 때 실행 중인 프로그램은?

`agy`는 시작할 때 한 번만 키링에서 계정을 읽고, 그 뒤로는 메모리의 토큰을 갱신하면서 키링에 다시 써 넣습니다.
그래서 켜 둔 채로 계정만 바꾸면 이전 계정으로 계속 돌다가 키링을 되돌려 버립니다. 그래서 이렇게 처리합니다.

| 실행 중인 것 | 전환할 때 |
|---|---|
| 데스크톱 앱 | 종료 → 전환 → 자동으로 다시 실행 |
| 터미널에서 직접 띄운 `agy` | 종료 (`agy -c`로 대화 이어가기) |
| [Paseo](https://paseo.sh) 에이전트(Antigravity) | **종료하지 않음.** 대화는 유지하고 프로세스만 `paseo agent reload`로 재시작. 대기 중이면 바로, 작업 중이면 그 작업이 끝난 뒤 |

Paseo 에이전트 재시작은 백그라운드에서 진행되고(`~/.local/share/ag-switch/follow.log`),
그동안 이전 계정 프로세스가 키링을 되돌리면 다시 고쳐 놓습니다.

무엇을 하게 될지 미리 보려면:

```bash
ag-switch next --dry-run
```

## 자동 감시 (한도 알림 → 버튼으로 전환)

```bash
systemctl --user enable --now ag-switch-watch
```

10분마다 `agy usage`로 남은 한도를 확인하고, 어떤 한도든 **5% 이하**가 되면 알림을 띄웁니다.
알림의 **[다음 계정으로 전환]** 버튼을 누르면 `ag-switch next`가 실행됩니다.

### 왜 systemctl을 쓰나요?

감시는 "계속 켜져 있어야 하는 프로그램"입니다. 터미널에서 `ag-switch watch`를 직접 실행해도 똑같이 동작하지만,
그 터미널을 닫으면 감시도 꺼지고 재부팅하면 다시 켜야 합니다.
`systemctl --user`는 리눅스가 이런 프로그램을 **백그라운드에서 대신 돌려주고, 로그인할 때 자동으로 켜 주는** 기능입니다.
관리자 권한(sudo)은 필요 없습니다.

```bash
systemctl --user status ag-switch-watch     # 상태 보기
journalctl --user -u ag-switch-watch -f     # 로그 보기
systemctl --user disable --now ag-switch-watch   # 끄기
```

### 감시 옵션 바꾸기

`~/.config/systemd/user/ag-switch-watch.service`의 `ExecStart=` 줄 끝에 옵션을 붙인 뒤
`systemctl --user daemon-reload && systemctl --user restart ag-switch-watch`.

| 옵션 | 뜻 | 기본값 |
|---|---|---|
| `--interval 분` | 확인 간격 | 10 |
| `--threshold 퍼센트` | 이 값 이하이면 알림 | 5 |
| `--only Claude` | 특정 분류만 감시 (여러 번 지정 가능) | 전체 |
| `--auto` | 버튼 없이 바로 전환 | 끔 |

## 저장 위치

| 내용 | 위치 |
|---|---|
| 계정별 로그인 정보 사본 | 시스템 키링 (`ag-switch: Antigravity account '이름'` 항목) |
| 계정 이름·이메일·저장 순서 (비밀값 없음) | `~/.local/share/ag-switch/accounts.json` |

`seahorse`(암호와 키) 앱에서 키링 항목을 직접 확인하거나 지울 수 있습니다.

## 문제 해결

- **저장해 둔 계정으로 바꿨는데 로그인하라고 나옴**: 그 계정의 로그인이 서버에서 만료된 것입니다.
  다시 로그인한 뒤 `ag-switch save 이름`으로 덮어쓰세요.
- **`agy`나 앱이 다른 경로에 설치됨**: 환경변수 `AG_SWITCH_AGY`, `AG_SWITCH_APP`로 실행 파일 경로를 지정하세요.
- **전환 중 "종료되지 않은 프로세스" 오류**: 해당 프로그램을 직접 종료한 뒤 다시 시도하세요.

## 제거

```bash
ag-switch remove 울트라   # 저장한 계정마다
./uninstall.sh
```

## 라이선스

MIT
