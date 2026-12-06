#!/usr/bin/env bash
# vim 을 vim-plug 방식으로 설치한다 (Ubuntu/Debian, macOS).
#
# 하는 일
#   0) vim, git, curl, ctags(Universal/Exuberant) 중 없는 것을 설치한다.
#      Ubuntu/Debian: apt-get (패키지 목록이 비어 있으면 apt-get update 먼저. root 가 아니면 sudo)
#      macOS: Homebrew (brew 가 없으면 README-for-MacOS 2절을 안내만 하고 설치하지 않는다)
#      go 가 있는 기기(또는 VIM_DEV=1)에서는 coc.nvim 용 node(>=20)/npm 과 cscope 도 설치한다.
#      (Ubuntu 의 apt nodejs 는 18 이라 coc 가 죽는다. Ubuntu/Debian 은 nodejs.org 의 tar.gz 를 /usr/local 에 설치한다.)
#   1) 레포의 .vimrc 에서 Vundle 부분만 "source ~/.vim/plug-bundles.vim" 으로 바꾼 ~/.vimrc 를 만든다.
#      (.vimrc 의 나머지 설정은 그대로. 레포의 .vimrc 자체는 바꾸지 않는다.)
#   2) plug-bundles.vim 과 dotvim/ (직접 넣은 플러그인·색상·스니펫) 을 ~/.vim/ 에 복사한다.
#   3) ~/.gopls.vim, ~/.gotagscope.vim 을 ~/ 에 복사한다 (.vimrc 가 있으면 source 한다).
#      make_gotags.sh 는 ~/.local/bin 에 설치한다 (프로젝트 루트에서 gotags/cscope/ctags 생성).
#      .bashrc .bash_aliases .go 는 같은 파일이면 건드리지 않고, 다르면 백업 후 덮어쓴다.
#      (.bashrc 가 ~/.bash_aliases 와 ~/.go 를 읽는다. macOS 는 기본으로 건너뜀: INSTALL_SHELL=1 로 허용)
#   4) vim-plug 를 받고 플러그인을 설치한다 (vim -es +PlugInstall).
#   5) go 가 있는 기기(또는 VIM_DEV=1)에서는 Go 도구를 go install 로 설치한다:
#      vim-go 의 :GoInstallBinaries 목록 15개(asmfmt dlv errcheck fillstruct godef goimports revive gopls golangci-lint
#      staticcheck gomodifytags gotags impl motion iferr)와 같다. 이 맥북의 GOPATH/bin 에도 같은 15개가 있다.
#      coc.nvim 확장(coc-go coc-json coc-clangd)은 plug-bundles.vim 이 지정해 두어서 vim 을 열 때 자동 설치된다.
#   덮어쓰는 파일은 ~/.vim-plug-install-backup/<시각>/ 에 백업한다. 여러 번 실행해도 된다.
#
# 사용법
#   bash install-vim-env.sh            설치
#   bash install-vim-env.sh --dry-run  ~/.vimrc 를 만들 내용과 원본 .vimrc 의 차이만 보여 줌 (아무것도 바꾸지 않음)
#   bash install-vim-env.sh --no-install  vim/git/curl/ctags 설치 단계를 건너뜀
#   VIM_DEV=1 bash install-vim-env.sh  개발용 플러그인 설치 여부를 직접 지정(1/0) → ~/.vimrc.bundles.local 에 기록
#   NO_CTAGS=1 bash install-vim-env.sh ctags 설치 확인을 건너뜀
#   NO_GO_TOOLS=1 bash install-vim-env.sh  Go 도구(go install) 단계를 건너뜀
#   NO_SHELL=1 bash install-vim-env.sh     .bashrc .bash_aliases .go 복사를 건너뜀 (macOS 는 INSTALL_SHELL=1 일 때만 복사)
# (macOS 기본 bash 3.2 에서도 동작하도록 배열 등 bash 4 문법은 쓰지 않는다.)
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(dirname "$HERE")
SRC_VIMRC="$REPO/.vimrc"
ts=$(date +%Y%m%d-%H%M%S)
BACKUP="$HOME/.vim-plug-install-backup/$ts"
DRYRUN=0
NO_INSTALL=0
for a in "$@"; do
  case "$a" in
    --dry-run)    DRYRUN=1 ;;
    --no-install) NO_INSTALL=1 ;;
    *) echo "알 수 없는 옵션: $a" >&2; exit 1 ;;
  esac
done

OS=$(uname -s)   # Linux | Darwin

