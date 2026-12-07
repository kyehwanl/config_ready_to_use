# config_ready_to_use 작업 규칙

개인 환경 설정과 설치 스크립트 모음 레포다(vim/tmux 설정, Go/ble.sh 설치 스크립트, docker/k8s/vagrant 등). 개인 레포이며 GitHub 계정은 `kyehwanl`(HTTPS, remote URL에 `kyehwanl@`)이다.

## 확인 규칙 (auto mode여도 적용)

- 이 레포의 파일을 **생성/수정/삭제**하기 전에는 항상 사용자에게 확인한다. 대상 파일 경로와 변경 내용(초안 또는 diff)을 먼저 보여 주고 승인받은 뒤 쓴다.
- 기존 파일을 고칠 때는 먼저 백업(scratchpad)을 만들고, 고친 뒤 의도하지 않은 부분이 바뀌지 않았는지 비교한다.
- 설치 스크립트(`install-*.sh` 등)는 실행하지 않고 읽기와 수정만 한다. 실행이 필요하면 사용자에게 명령을 알려 주고 직접 실행하게 한다(`! <명령>`).
- 압축 파일(`*.tar.gz`)은 열거나 풀거나 바꾸지 않는다.

## 커밋·푸시 규칙

- **커밋과 푸시는 auto mode여도 사용자가 "커밋, 푸시해"처럼 명시적으로 요청할 때만 한다.** 파일 수정을 요청받았다는 이유로 커밋/푸시하지 않는다. 요청이 없으면 변경 내용과 커밋 계획(대상 파일, 메시지)을 보여 주고 확인받는다.
- 커밋 대상은 이번 작업의 파일만이다. 사용자가 따로 만든 변경(미커밋 파일)은 요청 없이 포함하지 않는다.
- 커밋 메시지는 기존 스타일(`docs(...)`, `fix(...)` 등 Conventional Commits)을 따른다.
- 이 레포의 `CLAUDE.md`와 `*.sh`는 `~/.gitignore_global`에 걸려 있다. 새 파일을 추가할 때는 `git add -f`가 필요하다.

## GitHub 계정

- 개인 레포는 HTTPS와 `kyehwanl@` 주소를 쓴다. 회사 계정(`kyehwanlk`)과 섞지 않는다.
- `gh auth login`, `gh auth setup-git`, `gh auth refresh`를 실행하거나 권하기 전에 사용자에게 먼저 알린다. 실행해야 하면 "Authenticate Git with your GitHub credentials?"에 No를 고르게 한다(키체인의 github.com 항목이 덮어써지는 것을 막기 위해).

## handoff 환경 설치 안내 (새 기기에서 clone/pull한 경우)

- handoff는 세션이 끝날 때 `~/claude-notes/<레포>/<레포>-handoff.md`에 작업 내용을 요약하는 로컬 노트 방식이다. 설치 스크립트는 이 레포가 아니라 **`note` 레포**에 있다. 여기에는 복사하지 않는다.
  - 위치: `~/note/Shell_Script/claude_handoff_setup/install-claude-handoff.sh` (설명은 같은 폴더의 `README-setup.md`)
  - 설치 내용: `~/claude-notes/hooks/update-handoff.sh`(SessionEnd hook 스크립트), `~/.claude/CLAUDE.md`의 handoff 규칙, `~/.claude/settings.json`의 SessionEnd hook 등록
  - 필요한 도구: `claude`, `jq`, `git`
- 이 레포에서 세션을 시작할 때(또는 사용자가 규칙을 확인해 달라고 할 때) `~/claude-notes/hooks/update-handoff.sh`가 없으면 handoff 환경이 설치되지 않은 기기다. 사용자에게 용도와 위의 내용을 알리고, 설치 방법을 안내한다.
  - `~/note`가 없으면 먼저 clone: `git clone https://kyehwanl@github.com/kyehwanl/note.git ~/note`
  - 설치: `bash ~/note/Shell_Script/claude_handoff_setup/install-claude-handoff.sh` (Claude 안에서는 `! bash ...`)
- 스크립트는 `~/.claude/` 설정을 바꾸므로 **Claude가 직접 실행하지 않고** 사용자가 실행하게 한다. 여러 번 실행해도 안전하고 기존 파일은 `.bak.<시각>`으로 백업된다.
- 설치 여부는 기기별로 사용자가 정한다. 사용자가 원하지 않으면 다시 권하지 않는다.

## 기타

- 이 파일은 회사 Mac과 개인 Mac 양쪽에서 쓴다. 회사 계정/호스트 등 기기 전용 정보는 이 파일에 적지 않는다.

## 다른 호스트에서 이어서 작업할 때

- `vim-install-PlugInstall_version/HANDOFF.md`(경과 요약)와 같은 폴더 `README.md`의 "실행 순서", "작업 이력과 맥락"을 먼저 읽는다. HANDOFF.md는 개인·회사 정보를 뺀 스냅샷이며 날짜가 적혀 있다.
