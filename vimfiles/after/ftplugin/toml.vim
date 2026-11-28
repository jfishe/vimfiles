" Format pyproject.toml with prek's pinned pyproject-fmt hook so :Format
" matches the commit hook. coc-toml (taplo) disagrees with pyproject-fmt style.
if expand('%:t') !=# 'pyproject.toml' || exists('b:did_pyproject_fmt')
  finish
endif
let b:did_pyproject_fmt = 1

function! s:pyproject_format() abort
  let l:cfg = findfile('.pre-commit-config.yaml', expand('%:p:h') . ';')
  if empty(l:cfg)
    " No pre-commit config: fall back to coc (taplo)
    call CocActionAsync('format')
    return
  endif
  update
  let l:root = fnamemodify(l:cfg, ':p:h')
  let l:out = system('cd ' . shellescape(l:root)
        \ . ' && uvx prek run pyproject-fmt --files '
        \ . shellescape(expand('%:p')))
  checktime
  " prek exits 1 when it modifies the file; only report real failures
  if v:shell_error && l:out !~# 'files were modified'
    echohl ErrorMsg | echom 'pyproject-fmt: ' . l:out | echohl None
  endif
endfunction

command! -buffer -nargs=0 Format call s:pyproject_format()

let b:undo_ftplugin = get(b:, 'undo_ftplugin', '')
      \ . '|delcommand -buffer Format|unlet! b:did_pyproject_fmt'
