return {
  -- Local checkout while berth is young, so edits there are live here.
  -- Switch to "rashedInt32/berth.nvim" once it settles.
  dir = vim.fn.expand("~/Documents/codes/packages/berth.nvim"),
  name = "berth.nvim",
  cmd = { "Berth" },
  keys = {
    -- Not <leader>b: LazyVim has <leader>b* maps, so it would wait out
    -- timeoutlen. Not <leader>j: config/keymaps.lua uses it for :lprev, and that
    -- file loads on VeryLazy, after this. <leader>h is free and fires at once.
    {
      "<leader>h",
      function()
        require("berth").open()
      end,
      desc = "Buffers (berth)",
    },
  },
  opts = {},
}
