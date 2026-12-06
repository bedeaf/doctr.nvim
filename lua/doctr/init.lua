-- doctr.nvim: C/C++ isimlerini imlecin yanında Türkçe açıklar.
--
--   K          -> clangd.lua  imleçteki ismin imzası (dil sunucusundan)
--              -> lookup.lua  Türkçe metin, kendi not, örnek
--              -> page.lua    bunlardan pencerenin satırları
--              -> window.lua  açılır pencere
--   :DoctrKur  -> install.lua indirir; html.lua ve roff.lua Markdown'a çevirir
--
-- Çalışırken yalnızca Neovim gerekir. curl yalnızca :DoctrKur için, clangd imza tablosu için.
local clangd = require('doctr.clangd')
local lookup = require('doctr.lookup')
local page = require('doctr.page')
local window = require('doctr.window')

local M = {}

M.config = {
  key = 'K',                                  -- false olursa tuş atanmaz
  filetypes = {'c', 'cpp', 'objc', 'objcpp'}, -- K'nin doctr'u açtığı dosya türleri
  width = 82,                                 -- pencerenin en geniş hali
}

-- Açık pencerede ne gösterildiği: name, info (clangd), found (kaynaklar), i (sıradaki kaynak), guide.
local view = {}

local function refresh()
  window.update(page.lines(view), page.footer(view), page.title(view))
end

-- İngilizce man sayfası (:Man). man komutu yoksa yalnızca uyarı verilir.
function M.man(name)
  if vim.fn.executable('man') == 1 then
    for _, sec in ipairs({'2', '3', '3type', '7'}) do
      if vim.system({'man', '-w', sec, name}):wait().code == 0 then
        window.close()
        return vim.cmd(('Man %s %s'):format(sec, name))
      end
    end
  end
  vim.notify('doctr: ' .. name .. ' için İngilizce man sayfası bulunamadı', vim.log.levels.WARN)
end

-- Kendi not dosyası, yoksa boş olarak oluşturulur.
function M.note(name)
  local path = lookup.note_path(name)
  if vim.fn.filereadable(path) == 0 then
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    vim.fn.writefile({'# ' .. name, '', ''}, path)
  end
  window.close()
  vim.cmd('split ' .. vim.fn.fnameescape(path))
end

-- Pencerenin içindeki tuşlar.
local keys = {
  s = function()
    if #view.found < 2 then return end
    view.guide, view.i = false, view.i % #view.found + 1
    refresh()
  end,
  m = function() M.man(view.name) end,
  e = function() M.note(view.name) end,
  ['?'] = function()
    view.guide = not view.guide
    refresh()
  end,
}

local function open()
  return window.open(page.lines(view), {title = page.title(view), footer = page.footer(view),
    keys = keys, max_width = M.config.width})
end

-- info: clangd'nin verdiği bilgi, yoksa nil.
function M.show(name, info)
  view = {name = name, info = info, found = lookup.find(name), i = 1}
  return open()
end

function M.guide()
  view = {name = page.guide_title, found = {}, i = 1, guide = true}
  return open()
end

-- İmlecin altındaki isim.
function M.explain()
  local word = vim.fn.expand('<cword>')
  if word == '' then return end
  local buf = vim.api.nvim_get_current_buf()
  clangd.hover(buf, function(info)
    vim.schedule(function()
      if vim.api.nvim_get_current_buf() ~= buf then return end
      local name = info and info.name and info.name:match('^[%w_:~]+$') and info.name or word
      M.show((name:gsub('^.*::', '')), info)
    end)
  end)
end

-- K: pencere açıksa içine girilir. C/C++ dışındaki dosyalarda K eski işini yapar.
function M.key()
  if window.is_open() and vim.api.nvim_get_current_win() ~= window.win() then return window.focus() end
  if vim.tbl_contains(M.config.filetypes, vim.bo.filetype) then return M.explain() end
  if #vim.lsp.get_clients({bufnr = 0, method = 'textDocument/hover'}) > 0 then return vim.lsp.buf.hover() end
  vim.cmd('normal! ' .. vim.v.count1 .. 'K')
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend('force', M.config, opts or {})
  local key = M.config.key
  if not key then return end
  local desc = 'Türkçe açıklama (doctr)'
  vim.keymap.set('n', key, M.key, {desc = desc})
  -- Dil sunucusu bağlanınca bazı ayarlar K'yi o tampon için yeniden atar; ardından geri alınır.
  vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('doctr_key', {clear = true}),
    callback = function(ev)
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(ev.buf) then
          vim.keymap.set('n', key, M.key, {buffer = ev.buf, desc = desc})
        end
      end)
    end,
  })
end

return M
