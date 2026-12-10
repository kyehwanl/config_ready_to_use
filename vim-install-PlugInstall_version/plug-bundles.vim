" =====================================================================
" ~/.vim/plug-bundles.vim : vim-plug 플러그인 목록
" install-vim-env.sh 가 ~/.vim/ 에 복사하고, ~/.vimrc 의 Vundle 부분 대신 source 된다.
"
" - vim-plug(~/.vim/autoload/plug.vim)가 없으면 curl 로 자동으로 받는다.
" - 빠진 플러그인이 있으면 vim 을 열 때 자동으로 설치한다.
" - 플러그인은 ~/.vim/plugged/ 에 git clone 된다 (Vundle 의 ~/.vim/bundle/ 과 별개).
" - 개발용 플러그인은 개발 기기(go 또는 node 가 있는 기기)에서만 로드한다.
"   직접 정하려면 ~/.vimrc.bundles.local 에 let g:vim_dev = 1 (또는 0)
"
" 명령: :PlugInstall  :PlugUpdate  :PlugClean  :PlugStatus  :PlugSnapshot
" =====================================================================

let s:plug_vim = expand('~/.vim/autoload/plug.vim')
if empty(glob(s:plug_vim)) && executable('curl')
    silent execute '!curl -fsLo ' . shellescape(s:plug_vim) . ' --create-dirs '
                \ . 'https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim'
endif
if empty(glob(s:plug_vim))
    echohl WarningMsg
    echom 'plug-bundles.vim: vim-plug 를 받지 못했습니다(curl/네트워크 확인). 플러그인 없이 시작합니다.'
    echohl None
    finish
endif

if !exists('g:vim_dev')
    let g:vim_dev = executable('go') || isdirectory('/usr/local/go')
                \ || executable('node') || isdirectory(expand('~/.nvm/versions/node'))
endif

call plug#begin('~/.vim/plugged')

" ---- 일반 편집용 (모든 기기) ----
Plug 'mbbill/undotree', {'on': 'UndotreeToggle'}
Plug 'vim-scripts/restore_view.vim'
Plug 'godlygeek/tabular', {'on': 'Tabularize'}
Plug 'spf13/vim-autoclose'
Plug 'easymotion/vim-easymotion'
Plug 'tpope/vim-fugitive'
Plug 'ctrlpvim/ctrlp.vim'
Plug 'vim-airline/vim-airline'
Plug 'lifepillar/vim-solarized8'
" git만 있으면 되므로 개발 기기가 아니어도 항상 로드
Plug 'airblade/vim-gitgutter'
" ctags만 있으면 되므로 개발 기기가 아니어도 항상 로드 (airline 의 tagbar 연동용)
Plug 'preservim/tagbar'

" ---- 개발용 (개발 기기에서만) ----
if g:vim_dev
    " Go 도구(gopls, gotags 등)는 $GOBIN 또는 $GOPATH/bin 에 설치된다. 셸 PATH 에 없어도 vim 이 찾게 한다
    " (.gotagscope.vim 의 executable('gotags'), vim-go, coc-go 등).
    for s:d in [$GOBIN, $GOPATH . '/bin', expand('~/go/bin'), '/usr/local/go/bin']
        if isdirectory(s:d) && index(split($PATH, ':'), s:d) < 0
            let $PATH .= ':' . s:d
        endif
    endfor
    Plug 'klen/python-mode', {'for': 'python'}
    Plug 'vim-scripts/python.vim', {'for': 'python'}
    Plug 'vim-scripts/python_match.vim', {'for': 'python'}
    Plug 'vim-scripts/pythoncomplete', {'for': 'python'}
    Plug 'fatih/vim-go', {'for': 'go'}
    " coc.nvim: node 가 있는 기기에서만
    " (nvm 으로 설치한 node 는 vifm 등에서 PATH 에 없을 수 있어 폴더도 확인)
    if executable('node') || isdirectory(expand('~/.nvm/versions/node'))
        Plug 'neoclide/coc.nvim', {'branch': 'release'}
        " 이 맥북에서 :CocInstall 로 설치해 둔 확장. vim 을 열면 없는 것만 자동 설치한다(npm 필요).
        " coc.nvim 현재 빌드는 Node 20 이상이 필요하다(Node 18 은 시작 직후 죽음). install-vim-env.sh 가 맞춰 둔다.
        " coc-clangd 는 clangd 바이너리가 따로 필요하다(없으면 C/C++ 파일을 열 때 coc 가 설치를 묻는다).
        let g:coc_global_extensions = ['coc-go', 'coc-json', 'coc-clangd']
    elseif executable('go')
        augroup plug_bundles_node_hint
            autocmd!
            autocmd VimEnter * echohl WarningMsg | echom 'plug-bundles.vim: go 는 있지만 node 가 없어 coc.nvim 을 건너뜁니다. install-vim-env.sh 를 다시 실행하면 node 를 설치합니다.' | echohl None
        augroup END
    endif
endif

call plug#end()

" 빠진 플러그인이 있으면 vim 을 열 때 자동 설치
augroup plug_bundles_autoinstall
    autocmd!
    autocmd VimEnter * if len(filter(values(g:plugs), '!isdirectory(v:val.dir)'))
                \ | PlugInstall --sync | source $MYVIMRC | endif
augroup END
