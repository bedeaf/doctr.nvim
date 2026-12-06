-- Pencerede görünen satırlar, yukarıdan aşağıya:
--   ne olduğu (fonksiyon, makro...) ve hangi başlık dosyasında olduğu
--   imza tablosu: solda C yazımı, sağda Türkçe anlamı
--   örnek kullanım
--   Türkçe kaynak metni
local lookup = require('doctr.lookup')
local types = require('doctr.types')

local M = {}

M.guide_title = 'C imzası nasıl okunur'

-- clangd'nin isim türlerinin Türkçesi.
local kinds = {
  ['function'] = 'fonksiyon', ['method'] = 'üye fonksiyon', ['instance-method'] = 'üye fonksiyon',
  ['static-method'] = 'statik üye fonksiyon', ['constructor'] = 'kurucu',
  ['macro'] = 'makro (sabit)', ['type-alias'] = 'tür takma adı', ['typedef'] = 'tür takma adı',
  ['struct'] = 'yapı', ['class'] = 'sınıf', ['union'] = 'birlik (union)',
  ['enum'] = 'numaralandırma (enum)', ['enumerator'] = 'enum değeri',
  ['variable'] = 'değişken', ['field'] = 'yapı alanı', ['instance-variable'] = 'yapı alanı',
  ['param'] = 'parametre', ['namespace'] = 'isim alanı',
}
local callable = {['function'] = true, method = true, ['instance-method'] = true,
  ['static-method'] = true, constructor = true}
local declared_here = {variable = true, param = true, field = true, ['function'] = true,
  method = true, class = true, struct = true}

local function strip_aka(s) return s and vim.trim((s:gsub('%s*%(aka [^)]*%)', ''))) end

-- İki sütun. Sol hücrede tek bir `kod` var: pencere ters tırnakları gizleyince
-- her satırdan aynı genişlik düşer, sağ sütun hizalı kalır.
local function columns(rows)
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, vim.fn.strdisplaywidth(r[1])) end
  local out = {}
  for _, r in ipairs(rows) do
    out[#out + 1] = '`' .. r[1] .. '`' .. (' '):rep(w - vim.fn.strdisplaywidth(r[1]) + 2) .. r[2]
    if r[3] then out[#out + 1] = (' '):rep(w + 2) .. r[3] end
  end
  return out
end

local function signature(info)
  local decl = types.clean(info.decl)
  local params, prefix = types.params(decl)
  params = params or info.params or {}
  local ret = strip_aka(info.ret)
  if not ret and prefix then
    ret = vim.trim((prefix:gsub('[%w_:~]+$', '')))
    if ret == '' then ret = nil end
  end
  local rows = {}
  if ret then rows[#rows + 1] = {ret, 'dönen değer: ' .. types.meaning(ret, 'return').text} end
  for _, p in ipairs(params) do
    local part = types.split(p)
    local m = types.meaning(part.type, 'param', part.array)
    local hint = m.pass and (m.pass .. ' verilebilir')
    if part.variadic then
      rows[#rows + 1] = {'...', m.text}
    elseif part.name then
      rows[#rows + 1] = {types.clean(p), ('**%s**: %s'):format(part.name, m.text), hint}
    else
      rows[#rows + 1] = {types.clean(p), m.text, hint}
    end
  end
  if #params == 0 then rows[#rows + 1] = {'()', 'parametre almaz'} end
  return vim.list_extend({'```c', decl, '```'}, columns(rows))
end

-- clangd'nin söyledikleri. clangd yoksa yalnızca bilinen türün anlamı.
local function about(name, info)
  local out = {}
  if not info or not info.kind then
    if types.base[name] then out[1] = ('`%s`  %s'):format(name, types.base[name]) end
    return out
  end
  local kind = info.kind
  out[1] = (kinds[kind] or kind) .. (info.header and (' · `#include <%s>`'):format(info.header) or '')
  out[2] = ''
  if callable[kind] and info.decl and info.decl:find('%(') then
    vim.list_extend(out, signature(info))
  elseif kind == 'macro' then
    if info.decl then vim.list_extend(out, {'```c', info.decl, '```'}) end
    if info.value then out[#out + 1] = ('Değeri `%s`.'):format(info.value) end
    out[#out + 1] = 'Makrodur: derleme öncesinde ismin geçtiği her yere bu değer konur.'
  elseif kind == 'type-alias' or kind == 'typedef' then
    local real = strip_aka(info.type)
    local m = types.base[name] or (real and types.meaning(real, 'value').text)
    if real then out[#out + 1] = ('Asıl türü `%s`%s.'):format(real, m and (': ' .. m) or '') end
    out[#out + 1] = ('`%s`, var olan bir türe verilmiş ikinci bir isimdir.'):format(name)
  elseif kind == 'struct' or kind == 'class' or kind == 'union' then
    out[#out + 1] = 'Yapıdır, birkaç alanı bir arada tutar.'
    out[#out + 1] = 'Alanlara `değişken.alan`, adres üzerinden `gösterici->alan` ile erişilebilir.'
  elseif info.type then
    local t = strip_aka(info.type)
    out[#out + 1] = ('Türü `%s`: %s.'):format(t, types.meaning(t, 'value').text)
  end
  return out
end

local function example(name)
  local code = lookup.example(name)
  if not code then return {} end
  return vim.list_extend(vim.list_extend({'', '**Örnek kullanım**', '```cpp'}, code), {'```'})
end

function M.title(view) return view.guide and M.guide_title or view.name end

function M.footer(view)
  if view.guide then return '? geri · q' end
  local keys = 'm man · e not · ? rehber · q'
  if #view.found > 1 then return ('%d/%d · s kaynak · %s'):format(view.i, #view.found, keys) end
  return keys
end

function M.lines(view)
  if view.guide then return lookup.guide() end
  local lines = vim.list_extend(about(view.name, view.info), example(view.name))
  while lines[1] == '' do table.remove(lines, 1) end
  local rule = #lines > 0 and {'', '---'} or {}
  local src = view.found[view.i]
  if src then
    vim.list_extend(lines, rule)
    vim.list_extend(lines, {'## ' .. src.label, ''})
    vim.list_extend(lines, src.lines)
    vim.list_extend(lines, {'', '*kaynak: ' .. src.credit .. '*'})
  elseif not lookup.ready() then
    vim.list_extend(lines, rule)
    lines[#lines + 1] = 'Türkçe kaynaklar henüz indirilmedi, `:DoctrKur` ile bir kerelik indirilebilir.'
  elseif view.info and declared_here[view.info.kind] and not view.info.header then
    vim.list_extend(lines, {'', '*Bu isim kendi kodunda tanımlı, yukarıdaki bilgi oradan geliyor.*'})
  else
    vim.list_extend(lines, rule)
    lines[#lines + 1] = 'Bu isim için Türkçe kaynak bulunamadı. İngilizce man sayfası `m`, kendi not `e` ile açılabilir.'
  end
  return lines
end

return M
