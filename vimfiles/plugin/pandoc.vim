" Disable pandoc mapping for j & k.
let g:pandoc#keyboard#display_motions = 0
" The default mappings can be disabled as a whole setting
let g:pandoc#keyboard#use_default_mappings = 0

let g:pandoc#folding#fold_yaml=1
let g:pandoc#folding#fold_fenced_codeblocks=1
let g:pandoc#syntax#codeblocks#embeds#langs = [
      \ 'lua',
      \ 'ruby',
      \ 'literatehaskell=lhaskell',
      \ 'bash=sh',
      \ 'powershell=ps1',
      \ 'DOS=dosbatch',
      \ 'toml=toml',
      \ 'zsh=zsh'
      \ ]

let g:pandoc#formatting#equalprg = 'pandoc'
      \ .. ' --from=commonmark_x'
      \ .. '+wikilinks_title_after_pipe-task_lists'
      \ .. ' --to=commonmark_x'

let g:pandoc#formatting#extra_equalprg='--markdown-headings=atx '
      \ .. '--standalone --reference-links --wrap=preserve'
      \ .. ' --lua-filter=reorder_metadata.lua'

let g:pandoc#completion#bib#mode = 'citeproc'

let g:pandoc#syntax#conceal#urls = 1

let g:pandoc_compiler_args = join([
      \ '--from=markdown+wikilinks_title_after_pipe-task_lists',
      \ '--standalone',
      \ '--embed-resources --math-method=mathjax',
      \ '--template=pandoc.html5',
      \ '--syntax-highlighting=breezedark --toc',
      \ '--resource-path="' .. expand(".:${XDG_DATA_HOME}/pandoc/css") .. '"',
      \ '--css=pandoc.css',
      \ '--citeproc --csl=ieee.csl --metadata=link-citations=true',
      \ '--lua-filter=vimwiki-links.lua',
      \ '--lua-filter=append-html.lua'
      \],
      \ " ")
