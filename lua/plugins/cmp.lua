-- emmet_ls turns any word into an abbreviation, so in a .tsx file
-- `const [posts, setPo` + Tab became `const <div posts,="" setPo=""></div>`.
-- In JSX files keep emmet only where markup can go:
--   * children of a tag or fragment: anything (`div.card`, `ul>li*3`, `Button`)
--   * JS code: only a known HTML tag, only right after a token an element can
--     follow (`return div`, `= span`, `=> li`, the line after `return (` or
--     `{show && (`), and only when no name in scope is that word (`return
--     data` with `data` in scope stays code). When a name in scope or a
--     keyword merely starts with it (`em` → `email`, `tr` → `true`), emmet
--     stays in the menu but code ranks first.
--   * never inside a tag (`<div clas`, `<Butt`, a second attribute), never
--     inline `{...}`: emmet grabs the braces whole, so `{show && p}` would
--     turn into plain text
--
-- The buffer's own tree can't place the cursor mid-abbreviation. `>` and `*`
-- are not valid JSX text, so `<div>ul>li*3</div>` parses as comparisons and
-- the tag vanishes. Parse a copy with the abbreviation blanked instead, once
-- per abbreviation: blink keeps ctx.id while one completion stays open.
local JSX_FILETYPES = { javascriptreact = true, typescriptreact = true }
local JSX_TAG = {
  jsx_opening_element = true,
  jsx_closing_element = true,
  jsx_self_closing_element = true,
  jsx_attribute = true,
}
local JSX_CHILDREN = { jsx_element = true, jsx_fragment = true }
local HTML_TAGS = {}
for tag in ([[
  a abbr address area article aside audio b bdi bdo blockquote body br button
  canvas caption cite code col colgroup data datalist dd del details dfn dialog
  div dl dt em embed fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6
  head header hgroup hr html i iframe img input ins kbd label legend li link
  main map mark menu meta meter nav noscript object ol optgroup option output p
  picture pre progress q rp rt ruby s samp script search section select slot
  small source span strong style sub summary sup svg table tbody td template
  textarea tfoot th thead time title tr track u ul var video wbr
]]):gmatch("%S+") do
  HTML_TAGS[tag] = true
end
-- Tokens an element can follow. A `(` counts when one of these precedes it.
local ELEMENT_LEADS = { "return", "=>", "&&", "||", "??", "?", ":", "=" }
-- Where emmet survives the filter it is what was meant, so it must rank first.
-- A fixed score can't do that. blink's emmet hack sinks emmet items to -6 on
-- purpose, and it reuses a complete LSP reply (vtsls) for the rest of the
-- context, adding the provider offset to the same items on every keystroke:
-- 250, 500, 750. So rank emmet above the highest item in this list and above
-- the snippets, some of whose prefixes are tag names (`span`, `map`).
local SNIPPETS_SCORE = 260
-- LSP kinds that mean a real symbol. In .js/.jsx tsserver also offers every
-- word in the file, the abbreviation being typed included; those arrive with
-- no kind, which blink fills in as Property.
local SYMBOL_KINDS = {}
for _, kind in ipairs({ "Function", "Variable", "Class", "Interface", "Module", "Enum", "Keyword", "Constant" }) do
  SYMBOL_KINDS[vim.lsp.protocol.CompletionItemKind[kind]] = true
end
local EMMET_LEAD = 20
-- Nodes that open a JS scope, and declarations whose name belongs to the
-- scope around them rather than their own.
local SCOPES = {}
for _, t in ipairs({
  "program",
  "statement_block",
  "function_declaration",
  "generator_function_declaration",
  "function_expression",
  "arrow_function",
  "method_definition",
  "class_body",
  "for_statement",
  "for_in_statement",
  "catch_clause",
}) do
  SCOPES[t] = true
end
local NAMED_DECLARATIONS = {
  function_declaration = true,
  generator_function_declaration = true,
  class_declaration = true,
}
local context_cache = {}

