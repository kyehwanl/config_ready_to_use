"-----------------------------------------------------------------------------------------------------
" ~/.gotagscope.vim  (v4)
" 현재 파일이 속한 git 프로젝트 루트(.git 의 부모 폴더) 를 찾아,
" 그 루트의 tags / gotags / cscope.out 만 로드한다.
"
" [주의] .git 이 없는 폴더에서는 동작하지 않는다. 새 폴더라면 먼저 'git init'.
"
" 명령
"   :MakeTags       태그/cscope 생성 (_test.go 제외)
"   :MakeTagsTest   태그/cscope 생성 (_test.go 포함)
"   :TagScopeInfo   현재 루트, tags, cscope 연결 상태 확인
"
" 옵션 (vimrc 에서 이 파일을 source 하기 전에 지정)
"   let g:gotagscope_exclusive = 1  (기본) 프로젝트가 바뀌면 기존 cscope 연결을 모두 끊고 현재 것만 연결
"   let g:gotagscope_exclusive = 0         아무것도 끊지 않고 현재 프로젝트 DB 를 추가만 함
"-----------------------------------------------------------------------------------------------------

if !exists('g:gotags_include_tests')
    let g:gotags_include_tests = 0
endif
if !exists('g:gotagscope_exclusive')
    let g:gotagscope_exclusive = 1
endif
let s:cur_root   = get(s:, 'cur_root', '')
let s:added_tags = get(s:, 'added_tags', [])
let s:job        = get(s:, 'job', v:null)

" ---------------------------------------------------------
" 1. 프로젝트 루트 찾기 (.git 기준만)
" ---------------------------------------------------------
function! s:GetProjectRoot() abort
    if &buftype !=# '' || empty(expand('%'))
        return ''
    endif
    let l:dir = expand('%:p:h')

    " .git 디렉토리: finddir 결과는 '.../repo/.git' 이므로 :h 를 한 번 더 해서 부모로!
    let l:git_dir = finddir('.git', l:dir . ';')
    if !empty(l:git_dir)
        return fnamemodify(l:git_dir, ':p:h:h')
    endif
    " .git 파일 (git worktree, submodule)
    let l:git_file = findfile('.git', l:dir . ';')
    if !empty(l:git_file)
        return fnamemodify(l:git_file, ':p:h')
    endif
    return ''
endfunction

