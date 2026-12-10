# Startup file for bash login shells.
#
default_dir=/usr/local/lib/bash

if [ "$PS1" ]; then
  ignoreeof=3
fi

LOGIN_SHELL=true
# If the user has her own init file, then use that one, else use the
# canonical one.
if [ -f ~/.bashrc ]; then
  source ~/.bashrc
else if [ -f ${default_dir}Bashrc ]; then
  source ${default_dir}Bashrc;
  fi
fi

if [ -f ~/.bash_login ]; then
	source ~/.bash_login
fi
export SVN_EDITOR=vi

function psgrep ()
{
ps aux | grep "$1" | grep -v 'grep'
}
function psterm ()
{
  [ $# -eq 0 ] && { echo "usage: $FUNCNAME STRING"; return 1; }
  local p pids= ans
  # pgrep -f: 명령줄 전체에서 찾고 pgrep 자신은 잡지 않음. 현재 셸($$)은 제외
  for p in $(pgrep -f -- "$1"); do
    [ "$p" = "$$" ] || pids="$pids,$p"
  done
  # 이미 끝난 프로세스(명령 치환용 서브셸 등)는 빼고, ps 에 실제로 나오는 것만 대상으로 한다
  [ -n "$pids" ] && pids=$(ps -o pid= -p "${pids#,}" | tr -d ' ')
  if [ -z "$pids" ]; then echo "no process matches '$1'"; return 1; fi
  echo "processes matching '$1':"
  ps -o pid=,user=,command= -p "$(echo $pids | tr ' ' ',')"
  read -r -p "send SIGTERM to these? [y/N] " ans
  case "$ans" in
    y|Y|yes) kill -TERM $pids ;;
    *) echo "cancelled" ;;
  esac
}