have() { command -v "$1" >/dev/null 2>&1; }

run() {  # dry-run 이면 명령만 출력한다
  if [ "$DRYRUN" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi
}

# 공식 tar.gz 로 설치한 go(/usr/local/go)는 PATH 에 없을 수 있다.
if ! have go && [ -x /usr/local/go/bin/go ]; then export PATH="$PATH:/usr/local/go/bin"; fi

# 개발 기기(vim-go, coc.nvim 등을 쓰는 기기) 판정: VIM_DEV=1/0 이 우선이고, 없으면 go 가 있으면 개발 기기다.
DEV=0
if [ -n "${VIM_DEV:-}" ]; then
  if [ "$VIM_DEV" = 1 ]; then DEV=1; fi
elif have go; then
  DEV=1
fi

# macOS 의 /usr/bin/git 은 Xcode Command Line Tools 가 없으면 설치 창만 띄우는 껍데기라서 따로 확인한다.
git_ok() {
  have git || return 1
  if [ "$OS" = Darwin ] && [ "$(command -v git)" = /usr/bin/git ]; then
    xcode-select -p >/dev/null 2>&1
  fi
}

# taglist, tagbar 는 Universal 또는 Exuberant ctags 가 필요하다. macOS 의 /usr/bin/ctags 는 BSD ctags 라서 안 된다.
ctags_ok() {
  have ctags && ctags --version 2>&1 | grep -qE 'Universal Ctags|Exuberant Ctags'
}

# 현재 coc.nvim release 빌드는 Node 20 이상이 필요하다(RegExp 'v' 플래그). Node 18 에서는
# "SyntaxError: Invalid flags supplied to RegExp constructor 'v'" 로 coc 가 시작 직후 죽는다.
# nvm 으로 설치한 node(v20 이상)도 인정한다(.vimrc 가 nvm 경로를 찾는다).
node_ok() {
  if have node; then
    nv=$(node -v 2>/dev/null | sed 's/^v//; s/\..*//')
    if [ -n "$nv" ] && [ "$nv" -ge 20 ] 2>/dev/null; then return 0; fi
  fi
  ls "$HOME"/.nvm/versions/node/v[2-9][0-9]*/bin/node >/dev/null 2>&1
}

# Ubuntu/Debian: nodejs.org 의 최신 NODE_MAJOR(기본 22).x tar.gz 를 /usr/local/lib/nodejs 에 풀고 /usr/local/bin 에 링크한다.
# (errexit 가 꺼진 상태로 호출되므로 실패를 직접 확인한다.)
install_node_linux() {
  case "$(uname -m)" in
    x86_64|amd64)  na=x64 ;;
    aarch64|arm64) na=arm64 ;;
    *) echo "지원하지 않는 아키텍처($(uname -m)): node(>=20)를 직접 설치하세요." >&2; return 1 ;;
  esac
  nbase="https://nodejs.org/dist/latest-v${NODE_MAJOR:-22}.x"
  nfile=$(curl -fsSL "$nbase/SHASUMS256.txt" | grep -o "node-v[0-9.]*-linux-$na\.tar\.gz" | head -1)
  if [ -z "$nfile" ]; then echo "nodejs.org 에서 node 파일 이름을 찾지 못했습니다(네트워크 확인)." >&2; return 1; fi
  ndir=/usr/local/lib/nodejs
  echo "node 설치: $nfile -> $ndir (+ /usr/local/bin 링크)"
  if [ "$DRYRUN" = 1 ]; then echo "[dry-run] curl $nbase/$nfile | tar -C $ndir -xz"; return 0; fi
  $SUDO mkdir -p "$ndir" || return 1
  curl -fsSL "$nbase/$nfile" | $SUDO tar -C "$ndir" -xz || { echo "node 다운로드/해제에 실패했습니다." >&2; return 1; }
  nroot="$ndir/${nfile%.tar.gz}"
  for nb in node npm npx; do $SUDO ln -sf "$nroot/bin/$nb" "/usr/local/bin/$nb" || return 1; done
  hash -r
  echo "node $(node -v), npm $(npm -v)"
}

# ---- 0) 없는 것 설치 (vim git curl ctags, 개발 기기는 node cscope 도) ----
missing=""   # 패키지가 아니라 명령 이름 (공백으로 구분)
have vim || missing="$missing vim"
git_ok   || missing="$missing git"
have curl || missing="$missing curl"
if [ -z "${NO_CTAGS:-}" ]; then
  ctags_ok || missing="$missing ctags"
