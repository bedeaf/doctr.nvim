-- Bir isim için Türkçe metinleri bulur.
-- Sıra: kendi notun > Türkçe man sayfası > Türkçe glibc kılavuzu > doctr notu.
-- İsmin kendisi için metin yoksa aliases tablosundaki eşine bakılır.
local M = {}

M.root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':h:h:h')  -- eklentinin klasörü
M.dir = vim.fn.stdpath('data') .. '/doctr'  -- :DoctrKur'un indirdikleri ve kendi notların

-- Aynı metni paylaşan isimler.
M.aliases = {
  IFF_TUN = 'IFF_TAP', IFF_NO_PI = 'IFF_TAP', IFF_MULTI_QUEUE = 'IFF_TAP',
  recvfrom = 'recv', recvmsg = 'recv', sendto = 'send', sendmsg = 'send',
  ntohs = 'htons', htonl = 'htons', ntohl = 'htons',
  O_RDONLY = 'O_RDWR', O_WRONLY = 'O_RDWR', O_CREAT = 'O_RDWR', O_TRUNC = 'O_RDWR', O_APPEND = 'O_RDWR',
}

local credits = {
  user = 'kendi notun · e ile düzenlenebilir',
  man = 'TLBP manpages-tr (GPL-2.0) · github.com/TLBP/manpages-tr',
  glibc = 'GNU C Kütüphanesi Başvuru Kılavuzu · Türkçe çeviri: Nilgün Belma Bugüner, Yaşar Dereli (GFDL 1.2)',
  note = 'doctr notu · bu isim için Türkçe kaynak bulunamadığından eklentiyle gelir',
}

function M.file() return M.dir .. '/doctr.json' end
function M.note_path(name) return M.dir .. '/notlar/' .. name .. '.md' end
function M.ready() return vim.uv.fs_stat(M.file()) ~= nil end

local function read_lines(path)
  if vim.fn.filereadable(path) == 0 then return nil end
  return vim.fn.readfile(path)
end

-- doctr.json: {man = {isim = satırlar}, glibc = {isim = satırlar}}. İlk aramada bir kez okunur.
local data
function M.reset() data = nil end
local function load()
  if not data then
    local lines = read_lines(M.file())
    local ok, decoded = pcall(vim.json.decode, table.concat(lines or {}, '\n'))
    data = ok and type(decoded) == 'table' and decoded or {}
  end
  return data
end

-- '# başlık' satırını atar; pencerenin başlığında isim zaten yazıyor.
local function without_heading(lines)
  if lines and lines[1] and lines[1]:match('^# ') then
    lines = vim.list_slice(lines, 2)
    while lines[1] == '' do table.remove(lines, 1) end
  end
  return lines
end

-- get(isim) bir şey döndürmezse eşine bakar.
local function either(name, get)
  return get(name) or (M.aliases[name] and get(M.aliases[name]))
end

function M.find(name)
  local found = {}
  local function add(kind, label, lines)
    if lines then found[#found + 1] = {kind = kind, label = label, credit = credits[kind], lines = lines} end
  end
  local d = load()
  add('user', 'Kendi notun', without_heading(read_lines(M.note_path(name))))
  add('man', 'Türkçe man sayfası', either(name, function(n) return d.man and d.man[n] end))
  add('glibc', 'GNU C Kütüphanesi Kılavuzu (Türkçe)', d.glibc and d.glibc[name])
  add('note', 'doctr notu', without_heading(either(name, function(n)
    return read_lines(M.root .. '/notes/' .. n .. '.md')
  end)))
  return found
end

function M.example(name)
  return either(name, function(n) return read_lines(M.root .. '/examples/' .. n .. '.cpp') end)
end

function M.guide()
  return without_heading(read_lines(M.root .. '/notes/rehber.md')) or {'Rehber bulunamadı.'}
end

return M
