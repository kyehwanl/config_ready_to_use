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
| `dotvim/` | `~/.vim/` | 플러그인 관리자 없이 직접 넣은 파일(NERD_tree, taglist, srcexpl, trinity, surround, DoxygenToolkit, snipMate, solarized 색상, 스니펫) |
| (생성) | `~/.vimrc` | 레포 `.vimrc`에서 Vundle 부분만 `source ~/.vim/plug-bundles.vim`으로 바꾼 파일 |

## 설치
```bash
bash vim-install-PlugInstall_version/install-vim-plug.sh --dry-run   # 바뀔 내용만 확인
bash vim-install-PlugInstall_version/install-vim-plug.sh             # 설치
VIM_DEV=1 bash vim-install-PlugInstall_version/install-vim-plug.sh   # 개발용 플러그인 강제 설치(0이면 제외)
```
- 필요한 명령: `vim`, `git`, `curl`, `awk`
- 덮어쓰는 파일은 `~/.vim-plug-install-backup/<시각>/`에 백업한다. 여러 번 실행해도 된다.
- 스크립트 없이도 동작한다: `~/.vimrc`와 `~/.vim/plug-bundles.vim`만 있으면 vim을 처음 열 때 vim-plug와 플러그인이 자동 설치된다.

## 개발용 플러그인
- `vim-gitgutter`, `python-mode`, `python.vim`, `python_match.vim`, `pythoncomplete`, `vim-go`, `tagbar`, `coc.nvim`
- go 또는 node가 있는 기기에서만 설치·로드한다. `coc.nvim`은 node가 있을 때만.
- 직접 정하려면 `~/.vimrc.bundles.local`에 `let g:vim_dev = 1`(또는 `0`).

## 관리
- 설정을 고칠 때는 레포의 `.vimrc`를 고치고 스크립트를 다시 실행한다(`~/.vimrc`는 생성된 파일).
- 플러그인을 추가·삭제할 때는 `plug-bundles.vim`을 고친다. 그다음 vim에서 `:PlugInstall` 또는 `:PlugClean`.
- 버전 고정: `:PlugSnapshot ~/snapshot.vim`으로 현재 커밋을 기록할 수 있다.
- 기존 Vundle 플러그인(`~/.vim/bundle/`)은 건드리지 않는다. 새 방식으로 완전히 옮긴 뒤 필요 없으면 직접 지운다.