fi
if [ "$DEV" = 1 ]; then
  node_ok   || missing="$missing node"
  have cscope || missing="$missing cscope"   # .gotagscope.vim 의 :MakeTags 가 사용
fi

install_missing() {
  if [ -z "$missing" ]; then return 0; fi
  echo "설치가 필요한 것:$missing"
  if [ "$NO_INSTALL" = 1 ]; then echo "--no-install: 설치하지 않습니다."; return 0; fi
  case "$OS" in
    Darwin)
      if ! have brew; then
        for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
          if [ -x "$b" ]; then eval "$("$b" shellenv)"; break; fi
        done
      fi
      if ! have brew; then
        echo "Homebrew 가 없습니다. 레포의 README-for-MacOS 2절(또는 https://brew.sh)을 보고 설치한 뒤 다시 실행하세요. (필요:$missing)" >&2
        return 1
      fi
      pkgs=""
      for c in $missing; do
        if [ "$c" = ctags ]; then pkgs="$pkgs universal-ctags"; else pkgs="$pkgs $c"; fi
      done
      run brew install $pkgs
      ;;
    Linux)
      if ! have apt-get; then
        echo "apt-get 이 없어 자동 설치를 하지 않습니다(Ubuntu/Debian 만 지원). 직접 설치하세요:$missing" >&2
        return 1
      fi
      SUDO=""
      if [ "$(id -u)" -ne 0 ]; then
        if ! have sudo; then
          echo "root 가 아니고 sudo 도 없습니다. root 로 실행하세요: apt-get update && apt-get install -y$missing" >&2
          return 1
        fi
        SUDO="sudo"
      fi
      export DEBIAN_FRONTEND=noninteractive
      # 패키지 목록이 비어 있으면(예: docker ubuntu 이미지) apt-get update 를 먼저 한다.
      need_update=0
      for c in $missing; do
        if [ "$c" = node ]; then continue; fi   # node 는 apt 가 아니라 nodejs.org 에서 받는다
        p=$c
        if [ "$c" = ctags ]; then p=universal-ctags; fi
        apt-cache show "$p" >/dev/null 2>&1 || need_update=1
      done
      if [ "$need_update" = 1 ]; then run $SUDO apt-get update; fi
      pkgs=""
      want_node=0
      for c in $missing; do
        if [ "$c" = ctags ]; then
          if apt-cache show universal-ctags >/dev/null 2>&1; then pkgs="$pkgs universal-ctags"; else pkgs="$pkgs ctags"; fi
        elif [ "$c" = node ]; then
          want_node=1   # apt 의 nodejs 는 18(Ubuntu 24.04)이라 coc 가 죽는다
        else
          pkgs="$pkgs $c"
        fi
      done
      if [ -n "$pkgs" ]; then run $SUDO apt-get install -y $pkgs; fi
      if [ "$want_node" = 1 ]; then install_node_linux; fi
      ;;
    *)
      echo "지원하지 않는 OS($OS): 직접 설치하세요:$missing" >&2
      return 1
      ;;
  esac
}
install_missing || echo "자동 설치를 하지 못했습니다(위 메시지). 필수 명령이 없으면 아래에서 중단합니다." >&2

for bin in vim git curl awk; do
  if ! have "$bin"; then
    if [ "$DRYRUN" = 1 ]; then echo "[dry-run] 필요한 명령이 없습니다: $bin (실제 실행 시 설치될 예정)"; continue; fi
    echo "필요한 명령이 없습니다: $bin" >&2; exit 1
  fi
done
[ -f "$SRC_VIMRC" ] || { echo "원본 .vimrc 가 없습니다: $SRC_VIMRC" >&2; exit 1; }

