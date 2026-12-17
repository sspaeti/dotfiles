" Local override of tpope/vim-dadbod's autoload/db/adapter/duckdb.vim.
"
" DuckDB >= 1.5 / 2.0 changed `.tables` from a plain list of table names into a
" colored, Unicode box-drawn overview, which breaks vim-dadbod's
" `split(join(... ['-noheader', '.tables']))`.
"
" Remove this file once tpope/vim-dadbod merges an upstream fix and you update
" plugins via `:Lazy update`.

function! db#adapter#duckdb#canonicalize(url) abort
  return db#url#canonicalize_file(a:url)
endfunction

function! db#adapter#duckdb#test_file(file) abort
  if getfsize(a:file) < 100
    return
  endif
  let firstline = readfile(a:file, '', 1)[0]
  " DuckDB can also open SQLite databases
  if firstline[8:11] ==# 'DUCK' || firstline =~# '^SQLite format 3\n'
    return 1
  endif
endfunction

function! s:path(url) abort
  let path = db#url#file_path(a:url)
  if path =~# '^[\/]\=$'
    if !exists('s:session')
      let s:session = tempname() . '.duckdb'
    endif
    let path = s:session
  endif
  return path
endfunction

function! db#adapter#duckdb#dbext(url) abort
  return {'dbname': s:path(a:url)}
endfunction

function! db#adapter#duckdb#command(url) abort
  return ['duckdb', s:path(a:url)]
endfunction

function! db#adapter#duckdb#interactive(url) abort
  return db#adapter#duckdb#command(a:url) + ['-column', '-header']
endfunction

function! db#adapter#duckdb#tables(url) abort
  return filter(
        \ db#systemlist(db#adapter#duckdb#command(a:url) + ['-list', '-noheader', 'SHOW TABLES;']),
        \ '!empty(v:val)')
endfunction

function! db#adapter#duckdb#massage(input) abort
  return a:input . "\n;"
endfunction
