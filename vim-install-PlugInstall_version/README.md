# vim 환경 설치: vim-plug 방식 (+ Go/coc 개발 환경)

기존 방식(`_.vim_*.tar.gz`를 풀어 `~/.vim`을 덮어쓰고 Vundle 사용)과 별개로 쓰는 새 방식이다. 기존 방식과 레포의 `.vimrc`는 바꾸지 않는다. 작업 이력과 맥락(다른 세션용)은 맨 아래 "작업 이력과 맥락"에 있다.

## 왜 바꾸나
- tar.gz는 플러그인을 `.git` 없이 담아서, 풀고 나면 Vundle이 업데이트하지 못한다(`!` 오류). 지우고 다시 받는 일이 생긴다.
- 이 방식은 플러그인 목록만 관리한다. 플러그인은 설치할 때 git으로 받으므로 업데이트(`:PlugUpdate`)가 된다.
- vim-plug는 병렬로 설치하고, 필요할 때만 불러오는 지연 로딩을 지원한다(`vim-go`는 Go 파일, `python-mode`는 Python 파일을 열 때만).

## 구성
| 파일 | 설치 위치 | 내용 |
|---|---|---|
| `install-vim-env.sh` | - | 설치 스크립트 (Ubuntu/Debian, macOS). 이전 이름은 `install-vim-plug.sh` |
| `plug-bundles.vim` | `~/.vim/plug-bundles.vim` | vim-plug 자동 설치 + 플러그인 목록 |
| `dotvim/` | `~/.vim/` | 플러그인 관리자 없이 직접 넣은 파일(NERD_tree와 `nerdtree_plugin/` 메뉴 확장, taglist, srcexpl, trinity, surround, DoxygenToolkit, snipMate, solarized 색상, 스니펫) |
| (레포 루트) `.gopls.vim`, `.gotagscope.vim` | `~/` | `.vimrc`가 있으면 `source`하는 Go/coc 단축키, 태그·cscope 자동 로드 설정 |
| (생성) | `~/.vimrc` | 레포 `.vimrc`에서 Vundle 부분만 `source ~/.vim/plug-bundles.vim`으로 바꾼 파일 |

## 설치
```bash
bash vim-install-PlugInstall_version/install-vim-env.sh --dry-run   # 바뀔 내용만 확인
bash vim-install-PlugInstall_version/install-vim-env.sh             # 설치
VIM_DEV=1 bash vim-install-PlugInstall_version/install-vim-env.sh   # 개발용 플러그인 강제 설치(0이면 제외)
```
- 설치 전에 `vim`, `git`, `curl`, `ctags`(Universal/Exuberant) 중 없는 것을 자동으로 설치한다. 있으면 건드리지 않는다.
  - Ubuntu/Debian: `apt-get`. 패키지 목록이 비어 있으면(docker 이미지) `apt-get update`를 먼저 한다. root가 아니면 `sudo`를 쓴다.
  - macOS: Homebrew(`brew install`, ctags는 `universal-ctags`). `brew`가 없으면 안내만 하고 설치하지 않는다. macOS의 `/usr/bin/ctags`(BSD)는 쓸 수 없어서 Universal이 아니면 설치 대상이다.
  - `--no-install`이면 설치 단계를 건너뛰고, `NO_CTAGS=1`이면 ctags만 건너뛴다. `--dry-run`은 설치할 목록만 보여 준다.
  - 그 외 필요한 명령: `awk`(기본 포함)
- 덮어쓰는 파일은 `~/.vim-plug-install-backup/<시각>/`에 백업한다. 여러 번 실행해도 된다.
- 스크립트 없이도 동작한다: `~/.vimrc`와 `~/.vim/plug-bundles.vim`만 있으면 vim을 처음 열 때 vim-plug와 플러그인이 자동 설치된다.

## colorscheme (solarized8)
- 레포 `.vimrc`는 tar.gz 방식 경로(`~/.vim/pack/themes/opt/solarized8/...`)에 파일이 있을 때만 `colorscheme solarized8`을 적용한다.
- vim-plug는 같은 플러그인을 `~/.vim/plugged/vim-solarized8/`에 받으므로, 스크립트가 생성하는 `~/.vimrc`에서 이 경로를 `plugged` 경로로 바꾼다(레포 `.vimrc`는 그대로). `--dry-run`의 diff에서 확인할 수 있다.

