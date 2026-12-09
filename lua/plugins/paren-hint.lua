return {
  "briangwaltney/paren-hint.nvim",
  lazy = false,
  config = function()
    -- Custom group, a step quieter than Comment. Every :colorscheme runs
    -- `hi clear`, which wipes it and leaves the ghost text in Normal white,
    -- so re-apply it on ColorScheme. Dark sits below Comment #7a9a9a; light
    -- sits a step lighter than tidepool-light's Comment #617f7f.
    local function set_parenhint_hl()
      local light = vim.o.background == "light"
      vim.api.nvim_set_hl(0, "parenhint", { fg = light and "#78908e" or "#5d7d7d" })
    end
    set_parenhint_hl()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("paren_hint_hl", { clear = true }),
      callback = set_parenhint_hl,
    })

    require("paren-hint").setup({
      -- Include the opening paren in the ghost text
      include_paren = true,

      -- Show ghost text when cursor is anywhere on the line that includes the close paren rather just when the cursor is on the close paren
      anywhere_on_line = true,

      -- show the ghost text when the opening paren is on the same line as the close paren
      show_same_line_opening = false,

      -- style of the ghost text using highlight group
      -- :Telescope highlights to see the available highlight groups if you have telescope installed
      highlight = "parenhint",

      -- excluded filetypes
      excluded_filetypes = {
        "lspinfo",
        "packer",
        "checkhealth",
        "help",
        "man",
        "gitcommit",
        "TelescopePrompt",
        "TelescopeResults",
        "",
      },
      -- excluded buftypes
      excluded_buftypes = {
        "terminal",
        "nofile",
        "quickfix",
        "prompt",
      },
    })
  end,
}
