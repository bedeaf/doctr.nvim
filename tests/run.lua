-- Testler: nvim --headless --clean -l tests/run.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
vim.opt.rtp:prepend(root)
vim.cmd.runtime('plugin/doctr.lua')
local fx = root .. '/tests/fixtures'

local passed, failed = 0, 0
local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    io.stdout:write('ok    ' .. name .. '\n')
  else
    failed = failed + 1
    io.stdout:write('FAIL  ' .. name .. '\n      ' .. tostring(err) .. '\n')
  end
end
local function eq(a, b, msg)
  if not vim.deep_equal(a, b) then
    error((msg or '') .. '\n      beklenen: ' .. vim.inspect(b) .. '\n      gelen:    ' .. vim.inspect(a), 2)
  end
end
local function has(lines, needle)
  local text = type(lines) == 'table' and table.concat(lines, '\n') or lines
  if not text:find(needle, 1, true) then error(('"%s" yok:\n%s'):format(needle, text), 2) end
end
local function read(path) return table.concat(vim.fn.readfile(path), '\n') end

-- Kaynak dizinlerini geçici klasöre yönlendir.
local tmp = vim.fn.tempname()
local build = require('doctr.build')
build.paths = function()
  return {data = tmp .. '/data', index = tmp .. '/data/glibc-tr.json', man = fx .. '/man-tr',
    pages = fx, cache = tmp .. '/cache'}
end

local ctype = require('doctr.ctype')

test('ctype: isim ve tür ayrılır', function()
  eq(ctype.split('const char * __file'), {type = 'const char *', name = 'file'})
  eq(ctype.split('size_t __nbytes (aka unsigned long)'), {type = 'size_t', name = 'nbytes'})
  eq(ctype.split('unsigned long'), {type = 'unsigned long'})
  eq(ctype.split('struct ifreq *'), {type = 'struct ifreq *'})
  eq(ctype.split('...'), {type = '...', variadic = true})
  eq(ctype.split('char name[16]'), {type = 'char', name = 'name', array = '16'})
end)

test('ctype: türlerin Türkçesi', function()
  has(ctype.meaning('const char *', 'param').text, 'metin, fonksiyon değiştirmez')
  has(ctype.meaning('const char *', 'param').pass, '"metin"')
  has(ctype.meaning('void *', 'param').text, 'fonksiyon oraya yazar')
  has(ctype.meaning('const void *', 'param').text, 'okunacak')
  has(ctype.meaning('struct ifreq *', 'param').text, '`ifreq` türündeki değişkenin adresi')
  has(ctype.meaning('ssize_t', 'return').text, '-1')
  has(ctype.meaning('void', 'return').text, 'döndürmez')
  has(ctype.meaning('char', 'param', '16').text, '16 karakterlik')
  has(ctype.meaning('const string &', 'param').text, 'kopyalanmaz')
  has(ctype.meaning('char **', 'param').text, 'argv')
end)

test('ctype: bildirim temizlenir ve bölünür', function()
  local d = ctype.clean('extern void *memset(void *__s, int __c, size_t __n) noexcept(true)')
  eq(d, 'void *memset(void *s, int c, size_t n)')
  local params, prefix = ctype.params('int open(const char *file, int oflag, ...)')
  eq(params, {'const char *file', 'int oflag', '...'})
  eq(prefix, 'int open')
  eq((ctype.params('int getpid(void)')), {})
end)

local lsp = require('doctr.lsp')

