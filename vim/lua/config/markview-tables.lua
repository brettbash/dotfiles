local M = {}
local installed = false

local function map_links(text, transform)
  local parts = {}
  local cursor = 1
  while cursor <= #text do
    local start = text:find("[[", cursor, true)
    if not start then
      break
    end
    local position = start + 2
    local depth = 0
    local finish
    while position <= #text do
      local char = text:sub(position, position)
      if char == "\n" then
        break
      elseif char == "\\" then
        position = position + 1
      elseif char == "[" then
        depth = depth + 1
      elseif char == "]" then
        if depth > 0 then
          depth = depth - 1
        elseif text:sub(position, position + 1) == "]]" then
          finish = position + 1
          break
        end
      end
      position = position + 1
    end
    if finish then
      table.insert(parts, text:sub(cursor, start - 1))
      table.insert(parts, "[[" .. transform(text:sub(start + 2, finish - 2)) .. "]]")
      cursor = finish + 1
    else
      table.insert(parts, text:sub(cursor, start + 1))
      cursor = start + 2
    end
  end
  table.insert(parts, text:sub(cursor))
  return table.concat(parts)
end

local function mask_aliases(text)
  return map_links(text, function(link)
    return link:gsub("\\|", "  "):gsub("|", " "):gsub("[%[%]]", "X")
  end)
end

