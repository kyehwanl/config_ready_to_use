# Bourne Again SHell init file.
#
# Files you make look like rw-rw-r
umask 027

# Don't make useless coredump files.  If you want a coredump,
# say "ulimit -c unlimited" and then cause a segmentation fault.
ulimit -c 0

alias unsetenv=unset
function setenv () {
  export $1="$2"
}

# PATH 에 이미 있는 폴더는 다시 넣지 않는다 (tmux 등에서 .bashrc 가 여러 번 읽혀도 중복이 쌓이지 않게)
path_append()  { case ":$PATH:" in *":$1:"*) ;; *) export PATH="${PATH:+$PATH:}$1" ;; esac; }
path_prepend() { case ":$PATH:" in *":$1:"*) ;; *) export PATH="$1${PATH:+:$PATH}" ;; esac; }


#setenv DISPLAY :0.0
#setenv LD_LIBRARY_PATH=/usr/local/lib
#setenv NAME ''
#setenv TROFF ptroff



# If running interactively, then:
if [ "$PS1" ]; then
  ignoreeof=
  no_exit_on_failed_exec=
fi

prefix=`hostname | sed -e 's/\./-/' -e 's/\..*//' -e 's/-/\./'`
suffix="-> "
pound="#"


# -- History Control --
# 1. 히스토리 기본 설정 (함수 밖 상단에 배치)
HISTSIZE=10000
HISTFILESIZE=20000
HISTFILE=~/.history

# ignoreboth: ignoredups(연속 중복 무시), ignorespace(앞에 띄어쓰기를 넣고 친 명령어는 기록하지 않음)
# erasedups: 새 명령어를 칠 때, 전체 히스토리에서 똑같은 이전 명령어를 찾아 삭제합니다. 방금 친 하나만 맨 아래에 남습니다
export HISTCONTROL=ignoreboth
#export HISTCONTROL=ignoredups
#export HISTCONTROL+=:erasedups
export HISTIGNORE="pwd:ls:ls -htrl:ll:qq:pst:gs:gl*:q:history*:lh:lhg"
#export HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S  " #--> ble.sh와 충돌, "bash: history: write error: Broken pipe"
# [SOLVED]:Homebrew Bash 5.2 + ble.sh의 충돌 -->  1. ble-update  2. "builtin history" instead of history 


# [중요] 여러 터미널에서 히스토리를 덮어쓰지 않고 이어서 기록함
shopt -s histappend  


# --- [추가: 2026.0519] 현재 터미널(세션) 전용 히스토리 파일 설정 ---
# 터미널마다 고유한 프로세스 ID($$)를 사용하여 파일 분리
export LOCAL_HISTFILE="/tmp/bash_history_local_$$"

# 터미널 종료 시 로컬 임시 파일을 삭제하여 디스크를 깔끔하게 유지
trap 'rm -f "$LOCAL_HISTFILE"' EXIT



# 현재 터미널 전용 히스토리에 한 줄 기록 (ignorespace / HISTIGNORE / 연속 중복 존중)
function _lh_add() {
    local c=$1 pat
    local -a pats
    [[ -z $c || $c == [' 	']* || $c == "${_PREV_LOCAL_CMD-}" ]] && return 0
    IFS=: read -ra pats <<< "$HISTIGNORE"
    for pat in "${pats[@]}"; do
        [[ $c == $pat ]] && return 0
    done
    printf '%s\n' "$c" >> "$LOCAL_HISTFILE"
    _PREV_LOCAL_CMD=$c        # export 하지 않음 (자식 셸로 새지 않게)
}

# 프롬프트 설정 함수
#   - ble.sh 로드됨 : 히스토리 공유는 ble.sh(history_share=1)가, 로컬 기록은 PREEXEC 훅이 담당
#   - ble.sh 없음   : 기존 방식 (fc + history -a/-n) 으로 폴백
function set_prompt() {
    if [[ -z ${BLE_VERSION-} ]]; then
        if [[ -z "$_PREV_HISTCMD" ]] || [[ $HISTCMD -gt $_PREV_HISTCMD ]]; then
            local last_cmd=$( { fc -ln -1 | sed -e 's/^[[:space:]]*//'; } 2>/dev/null )
            [[ -n $last_cmd ]] && _lh_add "$last_cmd"
        fi
        builtin history -a 2>/dev/null
        builtin history -n 2>/dev/null
        _PREV_HISTCMD=$HISTCMD     # history -n 직후에 저장 (다른 터미널에서 주입된 개수 포함)
    fi

    # 프롬프트 렌더링 (기존 그대로)
    if [ $(id -u) -eq 0 ]; then
        PS1="\[\033[01;32m\]\h\[\033[00m\]\[\033[01;38m\] [\!]{$(dirs|sed -e 's| .*||' -e 's|.*[^/]\(/[^/]*/[^/]*\)|...\1|')}\[\033[00m\]$pound "
    else
        PS1="\[\033[01;32m\]\h\[\033[00m\]\[\033[01;38m\] [\!]{$(dirs|sed -e 's| .*||' -e 's|.*[^/]\(/[^/]*/[^/]*\)|...\1|')}\[\033[00m\]\$ "
    fi
}

