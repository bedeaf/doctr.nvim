-- :checkhealth doctr
local M = {}

function M.check()
  local h = vim.health
  h.start('doctr')
  if vim.fn.has('nvim-0.10') == 1 then h.ok('Neovim 0.10 ya da üstü') else h.error('Neovim 0.10 ya da üstü gerekli') end
  if vim.fn.executable('curl') == 1 then
    h.ok('curl (:DoctrKur için)')
  else
    h.error('curl bulunamadı, Türkçe kaynaklar indirilemez')
  end
  if vim.fn.executable('clangd') == 1 then
    h.ok('clangd (imza tablosu için)')
  else
    h.warn('clangd bulunamadı: imza tablosu çıkmaz, Türkçe kaynak metni yine görünür')
  end
  local lookup = require('doctr.lookup')
  if lookup.ready() then
    local ok, d = pcall(vim.json.decode, table.concat(vim.fn.readfile(lookup.file()), '\n'))
    d = ok and d or {}
    h.ok(('Türkçe kaynaklar: %d man sayfası, kılavuzdan %d isim (%s)'):format(
      vim.tbl_count(d.man or {}), vim.tbl_count(d.glibc or {}), lookup.file()))
  else
    h.warn('Türkçe kaynaklar indirilmemiş', {':DoctrKur ile bir kerelik indirilebilir'})
  end
end

return M
