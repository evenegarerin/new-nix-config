-- Copy file path to clipboard
vim.api.nvim_create_user_command("CopyPath", function(context)
  local full_path = vim.fn.glob("%:p")

  local file_path = nil
  if context["args"] == "nameonly" then
    file_path = vim.fn.fnamemodify(full_path, ":t")
  end

  -- get the file path relative to project root
  if context["args"] == "relative" then
    local project_marker = { ".git", "pyproject.toml" }
    local project_root = vim.fs.root(0, project_marker)
    if project_root == nil then
      vim.print("can not find project root")
      return
    end

    file_path = vim.fn.substitute(full_path, project_root, "<project-root>", "g")
  end

  if context["args"] == "absolute" then
    file_path = full_path
  end

  vim.fn.setreg("+", file_path)
  vim.print("Filepath copied to clipboard!")
end, {
  bang = false,
  nargs = 1,
  force = true,
  desc = "Copy current file path to clipboard",
  complete = function()
    return { "nameonly", "relative", "absolute" }
  end,
})

-- JSON format part of or the whole file
vim.api.nvim_create_user_command("JSONFormat", function(context)
  local lines = vim.api.nvim_buf_get_lines(0, context.line1 - 1, context.line2, false)
  local result = vim.system(
    { "python3", "-m", "json.tool", "--indent", "2", "--no-ensure-ascii" },
    { stdin = lines, text = true }
  ):wait()
  if result.code ~= 0 then
    vim.notify(vim.trim(result.stderr), vim.log.levels.ERROR)
    return
  end
  local formatted = vim.split(vim.trim(result.stdout), "\n")
  vim.api.nvim_buf_set_lines(0, context.line1 - 1, context.line2, false, formatted)
end, {
  desc = "Format JSON string",
  range = "%",
})

-- modified from solution here: https://github.com/neovim/neovim/issues/30415#issuecomment-2368519968
vim.api.nvim_create_user_command("TermHL", function(args)
  local buf_cur = vim.api.nvim_get_current_buf()
  local buf_new = vim.api.nvim_create_buf(false, true)
  if buf_new == 0 then
    vim.notify("Can not create new buffer!", vim.log.levels.ERROR)
    return
  end

  vim.b[buf_new].ansi_preview = true

  -- create a "virtual" terminal: it can not accept user input
  local chan = vim.api.nvim_open_term(buf_new, {})
  if chan == 0 then
    vim.notify("Can not create new channel!", vim.log.levels.ERROR)
    return
  end

  local data = table.concat(vim.api.nvim_buf_get_lines(buf_cur, 0, -1, false), "\n")
  vim.api.nvim_chan_send(chan, data)

  vim.api.nvim_win_set_buf(0, buf_new)
end, {
  desc = "Highlight buffer with ANSI color",
})

-- Recovered from the pre-rebuild config (4dedfd2^:config/nvim/lua/commands.lua).
-- `detach` is the point: the process outlives this nvim session.
vim.api.nvim_create_user_command("Run", function(opts)
  local cmd = opts.args

  if cmd == "" then
    vim.notify("No command provided", vim.log.levels.WARN)
    return
  end

  vim.fn.jobstart(cmd, {
    detach = true,
    stdout = "null",
    stderr = "null",
  })
end, {
  nargs = "+",
  desc = "Run a command detached from this nvim session",
})
