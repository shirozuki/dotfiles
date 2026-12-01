-- Core Editor Options
vim.opt.number = true                       -- Show absolute line number on current line
vim.opt.relativenumber = true               -- Show relative line numbers for fast vertical jumps
vim.opt.tabstop = 8                         -- Render hard tabs as 8 columns (KNF / style(9))
vim.opt.softtabstop = 8                     -- Number of spaces a <Tab> counts for while editing
vim.opt.shiftwidth = 8                      -- Indent width for >>, <<, and auto-indent
vim.opt.expandtab = false                   -- Keep real tab characters (default for C)
vim.opt.termguicolors = true                -- Enable 24-bit RGB colors in terminal
vim.opt.signcolumn = "yes"                  -- Always show gutter column (prevents layout shift on LSP diagnostics)
vim.opt.colorcolumn = "80"                  -- Highlight column 80 as a line-length guide
vim.opt.list = true                         -- Render invisible whitespace characters
vim.opt.listchars = { tab = "  ", trail = "·" } -- Display tabs as spaces and trailing spaces as middle dots
vim.opt.cinoptions = ":0,l1,t0,g0,(0,+4,W4" -- KNF / BSD style(9) C indentation rules

-- Leader & Global Keymaps (Alt/Meta-based to avoid dwm/tmux collisions)
vim.g.mapleader = " "                       -- Set <Space> as leader key
vim.keymap.set("n", "<M-e>", "<cmd>Neotree toggle<CR>", { silent = true })         -- Toggle file explorer
vim.keymap.set("n", "<M-Tab>", "<cmd>BufferLineCycleNext<CR>", { silent = true })  -- Switch to next buffer tab
vim.keymap.set("n", "<M-S-Tab>", "<cmd>BufferLineCyclePrev<CR>", { silent = true })-- Switch to previous buffer tab
vim.keymap.set("n", "<M-w>", "<C-w>w", { silent = true })                          -- Cycle focus between split windows

-- Safely close current buffer without collapsing the neo-tree window layout
vim.keymap.set("n", "<M-q>", function()
  local buf = vim.api.nvim_get_current_buf()
  vim.cmd("bprevious")
  vim.cmd("bdelete " .. buf)
end, { silent = true })

-- Bypass built-in Tree-sitter start on Markdown buffers
local orig_ts_start = vim.treesitter.start
vim.treesitter.start = function(bufnr, lang, ...)
  local ft = lang or vim.bo[bufnr or 0].filetype
  if ft == "markdown" then
    return
  end
  return orig_ts_start(bufnr, lang, ...)
end

-- Bootstrap lazy.nvim plugin manager if not installed
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- FileType overrides: enforce PEP 8 (4 spaces) for Python
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function()
    vim.opt_local.expandtab = true          -- Convert <Tab> presses into spaces
    vim.opt_local.tabstop = 4               -- Render tabs as 4 columns
    vim.opt_local.shiftwidth = 4            -- Indent by 4 spaces
    vim.opt_local.softtabstop = 4           -- Edit-time tab width of 4 spaces
  end,
})

