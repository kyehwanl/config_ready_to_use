# vim 환경 설치 작업 인수인계 (다른 호스트의 Claude Code용)

스냅샷: 2026-12-06. 원본은 작업한 기기의 로컬 노트(`~/claude-notes/`)이고, 이 파일은 개인정보와 회사 정보를 뺀 요약본이다. 시간이 지나면 낡을 수 있으니 날짜를 확인하고, 자세한 이력은 `README.md`의 "작업 이력과 맥락"을 본다.
표시: **[확인됨]** 직접 실행/관찰해서 확인, **[사용자 진술]** 사용자가 말한 것, **[미확인]** 확인 못 함.

## 먼저 읽을 것
1. `README.md` 맨 위 "실행 순서" 6단계 (설치 방법 요약)
2. `README.md` 맨 아래 "작업 이력과 맥락" (타임라인, 원인/해결 표, 작업 규칙)
3. 레포 루트 `CLAUDE.md` (이 레포 작업 규칙)

## 한 줄 요약
이 폴더의 `install-vim-env.sh`(+ `install-go.sh`)는 사용자 맥북의 vim(+go/coc) 환경을 Ubuntu 컨테이너와 macOS에서 vim-plug로 재현한다. tmux, ble.sh는 범위 밖이다. **[사용자 진술]**

## 현재 상태 (모두 origin/master에 푸시됨)
| 커밋 | 내용 |
|---|---|
| `716816b` | 사전 설치(vim git curl ctags), 맥북과 같은 vim 설정 |
| `ca69f6c` | go/coc 개발 설정, 스크립트 이름 `install-vim-env.sh` |
| `8aa9134` | node>=20, Go 도구 15개(vim-go 목록과 동일), `.bashrc/.bash_aliases/.go` 설치 |
| `c613da8` | `install-go.sh` 추가, 끝에서 새 bash로 전환, `.go`에 `~/.local/bin` PATH |
| `61cb1f9` `521d06d` `9ec287b` | README 갱신(실행 순서 요약, 시험 결과) |

## 확인된 것 [확인됨]
- Ubuntu 24.04 arm64 컨테이너에서 1단계(go 없이) → `install-go.sh` 2단계로 정상 동작. node v22, `~/go/bin` 15개, coc 확장 3개 자동 설치, `make_gotags.sh`/cscope 정상.
- `exec bash` 전환 후 프롬프트가 `[1]`부터 시작하고 PATH가 적용됨.
- 외부 의존성 없는 시험 프로젝트에서 coc 정의 이동과 cscope가 동작함 **[사용자 확인]**.
- bash 5.3과 macOS 기본 bash 3.2 모두 `bash -n` 문법 검사 통과.

## 미확인·열린 항목
- **macOS 실제 실행은 한 번도 안 했다** [미확인]: Homebrew 경로, ctags/git/node 판정, brew install node 등. (docker는 Ubuntu만 있었음)
- vim에서 `:GoInstallBinaries`가 새로 받는 것이 없는지 [미확인].
- `coc-clangd`는 clangd 바이너리가 없으면 동작하지 않음(필요 없으면 `plug-bundles.vim`의 확장 목록에서 뺀다).
- 사용자 결정 대기: `.vimrc`의 `<leader>e`에 "파일 버퍼일 때만 `NERDTreeFind`" 가드, 레포 `CLAUDE.md`에 "맥 설정은 읽기만" 규칙 추가, coc-go의 gopls 업데이트 확인 경고를 끌지(`go.checkForUpdates: disabled`).

## 알아 둘 함정
- `.gotagscope.vim`은 `.git`이 있는 폴더를 프로젝트 루트로 본다. git 레포가 아니면 tags/cscope가 연결되지 않는다(먼저 `git init`).
- coc.nvim 현재 release는 Node 20 이상이 필요하다(Ubuntu apt의 node 18은 안 됨).
- macOS에서 만든 tar를 Linux에 풀면 `._*` 파일이 생겨 gotags가 오류를 낸다. tar는 `COPYFILE_DISABLE=1 tar --no-mac-metadata --uid 0 --gid 0 ...`로 만든다.
- 회사 비공개 Go 모듈을 쓰는 프로젝트는 컨테이너에 git 인증과 `GOPRIVATE`가 없으면 gopls가 패키지를 못 불러와 coc 점프가 안 된다(설치 문제가 아님).
- 이 레포에서 `*.sh`와 `CLAUDE.md`는 전역 gitignore에 걸려 있다. 새 파일은 `git add -f`.

## 작업 규칙 (이 레포를 만지는 세션이 지킬 것)
- 사용자 맥북의 설정은 읽기만 하고 수정하지 않는다. **[사용자 진술]**
- 레포 파일은 생성/수정/삭제 전에 경로와 diff를 보여 주고 승인받는다. 고치기 전에 백업하고, 고친 뒤 비교한다.
- 커밋과 푸시는 사용자가 명시적으로 요청할 때만 한다. 이번 작업 파일만 커밋한다. 커밋 메시지에 `Co-Authored-By`를 넣지 않는다.
- 설치 스크립트는 Claude가 실행하지 않는다. 사용자가 직접 실행한다(`! 명령`).
- `*.tar.gz`는 열거나 바꾸지 않는다.

## 이 파일 갱신 방법
작업한 기기에서 사용자가 "handoff 스냅샷 갱신해"라고 하면, 로컬 노트에서 개인정보와 회사 정보를 뺀 요약으로 이 파일을 다시 만든다(승인 후 커밋).
