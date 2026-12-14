-- 虚拟图标
local handler = function(virtText, lnum, endLnum, width, truncate)
  local newVirtText = {}
  local suffix = (" %d "):format(endLnum - lnum)
  local sufWidth = vim.fn.strdisplaywidth(suffix)
  local targetWidth = width - sufWidth
  local curWidth = 0
  for _, chunk in ipairs(virtText) do
    local chunkText = chunk[1]
    local chunkWidth = vim.fn.strdisplaywidth(chunkText)
    if targetWidth > curWidth + chunkWidth then
      table.insert(newVirtText, chunk)
    else
      chunkText = truncate(chunkText, targetWidth - curWidth)
      local hlGroup = chunk[2]
      table.insert(newVirtText, { chunkText, hlGroup })
      chunkWidth = vim.fn.strdisplaywidth(chunkText)
      -- str width returned from truncate() may less than 2nd argument, need padding
      if curWidth + chunkWidth < targetWidth then
        suffix = suffix .. (" "):rep(targetWidth - curWidth - chunkWidth)
      end
      break
    end
    curWidth = curWidth + chunkWidth
  end
  table.insert(newVirtText, { suffix, "MoreMsg" })
  return newVirtText
end

---@param bufnr number
local function customizeSelector(bufnr)
  local ufo = require "ufo"
  local function treesitterOrIndent()
    local ok, folds = pcall(ufo.getFolds, bufnr, "treesitter")
    return ok and folds or ufo.getFolds(bufnr, "indent")
  end
  if
    vim.tbl_isempty(vim.lsp.get_clients { bufnr = bufnr, method = "textDocument/foldingRange" })
  then
    return treesitterOrIndent()
  end
  return ufo.getFolds(bufnr, "lsp"):catch(function(err)
    if type(err) ~= "string" or not err:match "UfoFallbackException" then
      return require("promise").reject(err)
    end
    return treesitterOrIndent()
  end)
end

return {
  "kevinhwang91/nvim-ufo",
  event = { "BufRead", "BufNewFile" },
  dependencies = "kevinhwang91/promise-async",
  config = function()
    vim.keymap.set("n", "zn", require("ufo").openAllFolds, { desc = "Open all folds" })
    vim.keymap.set("n", "zm", require("ufo").closeAllFolds, { desc = "Close all folds" })
    vim.keymap.set("n", "K", function()
      local winid = require("ufo").peekFoldedLinesUnderCursor()
      if not winid then vim.lsp.buf.hover() end
    end)

    local ftMap = { vim = "indent", javascriptreact = "treesitter", typescriptreact = "treesitter" }
    require("ufo").setup {
      close_fold_kinds_for_ft = { default = { "imports", "import_list" } },
      fold_virt_text_handler = handler,
      provider_selector = function(_, ft, _) return ftMap[ft] or customizeSelector end,
    }
  end,
}
