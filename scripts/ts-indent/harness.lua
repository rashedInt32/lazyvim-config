-- Measures the indent that Enter gives, against code a formatter wrote.
-- check.sh runs this. Run by hand:
--   CORPUS=<dir> OUT=<file> nvim --headless -u NONE \
--     [--cmd "set rtp^=<config dir>"] --cmd "set rtp+=<ts>,<ts>/runtime" \
--     -c "luafile harness.lua"
-- With the config dir on rtp, its queries/ override is used. Without it,
-- nvim-treesitter's own queries are used.
--
-- The formatter put each line L at its correct indent. For each L, insert a
-- blank line before it, as Enter at the end of line L-1 does, and ask the
-- indent code for that line. A line that starts with `}`, `)`, `]` or `>` is
-- re-indented when you type that key, so it is measured in place instead.

local function run()
  vim.cmd("runtime! plugin/query_predicates.lua") -- nvim-treesitter's #kind-eq?
  local config = vim.env.CONFIG == "1"
  local dir = vim.fn.stdpath("config") --[[@as string]]
  if config then
    require("config.ts_indent") -- #same-row?
  else
    -- -u NONE still puts the config dir on rtp, and its queries/ would win.
    vim.opt.rtp:remove(dir)
    vim.opt.rtp:remove(dir .. "/after")
  end
  local files = vim.treesitter.query.get_files("typescript", "indents")
  local from_config = vim.iter(files):any(function(f)
    return vim.startswith(vim.fs.normalize(f), dir .. "/queries/")
  end)
  assert(from_config == config, "wrong query files for this run:\n" .. table.concat(files, "\n"))

  vim.o.shiftwidth = 2
  vim.o.expandtab = true
  vim.o.autoindent = true

  local indent = require("nvim-treesitter.indent")
  local stats = { enter = 0, enter_bad = 0, closer = 0, closer_bad = 0 }
  local bad = {}

  local function compute(lnum)
    vim.v.lnum = lnum
    local r = indent.get_indent(lnum)
    if r == -1 then -- -1 keeps the indent that autoindent copied
      r = vim.fn.indent(vim.fn.prevnonblank(lnum - 1))
    end
    return r
  end

  for _, file in ipairs(vim.fn.globpath(vim.env.CORPUS, "*", false, true)) do
    local lines = vim.fn.readfile(file)
    vim.cmd("enew!")
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    local tsx = file:match("%.tsx$") ~= nil
    vim.bo[buf].filetype = tsx and "typescriptreact" or "typescript"
    vim.treesitter.start(buf, tsx and "tsx" or "typescript")

    local in_block_comment = false
    for l = 2, #lines do
      local text = vim.trim(lines[l])
      if text:match("^/%*") then
        in_block_comment = true
      end
      local skip = text == "" or vim.trim(lines[l - 1]) == "" or in_block_comment
      if text:match("%*/") then
        in_block_comment = false
      end
      if not skip then
        local want = #lines[l]:match("^%s*")
        local got, kind
        if text:match("^[%]%)}>]") then
          kind = "closer"
          got = compute(l)
        else
          kind = "enter"
          vim.api.nvim_buf_set_lines(buf, l - 1, l - 1, false, { "" })
          vim.api.nvim_win_set_cursor(0, { l, 0 })
          got = compute(l)
          vim.api.nvim_buf_set_lines(buf, l - 1, l, false, {})
        end
        stats[kind] = stats[kind] + 1
        if got ~= want then
          stats[kind .. "_bad"] = stats[kind .. "_bad"] + 1
          table.insert(
            bad,
            ("%s %s:%d want=%d got=%d | %s | %s"):format(
              kind,
              vim.fn.fnamemodify(file, ":t"),
              l,
              want,
              got,
              vim.trim(lines[l - 1]),
              text
            )
          )
        end
      end
    end
  end

  local out = {
    ("enter %d %d"):format(stats.enter_bad, stats.enter),
    ("closer %d %d"):format(stats.closer_bad, stats.closer),
  }
  vim.list_extend(out, bad)
  vim.fn.writefile(out, vim.env.OUT)
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
  vim.fn.writefile(vim.split("error " .. err, "\n"), vim.env.OUT)
  vim.cmd("cquit 1")
end
vim.cmd("qa!")
