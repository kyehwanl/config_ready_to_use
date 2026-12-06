# vim 설치: vim-plug 방식

기존 방식(`_.vim_*.tar.gz`를 풀어 `~/.vim`을 덮어쓰고 Vundle 사용)과 별개로 쓰는 새 방식이다. 기존 방식과 레포의 `.vimrc`는 바꾸지 않는다.

## 왜 바꾸나
- tar.gz는 플러그인을 `.git` 없이 담아서, 풀고 나면 Vundle이 업데이트하지 못한다(`!` 오류). 지우고 다시 받는 일이 생긴다.
- 이 방식은 플러그인 목록만 관리한다. 플러그인은 설치할 때 git으로 받으므로 업데이트(`:PlugUpdate`)가 된다.
- vim-plug는 병렬로 설치하고, 필요할 때만 불러오는 지연 로딩을 지원한다(`vim-go`는 Go 파일, `python-mode`는 Python 파일을 열 때만).

## 구성
| 파일 | 설치 위치 | 내용 |
|---|---|---|
| `install-vim-plug.sh` | - | 설치 스크립트 (Linux 우선, macOS 포함) |
| `plug-bundles.vim` | `~/.vim/plug-bundles.vim` | vim-plug 자동 설치 + 플러그인 목록 |
| `dotvim/` | `~/.vim/` | 플러그인 관리자 없이 직접 넣은 파일(NERD_tree와 `nerdtree_plugin/` 메뉴 확장, taglist, srcexpl, trinity, surround, DoxygenToolkit, snipMate, solarized 색상, 스니펫) |
| (레포 루트) `.gopls.vim`, `.gotagscope.vim` | `~/` | `.vimrc`가 있으면 `source`하는 Go/coc 단축키, 태그·cscope 자동 로드 설정 |
| (생성) | `~/.vimrc` | 레포 `.vimrc`에서 Vundle 부분만 `source ~/.vim/plug-bundles.vim`으로 바꾼 파일 |

## 설치
```bash
bash vim-install-PlugInstall_version/install-vim-plug.sh --dry-run   # 바뀔 내용만 확인
bash vim-install-PlugInstall_version/install-vim-plug.sh             # 설치
VIM_DEV=1 bash vim-install-PlugInstall_version/install-vim-plug.sh   # 개발용 플러그인 강제 설치(0이면 제외)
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
docker exec -it -e LANG=C.UTF-8 -e TERM=xterm-256color <컨테이너> bash /root/config_ready_to_use/vim-install-PlugInstall_version/install-vim-plug.sh
docker exec -it -e LANG=C.UTF-8 -e TERM=xterm-256color <컨테이너> vim
```
- ctags 외의 도구(tmux 등)는 설치하지 않는다.
- 이 맥북과 같은 플러그인 세트(`coc.nvim`, `vim-go`, `python-mode` 등)를 받으려면 `VIM_DEV=1`로 실행한다. 단 `coc.nvim`은 node가 있을 때만 설치되고, `vim-go`는 go가 있어야 쓸모가 있다.

## macOS
- Homebrew가 없으면 [`../README-for-MacOS`](../README-for-MacOS) 2절(Homebrew 설치, `brew shellenv`를 `~/.bash_profile`에 추가)을 먼저 따른다. 스크립트는 brew를 대신 설치하지 않는다.
- 맥 기본 `/bin/bash`는 3.2다. 스크립트는 bash 3.2에서도 돌도록 bash 4 문법(배열 등)을 쓰지 않는다.
- macOS의 `/usr/bin/ctags`는 BSD ctags라서 taglist, tagbar가 쓸 수 없다. 그래서 `ctags --version`이 Universal/Exuberant가 아니면 `brew install universal-ctags`를 한다. `.vimrc`도 맥에서는 `/opt/homebrew/bin/ctags`를 가리킨다.
- `/usr/bin/git`은 Xcode Command Line Tools가 없으면 설치 창만 띄우므로, 그 경우 `brew install git`을 한다.
- `coc.nvim`을 쓰려면 node가 필요하다(`brew install node`, Ubuntu는 `apt-get install nodejs`). 스크립트는 node를 설치하지 않는다. 기존 방식에서 `build/index.js not found` 오류가 났던 것(`README-for-MacOS` 3절 (2))은 tar.gz로 푼 `coc.nvim`에 빌드 결과가 없어서였다. 이 방식은 `release` 브랜치를 git으로 받으므로 `npm ci`가 필요 없을 것으로 예상하지만 아직 확인하지 않았다.
- 기존 방식의 `:BundleInstall` 오류(수동으로 푼 `~/.vim/bundle/`과 Vundle의 충돌, `README-for-MacOS` 3절 (1))는 이 방식이 대체한다. 플러그인을 `~/.vim/plugged/`에 git으로 받기 때문이다.

## 개발용 플러그인
- `vim-gitgutter`, `python-mode`, `python.vim`, `python_match.vim`, `pythoncomplete`, `vim-go`, `tagbar`, `coc.nvim`
- go 또는 node가 있는 기기에서만 설치·로드한다. `coc.nvim`은 node가 있을 때만.
- 직접 정하려면 `~/.vimrc.bundles.local`에 `let g:vim_dev = 1`(또는 `0`).

## 관리
- 설정을 고칠 때는 레포의 `.vimrc`를 고치고 스크립트를 다시 실행한다(`~/.vimrc`는 생성된 파일).
- 플러그인을 추가·삭제할 때는 `plug-bundles.vim`을 고친다. 그다음 vim에서 `:PlugInstall` 또는 `:PlugClean`.
- 버전 고정: `:PlugSnapshot ~/snapshot.vim`으로 현재 커밋을 기록할 수 있다.
- 기존 Vundle 플러그인(`~/.vim/bundle/`)은 건드리지 않는다. 새 방식으로 완전히 옮긴 뒤 필요 없으면 직접 지운다.