## docker 컨테이너(Ubuntu)에서 시험하기
`vim`, `git`, `curl`, `ctags`는 스크립트가 설치한다(ubuntu 이미지는 패키지 목록이 비어 있어 `apt-get update`도 자동으로 한다). 호스트에서:
```bash
docker cp ~/config_ready_to_use <컨테이너>:/root/config_ready_to_use
docker exec -it -e LANG=C.UTF-8 -e TERM=xterm-256color <컨테이너> bash /root/config_ready_to_use/vim-install-PlugInstall_version/install-vim-env.sh
docker exec -it -e LANG=C.UTF-8 -e TERM=xterm-256color <컨테이너> vim
```
- ctags 외의 도구(tmux 등)는 설치하지 않는다.
- go가 없는 컨테이너에서는 개발용 플러그인이 설치되지 않는다. go를 설치한 뒤 스크립트를 다시 실행하면 아래 "go가 있을 때" 단계가 적용된다.

2단계(go 설치 후 재실행)는 컨테이너 안(root)에서 한다. 레포 루트의 `install_go-latest.sh`는 `linux-amd64`만 받고 `wget`/`sudo`를 쓰므로, arm64(Apple Silicon) 컨테이너에서는 쓸 수 없다.
```bash
V=$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -1)
curl -fsSL "https://go.dev/dl/${V}.linux-$(dpkg --print-architecture).tar.gz" | tar -C /usr/local -xz
export PATH=$PATH:/usr/local/go/bin && go version     # 2026-12-06 go1.27.4 linux/arm64 로 확인(사용자 실행)
bash /root/config_ready_to_use/vim-install-PlugInstall_version/install-vim-env.sh    # 다시 실행. 여러 번 실행해도 된다
```

## macOS
- Homebrew가 없으면 [`../README-for-MacOS`](../README-for-MacOS) 2절(Homebrew 설치, `brew shellenv`를 `~/.bash_profile`에 추가)을 먼저 따른다. 스크립트는 brew를 대신 설치하지 않는다.
- 맥 기본 `/bin/bash`는 3.2다. 스크립트는 bash 3.2에서도 돌도록 bash 4 문법(배열 등)을 쓰지 않는다.
- macOS의 `/usr/bin/ctags`는 BSD ctags라서 taglist, tagbar가 쓸 수 없다. 그래서 `ctags --version`이 Universal/Exuberant가 아니면 `brew install universal-ctags`를 한다. `.vimrc`도 맥에서는 `/opt/homebrew/bin/ctags`를 가리킨다.
- `/usr/bin/git`은 Xcode Command Line Tools가 없으면 설치 창만 띄우므로, 그 경우 `brew install git`을 한다.
- `coc.nvim`용 node는 go가 있는 기기에서 스크립트가 설치한다(아래 "go가 있을 때"). 기존 방식에서 `build/index.js not found` 오류가 났던 것(`README-for-MacOS` 3절 (2))은 tar.gz로 푼 `coc.nvim`에 빌드 결과가 없어서였다. 이 방식은 `release` 브랜치를 git으로 받으므로 `npm ci`가 필요 없을 것으로 예상하지만 아직 확인하지 않았다.
- 기존 방식의 `:BundleInstall` 오류(수동으로 푼 `~/.vim/bundle/`과 Vundle의 충돌, `README-for-MacOS` 3절 (1))는 이 방식이 대체한다. 플러그인을 `~/.vim/plugged/`에 git으로 받기 때문이다.

## 개발용 플러그인
- `vim-gitgutter`, `python-mode`, `python.vim`, `python_match.vim`, `pythoncomplete`, `vim-go`, `tagbar`, `coc.nvim`
- go 또는 node가 있는 기기에서만 설치·로드한다. `coc.nvim`은 node가 있을 때만.
- 직접 정하려면 `~/.vimrc.bundles.local`에 `let g:vim_dev = 1`(또는 `0`).

## go가 있을 때 (개발 기기)
`go`가 있거나 `VIM_DEV=1`이면 개발 기기로 보고 아래를 추가로 한다. `VIM_DEV=0`이면 하지 않는다.
1. **node(>=16)/npm, cscope 설치** — `coc.nvim`은 node 16.18 이상이 필요하다(`package.json`). Ubuntu는 `nodejs npm`, macOS는 `brew install node`. nvm으로 설치한 node도 인정한다. 버전이 16 미만이면 설치 대상으로 본다.
2. **Go 도구를 `go install`** — `gopls`, `goimports`, `dlv`, `golangci-lint`, `staticcheck`(vim-go의 도구 목록과 이 맥북에 설치된 것), `gotags`(`.gotagscope.vim`의 `:MakeTags`). 이미 `$GOBIN`(없으면 `$GOPATH/bin`)에 있으면 건너뛴다. 처음에는 빌드에 몇 분 걸린다. 건너뛰려면 `NO_GO_TOOLS=1`.
3. **vim 플러그인** — `vim-go`, `python-mode` 등 개발용 플러그인과 `coc.nvim`을 설치한다(`plug-bundles.vim`).
4. **coc 확장** — `coc-go`, `coc-json`, `coc-clangd`(이 맥북에 `:CocInstall`로 설치한 세 개)는 `g:coc_global_extensions`에 지정돼 있어서, vim을 열면 없는 것만 coc가 자동으로 설치한다(npm 필요). `coc-clangd`는 clangd 바이너리가 따로 필요하다.