# ---- 1) ~/.vimrc 생성 ----
gen=$(mktemp "${TMPDIR:-/tmp}/vimrc-plug.XXXXXX")
trap 'rm -f "$gen"' EXIT
{
  echo "\" 이 파일은 install-vim-env.sh 가 config_ready_to_use/.vimrc 에서 생성했다 ($ts)."
  echo "\" Vundle 부분만 ~/.vim/plug-bundles.vim 으로 바뀌었다. 설정을 고칠 때는 레포의 .vimrc 를 고치고 다시 설치한다."
  awk '
    BEGIN { state = 0; starts = 0 }
    /^[[:space:]]*set rtp[+]=~\/\.vim\/bundle\/Vundle\.vim/ {
      print "        \" (vim-plug 방식: Vundle 대신 아래 Bundles 에서 ~/.vim/plug-bundles.vim 을 source 한다)"; next }
    /^[[:space:]]*call vundle#rc\(\)/ { next }
    state == 0 && /^[[:space:]]*Bundle .VundleVim\/Vundle\.vim./ {
      state = 1; starts++
      print "    \" vim-plug 플러그인 목록 (install-vim-env.sh)"
      print "    if filereadable(expand(\"~/.vim/plug-bundles.vim\"))"
      print "        source ~/.vim/plug-bundles.vim"
      print "    endif"
      print ""
      next }
    state == 1 && /^" }/ { state = 2; print; next }
    state == 1 { next }
    { print }
    END { if (starts != 1 || state != 2) exit 3 }
  ' "$SRC_VIMRC"
} >"$gen" || { echo "원본 .vimrc 에서 Vundle 부분을 찾지 못했습니다. .vimrc 구조가 바뀌었는지 확인하세요." >&2; exit 1; }

# 레포 .vimrc 는 tar.gz 방식의 solarized8 경로(~/.vim/pack/themes/opt/solarized8)가 있을 때만 colorscheme 을 적용한다.
# vim-plug 는 같은 플러그인을 ~/.vim/plugged/vim-solarized8 에 받으므로, 생성하는 ~/.vimrc 에서 경로를 바꾼다.
sed 's#~/\.vim/pack/themes/opt/solarized8#~/.vim/plugged/vim-solarized8#g' "$gen" >"$gen.sub" && mv "$gen.sub" "$gen"
if grep -n "pack/themes/opt" "$gen"; then
  echo "경고: 생성한 vimrc 에 tar.gz 방식 경로(pack/themes/opt)가 남아 있습니다(위 줄). colorscheme 이 적용되지 않을 수 있습니다." >&2
fi

if grep -nE "vundle#rc|^[[:space:]]*Bundle " "$gen"; then
  echo "생성한 vimrc 에 Vundle 설정이 남아 있습니다(위 줄). 중단합니다." >&2; exit 1
fi

if [ "$DRYRUN" = 1 ]; then
  echo "=== dry-run: 원본 .vimrc 와 생성될 ~/.vimrc 의 차이 ==="
  diff "$SRC_VIMRC" "$gen" || true
  echo "=== dry-run: 개발용 설정 (DEV=$DEV) ==="
  if [ "$DEV" = 1 ]; then
    echo "node(>=20)/npm, cscope 를 확인·설치하고, vim-go 의 Go 도구 15개를 go install 합니다(이미 있으면 건너뜀)."
  else
    echo "go 가 없어 개발용 설치를 하지 않습니다. (VIM_DEV=1 로 강제할 수 있음)"
  fi
  echo "=== dry-run: 셸 파일 (.bashrc .bash_aliases .go) ==="
  if [ -n "${NO_SHELL:-}" ]; then
    echo "NO_SHELL: 건너뜁니다."
  elif [ "$OS" = Darwin ] && [ -z "${INSTALL_SHELL:-}" ]; then
    echo "macOS: 기존 셸 설정을 보호하려고 기본으로 건너뜁니다. (INSTALL_SHELL=1 로 허용)"
  else
    for f in .bashrc .bash_aliases .go; do
      if [ ! -f "$REPO/$f" ]; then continue; fi
      if [ -e "$HOME/$f" ] && cmp -s "$REPO/$f" "$HOME/$f"; then echo "이미 같음(건너뜀): ~/$f"
      elif [ -e "$HOME/$f" ]; then echo "다름(백업 후 덮어쓸 예정): ~/$f"
      else echo "새로 설치할 예정: ~/$f"; fi
    done
  fi
  exit 0
fi

