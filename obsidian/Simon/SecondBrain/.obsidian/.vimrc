unmap <Space>
" let mapleader = " "
" exmap leader <Space>

" remap esc key
imap kj <Esc>
imap jk <Esc>
imap jj <Esc>

" map to visual line instead of full line as in obsidian line are always
" wraped
noremap <C-j> j
noremap <C-k> k
nmap j gj
nmap k gk

" better scrolling and searching with centered always
noremap <c-d> <C-d>zz
noremap <c-u> <C-u>zz
noremap <n> nzzzv
noremap <N> Nzzzv

" vim fold navigation
exmap unfoldall obcommand editor:unfold-all
nmap zR :unfoldall<CR>

exmap foldall obcommand editor:fold-all
nmap zM :foldall<CR>

exmap foldtoggle obcommand editor:toggle-fold
nmap za :foldtoggle<CR>

"map leader for local search"
exmap local_search obcommand editor:open-search
nmap <Space>/ :local_search<CR>
vmap <Space>/ :local_search<CR>
"fuzzy serach with omnisearch
exmap omnisearch_search obcommand omnisearch:show-modal
nmap <Space>f :omnisearch_search<CR>

" Open My Todos with <Space><Space>
exmap open_todos obcommand open-specific-notes:open-todos
nmap <Space><Space> :open_todos<CR>
exmap open_daily obcommand open-specific-notes:daily-journal
nmap <Space>d :open_daily<CR>

" Leader key search/replace (<leader>s)
exmap search_replace obcommand editor:open-search-replace
nmap <Space>s :search_replace<CR>

exmap theme_switch obcommand theme:switch
nmap <Space>ts :theme_switch<CR>

exmap quick_switch obcommand switcher:open
nmap <Space>O :quick_switch<CR>

exmap lint_current_file obcommand obsidian-linter:lint-file
nmap <Space>lf :lint_current_file<CR>


exmap theme_toggle_light_dark obcommand theme:toggle-light-dark
nmap <Space>td :theme_toggle_light_dark<CR>
nmap <Space>tl :theme_toggle_light_dark<CR>
nmap <Space>tt :theme_toggle_light_dark<CR>


" Zen mode (hide tab bar) and right side
exmap toggle_tab obcommand obsidian-hider:toggle-tab-containers
exmap toggle_right obcommand app:toggle-right-sidebar
nmap <Space>z :toggle_tab<CR>:toggle_right<CR>

" Copy file path (similar to your leader-y)
exmap copy_path obcommand workspace:copy-full-path
nmap <Space>y :copy_path<CR>

" ssp.sh/brain (obsidian-sspaeti plugin): open in browser / copy link
exmap brain_open obcommand sspaeti:open-brain-note
nmap <Space>bo :brain_open<CR>
exmap brain_link obcommand sspaeti:copy-brain-link
nmap <Space>by :brain_link<CR>
" Visual-mode Y = copy as rich text: mapped inside obsidian-sspaeti (an exmap from
" visual mode is unreliable with the selection). y stays plain markdown yank.

" Outline (similar to your aerial plugin)
exmap outline obcommand outline:open
nmap <Space>o :outline<CR>

" Folding (matching your zR and zM)
exmap unfoldall obcommand editor:unfold-all
nmap zR :unfoldall<CR>

exmap foldall obcommand editor:fold-all
nmap zM :foldall<CR>

exmap toggle_fold obcommand editor:toggle-fold
nmap za :toggle_fold<CR>

" Leader key window/split operations (<space>q to close)
exmap close_others obcommand workspace:close-others
nmap <Space>q :close_others<CR>


" insert vim-like markup around word
vmap gl "zs[<C-r>z]()<Esc>i
nmap gl viw"zs[<C-r>z]()<Esc>i

vmap gi "zs*<C-r>z*<Esc>
nmap gi viw"zs*<C-r>z*<Esc>

vmap gb "zs**<C-r>z**<Esc>
nmap gb viw"zs**<C-r>z**<Esc>

vmap gh "zs==<C-r>z==<Esc>
nmap gh viw"zs==<C-r>z==<Esc>

vmap gw "zs[[<C-r>z]]<Esc>
nmap gw viw"zs[[<C-r>z]]<Esc>

" Map trouble
exmap next_item obcommand trouble-tags:next-item
exmap prev_item obcommand trouble-tags:previous-item
nmap } :next_item<CR>
nmap { :prev_item<CR>
nmap ]t :next_item<CR>
nmap [t :prev_item<CR>

" Explorer/file tree (<leader>e)
" exmap toggle_sidebar obcommand app:toggle-left-sidebar
" nmap <Space>e :toggle_sidebar<CR>
" nmap <Space>l :toggle_sidebar<CR>


" set scrolloff=8

"yank to clipboard
set clipboard=unnamed

" " Go back and forward with Ctrl+O and Ctrl+I
" " (make sure to remove default Obsidian shortcuts for these to work)
" exmap back obcommand app:go-back
" nmap <C-o> :back<CR>
" exmap forward obcommand app:go-forward
" nmap <C-i> :forward<CR>

" exmap togglefold obcommand editor:toggle-fold
" nmap za togglefold<CR>
