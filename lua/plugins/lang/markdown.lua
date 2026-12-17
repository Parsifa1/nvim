local termbrowser_exist = require("utils.function").termbrowser_exist

local link_query =
  vim.treesitter.query.parse("markdown_inline", "(inline_link) @link (image) @link")

local function parse_inline(ctx)
  local marks = require("render-markdown.handler.markdown_inline").parse(ctx)
  local highlights = vim.treesitter.query.get("markdown_inline", "highlights")
  if highlights and #highlights.info.patterns >= 9 and #highlights.captures == 12 then
    highlights.query:disable_pattern(9)
    highlights.query:disable_pattern(13)
  end

  local icons = {}
  for _, mark in ipairs(marks) do
    if mark.conceal == "link" and mark.opts.virt_text_pos == "inline" then
      icons[mark.start_row .. ":" .. mark.start_col] = mark
    end
  end
  for _, ts_node in link_query:iter_captures(ctx.root, ctx.buf) do
    local node = require("render-markdown.lib.node").new(ctx.buf, ts_node)
    local label = node:child(node.type == "image" and "image_description" or "link_text")
    local mark = icons[node.start_row .. ":" .. node.start_col]
    if
      mark
      and label
      and label.start_row == label.end_row
      and not node:descendant "shortcut_link"
      and not ts_node:has_error()
    then
      -- Overlay the opening delimiter instead of inserting before concealed text.
      mark.opts.virt_text[1][1] = mark.opts.virt_text[1][1] .. label.text
      mark.opts.virt_text_pos = "overlay"
      marks[#marks + 1] = {
        conceal = mark.conceal,
        modes = mark.modes,
        start_row = node.start_row,
        start_col = label.end_col,
        opts = { end_col = node.end_col, conceal = "" },
      }
    end
  end
  return marks
end

---@type LazyPluginSpec
return {
  {
    "selimacerbas/mdkite.nvim",
    dependencies = { "selimacerbas/kitehost.nvim" },
    ft = { "markdown" },
    cmd = "MdKite",
    opts = function()
      return {
        port = 0,
        instance_mode = "multi",
        browser = termbrowser_exist()
            and { "terminal-browser", "open", "--split", "right", "--size", "0.45" }
          or nil,
      }
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    -- enabled = false,
    ft = { "markdown", "markdown.mdx", "codecompanion" },
    opts = {
      file_types = { "markdown", "codecompanion", "markdown.mdx" },
      patterns = { markdown = { disable = false } },
      custom_handlers = {
        markdown_inline = {
          parse = parse_inline,
        },
      },
      overrides = {
        buftype = { nofile = { enabled = false } },
        filetype = { codecompanion = { enabled = true } },
      },
      win_options = { conceallevel = { rendered = 1 } },
    },
  },
  {
    "iurimateus/luasnip-latex-snippets.nvim",
    ft = { "markdown" },
    config = function()
      require("luasnip-latex-snippets").setup {
        allow_on_markdown = true,
        use_treesitter = true,
      }
      local ls = require "luasnip"
      local t = ls.text_node
      local i = ls.insert_node
      local utils = require "luasnip-latex-snippets.util.utils"
      local not_math = utils.with_opts(utils.not_math, true) -- true to use treesitter

      -- set a higher priority (defaults to 0 for most snippets)
      local dm = ls.snippet(
        { trig = "dm", name = "Math", condition = utils.pipe { not_math }, priority = 10 },
        { t { "$$", "" }, i(0), t { " ", "" }, t { "$$", "" } }
      )
      local mk = ls.snippet(
        { trig = "mk", name = "Math inline", condition = utils.pipe { not_math }, priority = 10 },
        { t { "$" }, i(0), t { "$" } }
      )
      local rd = ls.parser.parse_snippet(
        { trig = "rd", name = "to the ... power ^{}", utils.pipe { not_math }, priority = 10 },
        "^{$1}$0 "
      )
      ls.add_snippets("markdown", { dm, mk, rd }, { type = "autosnippets" })
    end,
  },
}
