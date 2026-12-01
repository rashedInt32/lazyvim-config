return {
  -- Indent guides
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    config = function()
      local hooks = require("ibl.hooks")

      hooks.register(hooks.type.HIGHLIGHT_SETUP, function()
        -- Old: dark-only colors. Uncomment these two and comment out the block
        -- below to switch back.
        -- vim.api.nvim_set_hl(0, "IblIndentHidden", { fg = "#0a2a3d", nocombine = true })
        -- vim.api.nvim_set_hl(0, "IblScopeVisible", { fg = "#5c5c5c", nocombine = true })

        -- New: follow 'background'. Dark keeps the old colors; light uses
        -- parchment tints that match tidepool-light.
        local light = vim.o.background == "light"
        vim.api.nvim_set_hl(0, "IblIndentHidden", { fg = light and "#e9e1cf" or "#0a2a3d", nocombine = true })
        vim.api.nvim_set_hl(0, "IblScopeVisible", { fg = light and "#b8ae9c" or "#5c5c5c", nocombine = true })
      end)

      require("ibl").setup({
        indent = {
          char = "│",
          highlight = "IblIndentHidden",
        },
        scope = {
          enabled = true,
          show_start = false,
          show_end = false,
          highlight = "IblScopeVisible",
        },
      })
    end,
  },

  -- Rainbow delimiters
  {
    "HiPhish/rainbow-delimiters.nvim",
    config = function()
      -- Define colors (you can tweak these to match your theme)
      vim.g.rainbow_delimiters = {
        highlight = {
          "RainbowDelimiterRed",
          "RainbowDelimiterYellow",
          "RainbowDelimiterBlue",
          "RainbowDelimiterOrange",
          "RainbowDelimiterGreen",
          "RainbowDelimiterViolet",
          "RainbowDelimiterCyan",
          "RainbowDelimiterPink",
          "RainbowDelimiterLime",
          "RainbowDelimiterTeal",
          "RainbowDelimiterCoral",
          "RainbowDelimiterLavender",
        },
      }

      -- Off: the plugin's built-in colors are the preferred look. These were
      -- never visible under tidepool before, because `:colorscheme` cleared them.
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterRed", { fg = "#e06c75" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterYellow", { fg = "#e5c07b" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterBlue", { fg = "#61afef" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterOrange", { fg = "#d19a66" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterGreen", { fg = "#98c379" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterViolet", { fg = "#c678dd" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterCyan", { fg = "#56b6c2" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterPink", { fg = "#ff79c6" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterLime", { fg = "#50fa7b" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterTeal", { fg = "#1abc9c" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterCoral", { fg = "#ff6b6b" })
      -- vim.api.nvim_set_hl(0, "RainbowDelimiterLavender", { fg = "#bd93f9" })
    end,
  },
}
