local async = vim.async
local ns = vim.api.nvim_create_namespace "lightbulb"
local group = vim.api.nvim_create_augroup("lightbulb", { clear = true })
local task

local function clear(buf)
  if vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

local function request(client, params, buf)
  return async.await(function(done)
    local ok, rid = client:request("textDocument/codeAction", params, done, buf)
    if not ok then
      done(nil, nil)
      return
    end
    return {
      close = function(_, cb)
        pcall(function() client:cancel_request(rid) end)
        if cb then cb() end
      end,
    }
  end)
end

local function update()
  local buf = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  local clients = vim.lsp.get_clients { bufnr = buf, method = "textDocument/codeAction" }

  if task then
    task:close()
    task = nil
  end
  if #clients == 0 then
    return clear(buf)
  end

  local row = vim.api.nvim_win_get_cursor(win)[1] - 1
  ---@type lsp.CodeActionParams
  local params = vim.lsp.util.make_range_params(win, "utf-8")
  params.context = {
    diagnostics = vim.lsp.diagnostic.from(vim.diagnostic.get(buf, { lnum = row })),
  }

  task = async.run("lightbulb", function()
    local tasks = {}
    for _, client in ipairs(clients) do
      tasks[#tasks + 1] = async.run(function() return request(client, params, buf) end)
    end

    local has_actions = false
    for i, t in ipairs(tasks) do
      local _, result = async.await(t)
      if result and not vim.tbl_isempty(result) then
        has_actions = true
        for j = i + 1, #tasks do
          tasks[j]:close()
        end
        break
      end
    end

    if not vim.api.nvim_buf_is_valid(buf) then return end
    clear(buf)
    if has_actions then
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
        sign_text = "",
        sign_hl_group = "DiagnosticSignInfo",
        priority = 1000,
      })
    end
  end)
end

vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
  group = group,
  callback = update,
  desc = "async code action lightbulb",
})

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave", "InsertLeave" }, {
  group = group,
  callback = function()
    if task then
      task:close()
      task = nil
    end
    clear(vim.api.nvim_get_current_buf())
  end,
})
