return {
  -- Local checkout while strata is young, so edits there are live here.
  -- Switch to "rashedInt32/strata.nvim" once it settles.
  dir = vim.fn.expand("~/Documents/codes/packages/strata.nvim"),
  name = "strata.nvim",
  -- Not lazy: the capture autocmds must exist before the first BufReadPost,
  -- or the baseline snapshot of the first file is missed.
  lazy = false,
  opts = {},
}