test('lsp: clangd hover ayrıştırılır', function()
  local i = lsp.parse(read(fx .. '/hover-read.md'))
  eq(i.kind, 'function')
  eq(i.name, 'read')
  eq(i.header, 'unistd.h')
  eq(i.ret, 'ssize_t (aka long)')
  eq(#i.params, 3)
  eq(i.decl, 'extern ssize_t read(int __fd, void *__buf, size_t __nbytes)')
  local m = lsp.parse('### macro `O_RDWR`\n\nprovided by `<fcntl.h>`\n\n---\nType: `int`\n\nValue = `2`\n\n---\n```cpp\n#define O_RDWR 02\n\n// Expands to\n02\n```')
  eq({m.kind, m.value, m.decl}, {'macro', '2', '#define O_RDWR 02'})
end)

local html = require('doctr.html')

test('html: tanımlar, açıklama ve bağlantılar çıkar', function()
  local h = read(fx .. '/glibc-ornek.html')
  local defs, title = html.definitions(h)
  eq(title, 'Örnek Sayfa')
  eq(#defs, 2)
  eq(defs[1].names, {'ornek_islev'})
  eq(defs[1].kind, 'işlev')
  eq(defs[1].synopsis[1], 'int ornek_islev(const char *isim, size_t boy)')
  has(defs[1].md, '`ornek_islev` işlevi *isim* & *boy* alır.')
  has(defs[1].md, '- `EINVAL`: Geçersiz değer.')
  has(defs[1].md, '- `EIO`: G/Ç hatası.')
  has(defs[1].md, '```c\nornek_islev ("a", 1);\nreturn 0;\n```')
  eq(defs[2].names, {'ORNEK_A', 'ORNEK_B'})
  eq(defs[2].md, {'İki makro birlikte anlatılır.'})
  eq(html.links(h), {'glibc-Diger.html', 'glibc-Diger.html'})
  eq(html.decode('&#305;&#x15F;&lt;&amp;'), 'ış<&')
end)

local sources = require('doctr.sources')

test('build: dizin yazılır, kaynaklar bulunur', function()
  local _, names = build.index(fx, build.paths().index)
  eq(names, 3)
  sources.reset()
  local found = sources.find('ORNEK_B')
  eq(#found, 1)
  eq(found[1].kind, 'glibc')
  has(found[1].lines, 'İki makro birlikte anlatılır.')
  eq(sources.find('yok_boyle_bir_sey'), {})
end)

local renderer = vim.fn.executable('mandoc') == 1 or vim.fn.executable('groff') == 1 or vim.fn.executable('man') == 1
test('sources: Türkçe man sayfası ve .so yönlendirmesi', function()
  if not renderer then return io.stdout:write('      (mandoc/groff/man yok, atlandı)\n') end
  local a = sources.find('ornek')[1]
  eq(a.kind, 'man')
  has(a.lines, '## İSİM')
  has(a.lines, 'hiçbir şey yapmaz')
  if table.concat(a.lines, '\n'):find('\b') then error('geri silme karakteri kalmış') end
  local b = sources.find('ornek2')[1]
  has(b.lines, 'hiçbir şey yapmaz')
end)

test('sources: doctr notları ve eş isimler', function()
  local n = sources.find('IFF_NO_PI')
  eq(n[#n].kind, 'note')
  has(n[#n].lines, 'IFF_NO_PI')
  has(sources.guide(), 'Neden `const char *file` yazıyor?')
end)

local doctr = require('doctr')
doctr.setup({})
local ui = require('doctr.ui')

test('ui: pencere açılır, imza Türkçe okunur', function()
  local info = lsp.parse(read(fx .. '/hover-open.md'))
  doctr.show('open', info)
  assert(ui.is_open(), 'pencere açılmadı')
  local lines = vim.api.nvim_buf_get_lines(ui.buf(), 0, -1, false)
  eq(vim.api.nvim_win_get_config(ui.win()).title[1][1], ' open ')
  eq(lines[1], 'fonksiyon · `#include <fcntl.h>`')
  has(lines, 'int open(const char *file, int oflag, ...)')
  has(lines, '`const char *file`  **file**: metin, fonksiyon değiştirmez')
  has(lines, '`"metin"` ya da char dizisi verilebilir')
  has(lines, 'isteğe bağlı ek değerler verilebilir')
  has(lines, '**Örnek kullanım**')
  has(lines, 'open("not.txt", O_RDONLY)')
  -- İkinci sütun her satırda aynı ekran sütununda başlamalı (ters tırnaklar gizlenince).
  local cols = {}
  for _, l in ipairs(lines) do
    local left, right = l:match('^`([^`]+)`(%s+)%S')
    if left then cols[#cols + 1] = vim.fn.strdisplaywidth(left) + #right end
    local indent = l:match('^(%s+)`"metin"`')
    if indent then cols[#cols + 1] = #indent end
  end
  assert(#cols >= 4, 'tablo satırı bulunamadı')
  for _, c in ipairs(cols) do eq(c, cols[1], 'sütunlar hizalı değil') end
  ui.close()
  assert(not ui.is_open(), 'pencere kapanmadı')
end)

test('ui: ? rehberi açar, s kaynak değiştirir', function()
  local data = build.paths().data .. '/notlar'
  vim.fn.mkdir(data, 'p')
  vim.fn.writefile({'# ORNEK_A', '', 'benim notum'}, data .. '/ORNEK_A.md')
  doctr.show('ORNEK_A', nil)
  local buf = ui.buf()
  local function text() return vim.api.nvim_buf_get_lines(ui.buf(), 0, -1, false) end
  has(text(), 'benim notum')
  has(vim.api.nvim_win_get_config(ui.win())[ 'footer'][1][1], '1/2')
  ui.focus()
  vim.api.nvim_feedkeys('s', 'x', false)
  has(text(), 'İki makro birlikte anlatılır.')
  vim.api.nvim_feedkeys('?', 'x', false)
  has(text(), 'Neden `const char *file` yazıyor?')
  eq(vim.api.nvim_win_get_config(ui.win()).title[1][1], ' C imzası nasıl okunur ')
  vim.api.nvim_feedkeys('q', 'x', false)
  assert(not vim.api.nvim_buf_is_valid(buf) or not ui.is_open(), 'q kapatmadı')
end)

test('ui: kaynak yoksa yol gösterir', function()
  doctr.show('hic_yok', nil)
  has(vim.api.nvim_buf_get_lines(ui.buf(), 0, -1, false), 'Türkçe kaynak bulunamadı')
  ui.close()
end)

test('K: C dışındaki dosyalarda eski davranış korunur', function()
  vim.cmd('enew')
  vim.bo.filetype = 'lua'
  local called = false
  local orig = vim.cmd
  vim.cmd = setmetatable({}, {__call = function(_, c) if c:find('K$') then called = true end end})
  doctr.key()
  vim.cmd = orig
  assert(called, 'normal! K çağrılmadı')
  assert(not ui.is_open(), 'Lua dosyasında doctr açılmamalı')
end)

test('örnekler derlenir', function()
  if vim.fn.executable('g++') == 0 then return io.stdout:write('      (g++ yok, atlandı)\n') end
  local files = vim.fn.glob(root .. '/notes/ornek/*.cpp', false, true)
  assert(#files >= 10, 'örnek dosyası az')
  for _, f in ipairs(files) do
    local r = vim.system({'g++', '-std=c++17', '-Wall', '-Wextra', '-Werror', '-fsyntax-only', f}, {text = true}):wait()
    if r.code ~= 0 then error(f .. '\n' .. r.stderr) end
  end
  eq(sources.example('ntohs'), sources.example('htons'))
end)

test('komutlar setup olmadan da var', function()
  for _, c in ipairs({'Doctr', 'DoctrKur', 'DoctrRehber', 'DoctrNot'}) do
    assert(vim.fn.exists(':' .. c) == 2, c .. ' yok')
  end
end)

vim.fn.delete(tmp, 'rf')
io.stdout:write(('\n%d geçti, %d kaldı\n'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
