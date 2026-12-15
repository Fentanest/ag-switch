# ag-switch

여러 개의 Antigravity 계정을 **로그아웃·로그인 없이 명령어 한 줄로 바꿔 쓰는** 도구입니다. **리눅스와 macOS**에서 동작합니다.
남은 한도(5시간·주간)를 10분마다 확인하다가 거의 다 쓰면 **다음 계정으로 자동으로 바꿉니다.**

- 대상: Antigravity **데스크톱 앱**과 **`agy` CLI**. 두 프로그램은 로그인 정보를 함께 쓰기 때문에 한 번에 바뀝니다.
- IDE(`antigravity-ide`)는 대상이 아닙니다.
- 지원 환경: **리눅스** 데스크톱(GNOME 키링 + systemd), **macOS**(로그인 Keychain + launchd).
  두 환경 모두 같은 명령을 씁니다. 차이는 [macOS에서 쓰기](#macos에서-쓰기)를 보세요.
- 로그인 정보는 **내 PC의 시스템 키링(macOS는 Keychain) 안에만** 저장됩니다. 외부 서버나 프록시를 쓰지 않습니다.
- Paseo로 띄운 Antigravity 에이전트는 **대화를 유지한 채** 새 계정으로 재시작합니다.

> Google과 무관한 비공식 도구입니다. **본인이 정당하게 가진 계정끼리** 전환하는 용도로만 쓰세요.
> Antigravity 업데이트로 로그인 저장 방식이 바뀌면 동작하지 않을 수 있습니다.

## 목차

1. [어떻게 동작하나요?](#어떻게-동작하나요)
2. [설치](#설치)
   - [macOS에서 쓰기](#macos에서-쓰기)
3. [처음 설정: 계정 등록](#처음-설정-계정-등록)
4. [지금 상태 보기](#지금-상태-보기-ag-switch-status)
5. [사용량 조회](#사용량-조회)
6. [계정 전환](#계정-전환)
7. [자동 감시](#자동-감시)
8. [로그인 만료 대비](#로그인-만료-대비)
9. [agy가 갑자기 로그인을 요구할 때 (guard)](#agy가-갑자기-로그인을-요구할-때-guard)
10. [명령어 전체 목록](#명령어-전체-목록)
11. [저장 위치](#저장-위치)
12. [문제 해결](#문제-해결)
13. [제거](#제거)

## 어떻게 동작하나요?

Antigravity는 로그인하면 시스템 키링(리눅스는 GNOME Keyring 등, macOS는 로그인 Keychain)에
**"로그인 항목" 하나**를 만듭니다.
데스크톱 앱과 `agy`는 둘 다 이 항목을 읽어서 "지금 누구로 로그인했는지"를 판단합니다.

```
                  시스템 키링
 ┌──────────────────────────────────────────┐
 │  [로그인 항목]  ← 앱과 agy가 읽는 곳        │
 │                                          │
 │  [ag-switch 보관함]                       │
 │    울트라  (계정 A의 로그인 정보 사본)      │
 │    폴드1   (계정 B의 로그인 정보 사본)      │
 │    폴드2   (계정 C의 로그인 정보 사본)      │
 └──────────────────────────────────────────┘
```

- **저장(`save`)**: 지금 로그인 항목을 복사해서 보관함에 이름을 붙여 넣어 둡니다.
- **전환(`use`/`next`)**: 보관함의 사본을 로그인 항목 자리에 덮어씁니다.
  그다음에 앱이나 `agy`를 켜면 그 계정으로 로그인된 상태가 됩니다.

게임 세이브 파일을 슬롯별로 저장해 두고 불러오는 것과 같은 원리입니다.
계정마다 **처음 한 번만** 실제로 로그인하면, 그다음부터는 다시 로그인할 필요가 없습니다.

## 설치

### 1. 필요한 것

- Antigravity 데스크톱 앱 또는 `agy` CLI (한 번 이상 로그인해 본 상태)
- **리눅스**: 데스크톱 환경(GNOME, Cinnamon 등 시스템 키링이 있는 환경), Python 3와 키링·알림 패키지.
  대부분 이미 설치돼 있지만, 없으면:

  ```bash
  sudo apt install python3-gi gir1.2-secret-1 libnotify-bin
  ```

- **macOS**: 기본 `python3`만 있으면 됩니다(없으면 `xcode-select --install`). 추가 패키지는 없습니다.

### 2. 내려받고 설치

```bash
git clone https://github.com/Fentanest/ag-switch.git
cd ag-switch
./install.sh
```

`install.sh`는 운영체제를 알아서 구분하고, 두 가지만 합니다.

- `~/.local/bin/ag-switch` 명령을 만듭니다 (이 폴더의 파일을 가리키는 링크라서 `git pull`하면 바로 최신이 됩니다).
- 리눅스: 자동 감시 서비스 파일을 `~/.config/systemd/user/`에 복사합니다 (아직 켜지지는 않습니다).
  macOS: 따로 복사하는 파일은 없습니다. `ag-switch service on`을 처음 실행할 때 launchd 설정 파일을 만듭니다.

### 3. 설치 확인

```bash
ag-switch list
```

```
저장된 계정이 없습니다. 'ag-switch save 이름'으로 추가하세요.

현재 로그인: a@example.com (저장 안 됨)
```

`command not found`가 나오면 `~/.local/bin`이 PATH에 없는 것입니다. 터미널을 새로 열거나
`~/.bashrc`(macOS는 `~/.zshrc`)에 `export PATH="$HOME/.local/bin:$PATH"`를 추가하세요.

## macOS에서 쓰기

설치와 사용법은 리눅스와 같습니다(`git clone` 후 `./install.sh`, 명령도 모두 같음).
내부에서 쓰는 장치만 다릅니다.

| | 리눅스 | macOS |
|---|---|---|
| 로그인 정보 위치 | GNOME 키링 `gemini` / `antigravity` | 로그인 Keychain `gemini` / `antigravity-unified` (없으면 `antigravity`) |
| 계정 사본 | 키링 `ag-switch: Antigravity account '이름'` | Keychain 서비스 `ag-switch`, 계정 `이름` |
| 자동 감시·guard | systemd 유저 서비스 | launchd 에이전트 (`~/Library/LaunchAgents/com.ag-switch.*.plist`) |
| 감시 기록 | `journalctl --user -u ag-switch-watch` | `~/Library/Logs/ag-switch/watch.log` |
| 알림 | `notify-send` | macOS 알림 / 버튼이 필요하면 대화상자 |
| 앱 경로 | `/opt/Antigravity/antigravity` | `/Applications/Antigravity.app` (`AG_SWITCH_APP`로 변경) |

- 감시 켜기/끄기는 두 운영체제 모두 `ag-switch service on|off|restart`로 합니다.
- **맥 화면의 터미널에서 실행하세요.** SSH로 접속한 터미널에서는 Keychain이 잠겨 있어 읽고 쓸 수 없습니다.
  (agy도 SSH 접속에서는 Keychain 대신 파일에 로그인을 저장합니다.)
- agy는 `/usr/bin/security`로 Keychain을 쓰고, ag-switch도 같은 도구를 쓰므로 권한 창이 뜨지 않는 것이 정상입니다.
  뜬다면 "항상 허용"을 누르세요. (agy 1.5.30, 맥 화면의 터미널과 launchd 감시 양쪽에서
  읽기·쓰기 모두 권한 창 없이 되는 것을 확인했습니다.)
- 확인한 범위: 계정 등록(`login`)·전환(`use`)·한도 조회(`usage --all`)·자동 감시·guard·알림·버튼 대화상자는
  macOS + agy 1.5.30으로 확인했습니다. 데스크톱 앱(Antigravity.app) 종료·재실행과 Paseo 에이전트 재시작은
  macOS에서 아직 확인하지 못했습니다(리눅스에서는 확인됨).
- 격리 로그인(`login`)에서 macOS agy는 새 토큰을 `antigravity-oauth-token-unified` 파일에 씁니다.
  ag-switch가 알아서 그 파일을 먼저 읽으므로 신경 쓸 것은 없습니다.
- 알림은 `osascript`가 보내므로 알림 센터에 "스크립트 편집기" 이름으로 뜹니다. 안 보이면
  시스템 설정 → 알림에서 스크립트 편집기의 알림을 허용하세요.
- Keychain에 값을 쓸 때 값이 아주 잠깐 `security` 명령의 인자로 넘어갑니다(`security -i`는 긴 값을 잘라서 못 씀).

## 처음 설정: 계정 등록

### 방법 1 (권장): `ag-switch login`

```bash
ag-switch save 울트라       # 1) 지금 로그인된 계정을 저장
ag-switch login 폴드1       # 2) 두 번째 계정 로그인 + 저장
ag-switch login 폴드2       # 3) 세 번째 계정도
ag-switch list             # 4) 확인
```

`login`은 **격리된 임시 폴더에서 `agy`를 따로 실행해** 로그인합니다.
지금 쓰는 계정, 실제 키링, 실행 중인 `agy`와 Paseo 에이전트는 그대로입니다.

1. `agy` 화면이 뜨면 안내에 따라 로그인합니다 (브라우저가 열립니다).
2. 로그인이 끝나 입력창이 보이면 `/exit`를 입력해 빠져나옵니다.
3. `저장했습니다: 폴드1 (b@example.com)`이 나오면 끝입니다.

### 방법 2: `clear` 후 앱에서 로그인

데스크톱 앱 화면에서 로그인하고 싶으면:

```bash
ag-switch save 울트라
ag-switch clear            # 이 PC의 로그인 정보만 지움 (저장한 사본은 그대로)
#   → 데스크톱 앱이나 agy를 켜서 두 번째 계정으로 로그인
ag-switch save 폴드1
```

`clear`는 실행 중인 데스크톱 앱과 터미널 `agy`를 종료할지 묻습니다. Paseo 에이전트는 건드리지 않습니다.

### 결과

```
* 1. 울트라       a@example.com  (저장 2026-12-03 20:53)
  2. 폴드1        b@example.com  (저장 2026-12-03 20:54)
  3. 폴드2        c@example.com  (저장 2026-12-03 20:55)
```

`*`는 지금 로그인된 계정, 숫자는 전환 순서입니다. 처음에는 저장한 순서이고, 바꿀 수 있습니다.

### 전환 순서 바꾸기: `ag-switch order`

`next`와 자동 전환은 이 순서대로 다음 계정으로 넘어갑니다(마지막 다음은 처음).
`ag-switch order`를 실행하면 BIOS 부팅 순서 화면처럼 바꿀 수 있습니다.

```
  ag-switch 전환 순서
  위에서부터 차례로 전환합니다 (마지막 다음은 처음으로)

    1. 울트라      a@example.com                   * 현재
 ▶  2. 폴드1       b@example.com
    3. 폴드2       c@example.com                   ⚠ 로그인 만료

  ↑↓  선택        +/-  위/아래로 옮기기     Space  집어서 옮기기
  1~9  그 자리로 보내기
  F10/s  저장하고 끝내기      Esc/q  저장 안 하고 끝내기
```

| 키 | 하는 일 |
|---|---|
| `↑` `↓` | 계정 고르기 |
| `+` / `-` (또는 `F5`/`F6`, `Shift+↑↓`) | 고른 계정을 한 칸 위/아래로 |
| `Space` | 집기 → `↑↓`로 끌고 다니다가 `Space`(또는 `Enter`)로 내려놓기 |
| `1`~`9` | 고른 계정을 그 번호 자리로 |
| `F10`, `s`, `Enter` | 저장하고 끝내기 |
| `Esc`, `q` | 저장 안 하고 끝내기 |

스크립트에서 쓰거나 화면 없이 바로 바꾸려면:

```bash
ag-switch order --show          # 순서만 보기
ag-switch order 폴드2 울트라    # 적은 순서대로 앞에 두고, 안 적은 계정(폴드1)은 원래 순서대로 뒤에
ag-switch move 폴드1 1          # 폴드1 하나만 1번째로 옮기기
```

자동 감시가 켜져 있어도 다시 시작할 필요 없이 다음 확인부터 새 순서를 따릅니다.

### 이름 바꾸기: `ag-switch rename 옛이름 새이름`

```bash
ag-switch rename 폴드1 업무용
```

다시 로그인할 필요가 없습니다. 키링에 있는 로그인 사본을 새 이름으로 옮기고,
전환 순서 자리, 한도 부족·로그인 만료 기록, 고정(hold) 상태도 그대로 새 이름으로 따라갑니다.

> **계정을 바꿀 때 앱의 "로그아웃" 버튼은 쓰지 마세요.** 로그아웃이 서버 쪽 로그인까지 끊으면
> 저장해 둔 사본도 못 쓰게 될 수 있습니다.

- 같은 계정을 다른 이름으로 두 번 저장할 수는 없습니다. 같은 이름으로 다시 `save`/`login`하면 덮어씁니다.
- `login 이름`으로 **다른 계정에** 로그인하면 저장하지 않고 알려 줍니다.

## 지금 상태 보기: `ag-switch status`

인자 없이 `ag-switch`만 쳐도 같습니다. 지금 어느 계정인지, 한도, 감시 상태, 계정별 로테이션 상태를 한눈에 보여 줍니다.

```
현재 계정: 폴드1 (b@example.com)
  Gemini Models            Weekly Limit Remaining        45%  리셋 12/10 12:20
  Gemini Models            Five Hour Limit Remaining     95%  리셋 12/04 03:20
  ...

자동 감시: 켜짐
마지막 전환: 2026-12-03 22:21 → 폴드1
전환 후 작업 진행 중: Paseo 에이전트 재시작 대기 / 키링 지키기 (기록: ~/.local/share/ag-switch/follow.log)

계정별 상태:
    울트라       한도 부족 (~12/04 01:24 리셋 예정)
  * 폴드1        사용 가능
    폴드2        ⚠ 로그인 만료 → ag-switch login 폴드2
```

- 고정 중이면 `📌 고정 중: ~까지` 줄이 나옵니다.
- `ag-switch status -q`는 한도 확인을 생략해서 바로 나옵니다.
- "계정별 상태"는 자동 감시가 기록해 둔 내용입니다. 실제 한도를 지금 다시 보려면 `usage --all`을 쓰세요.

## 사용량 조회

### 지금 계정만: `ag-switch usage`

```
계정: 울트라 (a@example.com)
  Gemini Models            Weekly Limit Remaining        59%  리셋 12/10 10:33
  Gemini Models            Five Hour Limit Remaining     39%  리셋 12/04 01:24
  Claude and GPT models    Weekly Limit Remaining        10%  리셋 12/03 22:55
  Claude and GPT models    Five Hour Limit Remaining    100%  리셋 -
```

- 숫자는 **남은** 한도입니다 (100% = 하나도 안 씀).
- 터미널에서는 **주간(Weekly) 한도는 청록색, 5시간(Five Hour) 한도는 자주색**으로 칠해서 구분합니다.
  남은 한도가 **0%**이면 그 숫자만 **빨간 굵은 글씨**로 표시합니다.
  색이 싫으면 `NO_COLOR=1`을 설정하세요. 파이프나 파일로 보낼 때는 자동으로 색을 뺍니다.
- `리셋`은 그 한도가 다시 채워지는 시각(내 PC 시간대)입니다. `-`는 아직 안 써서 리셋 예정이 없다는 뜻입니다.
- 내부적으로 `agy usage`를 실행해서 보기 좋게 정리한 것입니다.

### 저장한 계정 전부: `ag-switch usage --all`

```
* 울트라 (a@example.com)
  Gemini Models            Weekly Limit Remaining        59%  리셋 12/10 10:33
  Gemini Models            Five Hour Limit Remaining     39%  리셋 12/04 01:24
  ...
  폴드1 (b@example.com)
  Gemini Models            Weekly Limit Remaining        46%  리셋 12/10 12:20
  Gemini Models            Five Hour Limit Remaining      0%  리셋 12/03 22:20
  ...
  폴드2 (c@example.com)
  Gemini Models            Weekly Limit Remaining         0%  리셋 12/08 15:04
  ...
```

계정 수만큼 시간이 걸립니다 (계정당 5~10초).

#### 다른 계정의 한도는 어떻게 확인하나요? 실행 중인 agy에 영향은 없나요?

`agy usage`는 원래 키링에 들어 있는(= 지금 로그인된) 계정의 한도만 보여 줍니다.
다른 계정은 **실제 키링을 건드리지 않고 "격리 실행"으로** 확인합니다.

1. 메모리 안(`/run/user/<번호>`)에 빈 임시 폴더를 만들어 그 폴더를 홈 폴더로 삼습니다.
2. `agy`에는 키링 대신 파일에서 로그인 정보를 읽는 모드가 있습니다(`AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1`).
   이 모드를 켜고, 임시 폴더의 그 파일에 확인할 계정의 저장본을 넣습니다.
3. 그 상태로 `agy usage`를 실행하고, 끝나면 임시 폴더를 통째로 지웁니다.

키링 연결 자체를 넘기지 않기 때문에 **실제 키링, 지금 로그인된 계정, 실행 중인 `agy`와 Paseo 에이전트는
전혀 영향을 받지 않습니다.** 확인하는 동안 `agy`를 새로 열어도 원래 계정으로 뜹니다.
확인하면서 그 계정의 로그인 토큰이 갱신되면, 갱신된 토큰을 저장본에 반영합니다.

## 계정 전환

```bash
ag-switch next              # 전환 순서상 다음 계정으로 (한도 부족으로 기록된 계정은 건너뜀)
ag-switch use 폴드1          # 특정 계정으로 (직접 바꾸면 1시간 고정, 아래 참고)
ag-switch next --dry-run    # 실제로 바꾸지 않고 무엇을 할지만 보기
```

`--dry-run` 예시:

```
전환: 울트라 → 폴드1
  · 데스크톱 앱: 종료 후 다시 실행
  · 터미널에서 직접 띄운 agy 1개: 그대로 둠. 이전 계정으로 계속 돌기 때문에, 끝내고 'agy -c'로 다시 열면 새 계정으로 이어집니다
  · Paseo 에이전트: 대화 유지, 프로세스만 재시작 (대기 중 3개 즉시, 작업 중 7개는 작업이 끝나면)
```

### 직접 바꾼 계정은 고정됩니다

`use`나 `next`로 **직접** 바꾸면 그 계정을 **1시간 동안 고정**합니다. 그동안은 자동 감시가 다른 계정으로 바꾸지 않습니다.
기본 고정 시간은 `ag-switch holdtime 시간`으로 바꿀 수 있습니다(아래 참고).

예를 들어 Gemini는 바닥났지만 Claude는 남은 계정으로 바꿔 Claude를 쓰는 경우, 고정이 없으면 감시가
"Gemini 한도 부족"으로 보고 Gemini가 남은 다른 계정으로 바꿔 버립니다.

```bash
ag-switch use 폴드2               # 바꾸고 기본 시간(1시간) 고정
ag-switch use 폴드2 --hold 24     # 24시간 고정
ag-switch use 폴드2 --hold 0      # 고정하지 않음 (감시가 알아서 판단)
ag-switch hold 3                  # 지금 계정을 3시간 고정 (시간을 안 적으면 기본 시간)
ag-switch resume                  # 고정 풀기 (바로 자동 전환 재개)
```

```
📌 폴드2 고정 중: 12/04 03:10까지 자동 전환 안 함 (한도가 떨어지면 전환, 해제: ag-switch resume)
```

**고정 중에도 한도가 떨어지면 자동 전환합니다.** 감시는 고정 중에도 지금 계정의 한도를 계속 확인합니다.

- 고정할 때 한도가 **남아 있었는데** 고정 중에 전환 기준(`threshold`) 이하로 떨어지면, 고정을 풀고 평소처럼 다음 계정으로 바꿉니다.
- 고정할 때 이미 한도가 **부족했다면**(위 예시처럼 Gemini가 바닥난 계정을 Claude를 쓰려고 고른 경우) 일부러 고정한 것으로 보고, 고정 시간 동안은 바꾸지 않습니다.
- 고정 중에 그 계정의 로그인이 풀리면 고정을 풀고 다음 계정으로 바꿉니다.

```
[2026-12-15 16:50] 폴드2 수동 고정 중 (12/15 17:50까지), 한도가 떨어지면 고정을 풀고 전환
[2026-12-15 17:20] 폴드2 고정 중이지만 한도 부족 → 고정을 풀고 자동 전환 판단
[2026-12-15 17:20] 자동 전환 폴드2 → 울트라
```

- 고정 상태는 `ag-switch list` 맨 아래와 `ag-switch status`에 표시됩니다.
- 고정 중에도 하루 한 번 계정 깨우기와 로그인 만료 확인은 계속합니다.
- 고정 시간이 지나면 저절로 풀리고 감시가 다시 판단합니다.

### 전환할 때 실행 중인 프로그램은 어떻게 되나요?

`agy`는 **시작할 때 한 번만** 키링에서 계정을 읽습니다. 그 뒤로는 메모리에 든 토큰을 1시간마다 갱신하면서
키링에 다시 써 넣습니다. 그래서 실행 중인 프로세스는 계정을 바꿔도 이전 계정으로 계속 돌고,
그대로 두면 언젠가 키링을 이전 계정으로 되돌려 버립니다. 이 도구는 이렇게 처리합니다.

| 실행 중인 것 | 전환할 때 |
|---|---|
| 데스크톱 앱 | 종료 → 전환 → 자동으로 다시 실행 |
| **Paseo 에이전트** (Antigravity) | **종료하지 않습니다.** `paseo agent reload`로 대화는 유지하고 프로세스만 재시작해서 새 계정으로 이어 갑니다. 대기 중이면 바로, 작업 중이면 그 작업이 끝난 뒤 |
| **터미널에서 직접 띄운 `agy`** | **종료하지 않습니다.** 터미널 안의 세션은 밖에서 다시 띄워 줄 방법이 없어서, 그 세션은 **이전 계정으로 계속 돕니다.** 하던 일을 끝내고 나와서 `agy -c`(마지막 대화 이어가기)로 다시 열면 새 계정으로 이어집니다. 전환할 때 알림으로 안내합니다 |
| 전환 후 새로 띄우는 `agy` | 처음부터 새 계정 |

Paseo가 설치돼 있지 않으면 재시작 단계만 빠지고 나머지는 똑같이 동작합니다.

### 열려 있던 agy가 계정을 되돌리는 문제와 "지키는 프로그램"

키링의 로그인 항목은 **칸이 하나뿐**입니다. 앱과 `agy`는 모두 이 한 칸을 보고 "지금 누구인지" 판단하고,
전환은 이 칸에 다른 계정을 넣는 것입니다.

그런데 `agy`는 약 1시간마다 로그인 정보를 새로 받아 **이 칸에 다시 저장**합니다.
전환 전부터 열려 있던 `agy`는 아직 이전 계정이라, 이전 계정 정보를 써 넣습니다.

```
21:00  ag-switch가 칸을 B 계정으로 바꿈        → 칸: B
21:30  전환 전부터 열려 있던 agy(A 계정)가
       로그인 정보를 새로 받아 칸에 저장        → 칸: A  (원래대로 돌아가 버림)
21:31  이때 새로 띄운 agy는 칸을 읽고           → A 계정으로 뜸 (원하지 않은 결과)
```

그래서 전환한 뒤에는 작은 프로그램이 뒤에서 **15초마다 이 칸을 확인**하고, A로 돌아가 있으면 다시 B로 고쳐 놓습니다.

```
21:30  열려 있던 agy가 칸을 A로 되돌림        → 칸: A
21:30  15초 안에 지키는 프로그램이 발견        → 칸: B로 다시 고침
```

- 이전 계정으로 열려 있던 `agy`가 모두 닫히면(Paseo 에이전트는 재시작되면) 칸을 되돌릴 프로세스가 없으니 알아서 꺼집니다.
- 그사이 사용자가 `clear`를 하거나 다른 계정으로 직접 로그인하면, 그건 사용자가 한 일이므로 고치지 않고 꺼집니다.
- 하는 일은 `~/.local/share/ag-switch/follow.log`에 기록됩니다.
- **직접 신경 쓸 건 없습니다.** 터미널에 열어 둔 `agy`가 있다면, 하던 일을 끝내고 `agy -c`로 다시 열면
  새 계정으로 이어진다는 것만 기억하면 됩니다.

## 자동 감시

### 켜기

```bash
ag-switch service on        # 리눅스: systemctl --user enable --now ag-switch-watch 와 같음
                            # macOS: launchd 에이전트 등록
```

### 무엇을 하나요?

10분마다 지금 계정의 한도를 확인하고, **Gemini 한도**(5시간·주간 중 하나라도)가 **5% 이하**가 되면
**다음 계정으로 자동 전환**하고 알림을 띄웁니다. Claude/GPT 한도는 기본으로 보지 않습니다.

- **넘어가기 전에 그 계정의 한도를 먼저 확인합니다.** 그 계정도 부족하면 건너뛰고 그다음 계정을 봅니다.
- 한도가 부족한 계정은 **그 한도가 리셋될 때까지 로테이션에서 뺍니다.** 계정이 돌아가며 계속 바뀌는 일은 없습니다.
- 한도가 **예정보다 일찍 풀리는 경우**가 있어서, 빠진 계정은 30분마다 실제 한도를 다시 확인합니다.
  풀렸으면 바로 로테이션에 다시 넣습니다.
- 모든 계정이 부족하면 전환하지 않고 "쓸 수 있는 계정이 없습니다" 알림과 가장 빠른 리셋 시각을 한 번 띄웁니다.
  그 뒤 어느 계정이든 풀리면 그 계정으로 자동 전환합니다.
- 저장 안 된 계정으로 로그인돼 있으면 자동 전환하지 않습니다 (그 로그인이 덮어써져 사라지지 않도록).

### 백그라운드 서비스로 돌리는 이유 (systemd / launchd)

감시는 "계속 켜져 있어야 하는 프로그램"입니다. 터미널에서 `ag-switch watch`를 직접 실행해도 똑같이 동작하지만,
그 터미널을 닫으면 감시도 꺼지고 재부팅하면 다시 켜야 합니다.
리눅스의 `systemctl --user`와 macOS의 `launchd`는 이런 프로그램을 **백그라운드에서 대신 돌려 주고,
로그인할 때 자동으로 켜 주는** 기능입니다. 관리자 권한(sudo)은 필요 없습니다.

```bash
ag-switch service            # 켜져 있는지, 설정 파일 위치, 기록 보는 법
ag-switch service restart    # 다시 시작
ag-switch service off        # 끄기
```

감시 기록 보기:

```bash
journalctl --user -u ag-switch-watch -f      # 리눅스 (Ctrl+C로 빠져나옴)
tail -f ~/Library/Logs/ag-switch/watch.log   # macOS
```

감시 기록 예시:

```
한도 감시 시작: 10분마다, 남은 한도 5% 이하이면 자동 전환 (대상: Gemini). 끄려면 Ctrl+C
[2026-12-03 23:10] 폴드1: 전환 전 확인 결과 한도 부족이라 건너뜀
[2026-12-03 23:10] 자동 전환 울트라 → 폴드2
[2026-12-04 00:40] 폴드1: 한도가 풀려서 다시 로테이션에 넣음
```

### 자동 전환 주기 바꾸기: `ag-switch interval 분`

감시가 지금 계정의 한도를 확인하는(그래서 부족하면 자동 전환하는) 간격입니다. 기본 10분.

```bash
ag-switch interval        # 지금 주기 보기
ag-switch interval 5      # 5분마다 확인 (1~1440분)
```

설정은 `~/.local/share/ag-switch/config.json`에 저장되고, **실행 중인 감시에도 30초 안에 반영**됩니다
(서비스 재시작 필요 없음). 아래처럼 서비스 설정에 `--interval`을 직접 적었다면 그 값이 우선합니다.

### 자동 전환 기준 바꾸기: `ag-switch threshold %`

지금 계정의 남은 한도가 이 값 **이하**가 되면 다음 계정으로 전환합니다. 기본 5%.

```bash
ag-switch threshold       # 지금 기준 보기
ag-switch threshold 0     # 한도를 다 썼을 때(0%)만 전환
ag-switch threshold 10    # 10% 이하에서 전환 (0~99)
```

`interval`과 같은 `config.json`에 저장되고, 실행 중인 감시에는 **다음 확인부터 반영**됩니다(재시작 필요 없음).
0으로 두면 0%가 된 뒤 다음 확인 때까지(최대 확인 주기만큼) 막힐 수 있으니, 필요하면 `ag-switch interval 3`처럼
주기를 짧게 하세요. 서비스 설정에 `--threshold`를 직접 적었다면 그 값이 우선합니다.

### 직접 전환할 때 고정 시간 바꾸기: `ag-switch holdtime 시간`

`use`, `next`로 직접 바꾸거나 `hold`를 시간 없이 실행할 때 쓰는 기본 고정 시간입니다. 기본 1시간.

```bash
ag-switch holdtime        # 지금 값 보기
ag-switch holdtime 3      # 3시간 고정
ag-switch holdtime 0.5    # 30분 고정
ag-switch holdtime 0      # 직접 바꿔도 고정하지 않음 (감시가 바로 판단)
```

`interval`, `threshold`와 같은 `config.json`에 저장되고 **다음 전환부터** 적용됩니다(지금 걸린 고정은 그대로).
한 번만 다르게 하려면 `ag-switch use 이름 --hold 시간`처럼 직접 적으면 그 값이 우선합니다.

### 감시 옵션 바꾸기

자동 감시는 systemd(macOS는 launchd)가 `ag-switch watch` 명령을 대신 실행하는 것입니다. 그래서 감시 옵션은
**서비스 설정에 적힌 실행 명령** 뒤에 붙여서 바꿉니다. (주기, 전환 기준, 고정 시간만 바꿀 거라면
위의 `ag-switch interval 분`, `ag-switch threshold %`, `ag-switch holdtime 시간`이 더 간단합니다.)

#### 리눅스

**1. 서비스 파일 열기**

```bash
systemctl --user edit --full ag-switch-watch
```

> `--full`은 ag-switch 옵션이 아니라 **systemctl 옵션**입니다. 서비스 파일 전체를 편집기(보통 nano)로
> 열어 줍니다. 빼고 실행하면 빈 덧붙임 파일이 열려서 `ExecStart=` 줄이 보이지 않습니다.

**2. `ExecStart=` 줄 끝에 아래 표의 옵션을 붙이고 저장** (nano: Ctrl+O, Enter, Ctrl+X)

```ini
# 바꾸기 전
ExecStart=%h/.local/bin/ag-switch watch
# 바꾼 후 (예: 3% 이하에서 전환, Claude 한도 감시)
ExecStart=%h/.local/bin/ag-switch watch --threshold 3 --only Claude
```

**3. 감시 다시 시작** (저장만 하면 적용되지 않습니다)

```bash
ag-switch service restart
journalctl --user -u ag-switch-watch -n 3    # 첫 줄 "한도 감시 시작: ..."에서 바뀐 옵션 확인
```

#### macOS

`~/Library/LaunchAgents/com.ag-switch.watch.plist`의 `ProgramArguments` 목록에 옵션을 한 칸씩 추가합니다.
(이 파일은 `ag-switch service on`을 처음 실행할 때 만들어지고, 그 뒤에는 덮어쓰지 않습니다.)

```xml
<key>ProgramArguments</key>
<array>
    <string>/Users/나/.local/bin/ag-switch</string>
    <string>watch</string>
    <string>--only</string>      <!-- 추가 -->
    <string>Claude</string>      <!-- 추가 -->
</array>
```

저장한 뒤 `ag-switch service restart`로 다시 올리고, `tail -3 ~/Library/Logs/ag-switch/watch.log`에서
"한도 감시 시작: ..." 줄로 확인합니다.

`ag-switch watch`에 붙일 수 있는 옵션:

| 옵션 | 뜻 | 기본값 |
|---|---|---|
| `--interval 분` | 지금 계정의 한도를 확인하는 간격 (적으면 `ag-switch interval` 설정보다 우선) | `ag-switch interval` 값 (10) |
| `--threshold 퍼센트` | 남은 한도가 이 값 이하이면 전환 (적으면 `ag-switch threshold` 설정보다 우선) | `ag-switch threshold` 값 (5) |
| `--only 분류` | 감시할 분류. 예: `--only Claude`. 여러 번 지정 가능 | Gemini |
| `--all-models` | 분류 상관없이 어느 한도든 부족하면 전환 | 끔 |
| `--recheck 분` | 한도 부족으로 빠진 계정을 다시 확인하는 간격 | 30 |
| `--keepalive 시간` | 모든 계정을 깨워 로그인을 유지하는 간격. 0이면 끔 | 24 |
| `--ask` | 바로 전환하지 않고 알림의 **[다음 계정(으)로 전환]** 버튼을 눌러야 전환 | 끔 (자동 전환) |

## 로그인 만료 대비

저장해 둔 계정의 로그인은 **오래 안 쓰면**(Google 기준 보통 6개월) 만료되고, 비밀번호 변경·다른 곳에서의
로그아웃 등으로 **서버에서 끊기기도** 합니다. 자동 감시가 이렇게 대비합니다.

- **하루 한 번 모든 계정을 깨웁니다.** 저장된 계정마다 격리 실행으로 `agy usage`를 돌리면 로그인 토큰이 갱신되고,
  갱신된 토큰을 저장본에 반영합니다. 안 쓰는 계정도 "오래 안 써서 만료"되지 않습니다.
- **로그인이 풀린 계정을 발견하면** 로테이션에서 빼고 알림을 한 번 띄웁니다.
  `ag-switch list`에도 `⚠ 로그인 만료`로 표시됩니다.
- **지금 쓰는 계정이 풀리면** 알림을 띄우고 다음 계정으로 자동 전환합니다.
- 만료된 계정은 `ag-switch login 이름`으로 다시 로그인하면 바로 로테이션에 돌아옵니다.
  지금 쓰는 계정이어도 실행 중인 세션은 그대로 둔 채 다시 로그인할 수 있습니다.

```
  폴드2        c@example.com  (저장 2026-12-03 20:55)  ⚠ 로그인 만료 (2026-12-10 09:00 확인) → ag-switch login 폴드2
```

## agy가 갑자기 로그인을 요구할 때 (guard)

`ag-switch status`는 계정이 정상이라고 하는데, 새로 띄운 `agy`만 로그인을 요구할 때가 있습니다.
계정이 풀린 게 아니라 **agy가 한 시간 동안 키링을 건너뛰는** 상태입니다.

- agy는 약 1시간마다 토큰을 갱신해 키링에 저장합니다. 이 저장이 **5초를 넘기면** agy는
  `~/.gemini/antigravity-cli/cache/antigravity-keyring-unavailable` 파일을 만듭니다.
- 이 파일이 있으면 그 뒤 1시간 동안 새로 실행되는 agy는 키링을 읽지 않고 비어 있는 파일 저장소만 봅니다.
  그래서 "로그인하세요"가 나옵니다. 키링 안의 로그인 정보는 멀쩡합니다.
- 키링 저장이 느려지는 흔한 이유는 오래 켜 둔 `gnome-keyring-daemon`의 메모리가 스왑으로 밀려나
  디스크에서 다시 읽느라 몇 초씩 멈추는 경우입니다. 여러 agy가 동시에 토큰을 갱신하면 더 잘 생깁니다.

`guard`를 켜 두면 이 표시 파일이 생기는 즉시 지웁니다(리눅스: systemd path 유닛, macOS: launchd `WatchPaths`).
macOS에서도 Keychain 저장이 늦어지면(예: 권한 창을 늦게 누름) 같은 일이 생길 수 있어서 켜 두는 것을 권합니다.

```bash
ag-switch guard on     # 켜기 (재부팅 뒤에도 유지)
ag-switch guard off    # 끄기
ag-switch guard        # 상태, 표시 파일 유무, 지운 기록
```

지운 기록은 리눅스는 `journalctl --user -u ag-switch-keyring-guard.service`, macOS는
`~/Library/Logs/ag-switch/guard.log`에서도 볼 수 있습니다.
`ag-switch status`에도 guard 상태가 나오고, 표시 파일이 남아 있으면 경고를 띄웁니다.

(리눅스) 키링이 느려지는 원인 자체를 줄이려면(선택) 키링 데몬이 스왑으로 밀려나지 않게 할 수 있습니다.
root 권한 없이 바로 적용되고 재부팅 뒤에도 유지됩니다.

```bash
systemctl --user set-property gnome-keyring-daemon.service MemorySwapMax=0   # 되돌리기: =infinity
```

## 명령어 전체 목록

| 명령 | 하는 일 |
|---|---|
| `ag-switch` / `ag-switch status` | 지금 계정, 한도, 고정, 감시 상태, 계정별 로테이션 상태 (`-q`: 한도 확인 생략) |
| `ag-switch list` | 저장된 계정 목록 (`*` = 지금 로그인된 계정, 숫자 = 전환 순서) |
| `ag-switch usage` | 지금 계정의 남은 한도와 리셋 시각 |
| `ag-switch usage --all` | 저장한 계정 전부의 남은 한도 |
| `ag-switch next` | 다음 계정으로 전환 (한도 부족 기록이 있는 계정은 건너뜀, `use`처럼 고정) |
| `ag-switch hold [시간]` | 지금 계정을 고정해 자동 전환 멈춤 (기본 `holdtime` 값, 고정 중에도 한도가 떨어지면 전환) |
| `ag-switch resume` | 고정 풀기 |
| `ag-switch guard [on\|off]` | agy가 키링 지연 뒤 로그인을 요구하는 문제 대비 켜기/끄기 (인자 없으면 상태) |
| `ag-switch use 이름` | 특정 계정으로 전환 (`holdtime` 값만큼 고정, 기본 1시간. `--hold 시간`으로 조절, `--hold 0`은 고정 안 함) |
| `ag-switch next --dry-run` / `use 이름 --dry-run` | 바꾸지 않고 할 일만 보기 |
| `ag-switch login 이름` | 격리 환경에서 그 계정으로 로그인해 저장 (새 계정 추가 / 만료된 계정 다시 로그인) |
| `ag-switch save 이름` | 지금 로그인된 계정을 저장 (같은 이름이면 갱신) |
| `ag-switch clear` | 이 PC의 로그인만 지움 (새 계정 등록용, 서버 로그아웃 아님) |
| `ag-switch remove 이름` | 저장한 계정 삭제 |
| `ag-switch rename 옛이름 새이름` | 계정 이름 바꾸기 (다시 로그인 필요 없음, 순서·기록 유지) |
| `ag-switch order` | 전환 순서 바꾸기 화면 (↑↓ 선택, +/- 옮기기, F10 저장) |
| `ag-switch order 이름…` / `order --show` | 화면 없이 순서 지정 (안 적은 계정은 뒤로) / 순서만 보기 |
| `ag-switch move 이름 N` | 계정 하나를 N번째로 옮기기 |
| `ag-switch interval [분]` | 자동 감시(전환) 주기 보기/바꾸기 (실행 중인 감시에 바로 반영) |
| `ag-switch service [on\|off\|restart]` | 자동 감시 켜기/끄기/재시작 (리눅스 systemd, macOS launchd) |
| `ag-switch threshold [%]` | 남은 한도가 몇 % 이하일 때 전환할지 보기/바꾸기 (0 = 다 썼을 때만) |
| `ag-switch holdtime [시간]` | 직접 전환(`use`/`next`/`hold`)할 때 기본 고정 시간 보기/바꾸기 (기본 1, 0 = 고정 안 함) |
| `ag-switch watch [옵션]` | 한도 감시 (보통은 `ag-switch service on`으로 백그라운드에서 켬) |

`use`, `next`, `clear`, `login`은 확인 질문을 건너뛰는 `-y` 옵션이 있습니다.

## 저장 위치

| 내용 | 위치 |
|---|---|
| 계정별 로그인 정보 사본 | 리눅스: 시스템 키링 (`ag-switch: Antigravity account '이름'` 항목) / macOS: 로그인 Keychain (서비스 `ag-switch`, 계정 `이름`) |
| 계정 이름·이메일·전환 순서 (비밀값 없음) | `~/.local/share/ag-switch/accounts.json` |
| 감시 상태 (한도 부족 기록, 마지막 확인 시각) | `~/.local/share/ag-switch/watch_state.json` |
| 설정 (자동 감시 주기, 전환 기준) | `~/.local/share/ag-switch/config.json` |
| 전환 후 백그라운드 작업 기록 | `~/.local/share/ag-switch/follow.log` |
| 감시 서비스 설정 | 리눅스: `~/.config/systemd/user/ag-switch-watch.service` / macOS: `~/Library/LaunchAgents/com.ag-switch.watch.plist` |
| 감시·guard 기록 (macOS) | `~/Library/Logs/ag-switch/watch.log`, `guard.log` (리눅스는 journalctl) |

`seahorse`(암호와 키) 앱에서 키링 항목을 직접 확인하거나 지울 수 있습니다. macOS는 "키체인 접근" 앱에서 볼 수 있습니다.

## 문제 해결

- **"로그인 만료"로 나옴 / 전환했는데 로그인하라고 나옴**: `ag-switch login 이름`으로 다시 로그인하세요.
- **status는 정상인데 새 `agy`만 로그인하라고 나옴**: [guard](#agy가-갑자기-로그인을-요구할-때-guard)를 보세요.
  당장은 `ag-switch guard on`이면 풀립니다.
- **`usage --all`에서 "확인 실패"**: 네트워크 문제일 때가 많습니다. 잠시 후 다시 시도하세요.
- **감시가 전환을 안 함**: 기록을 보세요. 리눅스 `journalctl --user -u ag-switch-watch -n 50`,
  macOS `tail -50 ~/Library/Logs/ag-switch/watch.log`. 기본값은 Gemini 한도만 봅니다.
- **macOS에서 "Keychain이 잠겨 있어 읽을 수 없습니다"**: SSH 접속에서 실행한 경우입니다. 맥 화면의 터미널에서 실행하세요.
- **macOS에서 알림이 안 보임**: 시스템 설정 → 알림에서 "스크립트 편집기"의 알림을 허용하세요.
- **`agy`나 앱이 다른 경로에 설치됨**: 환경변수 `AG_SWITCH_AGY`, `AG_SWITCH_APP`, `AG_SWITCH_PASEO`로
  실행 파일 경로를 지정하세요.
- **전환 중 "데스크톱 앱이 종료되지 않아" 오류**: 앱을 직접 종료한 뒤 다시 시도하세요.

## 제거

```bash
ag-switch remove 울트라      # 저장한 계정마다 (키링에서 사본 삭제)
./uninstall.sh              # 명령과 감시 서비스 제거 (리눅스 systemd / macOS launchd 모두)
rm -rf ~/.local/share/ag-switch
```

## 라이선스

MIT
