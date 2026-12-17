return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    opts = require "configs.conform",
  },
  {
    "AndresDuque/confly",
    main = "confly",
    cmd = { "Confly", "ConflyFiles", "ConflyResolve", "ConflyClose" },
    opts = {},
    keys = {
      { "<leader>gm", "<cmd>Confly<cr>", desc = "Resolve Git conflicts" },
    },
  },
  {
    "mrcjkb/rustaceanvim",
    version = "^6",
    ft = { "rust" },

    init = function()
      vim.g.rustaceanvim = {
        server = {
          default_settings = {
            ["rust-analyzer"] = {
              cargo = {
                allFeatures = false,
              },
              check = {
                command = "clippy",
              },
            },
          },
        },
      }
    end,

  },
  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "c",
        "cpp",
        "cmake",
        "json",
        "lua",
        "qmljs",
        "vim",
        "vimdoc",
      },
    },
  },

  {
    "folke/which-key.nvim",
    lazy = false,
    opts = {
      delay = 250,
      preset = "modern",
      spec = {
        { "<leader>a", group = "AI" },
        { "<leader>c", group = "CMake / code" },
        { "<leader>d", group = "Debug / diagnostics" },
        { "<leader>f", group = "Find / format" },
        { "<leader>g", group = "Git" },
        { "<leader>r", group = "Rust / Cargo" },
        { "<leader>t", group = "Terminal / themes" },
      },
    },
  },

  {
    "kdheepak/lazygit.nvim",
    cmd = {
      "LazyGit",
      "LazyGitConfig",
      "LazyGitCurrentFile",
      "LazyGitFilter",
      "LazyGitFilterCurrentFile",
    },
    dependencies = { "nvim-lua/plenary.nvim" },
  },

  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      "nvim-telescope/telescope-ui-select.nvim",
      {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release && cmake --install build --prefix build",
      },
    },
    opts = function(_, opts)
      return require("configs.telescope").options(opts)
    end,
    config = function(_, opts)
      local telescope = require "telescope"
      telescope.setup(opts)
      for _, ext in ipairs(opts.extensions_list) do
        telescope.load_extension(ext)
      end
    end,
  },

  {
    "Civitasv/cmake-tools.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-telescope/telescope.nvim" },
    -- Restore the session for the statusline when starting in a CMake project.
    event = vim.uv.fs_stat("CMakeLists.txt") and "VeryLazy" or nil,
    cmd = {
      "CMakeBuild",
      "CMakeLaunchArgs",
      "CMakeRunTest",
      "CMakeSelectBuildPreset",
      "CMakeSelectLaunchTarget",
      "CMakeStopExecutor",
      "CMakeStopRunner",
      "CMakeSettings",
      "CMakeClean",
      "CMakeDebug",
      "CMakeGenerate",
      "CMakeRun",
      "CMakeSelectBuildTarget",
      "CMakeSelectConfigurePreset",
    },
    opts = require "configs.cmake",
  },

  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "rcarriga/nvim-dap-ui",
    },
    config = function()
      require "configs.dap"
    end,
  },
}
