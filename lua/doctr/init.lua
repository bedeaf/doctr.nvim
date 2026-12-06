-- doctr.nvim — C/C++ isimlerini imlecin yanında Türkçe açıklar.
local ctype = require('doctr.ctype')
local lsp = require('doctr.lsp')
local sources = require('doctr.sources')
local ui = require('doctr.ui')

local M = {}

M.config = {
  key = 'K',                                  -- false: tuş atanmaz
  filetypes = {'c', 'cpp', 'objc', 'objcpp'}, -- K bu dosya türlerinde doctr'u açar
  width = 82,                                 -- pencerenin en geniş hali
}

local view = {}  -- açık pencerenin durumu: name, info, found, i, guide

local function strip_aka(s) return s and vim.trim((s:gsub('%s*%(aka [^)]*%)', ''))) end

local function is_local(info)
  if not info or not info.kind or info.header then return false end
  return info.kind == 'variable' or info.kind == 'param' or info.kind == 'field'
    or info.kind == 'function' or info.kind == 'method' or info.kind == 'class' or info.kind == 'struct'
end

-- İki sütun: solda C parçası, sağda anlamı. Sol hücrede tek bir `kod` olduğu için
-- gizlenen ters tırnaklar her satırda aynı genişliği düşer, hizalama bozulmaz.
local function table_lines(rows)
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, vim.fn.strdisplaywidth(r[1])) end
  local out = {}
  for _, r in ipairs(rows) do
    local pad = string.rep(' ', w - vim.fn.strdisplaywidth(r[1]) + 2)
    out[#out + 1] = '`' .. r[1] .. '`' .. pad .. r[2]
    if r[3] then out[#out + 1] = string.rep(' ', w + 2) .. r[3] end
  end
  return out
end

local function signature_lines(info)
  local decl = ctype.clean(info.decl)
  local params, prefix = ctype.params(decl)
  local out = {'```c', decl, '```'}
  local rows = {}
  local ret = strip_aka(info.ret)
  if not ret and prefix then
    ret = vim.trim((prefix:gsub('[%w_:~]+$', '')))
    if ret == '' then ret = nil end
  end
  if ret then rows[#rows + 1] = {ret, 'dönen değer: ' .. ctype.meaning(ret, 'return').text} end
  params = params or info.params or {}
  for _, p in ipairs(params) do
    local part = ctype.split(p)
    local m = ctype.meaning(part.type, 'param', part.array)
    local hint = m.pass and (m.pass .. ' verilebilir') or nil
    if part.variadic then
      rows[#rows + 1] = {'...', m.text}
    elseif part.name then
      rows[#rows + 1] = {ctype.clean(p), ('**%s**: %s'):format(part.name, m.text), hint}
    else
      rows[#rows + 1] = {ctype.clean(p), m.text, hint}
    end
  end
  if #params == 0 then rows[#rows + 1] = {'()', 'parametre almaz'} end
  vim.list_extend(out, table_lines(rows))
  return out
end

local function example_lines(name)
  local lines = sources.example(name)
  if not lines then return {} end
  local out = {'', '**Örnek kullanım**', '```cpp'}
  vim.list_extend(out, lines)
  out[#out + 1] = '```'
  return out
end

local function info_lines(name, info)
  local out = {}
  if not info or not info.kind then
    local m = ctype.base[name]
    if m then out[#out + 1] = ('`%s`  %s'):format(name, m) end
    vim.list_extend(out, example_lines(name))
    while out[1] == '' do table.remove(out, 1) end
    return out
  end
  local meta = lsp.kinds[info.kind] or info.kind
  if info.header then meta = meta .. (' · `#include <%s>`'):format(info.header) end
  out[#out + 1] = meta
  out[#out + 1] = ''
  local kind = info.kind
  if (kind == 'function' or kind == 'method' or kind == 'instance-method' or kind == 'static-method'
      or kind == 'constructor') and info.decl and info.decl:find('%(') then
    vim.list_extend(out, signature_lines(info))
  elseif kind == 'macro' then
    if info.decl then vim.list_extend(out, {'```c', info.decl, '```'}) end
    if info.value then out[#out + 1] = ('Değeri `%s`.'):format(info.value) end
    out[#out + 1] = 'Makrodur: derleme öncesinde ismin geçtiği her yere bu değer konur.'
  elseif kind == 'type-alias' or kind == 'typedef' then
    local real = strip_aka(info.type)
    local m = ctype.base[name] or (real and ctype.meaning(real, 'value').text)
    if real and m then
      out[#out + 1] = ('Asıl türü `%s`: %s.'):format(real, m)
    elseif real then
      out[#out + 1] = ('Asıl türü `%s`.'):format(real)
    end
    out[#out + 1] = ('`%s`, var olan bir türe verilmiş ikinci bir isimdir.'):format(name)
  elseif kind == 'struct' or kind == 'class' or kind == 'union' then
    out[#out + 1] = 'Yapıdır, birkaç alanı bir arada tutar.'
    out[#out + 1] = 'Alanlara `değişken.alan`, adres üzerinden `gösterici->alan` ile erişilebilir.'
  elseif info.type then
    local t = strip_aka(info.type)
    out[#out + 1] = ('Türü `%s`: %s.'):format(t, ctype.meaning(t, 'value').text)
  end
  vim.list_extend(out, example_lines(name))
  return out
end

local function footer()
  local n = view.found and #view.found or 0
  local keys = 'm man · e not · ? rehber · q'
  if view.guide then return '? geri · q' end
  if n > 1 then return ('%d/%d · s kaynak · %s'):format(view.i, n, keys) end
  return keys
end

local function render()
  if view.guide then
    local g = sources.guide()
    if g[1] and g[1]:match('^# ') then table.remove(g, 1) end
    while g[1] == '' do table.remove(g, 1) end
    return g
  end
  local lines = info_lines(view.name, view.info)
  local src = view.found[view.i]
  local sep = #lines > 0 and {'', '---'} or {}
  if src then
    vim.list_extend(lines, sep)
    vim.list_extend(lines, {'## ' .. src.label, ''})
    vim.list_extend(lines, src.lines)
    vim.list_extend(lines, {'', '*kaynak: ' .. src.credit .. '*'})
  elseif not sources.ready() then
    vim.list_extend(lines, sep)
    lines[#lines + 1] = 'Türkçe kaynaklar henüz indirilmedi, `:DoctrKur` ile bir kerelik indirilebilir.'
  elseif is_local(view.info) then
    vim.list_extend(lines, {'', '*Bu isim kendi kodunda tanımlı, yukarıdaki bilgi oradan geliyor.*'})
  else
    vim.list_extend(lines, sep)
    lines[#lines + 1] = 'Bu isim için Türkçe kaynak bulunamadı. İngilizce man sayfası `m`, kendi not `e` ile açılabilir.'
  end
  return lines
end

function M.man(name)
  for _, sec in ipairs({'2', '3', '3type', '7', ''}) do
    local cmd = sec == '' and {'man', '-w', name} or {'man', '-w', sec, name}
    if vim.system(cmd):wait().code == 0 then
      ui.close()
      vim.cmd('Man ' .. (sec ~= '' and (sec .. ' ') or '') .. name)
      return
    end
  end
  vim.notify('doctr: ' .. name .. ' için man sayfası yok', vim.log.levels.WARN)
end

function M.note(name)
  local path = sources.user_note_path(name)
  if vim.fn.filereadable(path) == 0 then
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    vim.fn.writefile({'# ' .. name, '', ''}, path)
  end
  ui.close()
  vim.cmd('split ' .. vim.fn.fnameescape(path))
end

local keys = {
  s = function()
    if not view.found or #view.found < 2 then return end
    view.guide = false
    view.i = view.i % #view.found + 1
    ui.update(render(), footer())
  end,
  m = function() M.man(view.name) end,
  e = function() M.note(view.name) end,
  ['?'] = function()
    view.guide = not view.guide
    ui.update(render(), footer(), view.guide and 'C imzası nasıl okunur' or view.name)
  end,
}

-- Bir isim için pencereyi açar. info: clangd bilgisi (yoksa nil).
function M.show(name, info)
  view = {name = name, info = info, i = 1, guide = false}
  view.found = sources.find(name, {width = M.config.width - 6})
  return ui.open(render(), {title = name, footer = footer(), keys = keys, max_width = M.config.width})
end

function M.guide()
  view = {name = 'rehber', found = {}, i = 1, guide = true}
  return ui.open(render(), {title = 'C imzası nasıl okunur', footer = footer(), keys = keys,
    max_width = M.config.width})
end

-- İmlecin altındaki isim.
function M.explain()
  local word = vim.fn.expand('<cword>')
  if word == '' then return end
  local buf = vim.api.nvim_get_current_buf()
  lsp.hover(buf, function(info)
    vim.schedule(function()
      if vim.api.nvim_get_current_buf() ~= buf then return end
      local name = (info and info.name and info.name:match('^[%w_:~]+$')) and info.name or word
      M.show(name:gsub('^.*::', ''), info)
    end)
  end)
end

-- K: pencere açıksa içine girer; C/C++ dışında eski davranış.
function M.key()
  if ui.is_open() and vim.api.nvim_get_current_win() ~= ui.win() then return ui.focus() end
  if vim.tbl_contains(M.config.filetypes, vim.bo.filetype) then return M.explain() end
  if #vim.lsp.get_clients({bufnr = 0, method = 'textDocument/hover'}) > 0 then return vim.lsp.buf.hover() end
  vim.cmd('normal! ' .. vim.v.count1 .. 'K')
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend('force', M.config, opts or {})
  local key = M.config.key
  if key then
    local desc = 'Türkçe açıklama (doctr)'
    vim.keymap.set('n', key, M.key, {desc = desc})
    -- Dil sunucuları K'yi tampona özel atar; ondan sonra yeniden ata.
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
end

return M