backup() {  # $1: 덮어쓸 파일 (HOME 기준 경로로 백업)
  [ -e "$1" ] || return 0
  local rel=${1#"$HOME"/}
  mkdir -p "$BACKUP/$(dirname "$rel")"
  cp -Rp "$1" "$BACKUP/$rel"
}

backup "$HOME/.vimrc"
cp "$gen" "$HOME/.vimrc"
echo "설치: ~/.vimrc"

# ---- 2) plug-bundles.vim, dotvim/ 복사 ----
mkdir -p "$HOME/.vim"
backup "$HOME/.vim/plug-bundles.vim"
cp "$HERE/plug-bundles.vim" "$HOME/.vim/plug-bundles.vim"
echo "설치: ~/.vim/plug-bundles.vim"

( cd "$HERE/dotvim" && find . -type f ) | while IFS= read -r f; do
  f=${f#./}
  dst="$HOME/.vim/$f"
  if [ -e "$dst" ] && ! cmp -s "$HERE/dotvim/$f" "$dst"; then backup "$dst"; fi
  mkdir -p "$(dirname "$dst")"
  cp -p "$HERE/dotvim/$f" "$dst"
done
echo "설치: ~/.vim/ 에 dotvim/ 파일 복사"

# dotvim/ 의 :help 태그 생성 (NERDTree, taglist 등)
vim -N -u NONE -i NONE -es +'helptags ~/.vim/doc' +qa </dev/null >/dev/null 2>&1 || true

# .vimrc 가 ~/.gopls.vim, ~/.gotagscope.vim 이 있으면 source 한다 (Go/coc 단축키, 태그·cscope 자동 로드)
for f in .gopls.vim .gotagscope.vim; do
  if [ -f "$REPO/$f" ]; then
    if [ -e "$HOME/$f" ] && ! cmp -s "$REPO/$f" "$HOME/$f"; then backup "$HOME/$f"; fi
    cp -p "$REPO/$f" "$HOME/$f"
    echo "설치: ~/$f"
  fi
done

# make_gotags.sh: 프로젝트 루트에서 gotags/cscope/ctags 를 만든다(필요한 PATH 는 스크립트가 스스로 보강한다).
# ~/.local/bin 에 두면 어느 프로젝트 루트에서든 실행할 수 있고($PWD 사용), 프로젝트 루트에 복사해 두면
# .gotagscope.vim 의 :MakeTags 가 그 복사본을 우선 사용한다.
if [ -f "$REPO/make_gotags.sh" ]; then
  mkdir -p "$HOME/.local/bin"
  if [ -e "$HOME/.local/bin/make_gotags.sh" ] && ! cmp -s "$REPO/make_gotags.sh" "$HOME/.local/bin/make_gotags.sh"; then
    backup "$HOME/.local/bin/make_gotags.sh"
  fi
  cp -p "$REPO/make_gotags.sh" "$HOME/.local/bin/make_gotags.sh"
  chmod +x "$HOME/.local/bin/make_gotags.sh"
  echo "설치: ~/.local/bin/make_gotags.sh"
fi

# .bashrc 는 ~/.bash_aliases 와 ~/.go(GOPATH 와 Go 의 PATH)를 읽는다. 같은 파일이면 건드리지 않고, 다르면 백업한 뒤 덮어쓴다.
# macOS 에서는 기존 셸 설정을 덮어쓰지 않도록 기본으로 건너뛴다(INSTALL_SHELL=1 로 허용). NO_SHELL=1 이면 모든 OS 에서 건너뛴다.
if [ -n "${NO_SHELL:-}" ]; then
  echo "NO_SHELL: 셸 파일(.bashrc .bash_aliases .go) 복사를 건너뜁니다."
elif [ "$OS" = Darwin ] && [ -z "${INSTALL_SHELL:-}" ]; then
  echo "macOS: 기존 셸 설정을 보호하려고 .bashrc .bash_aliases .go 복사를 건너뜁니다. (INSTALL_SHELL=1 로 허용)"
else
  for f in .bashrc .bash_aliases .go; do
    if [ ! -f "$REPO/$f" ]; then continue; fi
    if [ -e "$HOME/$f" ] && cmp -s "$REPO/$f" "$HOME/$f"; then
      echo "이미 같음(건너뜀): ~/$f"
    else
      if [ -e "$HOME/$f" ]; then backup "$HOME/$f"; fi
      cp -p "$REPO/$f" "$HOME/$f"
      echo "설치: ~/$f"
    fi
  done
fi

if [ -n "${VIM_DEV:-}" ]; then
  local_file="$HOME/.vimrc.bundles.local"
  backup "$local_file"
  touch "$local_file"
  grep -v '^let g:vim_dev' "$local_file" >"$gen.local" || true
  echo "let g:vim_dev = $VIM_DEV" >>"$gen.local"
  mv "$gen.local" "$local_file"
  echo "설정: ~/.vimrc.bundles.local 에 let g:vim_dev = $VIM_DEV"
fi

# ---- 3) vim-plug + 플러그인 설치 ----
plug_vim="$HOME/.vim/autoload/plug.vim"
if [ ! -f "$plug_vim" ]; then
  curl -fsLo "$plug_vim" --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
  echo "설치: $plug_vim"
fi
vim -N -u "$HOME/.vimrc" -i NONE -es +'PlugInstall --sync' +qa </dev/null >/dev/null 2>&1 || true
echo "플러그인 (~/.vim/plugged):"
ls -1 "$HOME/.vim/plugged" 2>/dev/null | sed 's/^/  /'

# ---- 5) Go 도구 (개발 기기이고 go 가 있을 때) ----
# vim-go 의 s:packages(plugin/go.vim, :GoInstallBinaries 목록)와 같은 15개. 이 맥북의 GOPATH/bin 에도 같은 15개가 있다.
# vim-go 가 목록을 바꾸면 여기도 맞춘다. (vim 안의 :GoUpdateBinaries 로도 갱신할 수 있다.)
# 빠지면 해당 기능에서 "vim-go: could not find '...'" 가 난다. 예: ]] [[ 는 motion, :GoImpl 은 impl, :GoIfErr 는 iferr.
if [ "$DEV" = 1 ] && [ -z "${NO_GO_TOOLS:-}" ]; then
  if ! have go; then
    echo "go 가 없어 Go 도구를 건너뜁니다. go 를 설치한 뒤 이 스크립트를 다시 실행하세요."
  else
    gobin=$(go env GOBIN)
    if [ -z "$gobin" ]; then gp=$(go env GOPATH); gobin="${gp%%:*}/bin"; fi
    echo "--- Go 도구 (설치 위치: $gobin) ---"
    echo "15개를 받아 빌드하므로 처음에는 몇 분 걸릴 수 있습니다."
    for gopkg in \
        github.com/klauspost/asmfmt/cmd/asmfmt@latest \
        github.com/go-delve/delve/cmd/dlv@latest \
        github.com/kisielk/errcheck@latest \
        github.com/davidrjenni/reftools/cmd/fillstruct@master \
        github.com/rogpeppe/godef@latest \
        golang.org/x/tools/cmd/goimports@master \
        github.com/mgechev/revive@latest \
        golang.org/x/tools/gopls@latest \
        github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest \
        honnef.co/go/tools/cmd/staticcheck@latest \
        github.com/fatih/gomodifytags@latest \
        github.com/jstemmer/gotags@master \
        github.com/josharian/impl@main \
        github.com/fatih/motion@latest \
        github.com/koron/iferr@master; do
      gname=$(basename "${gopkg%@*}")
      if [ -x "$gobin/$gname" ]; then echo "이미 있음: $gname"; continue; fi
      echo "go install $gopkg"
      go install "$gopkg" || echo "실패(계속): $gopkg"
    done
  fi
fi

# 셸에서 gotags 등과 make_gotags.sh 를 쓰려면 PATH 에 있어야 한다. (vim 안에서는 plug-bundles.vim 이 PATH 를 보강한다.)
if [ "$DEV" = 1 ] && have go; then
  gb=$(go env GOBIN)
  if [ -z "$gb" ]; then gq=$(go env GOPATH); gb="${gq%%:*}/bin"; fi
  need_path=""
  case ":$PATH:" in *":$gb:"*) ;; *) need_path="$need_path:$gb" ;; esac
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) need_path="$need_path:$HOME/.local/bin" ;; esac
  if [ -n "$need_path" ]; then
    echo "셸에서 gotags, make_gotags.sh 등을 쓰려면 PATH 에 추가하세요 (~/.bashrc 에 넣으면 영구):"
    echo "  export PATH=\$PATH$need_path"
  fi
fi

[ -d "$BACKUP" ] && echo "백업: $BACKUP"
echo "완료. vim 안에서 :PlugStatus 로 상태를 확인할 수 있습니다."

# 설치한 .bashrc/.bash_aliases/.go 를 바로 쓰도록 새 bash 로 전환한다(프롬프트가 [1] 부터 시작).
# 스크립트는 부모 셸의 설정을 바꿀 수 없으므로, 부모 셸 위에 새 셸을 하나 더 연다. 나오려면 exit (그러면 이전 셸로 돌아간다).
# 터미널에서 직접 실행했고, 이번에 셸 파일을 설치했고(NO_SHELL/macOS 기본 제외), dry-run 이 아닐 때만 한다. NO_EXEC=1 이면 하지 않는다.
if [ "$DRYRUN" != 1 ] && [ -z "${NO_SHELL:-}" ] && [ -z "${NO_EXEC:-}" ] \
   && { [ "$OS" != Darwin ] || [ -n "${INSTALL_SHELL:-}" ]; } && [ -t 0 ] && [ -t 1 ]; then
  echo "새 bash 로 전환합니다. (.bashrc 적용, 나오려면 exit)"
  exec bash
fi
