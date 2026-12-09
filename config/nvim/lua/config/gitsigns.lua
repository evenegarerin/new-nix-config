local gs = require("gitsigns")
local symbol_icon = require("symbol_icon")

gs.setup {
  signs = {
    add = { text = symbol_icon.git.diff.added },
    change = { text = symbol_icon.git.diff.modified },
    delete = { text = symbol_icon.git.diff.delete },
    topdelete = { text = symbol_icon.git.diff.topdelete },
    changedelete = { text = symbol_icon.git.diff.changedelete },
  },
  word_diff = false,
  current_line_blame_opts = {
    virt_text_pos = "right_align",
    delay = 300,
  },
  current_line_blame_formatter = "<author>, <author_time:%Y-%m-%d> (<author_time:%R>)",

  on_attach = function(bufnr)
    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Navigation
    map("n", "]c", function()
      if vim.wo.diff then
        return "]c"
      end
      vim.schedule(function()
        gs.nav_hunk("next")
      end)
      return "<Ignore>"
    end, { expr = true, desc = "next hunk" })

    map("n", "[c", function()
      if vim.wo.diff then
        return "[c"
      end
      vim.schedule(function()
        gs.nav_hunk("prev")
      end)
      return "<Ignore>"
    end, { expr = true, desc = "previous hunk" })

    -- Actions
    map("n", "<leader>hp", gs.preview_hunk, { desc = "preview hunk" })
    map("n", "<leader>gj", function()
      gs.nav_hunk("next")
    end, { desc = "next changed block" })
    map("n", "<leader>gk", function()
      gs.nav_hunk("prev")
    end, { desc = "previous changed block" })
    map("n", "<leader>gb", gs.toggle_current_line_blame, { desc = "toggle git blame" })
    map("n", "<leader>hb", function()
      gs.blame_line { full = true }
    end, { desc = "blame hunk" })

    map("n", "<leader>hs", gs.stage_hunk, { desc = "stage hunk" })
    map("n", "<leader>hr", gs.reset_hunk, { desc = "reset hunk" })

    map("v", "<leader>hs", function()
      gs.stage_hunk { vim.fn.line("."), vim.fn.line("v") }
    end, { desc = "stage selected hunk" })
    map("v", "<leader>hr", function()
      gs.reset_hunk { vim.fn.line("."), vim.fn.line("v") }
    end, { desc = "reset selected hunk" })

    map("n", "<leader>hu", gs.undo_stage_hunk, { desc = "undo stage hunk" })
    map("n", "<leader>hS", gs.stage_buffer, { desc = "stage whole buffer" })
    map("n", "<leader>hR", gs.reset_buffer, { desc = "reset whole buffer" })
  end,
}

local diff_ns = vim.api.nvim_create_namespace("git_diff_view")
local diff_views = {}

local function close_diff_view(tab)
  local v = diff_views[tab]
  if not v then
    return
  end
  diff_views[tab] = nil
  pcall(vim.api.nvim_del_augroup_by_id, v.group)
  if vim.api.nvim_buf_is_valid(v.src_buf) then
    vim.api.nvim_buf_clear_namespace(v.src_buf, diff_ns, 0, -1)
  end
  if vim.api.nvim_win_is_valid(v.src_win) then
    vim.wo[v.src_win].scrollbind = v.saved.scrollbind
    vim.wo[v.src_win].cursorbind = v.saved.cursorbind
  end
  if vim.api.nvim_win_is_valid(v.view_win) then
    vim.api.nvim_win_close(v.view_win, true)
  end
end

local function define_diff_view_hl()
  local fg = vim.api.nvim_get_hl(0, { name = "GitSignsAdd", link = false }).fg or 0x76946a
  local base = vim.api.nvim_get_hl(0, { name = "DiffAdd", link = false }).bg or 0x2b3328
  local function mix(shift)
    local a, b = bit.band(bit.rshift(fg, shift), 0xff), bit.band(bit.rshift(base, shift), 0xff)
    return bit.lshift(math.floor(a * 0.35 + b * 0.65), shift)
  end
  vim.api.nvim_set_hl(0, "GitDiffViewAdd", { bg = mix(16) + mix(8) + mix(0) })
end

define_diff_view_hl()

local function tokenize(s)
  local tokens = {}
  local i = 1
  while i <= #s do
    local _, e = s:find("^[%w_]+", i)
    if not e then
      _, e = s:find("^%s+", i)
    end
    if not e then
      e = i + vim.str_utf_end(s, i)
    end
    table.insert(tokens, s:sub(i, e))
    i = e + 1
  end
  return tokens
end

