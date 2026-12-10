# vim 환경 설치 작업 인수인계 (다른 호스트의 Claude Code용)

스냅샷: 2026-12-09 (처음 작성 2026-12-06). 원본은 작업한 기기의 로컬 노트(`~/claude-notes/`)이고, 이 파일은 개인정보와 회사 정보를 뺀 요약본이다. 시간이 지나면 낡을 수 있으니 날짜를 확인하고, 자세한 이력은 `README.md`의 "작업 이력과 맥락"을 본다.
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
| `3a376af` | 루트 `.vimrc`: gitgutter/tagbar 항상 로드, gitgutter 비교 기준 매핑(`,gg*`), `mouse=n` |
| `e837c15` | `plug-bundles.vim`도 gitgutter/tagbar 항상 로드(`3a376af`와 맞춤), `.vimrc`가 vim-plug로 설치된 solarized8도 인식 |
| `f03ff51` | 루트 `.gitconfig`의 `core.excludesfile`을 `~/.gitignore_global`로(기기 무관) |
| (이 파일과 같은 커밋) | `.bashrc`/`.go`: PATH에 이미 있는 폴더는 다시 넣지 않음(여러 번 source해도 중복 없음) |

## 확인된 것 [확인됨]
- Ubuntu 24.04 arm64 컨테이너에서 1단계(go 없이) → `install-go.sh` 2단계로 정상 동작. node v22, `~/go/bin` 15개, coc 확장 3개 자동 설치, `make_gotags.sh`/cscope 정상.
- `exec bash` 전환 후 프롬프트가 `[1]`부터 시작하고 PATH가 적용됨.
- 외부 의존성 없는 시험 프로젝트에서 coc 정의 이동과 cscope가 동작함 **[사용자 확인]**.
- bash 5.3과 macOS 기본 bash 3.2 모두 `bash -n` 문법 검사 통과.
- **macOS(Apple Silicon, go/node 없는 기기)에서 실제 실행함** (2026-12-09): Homebrew로 universal-ctags 설치, `g:vim_dev=0` 자동 판정, 일반 플러그인 11개(gitgutter/tagbar 포함) 설치, solarized8 색, `mouse=n`, `,ggs` 매핑 정상. `.bashrc` 복사는 macOS 기본값대로 건너뜀.
- `.bashrc`를 3번 source해도 PATH가 같음(bash 3.2, 5.3에서 시험).

## 미확인·열린 항목
- macOS의 **개발 기기 경로**(go가 있을 때 `brew install node`, Go 도구 설치, coc.nvim)는 아직 실행해 보지 않았다 [미확인]. go/node 없는 일반 경로는 위에서 확인됨.
- vim에서 `:GoInstallBinaries`가 새로 받는 것이 없는지 [미확인].
- `coc-clangd`는 clangd 바이너리가 없으면 동작하지 않음(필요 없으면 `plug-bundles.vim`의 확장 목록에서 뺀다).
- 사용자 결정 대기: `.vimrc`의 `<leader>e`에 "파일 버퍼일 때만 `NERDTreeFind`" 가드, 레포 `CLAUDE.md`에 "맥 설정은 읽기만" 규칙 추가, coc-go의 gopls 업데이트 확인 경고를 끌지(`go.checkForUpdates: disabled`).

## 알아 둘 함정
- `.gotagscope.vim`은 `.git`이 있는 폴더를 프로젝트 루트로 본다. git 레포가 아니면 tags/cscope가 연결되지 않는다(먼저 `git init`).
- coc.nvim 현재 release는 Node 20 이상이 필요하다(Ubuntu apt의 node 18은 안 됨).
- macOS에서 만든 tar를 Linux에 풀면 `._*` 파일이 생겨 gotags가 오류를 낸다. tar는 `COPYFILE_DISABLE=1 tar --no-mac-metadata --uid 0 --gid 0 ...`로 만든다.
- 회사 비공개 Go 모듈을 쓰는 프로젝트는 컨테이너에 git 인증과 `GOPRIVATE`가 없으면 gopls가 패키지를 못 불러와 coc 점프가 안 된다(설치 문제가 아님).
- 이 레포에서 `*.sh`와 `CLAUDE.md`는 전역 gitignore에 걸려 있다. 새 파일은 `git add -f`.
- 오래된 clone으로 설치한 뒤 pull하면 `~/.vimrc`, `~/.vim/plug-bundles.vim`은 구버전으로 남는다. pull한 뒤 `install-vim-env.sh`를 다시 실행한다.
- `.vimrc`를 고치면 `plug-bundles.vim`도 같이 맞춘다. vim-plug 설치는 `.vimrc`의 Vundle 부분 대신 `plug-bundles.vim`을 쓴다.
- macOS에서 스크립트는 `.bashrc` 등 셸 파일을 복사하지 않는다(`INSTALL_SHELL=1`일 때만 복사). 필요하면 백업 후 직접 복사한다.
- git 설정 파일은 `$HOME`/`$USER`를 풀지 않는다. 경로는 `~/`로 쓴다.
- macOS의 BSD sed는 `\s`를 모른다. 공백은 `[[:space:]]`로 쓴다.
- `.bashrc`를 고치기 전에 연 터미널에서 시작한 Claude 세션은 예전 PATH를 그대로 쓴다. 이 세션의 `!` 명령과 hook(예: `claude`를 부르는 SessionEnd hook)도 마찬가지이므로, 새 터미널에서 다시 시작한다.

## 작업 규칙 (이 레포를 만지는 세션이 지킬 것)
- 사용자 맥북의 설정은 읽기만 하고 수정하지 않는다. **[사용자 진술]**
- 레포 파일은 생성/수정/삭제 전에 경로와 diff를 보여 주고 승인받는다. 고치기 전에 백업하고, 고친 뒤 비교한다.
- 커밋과 푸시는 사용자가 명시적으로 요청할 때만 한다. 이번 작업 파일만 커밋한다. 커밋 메시지에 `Co-Authored-By`를 넣지 않는다.
- 설치 스크립트는 Claude가 실행하지 않는다. 사용자가 직접 실행한다(`! 명령`).
- `*.tar.gz`는 열거나 바꾸지 않는다.

## 이 파일 갱신 방법
작업한 기기에서 사용자가 "handoff 스냅샷 갱신해"라고 하면, 로컬 노트에서 개인정보와 회사 정보를 뺀 요약으로 이 파일을 다시 만든다(승인 후 커밋).