-- Plugins
require("lazy").setup({
  -- Colorscheme
  {
    "rebelot/kanagawa.nvim",
    priority = 1000,                        -- Load theme before all other plugins
    config = function()
      vim.cmd.colorscheme("kanagawa")
    end,
  },

  -- Syntax Highlighting (Tree-sitter)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",                    -- Keep parsers updated on plugin sync
    config = function()
      require("nvim-treesitter.configs").setup({
        ensure_installed = { "c", "cpp", "lua", "make", "asm", "python" }, -- Pre-installed language parsers
        auto_install = true,                -- Auto-install missing parsers when opening new filetypes
        highlight = {
          enable = true,                    -- Enable AST-based syntax highlighting
        },
      })
    end,
  },

  -- Language Server Protocol (LSP)
  {
    "neovim/nvim-lspconfig",
    config = function()
      vim.lsp.enable("clangd")              -- Enable C/C++ language server
      vim.lsp.enable("pyright")             -- Enable Python language server
      vim.lsp.enable("ruff")		    -- linter + formatter

      -- Buffer-local LSP keybindings attached only when an LSP server is active
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(ev)
          local opts = { buffer = ev.buf }
          vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)          -- Jump to symbol definition
          vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)                -- Show hover documentation / type signature
          vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)      -- Rename symbol across project
          vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts) -- Trigger quickfix / code actions
	  vim.keymap.set("n", "<leader>f", vim.lsp.buf.format, opts)	   -- Format current buffer via LSP
          vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, opts)-- Open floating diagnostic message
          vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, opts)        -- Jump to previous diagnostic
          vim.keymap.set("n", "]d", vim.diagnostic.goto_next, opts)        -- Jump to next diagnostic
        end,
      })
    end,
  },

  -- Top Buffer Tabline
  {
    "akinsho/bufferline.nvim",
    version = "*",
    config = function()
      require("bufferline").setup({
        options = {
          show_buffer_icons = true,         -- Display filetype icons on tabs
          show_buffer_close_icons = false,  -- Hide mouse close buttons for a cleaner look
          separator_style = "thin",         -- Minimal vertical bar separators between tabs
        },
      })
    end,
  },

  -- Bottom Statusline
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      vim.opt.showmode = false              -- Hide default "-- INSERT --" text below statusline

      require("lualine").setup({
        options = {
          theme = "auto",                   -- Match active colorscheme (kanagawa)
          component_separators = { left = "│", right = "│" },
          section_separators = { left = "", right = "" }, -- Flat, powerline-arrow-free layout
          globalstatus = true,              -- Single unified statusline across all splits
        },
        sections = {
          lualine_a = { "mode" },           -- Current Vim mode (NORMAL, INSERT, VISUAL)
          lualine_b = { "branch" },         -- Active Git branch
          lualine_c = {
            { "filename", path = 1 },       -- Relative file path (e.g., src/main.c)
          },
          lualine_x = {
            {
              "diagnostics",
              sources = { "nvim_diagnostic" }, -- Live LSP error/warning counters
              symbols = { error = "E:", warn = "W:", info = "I:", hint = "H:" },
            },
            "filetype",                     -- Detected buffer filetype
          },
          lualine_y = { "progress" },       -- Scroll percentage through file
          lualine_z = { "location" },       -- Current line:column cursor position
        },
      })
    end,
  },

  -- Sidebar File Explorer
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "nvim-tree/nvim-web-devicons",        -- Nerd Font filetype icons
    },
    config = function()
      require("neo-tree").setup({
        close_if_last_window = true,        -- Quit Neovim if neo-tree is the only window left
        popup_border_style = "rounded",     -- Rounded borders on floating dialogs (rename/create)
        window = {
          width = 32,                       -- Fixed sidebar width in columns
          mappings = {
            ["<space>"] = "none",           -- Unbind <Space> so <leader> shortcuts work inside tree
          },
        },
        default_component_configs = {
          indent = {
            with_markers = true,            -- Draw vertical tree guide lines
            indent_marker = "│",
            last_indent_marker = "└",
            expander_collapsed = "",
            expander_expanded = "",
          },
          icon = {
            folder_closed = "",
            folder_open = "",
            folder_empty = "󰜌",
            default = "󰈚",
          },
          git_status = {
            symbols = {
              added     = "✚",
              modified  = "",
              deleted   = "✖",
              renamed   = "󰁕",
              untracked = "",
              ignored   = "",
              unstaged  = "󰄱",
              staged    = "",
              conflict  = "",
            },
          },
        },
        filesystem = {
          filtered_items = {
            visible = true,                 -- Display hidden/ignored files dimmed rather than hiding them
            hide_dotfiles = false,          -- Show dotfiles (e.g., .gitignore, .clangd)
            hide_gitignored = false,        -- Show files listed in .gitignore
          },
          follow_current_file = {
            enabled = true,                 -- Auto-focus and highlight active buffer in the tree
          },
        },
      })
    end,
  },
})
