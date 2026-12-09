local termbrowser_exist = require("utils.function").termbrowser_exist

---@type LazyPluginSpec
---@diagnostic disable: unused-local

return {
  "chomosuke/typst-preview.nvim",
  ft = "typst",
  opts = function(opts, _)
    opts = {
      debug = false,
      dependencies_bin = {
        ["tinymist"] = "tinymist",
        ["websocat"] = "websocat",
      },
    }
    if termbrowser_exist() then
      opts.open_cmd = "terminal-browser open %s --split right --size 0.45"
    end
    return opts
  end,
}