PROMPT_COMMAND=set_prompt

# --- [추가, 2026.0519] 현재 터미널 히스토리 전용 Alias ---
alias lh='cat -n $LOCAL_HISTFILE'          # 현재 터미널 히스토리 전체 보기
alias lhg='cat -n $LOCAL_HISTFILE | grep'  # 현재 터미널 히스토리 검색 (예: lhg docker)



if [ -f ~/.bash_aliases ]; then
  source ~/.bash_aliases
fi


#  MyColorScheme.vifm 기반 LS_COLORS 설정
export LS_COLORS='rs=0:di=00;34:ln=01;36:mh=00:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:mi=00:su=37;41:sg=30;43:ca=30;41:tw=30;42:ow=34;42:st=37;44:ex=01;38;5;34:*.sh=01;38;5;34:*.bash=01;38;5;34:*.bat=01;38;5;34:*.cmd=01;38;5;34:*.exe=01;38;5;34:*.tar.gz=01;31:*.tar=38;5;9:*.tgz=38;5;9:*.zip=38;5;9:*.7z=38;5;9:*.gz=38;5;9:*.rar=38;5;9:*.go=38;5;116:*.h=38;5;103:*.conf=38;5;187:*.log=38;5;187:*.md=38;5;218:*.txt=38;5;218:*.html=38;5;218:*.pdf=38;5;218:*.docx=38;5;218:*.patch=38;5;166:*.diff=38;5;166:*.so=38;5;243:*.jpg=38;5;13:*.jpeg=38;5;13:*.png=38;5;13:*.gif=38;5;13:*.mp4=38;5;13:*.mkv=38;5;13:*.mov=38;5;13:*.avi=38;5;13:*.mp3=38;5;45:*.wav=38;5;45:*.flac=38;5;45:*.ogg=38;5;45:'
# BSD ls(macOS 기본)용: 디렉토리 파랑, 링크 청록, 실행파일 굵은 녹색 (확장자별 색은 불가)
export LSCOLORS='exGxFxdxCxegedabagacad'

# --- Original color setting
#export LS_COLORS='rs=0:di=01;34:ln=01;36:mh=00:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:mi=00:su=37;41:sg=30;43:ca=30;41:tw=30;42:ow=34;42:st=37;44:ex=01;32:*.tar=01;31:*.tgz=01;31:*.arc=01;31:*.arj=01;31:*.taz=01;31:*.lha=01;31:*.lz4=01;31:*.lzh=01;31:*.lzma=01;31:*.tlz=01;31:*.txz=01;31:*.tzo=01;31:*.t7z=01;31:*.zip=01;31:*.z=01;31:*.dz=01;31:*.gz=01;31:*.lrz=01;31:*.lz=01;31:*.lzo=01;31:*.xz=01;31:*.zst=01;31:*.tzst=01;31:*.bz2=01;31:*.bz=01;31:*.tbz=01;31:*.tbz2=01;31:*.tz=01;31:*.deb=01;31:*.rpm=01;31:*.jar=01;31:*.war=01;31:*.ear=01;31:*.sar=01;31:*.rar=01;31:*.alz=01;31:*.ace=01;31:*.zoo=01;31:*.cpio=01;31:*.7z=01;31:*.rz=01;31:*.cab=01;31:*.wim=01;31:*.swm=01;31:*.dwm=01;31:*.esd=01;31:*.jpg=01;35:*.jpeg=01;35:*.mjpg=01;35:*.mjpeg=01;35:*.gif=01;35:*.bmp=01;35:*.pbm=01;35:*.pgm=01;35:*.ppm=01;35:*.tga=01;35:*.xbm=01;35:*.xpm=01;35:*.tif=01;35:*.tiff=01;35:*.png=01;35:*.svg=01;35:*.svgz=01;35:*.mng=01;35:*.pcx=01;35:*.mov=01;35:*.mpg=01;35:*.mpeg=01;35:*.m2v=01;35:*.mkv=01;35:*.webm=01;35:*.ogm=01;35:*.mp4=01;35:*.m4v=01;35:*.mp4v=01;35:*.vob=01;35:*.qt=01;35:*.nuv=01;35:*.wmv=01;35:*.asf=01;35:*.rm=01;35:*.rmvb=01;35:*.flc=01;35:*.avi=01;35:*.fli=01;35:*.flv=01;35:*.gl=01;35:*.dl=01;35:*.xcf=01;35:*.xwd=01;35:*.yuv=01;35:*.cgm=01;35:*.emf=01;35:*.ogv=01;35:*.ogx=01;35:*.aac=00;36:*.au=00;36:*.flac=00;36:*.m4a=00;36:*.mid=00;36:*.midi=00;36:*.mka=00;36:*.mp3=00;36:*.mpc=00;36:*.ogg=00;36:*.ra=00;36:*.wav=00;36:*.oga=00;36:*.opus=00;36:*.spx=00;36:*.xspf=00;36:'

