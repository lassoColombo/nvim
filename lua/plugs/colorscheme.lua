local rose_pine_frappe = {
  -- tinty:start
  -- color slots (catppuccin uses these for syntax highlighting)
  rosewater = '#fff0ee', -- bright rose — brightest protagonist (H1)
  flamingo = '#ffaace', -- bright love — decorative warm accent
  pink = '#f6c177', -- gold (RP reuses it for base0E) — Special, shebang
  mauve = '#ffaace', -- bright love — keywords, identifiers
  red = '#eb6f92', -- love — errors, deletions
  maroon = '#eb6f92', -- love — the error family's second tone
  peach = '#f6c177', -- gold — numbers, constants
  yellow = '#ebbcba', -- rose — types, warnings
  green = '#31748f', -- pine — strings, diff added
  teal = '#9ccfd8', -- foam
  sky = '#9ccfd8', -- foam — operators, info
  sapphire = '#d6ffff', -- bright foam — constructors
  blue = '#c4a7e7', -- iris — functions, borders ("iris carries the code")
  lavender = '#ffecff', -- light iris — members, properties, cursor line number

  -- text + UI luminance gradient (brightest → darkest)
  text = '#e0def4', -- text — body fg
  subtext1 = '#8c88a6', -- subtle — dim text
  subtext0 = '#8c88a6', -- subtle — float and explorer titles
  overlay2 = '#6e6a86', -- muted — comments, delimiters
  overlay1 = '#6e6a86', -- muted — concealed text
  overlay0 = '#524f67', -- highlight high — NonText, scrollbar thumb
  surface2 = '#26233a', -- overlay — raised UI
  surface1 = '#524f67', -- highlight high — line numbers, Visual, LSP references, separators
  surface0 = '#1f1d2e', -- surface — menu selection, input bg
  base = '#191724', -- base — main background
  mantle = '#090713', -- below base — statusline filename bg
  crust = '#020109', -- deepest layer
  -- tinty:end
}

return {
  'catppuccin/nvim',
  name = 'catppuccin',
  priority = 1000,
  config = function()
    require('catppuccin').setup {
      flavour = 'frappe',
      transparent_background = true,
      float = {
        transparent = true,
        solid = false,
      },
      color_overrides = {
        frappe = rose_pine_frappe,
      },
      highlight_overrides = {
        frappe = function(C)
          local U = require 'catppuccin.utils.colors'
          local hl = {
            RenderMarkdownBullet = { fg = C.yellow },
            RenderMarkdownTableHead = { fg = C.rosewater, bold = true },
            RenderMarkdownTableRow = { fg = C.overlay2 },
          }
          -- bright rose protagonist first, then one distinct hue per level
          for i, c in ipairs { C.rosewater, C.blue, C.peach, C.teal, C.green, C.subtext1 } do
            hl['RenderMarkdownH' .. i] = { fg = c, bold = true }
            hl['RenderMarkdownH' .. i .. 'Bg'] = { bg = U.darken(c, 0.2, C.base) }
          end
          return hl
        end,
      },
    }

    vim.cmd.colorscheme 'catppuccin'
  end,
}
