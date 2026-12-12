-- LazyVim adds nvim-ts-autotag. In insert mode it maps `>` and inserts the
-- key with nvim_buf_set_text, so a typed `>` never triggers indentkeys. Plain
-- .ts files have no JSX tags to close, so its `>` map does nothing useful
-- there. With it off, the `0<>>` key from lua/config/ts_indent.lua re-indents
-- the closing `>` of `Context.Service<...>()`. tsx keeps the map.
return {
  "windwp/nvim-ts-autotag",
  opts = {
    per_filetype = {
      typescript = { enable_close = false },
    },
  },
}
