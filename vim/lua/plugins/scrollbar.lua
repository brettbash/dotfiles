return {
  "petertriho/nvim-scrollbar",
  branch = "refactor/v2", -- v2 lands on main 2026-11-16; drop this line after
  config = function()
    local colors = require("tokyonight.colors").setup()
    require("scrollbar").setup({
      marks = {
        Search = { highlight = { fg = colors.orange } },
        Error = { highlight = { fg = colors.error } },
        Warn = { highlight = { fg = colors.warning } },
        Info = { highlight = { fg = colors.info } },
        Hint = { highlight = { fg = colors.hint } },
        Misc = { highlight = { fg = colors.purple } },
      },
      scrollbar = {
        visibility = "active",
        hide_if_all_visible = true,
        thumb = {
          highlight = { bg = "#463465" },
        },
      },
    })
  end,
}
