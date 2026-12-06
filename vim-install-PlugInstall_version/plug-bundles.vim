" =====================================================================
" ~/.vim/plug-bundles.vim : vim-plug 플러그인 목록
" install-vim-plug.sh 가 ~/.vim/ 에 복사하고, ~/.vimrc 의 Vundle 부분 대신 source 된다.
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

" ---- 개발용 (개발 기기에서만) ----
if g:vim_dev
    Plug 'airblade/vim-gitgutter'
    Plug 'klen/python-mode', {'for': 'python'}
    Plug 'vim-scripts/python.vim', {'for': 'python'}
    Plug 'vim-scripts/python_match.vim', {'for': 'python'}
    Plug 'vim-scripts/pythoncomplete', {'for': 'python'}
    Plug 'fatih/vim-go', {'for': 'go'}
    Plug 'preservim/tagbar', {'on': ['TagbarToggle', 'TagbarOpen']}
    " coc.nvim: node 가 있는 기기에서만
    " (nvm 으로 설치한 node 는 vifm 등에서 PATH 에 없을 수 있어 폴더도 확인)
    if executable('node') || isdirectory(expand('~/.nvm/versions/node'))
        Plug 'neoclide/coc.nvim', {'branch': 'release'}
    endif
endif

call plug#end()

" 빠진 플러그인이 있으면 vim 을 열 때 자동 설치
augroup plug_bundles_autoinstall
    autocmd!
    autocmd VimEnter * if len(filter(values(g:plugs), '!isdirectory(v:val.dir)'))
                \ | PlugInstall --sync | source $MYVIMRC | endif
augroup END