local function diff_input(tokens)
  if #tokens == 0 then
    return ""
  end
  local encoded = {}
  for i, t in ipairs(tokens) do
    encoded[i] = t:gsub("\n", "\1")
  end
  return table.concat(encoded, "\n") .. "\n"
end

local function render_inline_change(buf, old_lines, new_lines, first_row, tab)
  local old_tokens = tokenize(table.concat(old_lines, "\n"))
  local new_tokens = tokenize(table.concat(new_lines, "\n"))
  local hunks = vim.diff(diff_input(old_tokens), diff_input(new_tokens), { result_type = "indices", algorithm = "histogram" })

  local old_solid, deleted_solid = 0, 0
  for _, t in ipairs(old_tokens) do
    old_solid = old_solid + #t:gsub("%s", "")
  end
  for _, h in ipairs(hunks) do
    for i = h[1], h[1] + h[2] - 1 do
      deleted_solid = deleted_solid + #old_tokens[i]:gsub("%s", "")
    end
  end
  local kept = old_solid - deleted_solid
  if kept == 0 or kept < old_solid * 0.3 then
    return false
  end

  local starts = {}
  local row, col = first_row, 0
  for k, t in ipairs(new_tokens) do
    starts[k] = { row, col }
    local _, newlines = t:gsub("\n", "")
    if newlines > 0 then
      row = row + newlines
      col = #t:match("[^\n]*$")
    else
      col = col + #t
    end
  end
  starts[#new_tokens + 1] = { row, col }

  for _, h in ipairs(hunks) do
    local a_start, a_count, b_start, b_count = h[1], h[2], h[3], h[4]
    if b_count > 0 then
      local s, e = starts[b_start], starts[b_start + b_count]
      vim.api.nvim_buf_set_extmark(buf, diff_ns, s[1], s[2], {
        end_row = e[1],
        end_col = e[2],
        hl_group = "GitDiffViewAdd",
        priority = 5000,
      })
    end
    if a_count > 0 then
      local text = table.concat(vim.list_slice(old_tokens, a_start, a_start + a_count - 1))
      text = text:gsub("\t", tab):gsub("\n%s*", " ")
      if text:find("%S") then
        local pos = b_count > 0 and starts[b_start] or starts[b_start + 1]
        vim.api.nvim_buf_set_extmark(buf, diff_ns, pos[1], pos[2], {
          virt_text = { { text, "DiffDelete" } },
          virt_text_pos = "inline",
        })
      end
    end
  end
  return true
end

local function load_head_lines(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  if path == "" or vim.bo[buf].buftype ~= "" then
    return nil, "not a file buffer"
  end
  local dir = vim.fs.dirname(path)
  local res = vim.system({ "git", "-C", dir, "show", "HEAD:./" .. vim.fs.basename(path) }, { text = true }):wait()
  if res.code ~= 0 then
    if vim.system({ "git", "-C", dir, "rev-parse" }):wait().code ~= 0 then
      return nil, "not in a git repository"
    end
    return {}
  end
  if res.stdout == "" then
    return {}
  end
  return vim.split(res.stdout:gsub("\n$", ""), "\n", { plain = true })
end

local function render_diff_view(v)
  if not (vim.api.nvim_buf_is_valid(v.src_buf) and vim.api.nvim_buf_is_valid(v.view_buf)) then
    return
  end
  vim.api.nvim_buf_clear_namespace(v.src_buf, diff_ns, 0, -1)
  vim.api.nvim_buf_clear_namespace(v.view_buf, diff_ns, 0, -1)
  local new_lines = v.old_lines and vim.api.nvim_buf_get_lines(v.src_buf, 0, -1, false) or {}
  vim.bo[v.view_buf].modifiable = true
  vim.api.nvim_buf_set_lines(v.view_buf, 0, -1, false, new_lines)
  vim.bo[v.view_buf].modifiable = false
  if not v.old_lines then
    return
  end

  local width = vim.api.nvim_win_is_valid(v.view_win) and vim.api.nvim_win_get_width(v.view_win) or 80
  local tab = string.rep(" ", vim.bo[v.src_buf].tabstop)
  local hunks = vim.diff(
    table.concat(v.old_lines, "\n") .. "\n",
    table.concat(new_lines, "\n") .. "\n",
    { result_type = "indices", algorithm = "histogram" }
  )

  for _, h in ipairs(hunks) do
    local a_start, a_count, b_start, b_count = h[1], h[2], h[3], h[4]
    local inlined = a_count > 0
      and b_count > 0
      and render_inline_change(
        v.view_buf,
        vim.list_slice(v.old_lines, a_start, a_start + a_count - 1),
        vim.list_slice(new_lines, b_start, b_start + b_count - 1),
        b_start - 1,
        tab
      )
    if not inlined then
      for row = b_start - 1, b_start + b_count - 2 do
        vim.api.nvim_buf_set_extmark(v.view_buf, diff_ns, row, 0, {
          end_row = row + 1,
          end_col = 0,
          hl_eol = true,
          hl_group = "GitDiffViewAdd",
        })
      end
    end
    if a_count > 0 and not inlined then
      local deleted, blanks = {}, {}
      for i = a_start, a_start + a_count - 1 do
        local text = (v.old_lines[i] or ""):gsub("\t", tab)
        local pad = math.max(width - vim.fn.strdisplaywidth(text), 0)
        table.insert(deleted, { { text .. string.rep(" ", pad), "DiffDelete" } })
        table.insert(blanks, { { "" } })
      end
      local row, above
      if b_count > 0 then
        row, above = b_start - 1, true
      elseif b_start == 0 then
        row, above = 0, true
      else
        row, above = b_start - 1, false
      end
      if #new_lines == 0 then
        row, above = 0, false
      end
      vim.api.nvim_buf_set_extmark(v.view_buf, diff_ns, row, 0, { virt_lines = deleted, virt_lines_above = above })
      vim.api.nvim_buf_set_extmark(v.src_buf, diff_ns, row, 0, { virt_lines = blanks, virt_lines_above = above })
    end
  end
end

vim.keymap.set("n", "<leader>gd", function()
  local tab = vim.api.nvim_get_current_tabpage()
  if diff_views[tab] then
    close_diff_view(tab)
    return
  end

  local src_buf = vim.api.nvim_get_current_buf()
  local src_win = vim.api.nvim_get_current_win()
  local old_lines, err = load_head_lines(src_buf)
  if not old_lines then
    vim.notify("git diff view: " .. err, vim.log.levels.WARN)
    return
  end

  local view_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[view_buf].bufhidden = "wipe"
  vim.bo[view_buf].filetype = vim.bo[src_buf].filetype
  vim.bo[view_buf].tabstop = vim.bo[src_buf].tabstop
  pcall(vim.api.nvim_buf_set_name, view_buf, "git-diff://" .. vim.api.nvim_buf_get_name(src_buf))

  local view_win = vim.api.nvim_open_win(view_buf, false, { split = "right", win = src_win })
  vim.wo[view_win].foldenable = false
  vim.wo[view_win].wrap = vim.wo[src_win].wrap

  local v = {
    src_buf = src_buf,
    src_win = src_win,
    view_buf = view_buf,
    view_win = view_win,
    old_lines = old_lines,
    saved = { scrollbind = vim.wo[src_win].scrollbind, cursorbind = vim.wo[src_win].cursorbind },
    group = vim.api.nvim_create_augroup("git_diff_view_" .. tab, { clear = true }),
  }
  diff_views[tab] = v

  render_diff_view(v)

  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = v.group,
    callback = function(args)
      if args.buf == v.src_buf then
        render_diff_view(v)
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = v.group,
    callback = function(args)
      if vim.api.nvim_get_current_win() ~= v.src_win or args.buf == v.src_buf then
        return
      end
      if vim.api.nvim_buf_is_valid(v.src_buf) then
        vim.api.nvim_buf_clear_namespace(v.src_buf, diff_ns, 0, -1)
      end
      v.src_buf = args.buf
      v.old_lines = load_head_lines(args.buf)
      vim.bo[v.view_buf].filetype = vim.bo[args.buf].filetype
      vim.bo[v.view_buf].tabstop = vim.bo[args.buf].tabstop
      pcall(vim.api.nvim_buf_set_name, v.view_buf, "git-diff://" .. vim.api.nvim_buf_get_name(args.buf))
      render_diff_view(v)
      vim.cmd("syncbind")
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = v.group,
    callback = function(args)
      local closed = tonumber(args.match)
      if closed == v.view_win or closed == v.src_win then
        vim.schedule(function()
          close_diff_view(tab)
        end)
      end
    end,
  })
  vim.api.nvim_create_autocmd("WinResized", {
    group = v.group,
    callback = function()
      render_diff_view(v)
    end,
  })

  for _, w in ipairs({ src_win, view_win }) do
    vim.wo[w].scrollbind = true
    vim.wo[w].cursorbind = true
  end
  vim.api.nvim_win_call(view_win, function()
    vim.api.nvim_win_set_cursor(view_win, vim.api.nvim_win_get_cursor(src_win))
  end)
  vim.cmd("syncbind")
end, { desc = "toggle git diff view vs HEAD" })

vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = function()
    vim.cmd([[
      hi GitSignsChangeInline gui=reverse
      hi GitSignsAddInline gui=reverse
      hi GitSignsDeleteInline gui=reverse
    ]])
    define_diff_view_hl()
  end,
})
