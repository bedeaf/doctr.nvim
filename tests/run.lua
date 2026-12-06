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

-- İndirilen kaynaklar ve notlar geçici klasöre yazılsın.
local tmp = vim.fn.tempname()
local lookup = require('doctr.lookup')
lookup.dir = tmp

local types = require('doctr.types')

test('types: isim ve tür ayrılır', function()
  eq(types.split('const char * __file'), {type = 'const char *', name = 'file'})
  eq(types.split('size_t __nbytes (aka unsigned long)'), {type = 'size_t', name = 'nbytes'})
  eq(types.split('unsigned long'), {type = 'unsigned long'})
  eq(types.split('struct ifreq *'), {type = 'struct ifreq *'})
  eq(types.split('...'), {type = '...', variadic = true})
  eq(types.split('char name[16]'), {type = 'char', name = 'name', array = '16'})
end)

test('types: türlerin Türkçesi', function()
  has(types.meaning('const char *', 'param').text, 'metin, fonksiyon değiştirmez')
  has(types.meaning('const char *', 'param').pass, '"metin"')
  has(types.meaning('void *', 'param').text, 'fonksiyon oraya yazar')
  has(types.meaning('const void *', 'param').text, 'okunacak')
  has(types.meaning('struct ifreq *', 'param').text, '`ifreq` türündeki değişkenin adresi')
  has(types.meaning('ssize_t', 'return').text, '-1')
  has(types.meaning('void', 'return').text, 'döndürmez')
  has(types.meaning('char', 'param', '16').text, '16 karakterlik')
  has(types.meaning('const string &', 'param').text, 'kopyalanmaz')
  has(types.meaning('char **', 'param').text, 'argv')
end)

test('types: bildirim temizlenir ve bölünür', function()
  local d = types.clean('extern void *memset(void *__s, int __c, size_t __n) noexcept(true)')
  eq(d, 'void *memset(void *s, int c, size_t n)')
  local params, prefix = types.params('int open(const char *file, int oflag, ...)')
  eq(params, {'const char *file', 'int oflag', '...'})
  eq(prefix, 'int open')
  eq((types.params('int getpid(void)')), {})
end)

local clangd = require('doctr.clangd')

test('clangd: clangd hover ayrıştırılır', function()
  local i = clangd.parse(read(fx .. '/hover-read.md'))
  eq(i.kind, 'function')
  eq(i.name, 'read')
  eq(i.header, 'unistd.h')
  eq(i.ret, 'ssize_t (aka long)')
  eq(#i.params, 3)
  eq(i.decl, 'extern ssize_t read(int __fd, void *__buf, size_t __nbytes)')
  local m = clangd.parse('### macro `O_RDWR`\n\nprovided by `<fcntl.h>`\n\n---\nType: `int`\n\nValue = `2`\n\n---\n```cpp\n#define O_RDWR 02\n\n// Expands to\n02\n```')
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

local roff = require('doctr.roff')

test('roff: man sayfası Markdown olur', function()
  local md = roff.markdown(read(fx .. '/ornek.2'))
  eq(md[1], '## İSİM')
  has(md, 'ornek - deneme sayfası')
  has(md, '```c\n#include <ornek.h>\n\nint ornek(int fd, void *buf);\n```')
  has(md, '`ornek`() çağrısı hiçbir şey yapmaz, *fd* değeri yok sayılır.')
  has(md, '- `EINVAL`: Geçersiz değer — ör. -1.')
  has(md, '```c\nornek(1, buf);\n```')
  has(md, '| İsim | Anlamı |\n|---|---|\n| `A` | birinci \\| iki |\n| B |  |')
  local all = table.concat(md, '\n')
  assert(not all:find('Lisans'), '.ig bloğu atlanmadı')
  assert(not all:find('\\f'), 'yazı tipi kaçışı kalmış')
end)

local install = require('doctr.install')

test('install: kaynaklar tek dosyaya yazılır ve bulunur', function()
  install.man_pages = {ornek = 'ornek.2'}
  local data = {man = install.man_index(fx), glibc = install.glibc_index(fx)}
  eq(vim.tbl_count(data.glibc), 3)
  vim.fn.mkdir(lookup.dir, 'p')
  vim.fn.writefile({vim.json.encode(data)}, lookup.file())
  lookup.reset()
  assert(lookup.ready(), 'doctr.json okunmadı')
  local b = lookup.find('ORNEK_B')
  eq(#b, 1)
  eq(b[1].kind, 'glibc')
  has(b[1].lines, 'İki makro birlikte anlatılır.')
  has(lookup.find('ornek_islev')[1].lines, '```c\nint ornek_islev(const char *isim, size_t boy)\n```')
  local o = lookup.find('ornek')
  eq(o[1].kind, 'man')
  has(o[1].lines, 'hiçbir şey yapmaz')
  eq(lookup.find('yok_boyle_bir_sey'), {})
end)

test('lookup: doctr notları ve eş isimler', function()
  local n = lookup.find('IFF_NO_PI')
  eq(n[#n].kind, 'note')
  has(n[#n].lines, 'IFF_NO_PI')
  assert(not n[#n].lines[1]:match('^# '), 'başlık atılmadı')
  lookup.aliases.ornek2 = 'ornek'
  eq(lookup.find('ornek2')[1].kind, 'man')
  has(lookup.guide(), 'Neden `const char *file` yazıyor?')
end)

local doctr = require('doctr')
doctr.setup({})
local ui = require('doctr.window')

test('ui: pencere açılır, imza Türkçe okunur', function()
  local info = clangd.parse(read(fx .. '/hover-open.md'))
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
  vim.fn.mkdir(vim.fs.dirname(lookup.note_path('ORNEK_A')), 'p')
  vim.fn.writefile({'# ORNEK_A', '', 'benim notum'}, lookup.note_path('ORNEK_A'))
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
  local files = vim.fn.glob(root .. '/examples/*.cpp', false, true)
  assert(#files >= 10, 'örnek dosyası az')
  for _, f in ipairs(files) do
    local r = vim.system({'g++', '-std=c++17', '-Wall', '-Wextra', '-Werror', '-fsyntax-only', f}, {text = true}):wait()
    if r.code ~= 0 then error(f .. '\n' .. r.stderr) end
  end
  eq(lookup.example('ntohs'), lookup.example('htons'))
  has(lookup.example('recvfrom'), 'recvfrom(s, buf')
end)

test('komutlar setup olmadan da var', function()
  for _, c in ipairs({'Doctr', 'DoctrKur', 'DoctrRehber', 'DoctrNot'}) do
    assert(vim.fn.exists(':' .. c) == 2, c .. ' yok')
  end
end)

vim.fn.delete(tmp, 'rf')
io.stdout:write(('\n%d geçti, %d kaldı\n'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