-- 0-based byte columns [start, finish) of emmet's abbreviation on the cursor
-- line. It can reach past the cursor: in `return (div|)` it is `(div)`.
local function abbreviation_range(ctx, item)
  local col = ctx.cursor[2]
  local edit = item.textEdit
  local range = edit and (edit.range or edit.insert)
  if not range then
    return math.min(ctx.bounds.start_col - 1, col), col
  end
  local function byte(character)
    local ok, b = pcall(vim.str_byteindex, ctx.line, "utf-16", character, false)
    return ok and b or character
  end
  return math.min(byte(range.start.character), col), math.max(byte(range["end"].character), col)
end

local ident_queries = {}

-- Parse a copy of the buffer with the abbreviation blanked. Returns where it
-- sits: "children", "tag", or nil for JS code. About 0.7 ms on a 230-line file.
local function scan(ctx, start, finish)
  local row = ctx.cursor[1] - 1
  local key = ctx.bufnr .. ":" .. ctx.id .. ":" .. row .. ":" .. start
  if context_cache.key == key then
    return context_cache.where
  end

  local lang = vim.treesitter.language.get_lang(vim.bo[ctx.bufnr].filetype)
  local lines = vim.api.nvim_buf_get_lines(ctx.bufnr, 0, -1, false)
  local line = lines[row + 1]
  lines[row + 1] = line:sub(1, start) .. string.rep(" ", finish - start) .. line:sub(finish + 1)
  local src = table.concat(lines, "\n")

  local where, root
  local ok, parser = pcall(vim.treesitter.get_string_parser, src, lang)
  if ok then
    root = parser:parse()[1]:root()
    local node = root:named_descendant_for_range(row, start, row, start)
    while node do
      local t = node:type()
      if t == "jsx_expression" then
        break
      end
      if JSX_TAG[t] then
        where = "tag"
        break
      end
      if JSX_CHILDREN[t] then
        where = "children"
        break
      end
      node = node:parent()
    end
  end

  context_cache = { key = key, where = where, lang = lang, root = root, src = src, row = row, col = start }
  return where
end

-- Names the code at the abbreviation can see, from the tree scan() just built:
-- every identifier whose nearest scope also contains the abbreviation. A
-- `label` prop of another component does not count, `const data` in this one
-- does. Lazy: only a known tag at an element lead needs it.
local function visible_identifiers()
  local c = context_cache
  if c.visible or not c.root then
    return c.visible or {}
  end
  ident_queries[c.lang] = ident_queries[c.lang]
    or vim.treesitter.query.parse(
      c.lang,
      "[(identifier) (shorthand_property_identifier) (shorthand_property_identifier_pattern)] @id"
    )
  c.visible = {}
  for _, id in ident_queries[c.lang]:iter_captures(c.root, c.src) do
    local scope = id:parent()
    -- `<div>` names a tag with an identifier node too; that is not a variable
    if scope and not JSX_TAG[scope:type()] then
      -- a function's own name lives in the scope around it
      local name_node = NAMED_DECLARATIONS[scope:type()] and scope:field("name")[1]
      if name_node and name_node:equal(id) then
        scope = scope:parent()
      end
      while scope and not SCOPES[scope:type()] do
        scope = scope:parent()
      end
      if not scope or vim.treesitter.is_in_node_range(scope, c.row, c.col) then
        c.visible[vim.treesitter.get_node_text(id, c.src)] = true
      end
    end
  end
  return c.visible
end

