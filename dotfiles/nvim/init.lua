-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim", lazypath })
end
vim.opt.rtp:prepend(lazypath)

-- Plugins
require("lazy").setup({
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      require("nvim-autopairs").setup({
        check_ts = false, -- mettre true si tu as Treesitter installé
      })
    end,
  },


-- LSP (gopls) --
  {
    "neovim/nvim-lspconfig",
    config = function()
      -- Nouvelle API (Neovim 0.11+). nvim-lspconfig fournit la config
      -- par défaut de gopls ; on se contente de l'activer.
      vim.lsp.enable("gopls")
    end,
  },

  -- Autocomplétion --
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      local cmp = require("cmp")
      cmp.setup({
        sources = {
          { name = "nvim_lsp" },
        },
        mapping = cmp.mapping.preset.insert({
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
        }),
      })
    end,
  },

  -- Tokyo Night --
 {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000, -- chargé en premier
    config = function()
      require("tokyonight").setup({
        style = "night",          -- correspond exactement à ton terminal
        transparent = true,       -- pour matcher ta transparence (0.3)
        terminal_colors = true,
        styles = {
          comments = { italic = true },
          keywords = { italic = true },
        },
      })
      vim.cmd("colorscheme tokyonight-night")
    end,
  },
})

-- Numéros de ligne
vim.opt.number = true
vim.opt.relativenumber = false

-- Indentation
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true

-- Recherche
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Apparence
vim.opt.termguicolors = true
vim.opt.cursorline = true

-- Souris
vim.opt.mouse = "a"

-- Clipboard
vim.opt.clipboard = "unnamedplus"

-- Split plus intuitif
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Affiche toujours la colonne des signes
vim.opt.signcolumn = "yes"

-- Scroll plus confortable
vim.opt.scrolloff = 8
