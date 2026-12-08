let s:root = expand('<sfile>:p:h:h')

let s:languages = {
      \ 'rs': 'Rust',
      \ 'py': 'Python',
      \ 'c': 'C',
      \ 'h': 'C',
      \ 'cpp': 'C++',
      \ 'cc': 'C++',
      \ 'cxx': 'C++',
      \ 'hpp': 'C++',
      \ 'go': 'Go',
      \ 'java': 'Java',
      \ 'js': 'JavaScript',
      \ 'mjs': 'JavaScript',
      \ 'ts': 'TypeScript',
      \ 'rb': 'Ruby',
      \ 'php': 'PHP',
      \ 'cs': 'C#',
      \ 'kt': 'Kotlin',
      \ 'swift': 'Swift',
      \ 'hs': 'Haskell',
      \ 'ml': 'OCaml',
      \ 'scala': 'Scala',
      \ 'sh': 'Shell',
      \ 'bash': 'Shell',
      \ 'lua': 'Lua',
      \ 'pl': 'Perl',
      \ 'r': 'R',
      \ 'jl': 'Julia',
      \ 'dart': 'Dart',
      \ 'zig': 'Zig',
      \ 'nim': 'Nim',
      \ 'sql': 'SQL',
      \ 'tex': 'TeX',
      \ }

function! s:split_name(name) abort
  let l:i = strridx(a:name, '.')
  if l:i <= 0
    return [a:name, '']
  endif
  return [a:name[: l:i - 1], tolower(a:name[l:i + 1 :])]
endfunction

function! s:language(name) abort
  let l:ext = s:split_name(a:name)[1]
  return empty(l:ext) ? '' : get(s:languages, l:ext, l:ext)
endfunction

function! s:label(name, width) abort
  let l:stem = s:split_name(a:name)[0]
  let l:lang = s:language(a:name)
  if empty(l:lang)
    return l:stem
  endif
  let l:pad = a:width - strdisplaywidth(l:stem) - strdisplaywidth(l:lang)
  if l:pad < 1
    let l:pad = 1
  endif
  return l:stem . repeat(' ', l:pad) . l:lang
endfunction

function! s:template_names(dir) abort
  if !isdirectory(a:dir)
    return []
  endif

  let l:names = readdir(a:dir)
  call filter(l:names, {_, name ->
        \ name !~# '^\.' && filereadable(a:dir . '/' . name)})
  return sort(l:names)
endfunction

function! s:insert_templates(paths, ctx, winid, result) abort
  if a:result <= 0
    return
  endif

  let l:path = a:paths[a:result - 1]
  let l:bufnr = a:ctx.bufnr

  if !getbufvar(l:bufnr, '&modifiable')
    echohl ErrorMsg
    echomsg 'vcp: current buffer is not modifiable'
    echohl None
    return
  endif

  let l:lines = readfile(l:path)
  if empty(l:lines)
    return
  endif

  let l:is_empty = !getbufvar(l:bufnr, '&modified')
        \ && getbufline(l:bufnr, 1, '$') ==# ['']

  if l:is_empty
    call setbufline(l:bufnr, 1, l:lines)
    if l:bufnr == bufnr('%')
      call cursor(1, 1)
    endif
  else
    call appendbufline(l:bufnr, a:ctx.lnum, l:lines)
    if l:bufnr == bufnr('%')
      call cursor(a:ctx.lnum + 1, 1)
    endif
  endif
endfunction

function! s:resolve_dir() abort
  for l:var in ['vcp_dir', 'cp_templates_dir']
    let l:value = get(g:, l:var, '')
    if !empty(l:value)
      return expand(l:value)
    endif
  endfor
  return s:root . '/templates'
endfunction

function! vcp#open() abort
  if !has('popupwin')
    echohl ErrorMsg
    echomsg 'vcp: Vim with popupwin support is required'
    echohl None
    return
  endif

  let l:dir = s:resolve_dir()
  if !isdirectory(l:dir)
    echohl ErrorMsg
    echomsg 'vcp: directory does not exist: ' . l:dir
    echohl None
    return
  endif

  let l:names = s:template_names(l:dir)
  if empty(l:names)
    echohl WarningMsg
    echomsg 'vcp: no templates found in ' . l:dir
    echohl None
    return
  endif

  let l:paths = map(copy(l:names), {_, name -> l:dir . '/' . name})
  let l:ctx = {'bufnr': bufnr('%'), 'lnum': line('.')}
  let l:height = min([len(l:names),
        \ get(g:, 'vcp_height', get(g:, 'cp_templates_height', 15))])
  let l:width = get(g:, 'vcp_width', 40)
  for l:name in l:names
    let l:width = max([l:width,
          \ strdisplaywidth(s:split_name(l:name)[0])
          \ + strdisplaywidth(s:language(l:name)) + 2])
  endfor
  let l:labels = map(copy(l:names), {_, name -> s:label(name, l:width)})
  call popup_menu(l:labels, {
        \ 'title': ' vimCP ',
        \ 'height': l:height,
	\ 'minwidth': l:width,
	\ 'padding': [0,2,0,2],
        \ 'callback': function('s:insert_templates', [l:paths, l:ctx]),
        \ })
endfunction
