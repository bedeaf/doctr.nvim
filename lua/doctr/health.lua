-- :checkhealth doctr
local M = {}

function M.check()
  local h = vim.health
  h.start('doctr: araçlar')
  for _, exe in ipairs({'curl', 'tar', 'gzip'}) do
    if vim.fn.executable(exe) == 1 then h.ok(exe) else h.error(exe .. ' yok (:DoctrKur için gerekli)') end
  end
  local renderer
  for _, exe in ipairs({'mandoc', 'groff', 'man'}) do
    if vim.fn.executable(exe) == 1 then renderer = renderer or exe end
  end
  if renderer then h.ok('man sayfası çizici: ' .. renderer) else h.warn('mandoc/groff/man yok: Türkçe man sayfaları gösterilemez') end
  if vim.fn.executable('clangd') == 1 then
    h.ok('clangd (imza okunuşu için)')
  else
    h.warn('clangd yok: imzanın Türkçe okunuşu çıkmaz, yalnızca kaynak metni görünür')
  end

  h.start('doctr: Türkçe kaynaklar')
  local p = require('doctr.build').paths()
  if vim.fn.filereadable(p.index) == 1 then
    local ok, idx = pcall(vim.json.decode, table.concat(vim.fn.readfile(p.index), '\n'))
    h.ok(('glibc kılavuzu: %d isim'):format(ok and vim.tbl_count(idx) or 0))
  else
    h.warn('glibc kılavuzu indirilmemiş', {':DoctrKur'})
  end
  local n = #vim.fn.glob(p.man .. '/man*/*', false, true)
  if n > 0 then h.ok(('man sayfası: %d'):format(n)) else h.warn('Türkçe man sayfaları indirilmemiş', {':DoctrKur'}) end
end

return M
