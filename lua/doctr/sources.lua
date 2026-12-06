-- Bir isim için Türkçe kaynakları bulur.
-- Sıra: senin notun > Türkçe man sayfası (TLBP) > Türkçe glibc kılavuzu > doctr notu.
local M = {}

local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':h:h:h')
M.root = root

-- Aynı notu paylaşan isimler.
M.aliases = {
  IFF_TUN = 'IFF_TAP',
  IFF_NO_PI = 'IFF_TAP',
  IFF_MULTI_QUEUE = 'IFF_TAP',
}

-- Aynı örneği paylaşan isimler.
M.example_aliases = {
  ntohs = 'htons', htonl = 'htons', ntohl = 'htons',
  O_RDONLY = 'O_RDWR', O_WRONLY = 'O_RDWR', O_CREAT = 'O_RDWR', O_TRUNC = 'O_RDWR', O_APPEND = 'O_RDWR',
}

M.credits = {
  user = 'kendi notun · e ile düzenlenebilir',
  man = 'Türkçe man sayfası · TLBP manpages-tr (github.com/TLBP/manpages-tr)',
  glibc = 'GNU C Kütüphanesi Başvuru Kılavuzu · Türkçe çeviri: Nilgün Belma Bugüner, Yaşar Dereli (GFDL 1.2)',
  note = 'doctr notu · bu isim için Türkçe kaynak yok, kısa not eklentiyle gelir',
}

local index

function M.reset() index = nil end

local function paths() return require('doctr.build').paths() end

local function read_lines(path)
  if vim.fn.filereadable(path) == 0 then return nil end
  return vim.fn.readfile(path)
end

function M.ready()
  local p = paths()
  return vim.fn.filereadable(p.index) == 1 or vim.fn.isdirectory(p.man .. '/man2') == 1
end

local function load_index()
  if index then return index end
  local text = read_lines(paths().index)
  if not text then
    index = {}
    return index
  end
  local ok, data = pcall(vim.json.decode, table.concat(text, '\n'))
  index = ok and data or {}
  return index
end

function M.user_note_path(name)
  return paths().data .. '/notlar/' .. name .. '.md'
end

local function strip_heading(lines)
  local out = vim.deepcopy(lines)
  if out[1] and out[1]:match('^#%s') then
    table.remove(out, 1)
    while out[1] == '' do table.remove(out, 1) end
  end
  return out
end

-- man kaynağını düz metne çevirir (mandoc, groff ya da man -l).
local function render_man(path, width)
  local text = read_lines(path)
  if not text then return nil end
  for _, l in ipairs(text) do
    local target = l:match('^%.so%s+(%S+)')
    if target then
      target = target:gsub('%.gz$', '')
      local dir = target:find('/') and paths().man or vim.fs.dirname(path)
      return render_man(dir .. '/' .. target, width)
    end
  end
  local cmds = {
    {'mandoc', '-T', 'utf8', '-O', 'width=' .. width, path},
    {'groff', '-man', '-T', 'utf8', '-rLL=' .. width .. 'n', '-P', '-c', path},
    {'man', '-l', path},
  }
  for _, cmd in ipairs(cmds) do
    if vim.fn.executable(cmd[1]) == 1 then
      local r = vim.system(cmd, {text = true, env = {MANWIDTH = tostring(width), MANPAGER = 'cat'}}):wait()
      if r.code == 0 and r.stdout ~= '' then
        -- Kalın/altı çizili yazı "harf\bharf" biçimindedir; harf çok baytlı olabilir.
        local out = r.stdout:gsub('[%z\1-\127\194-\244][\128-\191]*\b', ''):gsub('\27%[[%d;]*m', '')
        return vim.split(out, '\n', {plain = true})
      end
    end
  end
  return nil
end

-- man çıktısını float'a uygun hale getirir: başlıklar '##', 7 boşluk girinti gider.
local function man_markdown(lines)
  local out = {}
  for i, l in ipairs(lines) do
    local first_or_last = (i == 1) or (i >= #lines - 1 and l:match('%S') and not l:match('^%s'))
    if not first_or_last then
      if l:match('^%S') then
        if out[#out] ~= '' then out[#out + 1] = '' end
        out[#out + 1] = '## ' .. vim.trim(l)
      else
        local line = l:gsub('^       ', '')
        if not (line:match('^%s*$') and out[#out] == '') then
          out[#out + 1] = line:match('^%s*$') and '' or line
        end
      end
    end
  end
  while out[1] == '' do table.remove(out, 1) end
  while out[#out] == '' or (out[#out] and out[#out]:match('^%s*$')) do out[#out] = nil end
  return out
end

local function man_source(name, width)
  local p = paths()
  for _, sec in ipairs({'2', '3'}) do
    local path = ('%s/man%s/%s.%s'):format(p.man, sec, name, sec)
    if vim.fn.filereadable(path) == 1 then
      local lines = render_man(path, width)
      if lines then
        return {kind = 'man', label = ('Türkçe man sayfası: %s(%s)'):format(name, sec),
          credit = M.credits.man, lines = man_markdown(lines)}
      end
    end
  end
end

local function glibc_source(name)
  local list = load_index()[name]
  if not list then return nil end
  local lines = {}
  for i, e in ipairs(list) do
    if i > 1 then vim.list_extend(lines, {'', '---', ''}) end
    lines[#lines + 1] = ('*%s · %s*'):format(e.kind or '', e.title or '')
    lines[#lines + 1] = '```c'
    vim.list_extend(lines, e.synopsis or {})
    lines[#lines + 1] = '```'
    lines[#lines + 1] = ''
    vim.list_extend(lines, e.md or {})
  end
  return {kind = 'glibc', label = 'GNU C Kütüphanesi Kılavuzu (Türkçe)', credit = M.credits.glibc, lines = lines}
end

function M.find(name, opts)
  opts = opts or {}
  local found = {}
  local user = read_lines(M.user_note_path(name))
  if user then
    found[#found + 1] = {kind = 'user', label = 'Kendi notun', credit = M.credits.user, lines = strip_heading(user)}
  end
  local man = man_source(name, opts.width or 76)
  if man then found[#found + 1] = man end
  local glibc = glibc_source(name)
  if glibc then found[#found + 1] = glibc end
  local note_name = M.aliases[name] or name
  local note = read_lines(root .. '/notes/' .. note_name .. '.md')
  if note then
    found[#found + 1] = {kind = 'note', label = 'doctr notu', credit = M.credits.note, lines = strip_heading(note)}
  end
  return found
end

function M.example(name)
  return read_lines(root .. '/notes/ornek/' .. (M.example_aliases[name] or name) .. '.cpp')
end

function M.guide()
  return read_lines(root .. '/notes/rehber.md') or {'# Rehber bulunamadı'}
end

return M