#use 'ctrl shit -' to replace 'ctrl s'
#stty stop  


#export TERM=xterm-256color   # without this setting, shell file coloring becomes weird
export TERM=screen-256color

# --- Java (필요한 경우에만 주석 해제 후 경로 확인) ---
#export LD_LIBRARY_PATH="$LD_LIBRARY_PATH:$HOME/Download/libevent-2.0.21-stable/_inst/usr/local/lib"
#export JAVA_HOME=/usr/lib/jvm/java-1.8.0-openjdk-1.8.0.181-3.b13.el7_5.x86_64/jre

# --- golang configuration 
if [ -f ~/.go ]; then
    source ~/.go
fi


# --- Docker Utility ---
# 사용법: docker-ip <컨테이너이름>
docker-ip() {
  sudo docker inspect --format '{{ .NetworkSettings.IPAddress }}' "$@"
}

# Created by `userpath` on 2021-10-25 04:45:30
path_append /usr/local/bin
path_append /usr/bin
path_append "$HOME/.local/bin"

##########################################################
# --- Kubernetes Setting ----
##########################################################
if [ -f ~/.kubectl_bash_completion ]; then
  if command -v kubectl &> /dev/null
  then
    source ~/.kubectl_bash_completion
  fi
fi
#export KUBECONFIG=$HOME/.kube/config
#source /etc/profile.d/bash_completion.sh
#source <(kubectl completion bash)
#alias k=kubectl
#source <(kubectl completion bash | sed s/kubectl/k/g)


##########################################################
# --------- ble.sh (Bash Line Editor) -------------------
# https://github.com/akinomyoga/ble.sh.git
##########################################################
# ble.sh -- Bash Line Editor
if [ -f ~/.local/share/blesh/ble.sh ]; then
  set --    # this meas parameter initialization in order not to reference $@ 
  source ~/.local/share/blesh/ble.sh

  # Favoriate fg color without background
  ble-face auto_complete=fg=241
  #ble-face auto_complete=fg=238,bg=254 # <-- default

  # Disable EOF marker like "[ble: EOF]"
  bleopt prompt_eol_mark=''
  # Disable error exit marker like "[ble: exit %d]"
  bleopt exec_errexit_mark=
  # Disable exit marker like "[ble: exit]"
  bleopt exec_exit_mark=
  # Disable some other markers like "[ble: ...]"
  bleopt edit_marker=
  bleopt edit_marker_error=
  # ble.sh 전용 동기화 사용 (2026.1006: 수동 history -a/-n 제거, ble.sh에 위임)
  bleopt history_share=1
  # 터미널별 로컬 히스토리 기록 (위쪽 _lh_add 사용)
  blehook PREEXEC!=_lh_add
fi


###########################################################
# kubecolor
# https://github.com/hidetatz/kubecolor?tab=readme-ov-file
#       wget https://github.com/hidetatz/kubecolor/releases/download/v0.0.25/kubecolor_0.0.25_Linux_x86_64.tar.gz
#       tar zxvf kubecolor_0.0.25_Linux_x86_64.tar.gz kubecolor
#       sudo cp kubecolor /usr/bin/ (or sudo install kubecolor /usr/local/bin or  just copy into ~/Download/)
###########################################################
# kubecolor
command -v kubecolor >/dev/null 2>&1 && alias kubectl="kubecolor"


path_prepend "$HOME/.docker/bin"
###########################################################
#  node, nvm 
# 
###########################################################

export NVM_DIR="$HOME/.nvm"
if [ -s "/opt/homebrew/opt/nvm/nvm.sh" ]; then
  # macOS: Homebrew 로 설치한 nvm
  . "/opt/homebrew/opt/nvm/nvm.sh"
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && . "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
elif [ -s "$NVM_DIR/nvm.sh" ]; then
  # Linux: nvm 설치 스크립트로 설치한 경우
  . "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
fi

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
