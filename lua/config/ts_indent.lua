-- Support code for the TypeScript indent fix.
--
-- queries/ecma/indents.scm corrects nvim-treesitter's indent rules, so Enter
-- indents the way biome and prettier format.

-- (#same-row? @a @b) is true when both captures start on the same row.
-- The ecma query needs it, because a plain query cannot compare rows.
vim.treesitter.query.add_predicate("same-row?", function(match, _, _, pred)
  local a, b = match[pred[2]], match[pred[3]]
  a, b = a and a[1], b and b[1]
  return a ~= nil and b ~= nil and a:start() == b:start()
end, { force = true })
