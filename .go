#!/bin/sh
export GOPATH=$HOME/go
# PATH 에 이미 있는 폴더는 다시 넣지 않는다 (.bashrc 가 여러 번 읽혀도 중복이 쌓이지 않게)
# (.bashrc 의 path_append 에 기대지 않고 이 파일만 source 해도 동작하도록 직접 처리)
for _d in "$GOPATH/bin" /usr/local/go/bin "$HOME/.local/bin"; do
  case ":$PATH:" in *":$_d:"*) ;; *) PATH="$PATH:$_d" ;; esac
done
unset _d
export PATH
