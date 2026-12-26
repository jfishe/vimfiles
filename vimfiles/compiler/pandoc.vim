" Vim compiler file
" Compiler:     Pandoc
" Maintainer:   John D. Fisher
" Last Change:	2026 Dec 11
"
"Extend Konfekt's pandoc.vim compiler errorformat.
"
" Expects output file extension, say `:make html` or `:make pdf`.
" Passes additional arguments to pandoc, say
" `:make html --embed-resources --standalone`.
" Adjust command-line flags by buffer-local/global variable
" b/g:pandoc_compiler_args which defaults to empty.

if exists("current_compiler")
  finish
endif

source $VIMRUNTIME/compiler/pandoc.vim

let s:keepcpo = &cpo
set cpo&vim

" Messages pandoc writes to stderr, in order:
"   bad.md:2:8: unterminated flow sequence
"   [WARNING] Duplicate link reference '[a]' at bad.md line 4 column 1
"   Error parsing YAML metadata at "bad.md" (line 1, column 1):
"   "bad.md", line 3: message                     (older pandoc)
" Inside :set, '"' must be escaped (it starts a comment) and a ',' that is
" part of a pattern must be written '\\,' (a bare ',' separates patterns).
CompilerSet errorformat+=%f:%l:%c:\ %m
CompilerSet errorformat+=[%tARNING]\ %m\ at\ %f\ line\ %l\ column\ %c
CompilerSet errorformat+=%m\ at\ \"%f\"\ (line\ %l\\,\ column\ %c):
CompilerSet errorformat+=\"%f\"\\,\ line\ %l:\ %m

let &cpo = s:keepcpo
unlet s:keepcpo
