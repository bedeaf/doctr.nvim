-- İmlecin yanında açılan pencere. İçeriği Markdown; ters tırnak ve ** işaretleri gizlenir.
local M = {}

local state = {}

function M.is_open() return state.win and vim.api.nvim_win_is_valid(state.win) end
function M.win() return state.win end
function M.buf() return state.buf end

function M.close()
  if state.augroup then pcall(vim.api.nvim_del_augroup_by_id, state.augroup) end
  if M.is_open() then pcall(vim.api.nvim_win_close, state.win, true) end
  state = {}
end

function M.focus()
  if M.is_open() then vim.api.nvim_set_current_win(state.win) end
end

local function size(lines, max_width)
  local width = 20
  for _, l in ipairs(lines) do width = math.max(width, vim.fn.strdisplaywidth(l)) end
  width = math.min(width, max_width, vim.o.columns - 4)
  local height = 0
  for _, l in ipairs(lines) do
    height = height + math.max(1, math.ceil(vim.fn.strdisplaywidth(l) / width))
  end
  height = math.max(1, math.min(height, math.floor(vim.o.lines * 0.6)))
  return width, height
end

local function fill(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

-- opts: title, footer, keys = {lhs = fn}, max_width
function M.open(lines, opts)
  local src_win, src_buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  M.close()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  fill(buf, lines)
  vim.bo[buf].filetype = 'markdown'
  -- Ters tırnaklar ve ** işaretleri gizlensin diye (hizalama buna dayanır).
  pcall(vim.treesitter.start, buf, 'markdown')
  local width, height = size(lines, opts.max_width or 82)
  local cfg = vim.lsp.util.make_floating_popup_options(width, height, {border = 'single'})
  cfg.title = opts.title and (' ' .. opts.title .. ' ') or nil
  cfg.title_pos = cfg.title and 'left' or nil
  cfg.footer = opts.footer and (' ' .. opts.footer .. ' ') or nil
  cfg.footer_pos = cfg.footer and 'right' or nil
  local win = vim.api.nvim_open_win(buf, false, cfg)
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  vim.wo[win].conceallevel = 2
  vim.wo[win].concealcursor = 'n'
  vim.wo[win].cursorline = false
  vim.wo[win].foldenable = false
  vim.wo[win].spell = false
  state = {win = win, buf = buf, src_win = src_win, src_buf = src_buf, max_width = opts.max_width or 82}

  local close = function() M.close() end
  vim.keymap.set('n', 'q', close, {buffer = buf, nowait = true, desc = 'Pencereyi kapatır'})
  vim.keymap.set('n', '<Esc>', close, {buffer = buf, nowait = true, desc = 'Pencereyi kapatır'})
  for lhs, fn in pairs(opts.keys or {}) do
    vim.keymap.set('n', lhs, fn, {buffer = buf, nowait = true})
  end

  local group = vim.api.nvim_create_augroup('doctr_float', {clear = true})
  state.augroup = group
  -- BufLeave yok: K ile pencereye girerken kaynak tampondan çıkılır, pencere açık kalmalı.
  vim.api.nvim_create_autocmd({'CursorMoved', 'CursorMovedI', 'InsertEnter'}, {
    group = group, buffer = src_buf,
    callback = function()
      if vim.api.nvim_get_current_win() ~= win then M.close() end
    end,
  })
  vim.api.nvim_create_autocmd('WinLeave', {
    group = group, buffer = buf,
    callback = function() vim.schedule(function()
      if vim.api.nvim_get_current_win() ~= win then M.close() end
    end) end,
  })
  return win, buf
end

-- Açık pencerenin içeriğini değiştirir (kaynak değiştirme, rehber).
function M.update(lines, footer, title)
  if not M.is_open() then return end
  fill(state.buf, lines)
  local width, height = size(lines, state.max_width)
  vim.api.nvim_win_set_width(state.win, width)
  vim.api.nvim_win_set_height(state.win, height)
  if footer then
    vim.api.nvim_win_set_config(state.win, {footer = ' ' .. footer .. ' ', footer_pos = 'right'})
  end
  if title then
    vim.api.nvim_win_set_config(state.win, {title = ' ' .. title .. ' ', title_pos = 'left'})
  end
  vim.api.nvim_win_set_cursor(state.win, {1, 0})
end

return M