-- The blanked parse can call a tag still being typed "children": `<Butt`,
-- `<input type="text" val`. Look back for the nearest `<` or `>` outside
-- `{...}`; a `<` means the abbreviation is a tag name or an attribute.
local function inside_open_tag(ctx, start)
  local row = ctx.cursor[1] - 1
  local text = ctx.line:sub(1, start)
  local depth = 0
  for r = row, math.max(row - 50, 0), -1 do
    if r < row then
      text = vim.api.nvim_buf_get_lines(ctx.bufnr, r, r + 1, false)[1] or ""
    end
    for i = #text, 1, -1 do
      local ch = text:sub(i, i)
      if ch == "}" then
        depth = depth + 1
      elseif ch == "{" then
        depth = math.max(depth - 1, 0)
      elseif depth == 0 and ch == ">" then
        return false
      elseif depth == 0 and ch == "<" then
        return true
      end
    end
  end
  return false
end

local function follows_element_lead(text)
  text = text:gsub("%s+$", "")
  if text:sub(-1) == "(" then
    -- a grouping paren after a lead (`return (`), not a call (`log(`)
    return follows_element_lead(text:sub(1, -2))
  end
  for _, lead in ipairs(ELEMENT_LEADS) do
    if text:sub(-#lead) == lead then
      local prev = text:sub(-#lead - 1, -#lead - 1)
      if lead == "return" then
        return not prev:match("[%w_$]")
      end
      if lead == "=" then
        return not prev:match("[=!<>]") -- not == != <= >=
      end
      return true
    end
  end
  return false
end

-- text before the abbreviation; the previous non-blank line when it starts a line
local function text_before(ctx, start)
  local before = ctx.line:sub(1, start)
  if before:match("%S") then
    return before
  end
  local row = ctx.cursor[1] - 1
  for r = row - 1, math.max(row - 50, 0), -1 do
    local line = vim.api.nvim_buf_get_lines(ctx.bufnr, r, r + 1, false)[1]
    if line and line:match("%S") then
      return line
    end
  end
  return ""
end

-- Whether to keep emmet's item, and whether it may rank first.
local function emmet_verdict(ctx, emmet, items)
  local start, finish = abbreviation_range(ctx, emmet)
  local abbr = ctx.line:sub(start + 1, finish)
  -- emmet reads `{text}` as text syntax and grabs a whole JSX expression:
  -- `{isLoa}` would become `isLoa`, `{show && p.note}` plain text
  if abbr:sub(1, 1) == "{" then
    return false
  end

  local where = scan(ctx, start, finish)
  if where == "tag" then
    return false
  end
  if where == "children" then
    if inside_open_tag(ctx, start) then
      return false
    end
    return true, true
  end

  -- `return (div)` arrives as the group `(div)`; it expands without the parens
  local name = abbr:match("^%(*(%a[%w-]*)")
  if not (name and HTML_TAGS[name]) then
    return false
  end
  -- `obj?.span` or `a.map` are member access, not a fresh element
  if start > 0 and not ctx.line:sub(start, start):match("[%s(]") then
    return false
  end
  if not follows_element_lead(text_before(ctx, start)) then
    return false
  end
  -- a name the code here can see: `return data`, `return data.length`
  local visible = visible_identifiers()
  if visible[name] then
    return false
  end
  -- The rest only applies to a bare word: in `div.card` the LSP is completing
  -- `card`, not `div`.
  if not abbr:match("^%(*%a[%w-]*%)?$") then
    return true, true
  end
  -- A keyword or global named exactly that (`let x: object`) stays code. One
  -- that merely starts with it is what is being typed (`tr` toward `true`,
  -- `em` toward an `email` prop): keep emmet in the menu but do not put it
  -- first, so Tab completes the code and `<C-n>` still reaches the tag.
  local first = true
  for _, other in ipairs(items) do
    if other.client_name ~= "emmet_ls" and SYMBOL_KINDS[other.kind] then
      if other.label == name then
        return false
      end
      if vim.startswith(other.label, name) then
        first = false
      end
    end
  end
  for ident in pairs(visible) do
    if vim.startswith(ident, name) then
      first = false
      break
    end
  end
  return true, first
end

local function emmet_in_markup_only(ctx, items)
  if not JSX_FILETYPES[vim.bo[ctx.bufnr].filetype] then
    return items
  end
  local emmet
  for _, item in ipairs(items) do
    if item.client_name == "emmet_ls" then
      emmet = item
      break
    end
  end
  if not emmet then
    return items
  end
  local keep, first = emmet_verdict(ctx, emmet, items)
  local top = SNIPPETS_SCORE
  if first then
    for _, item in ipairs(items) do
      if item.client_name ~= "emmet_ls" then
        top = math.max(top, item.score_offset or 0)
      end
    end
  end
  return vim.tbl_filter(function(item)
    if item.client_name ~= "emmet_ls" then
      return true
    end
    -- not first: keep blink's own emmet score, which sinks it below code
    if first then
      item.score_offset = top + EMMET_LEAD
    end
    return keep
  end, items)
end

return {
  "saghen/blink.cmp",
  dependencies = {
    "rafamadriz/friendly-snippets",
    -- "fang2hou/blink-copilot",
  },
  event = { "InsertEnter", "CmdlineEnter" },
  opts = {
    keymap = {
      ["<C-l>"] = { "show", "show_documentation", "hide_documentation" },
      ["<C-e>"] = { "hide", "fallback" },
      ["<C-p>"] = { "select_prev", "fallback" },
      ["<C-n>"] = { "select_next", "fallback" },
      ["<C-b>"] = { "scroll_documentation_up", "fallback" },
      -- ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      -- When blink-copilot is enabled, use this to prioritize inline copilot suggestion:
      -- ["<C-f>"] = {
      --   function(cmp)
      --     if require("copilot.suggestion").is_visible() then
      --       require("copilot.suggestion").accept()
      --       return true
      --     end
      --     return false
      --   end,
      --   "scroll_documentation_down",
      --   "fallback",
      -- },
      ["<C-f>"] = { "fallback" },
      ["<Tab>"] = { "select_and_accept", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "snippet_backward", "fallback" },
      ["<CR>"] = { "fallback" },
    },
    appearance = {
      nerd_font_variant = "mono",
    },
    signature = {
      enabled = true,
      window = {
        border = "rounded",
        winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
        max_height = 8,
        max_width = 80,
      },
    },
    completion = {
      trigger = {
        show_on_insert = false,
        show_on_backspace = false,
      },

      accept = {
        auto_brackets = {
          enabled = false,
        },
      },
      documentation = {
        auto_show = true,
        window = {
          border = "rounded",
          winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
          max_height = 15,
          max_width = 100,
        },
      },
    },
    sources = {
      -- 2 chars before the menu opens in insert mode; cmdline completes from the first char
      min_keyword_length = function(ctx)
        return ctx.mode == "cmdline" and 0 or 2
      end,
      default = {
        "lsp", --[[ "copilot", ]]
        "buffer",
        "path",
        "snippets",
      },
      providers = {
        lsp = { score_offset = 250, transform_items = emmet_in_markup_only },
        -- copilot = { name = "copilot", module = "blink-copilot", score_offset = 160, async = true },
        buffer = { score_offset = 150 },
        path = { score_offset = 140 },
        snippets = {
          score_offset = SNIPPETS_SCORE,
          -- no snippet items inside strings / comments
          should_show_items = function()
            local ok, node = pcall(vim.treesitter.get_node)
            if not ok or not node then
              return true
            end
            local t = node:type()
            return not (t == "string" or t == "string_fragment" or t == "template_string" or t == "comment")
          end,
          opts = {
            friendly_snippets = false,
            search_paths = { vim.fn.stdpath("config") .. "/snippets" },
          },
        },
      },
    },
    cmdline = {
      keymap = { preset = "inherit" },
      completion = {
        menu = { auto_show = true },
      },
    },
  },

  opts_extend = { "sources.default" },
  config = function(_, opts)
    if opts.sources and opts.sources.compat then
      opts.sources.compat = nil
    end
    require("blink.cmp").setup(opts)
  end,
}