function M.setup()
  if installed then
    return
  end
  installed = true

  local parser = require("markview.parser")
  local markdown = require("markview.parsers.markdown")
  local original_parse = parser.parse
  local original_table = markdown.table
  local inline = require("markview.parsers.markdown_inline")
  local original_internal_link = inline.internal_link

  inline.internal_link = function(buffer, node, text, range)
    original_internal_link(buffer, node, text, range)
    if range.alias then
      range.alias[4] = range.col_end - 2
    end
  end

  markdown.table = function(buffer, node, text, range)
    local masked = {}
    local changed = false
    for index, line in ipairs(text) do
      masked[index] = mask_aliases(line)
      changed = changed or masked[index] ~= line
    end
    if not changed then
      return original_table(buffer, node, text, range)
    end

    original_table(buffer, node, masked, range)
    local item = markdown.content[#markdown.content]
    item.text = text
    local rows = { item.header, item.separator, unpack(item.rows) }
    for index, row in ipairs(rows) do
      local line = text[index]:gsub("^%s*", "")
      for _, cell in ipairs(row) do
        if cell.class == "column" then
          cell.text = line:sub(cell.col_start + 1, cell.col_end)
        end
      end
    end
    markdown.sorted.markdown_table[#markdown.sorted.markdown_table].text = text
  end

  local inline_renderer = require("markview.renderers.markdown_inline")
  local original_render_link = inline_renderer.link_internal

  inline_renderer.link_internal = function(buffer, item)
    original_render_link(buffer, item)
    if item.alias and item.alias:find("[%[%]]") and item.range.alias then
      local range = item.range.alias
      vim.api.nvim_buf_set_extmark(buffer, inline_renderer.ns, range[1], range[2], {
        end_row = range[3],
        end_col = range[4],
        conceal = "",
        virt_text = { { item.alias } },
        virt_text_pos = "inline",
        hl_mode = "combine",
        undo_restore = false,
        invalidate = true,
      })
    end
  end

  local renderer = require("markview.renderers.markdown")
  local original_render_table = renderer.table
  local md_str = require("markview.renderers.markdown.tostring")
  local original_tostring = md_str.tostring

  local depth = 0
  md_str.tostring = function(buffer, text, update_cache)
    local normalized = map_links(text or "", function(link)
      return link:gsub("[%[%]]", "X")
    end)
    depth = depth + 1
    local config = depth > 1 and md_str.cached_config or nil
    local tags = config and config.tags
    if config then
      config.tags = nil
    end
    local ok, result = pcall(original_tostring, buffer, normalized, update_cache)
    if config then
      config.tags = tags
    end
    depth = depth - 1
    if not ok then
      error(result, 0)
    end
    return result
  end

  renderer.table = function(buffer, item)
    original_render_table(buffer, item)
    local line_count = vim.api.nvim_buf_line_count(buffer)
    if item.range.row_end == line_count then
      local borders = vim.api.nvim_buf_get_extmarks(
        buffer,
        renderer.ns,
        { line_count, 0 },
        { line_count, -1 },
        { details = true }
      )
      for _, border in ipairs(borders) do
        local details = border[4]
        local lines = details.virt_lines
        if details.virt_text_pos == "inline" and details.virt_text then
          lines = { details.virt_text }
        end
        if lines then
          vim.api.nvim_buf_set_extmark(buffer, renderer.ns, line_count - 1, 0, {
            virt_lines = lines,
            virt_lines_above = false,
            hl_mode = "combine",
            undo_restore = false,
            invalidate = true,
          })
          vim.api.nvim_buf_del_extmark(buffer, renderer.ns, border[1])
        end
      end
    end
    for _, cell in ipairs(item.separator) do
      if cell.class == "missing_seperator" then
        return
      end
    end
    local row = item.range.row_start + 1
    local marks = vim.api.nvim_buf_get_extmarks(buffer, renderer.ns, { row, 0 }, { row, -1 }, { details = true })
    local chunks = {}
    local has_overlay = false
    for _, cell in ipairs(item.separator) do
      local start_col = item.range.col_start + cell.col_start
      local end_col = item.range.col_start + cell.col_end
      for _, mark in ipairs(marks) do
        local details = mark[4]
        local overlay = mark[3] == start_col and details.virt_text_pos == "overlay"
        local padding = mark[3] == end_col and details.virt_text_pos == "inline" and details.conceal == nil
        local separator = mark[3] == start_col and details.conceal == ""
        local matches = cell.class == "column" and (overlay or padding) or cell.class ~= "column" and separator
        if matches and details.virt_text then
          vim.list_extend(chunks, details.virt_text)
          has_overlay = has_overlay or details.virt_text_pos == "overlay"
        end
      end
    end
    if not has_overlay then
      return
    end
    for _, mark in ipairs(marks) do
      vim.api.nvim_buf_del_extmark(buffer, renderer.ns, mark[1])
    end
    vim.api.nvim_buf_set_extmark(buffer, renderer.ns, row, item.range.col_start, {
      end_col = #vim.api.nvim_buf_get_lines(buffer, row, row + 1, false)[1],
      conceal = "",
      virt_text = chunks,
      virt_text_pos = "inline",
      hl_mode = "combine",
      undo_restore = false,
      invalidate = true,
    })
  end

  local function parse(buffer, from, to, cache)
    if vim.bo[buffer].filetype ~= "markdown" then
      return original_parse(buffer, from, to, cache)
    end

    local text = table.concat(vim.api.nvim_buf_get_lines(buffer, 0, -1, false), "\n") .. "\n"
    local masked = mask_aliases(text)
    if masked == text then
      return original_parse(buffer, from, to, cache)
    end

    local root = vim.treesitter.get_string_parser(masked, "markdown")
    root:parse(true)
    parser.content = {}
    parser.sorted = {}
    parser.ignore_ranges = {}
    local languages = { markdown = true, markdown_inline = true, html = true, latex = true, typst = true, yaml = true }

    root:for_each_tree(function(tree, language_tree)
      local language = language_tree:lang()
      local content, sorted = {}, {}
      local ignored
      if language == "yaml" and parser.should_ignore_yaml then
        ignored = parser.should_ignore_yaml(root, tree)
      else
        ignored = parser.should_ignore(tree)
      end
      if languages[language] and not ignored then
        content, sorted = require("markview.parsers." .. language).parse(buffer, tree, from, to)
        parser.create_ignore_range(language, sorted)
      end
      parser.content[language] = vim.list_extend(parser.content[language] or {}, content)
      parser.sorted[language] = parser.deep_extend(parser.sorted[language] or {}, sorted)
    end)

    if cache ~= false then
      parser.cached[buffer] = parser.sorted
    end
    return parser.content, parser.sorted
  end

  parser.parse = parse
  parser.init = parse
end

return M