나중에 go를 설치했다면: 스크립트를 다시 실행한다(여러 번 실행해도 된다). 또는 vim만 열어도 `go`가 감지되어 개발용 플러그인이 자동 설치된다. 이때 node와 Go 도구는 스크립트가 설치하므로, 없으면 vim을 열 때 안내 메시지가 나온다.
- 이 맥북의 `GOPATH`는 `~/src/gopath`이고 컨테이너는 기본값 `~/go`다. 도구 위치만 다르고 vim-go가 `go env`로 찾는다.
- 이 단계의 `go install`, `apt-get`/`brew` 설치, coc 확장 자동 설치는 네트워크가 필요하다.

## 관리
- 설정을 고칠 때는 레포의 `.vimrc`를 고치고 스크립트를 다시 실행한다(`~/.vimrc`는 생성된 파일).
- 플러그인을 추가·삭제할 때는 `plug-bundles.vim`을 고친다. 그다음 vim에서 `:PlugInstall` 또는 `:PlugClean`.
- 버전 고정: `:PlugSnapshot ~/snapshot.vim`으로 현재 커밋을 기록할 수 있다.
- 기존 Vundle 플러그인(`~/.vim/bundle/`)은 건드리지 않는다. 새 방식으로 완전히 옮긴 뒤 필요 없으면 직접 지운다.

## 작업 이력과 맥락 (다른 Claude Code 세션용)
표기: **[확인됨]** 직접 실행·조회로 확인, **[사용자 진술]** 사용자가 알려 준 것, **[미확인]** 아직 시험하지 않음.

### 배경과 목표
- 기존 방식은 `_.vim_2026_0320.tar.gz`를 `~/.vim`에 풀고 Vundle을 쓴다. tar.gz에는 플러그인의 `.git`이 없어서 `:BundleInstall`이 제대로 동작하지 않는다. **[사용자 진술]**
- 목표: 작업 맥(Apple Silicon, Homebrew)의 vim(+go) 설정을 Ubuntu(docker)와 macOS에서 같게 재현한다. 범위는 vim만이다(tmux, ble.sh, bashrc는 제외). **[사용자 진술]**
- 시험 환경: docker `ubuntu`(24.04). 맥이 arm64라 컨테이너도 arm64다. 이미지는 최소 구성이라 vim, git, curl, ctags, go가 없다. **[확인됨]**
- 기준이 된 맥의 구성(읽기 전용으로 조사): go 도구는 `GOPATH/bin`의 gopls, goimports, dlv, golangci-lint, staticcheck, gotags. coc 확장은 coc-go, coc-json, coc-clangd(`:CocInstall`로 수동 설치, `.vimrc`에는 지정 없음). node 22(nvm), `coc.nvim`은 node 16.18 이상 필요. ctags는 Homebrew의 Universal. colorscheme은 solarized8. **[확인됨]**

### 타임라인
| 단계 | 내용 | 결과 |
|---|---|---|
| 1 | 다른 세션이 vim-plug 방식 도입 (`9c1b1fe`, `0fa1340`) | 커밋 제목으로만 확인 |
| 2 | 컨테이너 1차 (2026-12-06) | 플러그인 9개 설치. colorscheme 미적용, taglist 경고, NERDTree 메뉴 확장 없음 **[확인됨]** |
| 3 | `716816b` 수정 | solarized8 경로 치환, `dotvim/nerdtree_plugin/` 추가, `.gopls.vim`/`.gotagscope.vim` 복사, helptags, vim/git/curl/ctags 자동 설치(apt-get/brew) |
| 4 | 컨테이너 2차 (새 컨테이너, go 없음) | `colors_name=solarized8`, `:messages` 비어 있음, taglist 경고 없음, universal-ctags 5.9.0 설치 **[확인됨]**. NERDTree `Ctrl-e`, undotree 정상 **[사용자 진술]** |
| 5 | 컨테이너 3차 (go 1.27.4 설치 후 `install-vim-plug.sh` 재실행) | 개발용 플러그인 16개 설치, `:PlugStatus` 전부 OK, `g:vim_dev=1` 자동 판정 **[확인됨]**. 하지만 node/npm/cscope가 없어 `coc.nvim` 미설치, Go 도구가 없어 `.go` 파일을 열면 `vim-go: could not find 'gopls'`가 나옴 **[확인됨]**. 이 단계에는 node/Go 도구 설치가 없었다. |
| 6 | 이 변경 | go가 있을 때 node/npm/cscope 설치, Go 도구 6개 `go install`, coc 확장 지정(`g:coc_global_extensions`), 스크립트 이름을 `install-vim-env.sh`로 변경. **시험 대기 [미확인]** |

