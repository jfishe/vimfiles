" Update coc.nvim extensions without a UI, for update.sh and
" Update-Vimfiles.ps1:
"
"   COC_UPDATE_REPORT=<file> NVIM_COC_LOG_FILE=<file> \
"     vim -N -u vimfiles/vimrc -i NONE -es -S coc-update.vim
"
" coc.nvim holds back releases younger than min-release-age in ~/.npmrc.
" Writes one line per updated extension to $COC_UPDATE_REPORT, one line
" starting with 'ERROR: ' per failure, then 'done'.

let s:ready_timeout = 60
let s:update_timeout = 600

function! s:WaitFor(cond, seconds) abort
  let l:start = localtime()
  while !a:cond()
    if localtime() - l:start > a:seconds
      return 0
    endif
    sleep 100m
  endwhile
  return 1
endfunction

" Installed version of each global extension.
function! s:Versions() abort
  let l:versions = {}
  for l:stat in CocAction('extensionStats')
    if !get(l:stat, 'isLocal', 0)
      let l:versions[l:stat.id] = get(l:stat, 'version', '?')
    endif
  endfor
  return l:versions
endfunction

function! s:OnUpdated(err, ...) abort
  let s:error = a:err is v:null ? '' : string(a:err)
  let s:finished = 1
endfunction

" coc.nvim catches the error of each extension and only logs it. The log is
" written asynchronously: wait until it has not grown for a second.
function! s:LoggedErrors(log) abort
  let l:size = -2
  while l:size != getfsize(a:log)
    let l:size = getfsize(a:log)
    sleep 1
  endwhile
  if !filereadable(a:log)
    return []
  endif
  let l:lines = filter(readfile(a:log), 'v:val =~# "Error on update "')
  return map(l:lines, '"ERROR: " .. matchstr(v:val, "Error on update .*")')
endfunction

function! s:Update(log) abort
  if !exists(':CocUpdate')
    return ['ERROR: coc.nvim is not loaded']
  endif
  if !s:WaitFor({-> get(g:, 'coc_service_initialized', 0)}, s:ready_timeout)
    return ['ERROR: coc.nvim did not start']
  endif
  let l:before = s:Versions()
  let s:finished = 0
  let s:error = ''
  call coc#rpc#request_async('updateExtensions', [v:true],
        \ function('s:OnUpdated'))
  if !s:WaitFor({-> s:finished}, s:update_timeout)
    return ['ERROR: timed out updating extensions']
  endif
  let l:report = empty(s:error) ? [] : ['ERROR: ' .. s:error]
  let l:after = s:Versions()
  for l:id in sort(keys(l:after))
    let l:old = get(l:before, l:id, 'none')
    if l:old !=# l:after[l:id]
      call add(l:report, l:id .. ': ' .. l:old .. ' -> ' .. l:after[l:id])
    endif
  endfor
  return l:report + s:LoggedErrors(a:log)
endfunction

function! s:Main() abort
  let l:log = $NVIM_COC_LOG_FILE
  try
    let l:report = s:Update(l:log)
  catch
    let l:report = ['ERROR: ' .. v:exception]
  endtry
  call writefile(l:report + ['done'], $COC_UPDATE_REPORT)
  qall!
endfunction

" coc.nvim finishes starting only after VimEnter, which follows -S and -c.
augroup coc_update
  autocmd!
  autocmd VimEnter * ++nested call s:Main()
augroup END
