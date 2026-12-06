#!/usr/bin/env bash
# vim 을 vim-plug 방식으로 설치한다 (Linux 우선, macOS 포함).
#
# 하는 일
#   1) 레포의 .vimrc 에서 Vundle 부분만 "source ~/.vim/plug-bundles.vim" 으로 바꾼 ~/.vimrc 를 만든다.
#      (.vimrc 의 나머지 설정은 그대로. 레포의 .vimrc 자체는 바꾸지 않는다.)
#   2) plug-bundles.vim 과 dotvim/ (직접 넣은 플러그인·색상·스니펫) 을 ~/.vim/ 에 복사한다.
#   3) vim-plug 를 받고 플러그인을 설치한다 (vim -es +PlugInstall).
#   덮어쓰는 파일은 ~/.vim-plug-install-backup/<시각>/ 에 백업한다. 여러 번 실행해도 된다.
#
# 사용법
#   bash install-vim-plug.sh            설치
#   bash install-vim-plug.sh --dry-run  ~/.vimrc 를 만들 내용과 원본 .vimrc 의 차이만 보여 줌 (아무것도 바꾸지 않음)
#   VIM_DEV=1 bash install-vim-plug.sh  개발용 플러그인 설치 여부를 직접 지정(1/0) → ~/.vimrc.bundles.local 에 기록
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(dirname "$HERE")
SRC_VIMRC="$REPO/.vimrc"
ts=$(date +%Y%m%d-%H%M%S)
BACKUP="$HOME/.vim-plug-install-backup/$ts"
DRYRUN=0
[ "${1:-}" = "--dry-run" ] && DRYRUN=1

for bin in vim git curl awk; do
  command -v "$bin" >/dev/null 2>&1 || { echo "필요한 명령이 없습니다: $bin" >&2; exit 1; }
done
[ -f "$SRC_VIMRC" ] || { echo "원본 .vimrc 가 없습니다: $SRC_VIMRC" >&2; exit 1; }

# ---- 1) ~/.vimrc 생성 ----
gen=$(mktemp "${TMPDIR:-/tmp}/vimrc-plug.XXXXXX")
trap 'rm -f "$gen"' EXIT
{
  echo "\" 이 파일은 install-vim-plug.sh 가 config_ready_to_use/.vimrc 에서 생성했다 ($ts)."
  echo "\" Vundle 부분만 ~/.vim/plug-bundles.vim 으로 바뀌었다. 설정을 고칠 때는 레포의 .vimrc 를 고치고 다시 설치한다."
  awk '
    BEGIN { state = 0; starts = 0 }
    /^[[:space:]]*set rtp[+]=~\/\.vim\/bundle\/Vundle\.vim/ {
      print "        \" (vim-plug 방식: Vundle 대신 아래 Bundles 에서 ~/.vim/plug-bundles.vim 을 source 한다)"; next }
    /^[[:space:]]*call vundle#rc\(\)/ { next }
    state == 0 && /^[[:space:]]*Bundle .VundleVim\/Vundle\.vim./ {
      state = 1; starts++
      print "    \" vim-plug 플러그인 목록 (install-vim-plug.sh)"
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

if grep -nE "vundle#rc|^[[:space:]]*Bundle " "$gen"; then
  echo "생성한 vimrc 에 Vundle 설정이 남아 있습니다(위 줄). 중단합니다." >&2; exit 1
fi

if [ "$DRYRUN" = 1 ]; then
  echo "=== dry-run: 원본 .vimrc 와 생성될 ~/.vimrc 의 차이 ==="
  diff "$SRC_VIMRC" "$gen" || true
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

[ -d "$BACKUP" ] && echo "백업: $BACKUP"
echo "완료. vim 안에서 :PlugStatus 로 상태를 확인할 수 있습니다."
