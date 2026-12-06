#!/bin/bash
# install-go.sh: Linux 에 공식 Go(go.dev tar.gz)를 /usr/local/go 로 설치하고, 이어서 install-vim-env.sh 를 실행한다.
#   (apt 의 golang 은 오래된 버전이라 쓰지 않는다. macOS 는 brew install go 를 쓰므로 이 스크립트는 Linux 전용이다.)
#
#   bash install-go.sh                 최신 Go 설치 -> install-vim-env.sh 실행(개발용 vim 설정, Go 도구 15개)
#   bash install-go.sh --no-vim-env    Go 만 설치
#   GO_VERSION=1.27.4 bash install-go.sh   버전 지정
#
# x86_64(amd64)와 aarch64(arm64, Apple Silicon 의 Linux 컨테이너)를 자동으로 구분한다.
# 이미 같은 버전이 /usr/local/go 에 있으면 다시 받지 않는다.

set -e

RUN_VIM_ENV=1
for a in "$@"; do
  case "$a" in
    --no-vim-env) RUN_VIM_ENV=0 ;;
    -h|--help)    sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $a"; exit 1 ;;
  esac
done

[ "$(uname -s)" = Linux ] || { echo "Linux 전용입니다. macOS 는: brew install go"; exit 1; }

case "$(uname -m)" in
  x86_64)        ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "지원하지 않는 CPU: $(uname -m)"; exit 1 ;;
esac

SUDO=""
if [ "$(id -u)" != 0 ]; then
  command -v sudo >/dev/null 2>&1 || { echo "root 가 아니고 sudo 도 없습니다."; exit 1; }
  SUDO="sudo"
fi
command -v curl >/dev/null 2>&1 || { echo "curl 이 필요합니다: apt-get install -y curl"; exit 1; }

# 최신 버전: https://go.dev/VERSION?m=text 의 첫 줄(예: go1.27.4).
# sed 는 입력을 끝까지 읽으므로, head -1 로 파이프를 먼저 닫아서 생기던 "curl: (23) Failure writing output" 이 나지 않는다.
if [ -n "${GO_VERSION:-}" ]; then
  V="go${GO_VERSION#go}"
else
  V=$(curl -fsSL https://go.dev/VERSION?m=text | sed -n 1p)
fi
case "$V" in go[0-9]*) ;; *) echo "Go 버전을 알아내지 못했습니다: '$V' (GO_VERSION=1.27.4 처럼 지정해 보세요)"; exit 1 ;; esac

PATH="$PATH:/usr/local/go/bin"; export PATH
if [ "$(go version 2>/dev/null | awk '{print $3}')" = "$V" ]; then
  echo "이미 설치됨: $V"
else
  TMP=$(mktemp -d)
  trap 'rm -rf "$TMP"' EXIT
  echo "다운로드: https://go.dev/dl/$V.linux-$ARCH.tar.gz"
  curl -fsSL -o "$TMP/go.tar.gz" "https://go.dev/dl/$V.linux-$ARCH.tar.gz"
  $SUDO rm -rf /usr/local/go
  $SUDO tar -C /usr/local -xzf "$TMP/go.tar.gz"
  echo "설치됨: $(go version)"
fi

if [ "$RUN_VIM_ENV" = 1 ]; then
  HERE=$(cd "$(dirname "$0")" && pwd)
  echo "=== install-vim-env.sh 실행 ==="
  # exec: install-vim-env.sh 가 마지막에 새 bash 로 전환할 수 있게 이 스크립트를 대체한다.
  exec bash "$HERE/install-vim-env.sh"
fi
echo "다음 단계: bash $(dirname "$0")/install-vim-env.sh   (go 가 있으면 개발용 vim 설정을 설치)"
