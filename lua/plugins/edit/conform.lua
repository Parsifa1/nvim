local is_windows = require("config.custom").is_windows

---@diagnostic disable: missing-parameter
return {
  "stevearc/conform.nvim",
  cmd = "ConformInfo",
  keys = {
    {
      "<leader>F",
      function() require("conform").format() end,
      desc = "Format Document",
      mode = { "n", "v" },
    },
  },
  config = function()
    require("conform").setup {
      default_format_opts = {
        stop_after_first = true,
        lsp_format = "fallback",
      },
      formatters_by_ft = {
        nix = { "nixfmt" },
        lua = { "stylua" },
        rust = { "rustfmt" },
        typst = { "typstyle" },
        python = { "ruff_format" },
        astro = { "dprint" },
        cpp = { "clang_format" },
        c = { "clang_format" },
        css = { "dprint", "prettier" },
        vue = { "dprint", "prettier" },
        javascriptreact = { "dprint", "prettier" },
        typescriptreact = { "dprint", "prettier" },
        markdown = { "dprint", "prettier" },
        javascript = { "dprint", "prettier" },
        typescript = { "dprint", "prettier" },
        html = { "dprint", "prettier" },
        yaml = { "dprint", "prettier" },
        json = { "dprint", "prettier" },
        jsonc = { "dprint", "prettier" },
        haskell = { "fourmolu" },
      },
      formatters = {
        clang_format = {
          prepend_args = not is_windows()
              and { "-style=file:" .. vim.uv.os_getenv "XDG_CONFIG_HOME" .. "/.clang-format" }
            or {},
        },
        prettier = {
          append_args = {
            "--config-precedence prefer-file",
            "--vue-indent-script-and-style",
            "--experimental-ternaries",
            "--bracket-same-line",
          },
        },
      },
    }
    vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
    vim.o.formatprg = "v:lua.require'conform'.formatprg()"
  end,
}
