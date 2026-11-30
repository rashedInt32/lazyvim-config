-- Tab only tabs out when the cursor sits inside a one-line bracket/quote pair.
-- Left to itself, tabout falls back to scanning the line for the next closer
-- whenever the cursor isn't in a pair, so Tab at `|throw new Error("x")`
-- jumped to `ne|w` instead of indenting.
local bracket_closers = { [")"] = true, ["]"] = true, ["}"] = true }

local function inside_pair(row, col)
  local ok, node = pcall(vim.treesitter.get_node, { pos = { row - 1, col } })
  if not ok then
    return false
  end
  local tnode = require("tabout.node")
  while node and tnode.is_one_line(node) do
    local _, start_col, _, end_col = node:range()
    if start_col < col and col < end_col and tnode.is_wrapped(node) then
      return true
    end
    node = node:parent()
  end
  return false
end

local function tab_keys()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  -- right before a bracket closer: step over it. Also works in comments, where
  -- tabout reads the injected jsdoc tree and overshoots to the comment's end.
  if bracket_closers[vim.api.nvim_get_current_line():sub(col + 1, col + 1)] then
    return "<C-g>U<Right>"
  end
  if inside_pair(row, col) then
    return "<Cmd>lua require('tabout').tabout()<CR>"
  end
  return "<Tab>"
end

return {
  {
    "abecodes/tabout.nvim",
    event = "VeryLazy",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
    },
    opts = {
      tabkey = "", -- mapped below with the inside_pair() guard
      backwards_tabkey = "<S-Tab>",
      act_as_tab = true,
      act_as_shift_tab = false,
      enable_backwards = true,
      completion = true,
      tabouts = {
        { open = "'", close = "'" },
        { open = '"', close = '"' },
        { open = "`", close = "`" },
        { open = "(", close = ")" },
        { open = "[", close = "]" },
        { open = "{", close = "}" },
      },
      ignore_beginning = true,
      exclude = {},
    },
    config = function(_, opts)
      require("tabout").setup(opts)
      vim.keymap.set("i", "<Tab>", tab_keys, { expr = true, desc = "Tab out of a pair, else insert Tab" })
    end,
  },
}
