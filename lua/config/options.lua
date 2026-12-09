-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- guicursor is set once, further down, where the per-mode shapes live. It used
-- to be cleared to "" here first, which the later assignment simply undid.
--
-- `nu` / `relativenumber` were also set true here and then set false further
-- down, so the pair below was the only one that ever took effect.

vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.shiftround = true
vim.opt.list = true
vim.opt.listchars = {
  tab = "→ ",
  trail = "·",
  nbsp = "∘",
}

vim.opt.autoindent = true
vim.opt.preserveindent = true
vim.opt.copyindent = true
vim.opt.formatoptions:remove({ "c", "r", "o", "t" })
vim.opt.textwidth = 0
vim.opt.indentexpr = ""

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true
-- undodir is owned by plugins/undotree.lua's `init`, which runs after this file
-- and pointed it at stdpath("data").."/undo". The ~/.vim/undodir line that used
-- to sit here was overwritten before it ever took effect.

vim.opt.hlsearch = false
vim.opt.incsearch = true

vim.opt.termguicolors = true

vim.opt.scrolloff = 8
vim.opt.signcolumn = "yes"
vim.opt.isfname:append("@-@")

vim.opt.updatetime = 50
vim.opt.timeoutlen = 300
vim.opt.ttimeoutlen = 10
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.breakindent = true

vim.g.autoformat = true

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  callback = function(args)
    local buf = args.buf
    local path = vim.api.nvim_buf_get_name(buf)
    local excluded = {
      vim.fn.expand("~/Documents/codes/happydance/Base"),
      vim.fn.expand("~/Documents/codes/happydance/regeneron-careers-frontend"),
    }
    if vim.iter(excluded):any(function(p) return path:find(p, 1, true) end) then
      vim.b[buf].autoformat = false
    end
  end,
})

-- line number and relative line number
vim.opt.number = false
vim.opt.relativenumber = false

--vim.opt.colorcolumn = "80"
--
vim.filetype.add({
  extension = {
    ["blade.php"] = "blade",
  },
  -- LazyVim's util.dot extra maps .env.local/.env.production/... to "sh",
  -- which attaches bashls and shellcheck flags every key as SC2034 "appears
  -- unused" (and shfmt would format them on save). Send them to "env", the
  -- filetype Nvim already gives a plain .env. Needs a key distinct from
  -- util.dot's "%.env%.[%w_.-]+" (its add runs later, on treesitter load, and
  -- would overwrite a same-key entry) plus priority to sort ahead of it.
  -- No ^/$ here: vim.filetype.add anchors every pattern itself, and an extra
  -- "^" or "$" becomes a literal character, so the rule silently never matches.
  -- The "/" makes it match against the full path. .envrc is real shell and is
  -- left alone.
  pattern = {
    [".*/%.env%.[%w_.-]+"] = { "env", { priority = 10 } },
  },
})
-- Keep the bash treesitter colours on env buffers (bashls only attaches to
-- bash/sh filetypes, so this brings back highlighting, not the warnings).
vim.treesitter.language.register("bash", "env")

-- Cursor colour per mode, from the starship P5 palette (violet = normal, lime =
-- typing). The TUI sends only the group's bg to the terminal (OSC 12); Rex shows
-- it since mac preview.39. Re-set on ColorScheme, which clears custom groups.
local function cursor_colors()
  vim.api.nvim_set_hl(0, "CursorNormal", { bg = "#BF82FF" })
  vim.api.nvim_set_hl(0, "CursorInsert", { bg = "#AEF455" })
end
cursor_colors()
vim.api.nvim_create_autocmd("ColorScheme", { callback = cursor_colors })

-- Keel (the native nvim window). `vim.g.keel` is true only there, and it is set
-- before this file runs. Keel has no settings of its own: font, size and line gap
-- come from these lines. Nothing here touches nvim in Rex.
if vim.g.keel then
  vim.o.guifont = "JetBrainsMono Nerd Font:h20"
  vim.o.linespace = 2 -- 12x28 cell, the same as Rex
  -- vim.g.keel_scroll_ms = 200 -- length of the scroll spring
  -- vim.g.keel_smooth = true -- false: jump by whole lines
  -- vim.g.keel_ligatures = true
end

vim.opt.guicursor = {
  "n-v-c:block-CursorNormal", -- Normal mode: block
  "i-ci-ve:ver25-CursorInsert", -- Insert mode: vertical bar
  "r-cr:hor20-CursorInsert", -- Replace mode: horizontal
  "o:hor50-CursorNormal", -- Operator pending
}

-- Override tab width for Go files (4 spaces)
vim.api.nvim_create_autocmd("FileType", {
  pattern = "go",
  callback = function()
    vim.opt_local.tabstop = 4
    vim.opt_local.shiftwidth = 4
    vim.opt_local.expandtab = false
  end,
})

-- Auto-detect indentation style per project
vim.api.nvim_create_autocmd("FileType", {
  pattern = {
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "vue",
    "svelte",
    "json",
    "python",
    "ruby",
    "lua",
  },
  callback = function(args)
    local buf = args.buf
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end

      local lines = vim.api.nvim_buf_get_lines(buf, 0, 100, false)
      local tab_count = 0
      local space_count = 0

      for _, line in ipairs(lines) do
        if line:match("^\t") then
          tab_count = tab_count + 1
        elseif line:match("^  ") then
          space_count = space_count + 1
        end
      end

      if tab_count > space_count then
        vim.bo[buf].expandtab = false
        vim.bo[buf].tabstop = 2
        vim.bo[buf].softtabstop = 2
        vim.bo[buf].shiftwidth = 2
      else
        vim.bo[buf].expandtab = true
        vim.bo[buf].tabstop = 2
        vim.bo[buf].softtabstop = 2
        vim.bo[buf].shiftwidth = 2
      end
    end)
  end,
})

-- Recover the treesitter highlighter when a large change kills it (undo after a
-- big format used to do this).
--
-- This used to stop *and* restart treesitter on every TextChanged, in every
-- buffer, which forced a full reparse per edit and fought LazyVim's own
-- vim.treesitter.start on FileType. Only act once the highlighter has actually
-- gone away, and only for buffers that had one, so nothing gets treesitter
-- turned on behind LazyVim's back.
local ts_highlighted = {}

vim.api.nvim_create_autocmd("TextChanged", {
  desc = "Restart the treesitter highlighter only if a change killed it",
  callback = function(args)
    local buf = args.buf
    if vim.treesitter.highlighter.active[buf] then
      ts_highlighted[buf] = true
    elseif ts_highlighted[buf] and not pcall(vim.treesitter.start, buf) then
      ts_highlighted[buf] = nil
    end
  end,
})

vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
  desc = "Forget treesitter highlighter state for gone buffers",
  callback = function(args)
    ts_highlighted[args.buf] = nil
  end,
})
