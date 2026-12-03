-- ── neomd: attach file from within the email editor ───────────────────────
-- Usage: <leader>a  in normal mode while writing a neomd-*.md email buffer.
-- Opens yazi in a floating window. Selected file path(s) are inserted as
--   [attach] /absolute/path/to/file.pdf
-- neomd strips these lines before sending and adds them as MIME attachments.
-- Multi-select: <Space> toggles files in yazi, <Enter> attaches all selected.
-- yazi starts in the folder of the last attached file. Persisted in neomd's
-- cache (~/.cache/neomd/attach_lastdir) — shared with neomd's pre-send `a`
-- picker, and survives across compose sessions (each is a fresh nvim).
local neomd_attach_lastdir_file = (vim.env.XDG_CACHE_HOME or (vim.env.HOME .. "/.cache"))
  .. "/neomd/attach_lastdir"

local function neomd_attach()
  local target_buf = vim.api.nvim_get_current_buf()
  local target_win = vim.api.nvim_get_current_win()
  local cursor_row = vim.api.nvim_win_get_cursor(target_win)[1]
  local chooser = vim.fn.tempname()

  local cmd = { "yazi", "--chooser-file", chooser }
  local ok_last, last = pcall(vim.fn.readfile, neomd_attach_lastdir_file)
  if ok_last and last and last[1] and vim.fn.isdirectory(last[1]) == 1 then
    table.insert(cmd, last[1])
  end

  -- Floating terminal sized to 85 % of the screen
  local W = math.floor(vim.o.columns * 0.85)
  local H = math.floor(vim.o.lines  * 0.85)
  local float_buf = vim.api.nvim_create_buf(false, true)
  local float_win = vim.api.nvim_open_win(float_buf, true, {
    relative = "editor",
    width  = W, height = H,
    col    = math.floor((vim.o.columns - W) / 2),
    row    = math.floor((vim.o.lines   - H) / 2),
    style  = "minimal",
    border = "rounded",
    title  = " attach file — <Space> mark, <Enter> attach, q quit ",
    title_pos = "center",
  })

  vim.fn.termopen(cmd, {
    on_exit = function()
      if vim.api.nvim_win_is_valid(float_win) then
        vim.api.nvim_win_close(float_win, true)
      end
      vim.schedule(function()
        local ok, lines = pcall(vim.fn.readfile, chooser)
        vim.fn.delete(chooser)
        if not ok or not lines or #lines == 0 then return end

        local inserts, skipped = {}, {}
        for _, path in ipairs(lines) do
          path = vim.trim(path)
          if path ~= "" then
            -- Reject directories / missing paths. yazi's `open` writes the
            -- *selected* file when --chooser-file is set, so a stray <Space>
            -- (which is <leader> here, easy to mis-press in the terminal
            -- window) can leave a directory in the chooser output. We filter
            -- here so the user gets an immediate, visible warning instead of
            -- silently planting `[attach] /some/dir` in the email buffer.
            local stat = (vim.uv or vim.loop).fs_stat(path)
            if stat and stat.type == "file" then
              table.insert(inserts, "[attach] " .. path)
            else
              table.insert(skipped, path)
            end
          end
        end
        if #skipped > 0 then
          vim.notify(
            "neomd: skipped " .. #skipped .. " invalid attachment path(s) (not a regular file):\n  " ..
              table.concat(skipped, "\n  "),
            vim.log.levels.WARN
          )
        end
        if #inserts == 0 then return end

        -- Remember the folder of the last attached file for next time
        local last_path = inserts[#inserts]:sub(#"[attach] " + 1)
        vim.fn.mkdir(vim.fn.fnamemodify(neomd_attach_lastdir_file, ":h"), "p")
        pcall(vim.fn.writefile, { vim.fn.fnamemodify(last_path, ":h") }, neomd_attach_lastdir_file)

        -- Insert after the current cursor row, then move cursor past them
        vim.api.nvim_buf_set_lines(target_buf, cursor_row, cursor_row, false, inserts)
        if vim.api.nvim_win_is_valid(target_win) then
          vim.api.nvim_win_set_cursor(target_win, { cursor_row + #inserts, 0 })
        end
      end)
    end,
  })
  vim.cmd("startinsert")
end

-- Only activate neomd writing mode when editing a neomd compose buffer (neomd-*.md)
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "neomd-*.md",
  callback = function()
    -- Attach file via yazi
    vim.keymap.set("n", "<leader>a", neomd_attach, {
      buffer = true,
      desc   = "neomd: attach file via yazi",
    })

    -- Writing-optimized settings (from nvim-wp/set_wp.lua)
    vim.wo.spell = true
    vim.bo.spelllang = "en_us,de"
    vim.wo.wrap = true
    vim.wo.linebreak = true
    vim.wo.breakindent = true
    vim.wo.breakindentopt = "shift:1"
    vim.wo.showbreak = "↪ "
    vim.wo.conceallevel = 2
    vim.wo.relativenumber = false
    -- Word count + reading time is handled by lualine (see plugins/lualine.lua)
  end,
})
--insert html signature
vim.api.nvim_create_autocmd("BufEnter", {
  pattern = "neomd-*.md",
  callback = function()
    vim.keymap.set("n", "<leader>as", "o[sig]<Esc>", { buffer = true, desc = "insert HTML signature marker" })
  end,
})
-- ── end neomd ──────────────────────────────────────────────────────────────

--custom function to set colortheme based on session session_name
--please make sure that the theme isn't loaded lazy when set as initial theme
function SetThemeBasedOnTmuxSession(sessionThemes)
    local handle = io.popen("tmux display-message -p '#S'")
    local session_name = handle:read("*a")
    handle:close()

    session_name = session_name:gsub("%s+", "")

    local theme = sessionThemes[session_name] or sessionThemes["default"]
    if theme == "Omarchy" then
        -- follow the system theme from `omarchy theme set`, with hot reload
        require("sspaeti.omarchy_theme").enable()
        return
    end
    vim.cmd("colorscheme " .. theme)
    
    -- Call the transparency function after setting the colorscheme
    -- require("sspaeti.transparency").set_transparency()
end
