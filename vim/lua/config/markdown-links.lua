local M = {}

local function wikilink_target()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1

  local init = 1
  while true do
    local s, e, target = line:find("%[%[([^%]]-)%]%]", init)
    if not s then
      return nil
    end
    if col >= s and col <= e then
      return (target:gsub("|.*$", ""):gsub("#.*$", ""))
    end
    init = e + 1
  end
end

local function resolve(target)
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  local bufdir = vim.fn.expand("%:p:h")
  local name = target:match("%.[%w]+$") and target or target .. ".md"

  local candidates = {}
  if target:find("/") then
    candidates[#candidates + 1] = root .. "/" .. name
  else
    candidates[#candidates + 1] = root .. "/" .. name
    candidates[#candidates + 1] = bufdir .. "/" .. name
  end

  for _, path in ipairs(candidates) do
    if vim.uv.fs_stat(path) and vim.uv.fs_stat(path).type == "file" then
      return path
    end
  end

  if vim.fn.executable("fd") == 1 then
    local result = vim
      .system({
        "fd",
        "--fixed-strings",
        "--no-ignore",
        "--type",
        "f",
        "--exclude",
        "node_modules",
        "--exclude",
        ".git",
        name,
        root,
      }, { text = true })
      :wait()
    for path in (result.stdout or ""):gmatch("[^\n]+") do
      if vim.fn.fnamemodify(path, ":t") == name then
        return path
      end
    end
  end

  return nil
end

local function open_link()
  local target = wikilink_target()
  if not target then
    vim.cmd("Markview open")
    return
  end

  local path = resolve(target)
  if path then
    vim.cmd.edit(vim.fn.fnameescape(path))
  else
    vim.notify("markdown-links: no note found for [[" .. target .. "]]", vim.log.levels.WARN)
  end
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function(event)
      vim.keymap.set("n", "gx", open_link, { buffer = event.buf, desc = "Open link under cursor" })
    end,
  })
end

return M