### 문제와 원인
| 증상 | 원인 | 조치 |
|---|---|---|
| colorscheme이 적용되지 않음 | 레포 `.vimrc`가 tar.gz 방식 경로(`~/.vim/pack/themes/opt/solarized8/...`)에 파일이 있을 때만 `colorscheme solarized8`을 실행한다. vim-plug는 `~/.vim/plugged/vim-solarized8`에 설치한다. | 생성하는 `~/.vimrc`에서 경로를 치환 |
| NERDTree 파일 추가·이동·삭제 메뉴 없음 | `dotvim/`에 `nerdtree_plugin/`이 빠져 있었다. | 추가(이 맥의 것과 동일) |
| taglist 경고 | ctags 없음. taglist는 로드할 때 `ctags` 실행 파일 유무만 본다. | ctags 설치 |
| 맥의 `/usr/bin/ctags`는 쓸 수 없음 | BSD ctags라서 `--version` 미지원 | Universal/Exuberant 여부를 `ctags --version`으로 판정 |
| `,e` 오류 `E605 NERDTree.InvalidArgumentsError: / should be under /` | 파일이 없는 `[No Name]` 버퍼에서 `:NERDTreeFind`를 하면 난다. 맥에서도 cwd가 `/`이면 재현. 파일을 연 상태에서는 정상. **설치 문제가 아니다.** `Ctrl-e`는 정상. 내부 원인 코드는 읽지 않았다. | 조치 없음(필요하면 `.vimrc`의 `<leader>e`에 가드) |
| go가 없으면 개발용 플러그인 미설치 | `g:vim_dev`가 go 또는 node 유무로 결정된다. | 설계대로. go 설치 후 재실행 |
| `install_go-latest.sh`를 컨테이너에서 못 씀 | amd64 전용, wget/sudo 사용 | 위 "docker 컨테이너" 절의 curl 방식 |
| vim 점검이 조용히 실패 | vim의 `-c`는 10개까지만 받는다. | 점검은 `vim -es -S <스크립트>` |
| 맥 기본 bash 3.2 | 배열 등 bash 4 문법은 `set -u`에서 오류 | 스크립트에서 쓰지 않음 |

### 작업 규칙 (이 폴더를 만지는 세션이 지킬 것)
- **작업 맥의 설정(`~/.vim`, `~/.vimrc`, `~/.bashrc` 등)은 수정하지 않고 읽기만 한다.** 맥에서 vim을 점검할 때는 `vim -N -u ~/.vimrc -i NONE -es -S <스크립트>`처럼 설정을 읽기만 하고 `.viminfo`를 쓰지 않는 방식을 쓴다. **[사용자 지시, 2026-12-06]** 같은 날 파일 변경 시각으로 맥 설정이 수정되지 않았음을 확인했다(그 사이 바뀐 것은 Docker Desktop이 넣은 PATH 줄과 사용자의 vim 사용 기록뿐). **[확인됨]**
- 점검과 시험은 docker 컨테이너에서 `docker exec`로 읽기 전용 확인을 한다.
- 레포 파일은 초안(또는 diff)을 보여 주고 승인받은 뒤에 쓴다. 고치기 전에 백업을 만든다.
- 설치 스크립트는 Claude가 실행하지 않고 `bash -n`(5.x와 맥 `/bin/bash` 3.2)으로 문법만 검사한다. 실행은 사용자가 한다.
- `*.tar.gz`는 열거나 풀거나 바꾸지 않는다. 비교가 필요하면 사용자가 풀어 둔 해제본(`/tmp/.vim`)을 읽는다.
- 커밋과 푸시는 사용자가 요청할 때만 한다. 커밋 메시지에 `Co-Authored-By` 줄을 넣지 않는다.
- 개인 정보(이메일, 회사 호스트명 등)는 이 README에 쓰지 않는다.

### 미확인·열린 항목
- coc 확장(`coc-go`, `coc-json`, `coc-clangd`)이 vim을 열 때 실제로 자동 설치되는지. 동작은 coc 문서(`g:coc_global_extensions`)로만 확인했다.
- `goimports@master` 등 `go install` 6개가 컨테이너에서 모두 성공하는지, 걸리는 시간.
- Ubuntu 24.04의 `nodejs`가 16 이상인지(스크립트는 `node -v`로 판정한다).
- `coc-clangd`가 쓸 `clangd` 바이너리는 컨테이너에 없다. 필요 없으면 `plug-bundles.vim`의 확장 목록에서 뺀다.
- `.vimrc`의 `<leader>e` 매핑에 "파일 버퍼일 때만 `NERDTreeFind`" 가드를 넣을지: 사용자 결정 대기.
- 레포 `CLAUDE.md`에 "맥 설정은 읽기만" 규칙을 넣을지: 사용자 결정 대기.
