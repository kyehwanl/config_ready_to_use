#!/bin/bash -x
# ble.sh (Bash Line Editor) install for Linux (apt/yum) and macOS

BLE_FILE="$HOME/.local/share/blesh/ble.sh"
OS="$(uname -s)"

need_cmd() {   # $1: command name
  command -v "$1" >/dev/null 2>&1 && return 0
  if [ "$OS" = "Darwin" ]; then
    echo "!!! $1 not found. Run: xcode-select --install  (or: brew install $1)"
    exit 1
  elif command -v apt >/dev/null 2>&1; then
    sudo apt install -y "$1"
  elif command -v yum >/dev/null 2>&1; then
    sudo yum -y install "$1"
  else
    echo "!!! $1 not found. Please install it first."
    exit 1
  fi
}

need_cmd git
need_cmd make

# macOS: 기본 /bin/bash(3.2)에서는 ble.sh가 느리다 -> Homebrew bash 권장
if [ "$OS" = "Darwin" ]; then
  case "$(dscl . -read ~/ UserShell 2>/dev/null)" in
    *homebrew*|*/usr/local/bin/bash*) ;;
    *) echo "--- NOTE: login shell is not Homebrew bash. See README-for-MacOS (brew install bash, chsh)" ;;
  esac
fi

if [ ! -f "$BLE_FILE" ]; then
  echo "--- ble.sh install ---"
  TMP_DIR="$(mktemp -d)"
  git clone --recursive --depth 1 --shallow-submodules https://github.com/akinomyoga/ble.sh.git "$TMP_DIR/ble.sh" \
    && make -C "$TMP_DIR/ble.sh" install PREFIX="$HOME/.local" >/dev/null
  rm -rf "$TMP_DIR"
  [ -f "$BLE_FILE" ] || { echo "!!! ble.sh install failed"; exit 1; }
else
  echo "--- ble.sh already installed: $BLE_FILE"
fi

# .bashrc에 ble.sh 블록이 없을 때만 추가 (레포 .bashrc에는 이미 있음)
if ! grep -q 'local/share/blesh/ble.sh' "$HOME/.bashrc" 2>/dev/null; then
  echo ""                                                     >> ${HOME}/.bashrc 
  echo "# ------ ble.sh (Bash Line Editor) ----------------"  >> ${HOME}/.bashrc 
  echo "if [ -f ~/.local/share/blesh/ble.sh ]; then"          >> ${HOME}/.bashrc
  echo "  source ~/.local/share/blesh/ble.sh"                 >> ${HOME}/.bashrc

  echo "  # Favoriate fg color without background"            >> ${HOME}/.bashrc
  echo "  ble-face auto_complete=fg=241"                      >> ${HOME}/.bashrc
  echo "  #ble-face auto_complete=fg=238,bg=254 # <--default" >> ${HOME}/.bashrc

  echo '  # Disable EOF marker like "[ble: EOF]"'             >> ${HOME}/.bashrc
  echo "  bleopt prompt_eol_mark=''  "                        >> ${HOME}/.bashrc
  echo '  # Disable error exit marker like "[ble: exit %d]"'  >> ${HOME}/.bashrc
  echo "  bleopt exec_errexit_mark="                          >> ${HOME}/.bashrc
  echo '  # Disable exit marker like "[ble: exit]"'           >> ${HOME}/.bashrc
  echo "  bleopt exec_exit_mark="                             >> ${HOME}/.bashrc
  echo '  # Disable some other markers like "[ble: ...]"'     >> ${HOME}/.bashrc
  echo "  bleopt edit_marker="                                >> ${HOME}/.bashrc
  echo "  bleopt edit_marker_error="                          >> ${HOME}/.bashrc
  echo "fi"                                                   >> ${HOME}/.bashrc
fi

echo "--- open a new terminal (or: source ~/.bashrc). check: echo \$BLE_VERSION"
