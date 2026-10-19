return {
  -- Local checkout while the plugin is in development. Owns <C-\>, which used
  -- to open Snacks.terminal (see plugins/snacks.lua).
  dir = vim.fn.expand("~/Documents/codes/packages/loom.nvim"),
  name = "loom.nvim",
  lazy = false,
  opts = {
    -- Same key as the tmux prefix. tmux hands C-a to nvim while a loom pane
    -- has focus (the @loom binding in tmux.conf), and keeps it everywhere else.
    prefix = "<C-a>",
    -- loom's default is { "<C-/>", "<C-\\>" }, but Ctrl+/ belongs to sidekick
    -- here. Under tmux that was true by accident: tmux delivers Ctrl+/ as the
    -- legacy byte 0x1f, which Neovim calls <C-_>, so loom's <C-/> never fired
    -- and sidekick's <C-_> did. Outside tmux the kitty keyboard protocol is
    -- live, Ctrl+/ arrives as `CSI 47;5u` = <C-/>, and loom was taking it.
    toggle = { "<C-\\>" },
    -- The lualine pills (plugins/lualine.lua): terminal-mode blue for the
    -- active tab, branch green for the session, location gold for the prefix.
    colors = {
      active = "#82aaff",
      active_fg = "#131314",
      session = "#90b99f",
      prefix = "#e6b99d",
    },
  },
}
