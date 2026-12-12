-- Support code for the TypeScript indent fix.
--
-- queries/ecma/indents.scm and queries/typescript/indents.scm correct
-- nvim-treesitter's indent rules, so Enter indents the way biome and prettier
-- format. scripts/ts-indent/check.sh measures them against formatted code.

-- (#same-row? @a @b) is true when both captures start on the same row.
-- The ecma query needs it, because a plain query cannot compare rows.
vim.treesitter.query.add_predicate("same-row?", function(match, _, _, pred)
  local a, b = match[pred[2]], match[pred[3]]
  a, b = a and a[1], b and b[1]
  return a ~= nil and b ~= nil and a:start() == b:start()
end, { force = true })

-- Typing `>` first on a line re-indents it, the same as `}` and `)`. It closes
-- the type arguments of `Context.Service<...>()`, which the typescript query
-- indents. The key is spelled `<>>`, because a bare `>` means something else
-- in indentkeys. Scheduled because $VIMRUNTIME/indent/typescript.vim sets
-- indentkeys on FileType too, and it can run after this autocmd.
local close_angle = "0<>>"
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("ts_indent", { clear = true }),
  pattern = { "typescript", "typescriptreact" },
  callback = function(args)
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(args.buf) then
        return
      end
      local keys = vim.bo[args.buf].indentkeys
      if not vim.tbl_contains(vim.split(keys, ","), close_angle) then
        vim.bo[args.buf].indentkeys = keys .. "," .. close_angle
      end
    end)
  end,
})