" ---------------------------------------------------------
" 2. 루트 기준으로 tags / cscope 연결 (프로젝트가 바뀔 때만)
" ---------------------------------------------------------
function! s:Connect(root, force) abort
    if empty(a:root) || (a:root ==# s:cur_root && !a:force)
        return
    endif

    " tags: 이전 프로젝트에서 이 스크립트가 넣었던 경로만 빼고 현재 루트 것을 맨 앞에
    for l:t in s:added_tags
        let &tags = join(filter(split(&tags, ','), 'v:val !=# l:t'), ',')
    endfor
    let s:added_tags = []
    for l:name in ['gotags', 'tags']
        let l:p = a:root . '/' . l:name
        if filereadable(l:p)
            let &tags = l:p . (empty(&tags) ? '' : ',' . &tags)
            call add(s:added_tags, l:p)
        endif
    endfor

    if has('cscope')
        if g:gotagscope_exclusive
            silent! cs kill -1
        elseif a:force
            silent! cs reset      " 재생성된 DB 를 다시 읽도록 (다른 연결은 유지)
        endif
        let l:cs = a:root . '/cscope.out'
        if filereadable(l:cs)
            " 이미 연결된 DB 면 'duplicate' 로 무시됨
            silent! execute 'cs add ' . fnameescape(l:cs) . ' ' . fnameescape(a:root)
        endif
    endif
    let s:cur_root = a:root
endfunction

function! SetupProjectEnv() abort
    " vim-go 가 gopls 진단(publishDiagnostics)을 처리하며 다른 파일을 bufload() 할 때도
    " BufEnter 가 발생한다. 이때는 화면에 보이지 않는 임시 'autocmd' 창이므로 무시.
    if exists('*win_gettype') && win_gettype() ==# 'autocmd'
        return
    endif
    " 버퍼별로 루트를 한 번만 계산해 캐시 (CursorHold 에서 자주 불려도 가볍게)
    if !exists('b:gotagscope_root')
        let b:gotagscope_root = s:GetProjectRoot()
    endif
    call s:Connect(b:gotagscope_root, 0)
endfunction

augroup project_env_auto
    autocmd!
    autocmd BufEnter * call SetupProjectEnv()
    " vim-go/coc(gopls) 등이 다른 프로젝트 파일(예: chf)에 잠깐 들어갔다가
    " autocmd 없이 조용히 돌아오는 경우가 있다. 이때 BufEnter 가 안 생기므로
    " 커서가 멈출 때(updatetime=250ms) 현재 버퍼 기준으로 다시 맞춘다.
    " 루트가 같으면 s:Connect 가 즉시 return 하므로 비용은 거의 없다.
    autocmd CursorHold,FocusGained * call SetupProjectEnv()
augroup END

" ---------------------------------------------------------
" 3. 태그 생성 명령 조립
"    :! 를 쓰지 않는다 → '!', '%', '#' 가 Vim 에 의해 치환되는 문제 원천 차단
" ---------------------------------------------------------
function! s:CtagsBin() abort
    " macOS 기본 /usr/bin/ctags(BSD)는 -R 미지원 → Homebrew universal-ctags 우선
    for l:b in ['/opt/homebrew/bin/ctags', '/usr/local/bin/ctags']
        if executable(l:b)
            return l:b
        endif
    endfor
    return 'ctags'
endfunction

function! s:BuildCmd(root, include_tests) abort
    if filereadable(a:root . '/make_gotags.sh')
        return './make_gotags.sh' . (a:include_tests ? ' -t' : '')
    endif

    let l:prune = "\\( -path ./.git -o -path ./vendor -o -path ./node_modules \\) -prune -o "
    let l:notest = a:include_tests ? '' : " ! -name '*_test.go'"
    let l:steps = []

    " (a) gotags (설치되어 있을 때만)
    if executable('gotags')
        call add(l:steps, 'find . ' . l:prune . "-type f -name '*.go'" . l:notest
                    \ . ' -print | gotags -f gotags -L -')
    endif
    " (b) universal ctags
    call add(l:steps, shellescape(s:CtagsBin()) . ' -R --exclude=.git --exclude=vendor --exclude=node_modules'
                \ . (a:include_tests ? '' : " --exclude='*_test.go'") . ' .')
    " (c) cscope
    call add(l:steps, 'find . ' . l:prune . "-type f \\( \\( -name '*.go'" . l:notest
                \ . " \\) -o -name '*.c' -o -name '*.h' -o -name '*.cpp' \\) -print > cscope.files"
                \ . ' && cscope -bq -i cscope.files')
    " 각 단계는 독립 실행 (하나가 실패해도 나머지는 진행), 실패 시 단계 번호를 stderr 로
    let l:out = []
    let l:i = 1
    for l:s in l:steps
        call add(l:out, '{ ' . l:s . ' ; } || { echo "step ' . l:i . ' failed: ' . escape(l:s, '"\$`') . '" >&2; rc=1; }')
        let l:i += 1
    endfor
    return 'rc=0; ' . join(l:out, '; ') . '; exit $rc'
endfunction

" ---------------------------------------------------------
" 4. 실행 (Vim8+ 는 비동기 job, 아니면 동기 system())
" ---------------------------------------------------------
function! s:Done(root, include_tests, is_auto, mode, rc, errlines) abort
    call s:Connect(a:root, 1)      " 새 DB 로 강제 재연결
    if a:rc != 0
        echohl ErrorMsg
        echom '[MakeTags] 일부 실패 (' . a:root . ')'
        for l:e in a:errlines
            if !empty(l:e) | echom '  ' . l:e | endif
        endfor
        echohl None
    elseif !a:is_auto
        echo 'Tags updated (' . (a:include_tests ? 'including' : 'excluding') . ' _test.go) '
                    \ . a:mode . ' @ ' . a:root . ' & cscope reset successful!'
    endif
endfunction

function! UpdateProjectTags(include_tests, is_auto) abort
    let l:root = s:GetProjectRoot()
    if empty(l:root)
        if !a:is_auto
            echohl WarningMsg | echo '[MakeTags] .git 을 찾지 못했습니다. (git 프로젝트가 아니면 먼저 git init)' | echohl None
        endif
        return
    endif
    let l:mode = filereadable(l:root . '/make_gotags.sh') ? '(Custom Script)' : '(Built-in Default)'
    let l:cmd = s:BuildCmd(l:root, a:include_tests)

    if exists('*job_start')
        " 저장할 때마다 화면이 멈추지 않도록 비동기 실행. 이전 작업이 돌고 있으면 중단.
        if s:job isnot v:null && job_status(s:job) ==# 'run'
            call job_stop(s:job)
        endif
        let l:ctx = {'root': l:root, 'tests': a:include_tests, 'auto': a:is_auto, 'mode': l:mode, 'err': []}
        function! l:ctx.on_err(ch, msg) dict
            call add(self.err, a:msg)
        endfunction
        function! l:ctx.on_exit(job, rc) dict
            call s:Done(self.root, self.tests, self.auto, self.mode, a:rc, self.err)
        endfunction
        let s:job = job_start(['/bin/sh', '-c', l:cmd], {
                    \ 'cwd': l:root, 'out_io': 'null',
                    \ 'err_cb': l:ctx.on_err, 'exit_cb': l:ctx.on_exit})
        if !a:is_auto
            echo '[MakeTags] 생성 중... ' . l:root
        endif
    else
        let l:err = systemlist('cd ' . shellescape(l:root) . ' && /bin/sh -c ' . shellescape(l:cmd) . ' 2>&1 >/dev/null')
        call s:Done(l:root, a:include_tests, a:is_auto, l:mode, v:shell_error, l:err)
    endif
endfunction

function! TriggerMakeTags(include_tests) abort
    let g:gotags_include_tests = a:include_tests
    call UpdateProjectTags(a:include_tests, 0)
endfunction

function! s:Info() abort
    echo 'root  : ' . s:GetProjectRoot()
    echo 'tags  : ' . &tags
    cs show
endfunction

command! MakeTags     call TriggerMakeTags(0)
command! MakeTagsTest call TriggerMakeTags(1)
command! TagScopeInfo call s:Info()

nnoremap <leader>l <C-]>
nnoremap <leader>h <C-T>

" ---------------------------------------------------------
" 5. 저장 시 자동 갱신 — 이미 태그를 만든 프로젝트에서만
"    (아무 프로젝트에서나 저장했다고 태그 파일이 생기지 않도록)
" ---------------------------------------------------------
augroup AutoUpdateTagsOnSave
    autocmd!
    autocmd BufWritePost *.go,*.c,*.h
                \ if filereadable(s:GetProjectRoot() . '/cscope.out') |
                \   call UpdateProjectTags(g:gotags_include_tests, 1) |
                \ endif
augroup END
