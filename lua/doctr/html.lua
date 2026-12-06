-- Türkçe GNU C Kütüphanesi Kılavuzu sayfalarını (DocBook HTML) Markdown'a çevirir.
local M = {}

local named = {lt = '<', gt = '>', amp = '&', quot = '"', apos = "'", nbsp = ' ',
  laquo = '«', raquo = '»', ldquo = '“', rdquo = '”', lsquo = '‘', rsquo = '’',
  mdash = '—', ndash = '–', hellip = '…', copy = '©', reg = '®', trade = '™'}

local function utf8char(n)
  if n < 0x80 then return string.char(n) end
  if n < 0x800 then return string.char(0xC0 + math.floor(n / 0x40), 0x80 + n % 0x40) end
  if n < 0x10000 then
    return string.char(0xE0 + math.floor(n / 0x1000), 0x80 + math.floor(n / 0x40) % 0x40, 0x80 + n % 0x40)
  end
  return string.char(0xF0 + math.floor(n / 0x40000), 0x80 + math.floor(n / 0x1000) % 0x40,
    0x80 + math.floor(n / 0x40) % 0x40, 0x80 + n % 0x40)
end

function M.decode(s)
  s = s:gsub('&#[xX](%x+);', function(h) return utf8char(tonumber(h, 16)) end)
  s = s:gsub('&#(%d+);', function(d) return utf8char(tonumber(d)) end)
  return (s:gsub('&(%a+);', function(n) return named[n] or ('&' .. n .. ';') end))
end

function M.text(s)
  return M.decode(s:gsub('<[^>]+>', ''))
end

local function inline(h)
  h = h:gsub('<a class="indexterm"[^>]*></a>', '')
  h = h:gsub('<b><tt>(.-)</tt></b>', '`%1`'):gsub('<tt><b>(.-)</b></tt>', '`%1`')
  h = h:gsub('<i><tt>(.-)</tt></i>', '*%1*'):gsub('<tt><i>(.-)</i></tt>', '*%1*')
  h = h:gsub('<tt>(.-)</tt>', '`%1`'):gsub('<code[^>]*>(.-)</code>', '`%1`')
  h = h:gsub('<i>(.-)</i>', '*%1*'):gsub('<em[^>]*>(.-)</em>', '*%1*')
  h = h:gsub('<b>(.-)</b>', '**%1**'):gsub('<strong[^>]*>(.-)</strong>', '**%1**')
  h = h:gsub('<[^>]+>', '')
  return M.decode(h)
end

-- Bir tanımın açıklama HTML'ini Markdown satırlarına çevirir.
function M.markdown(h)
  local codes = {}
  h = h:gsub('<pre[^>]*>(.-)</pre>', function(c)
    codes[#codes + 1] = M.text(c)
    return '\n\n\1' .. #codes .. '\1\n\n'
  end)
  h = h:gsub('%s+', ' ')
  h = h:gsub('<dt[^>]*>(.-)</dt>', function(t) return '\n- ' .. vim.trim(inline(t)) .. ':' end)
  h = h:gsub('<dd class="varlist">(.-)</dd>', function(t)
    return ' ' .. vim.trim(inline(t:gsub('<div class="para">', ' ')))
  end)
  h = h:gsub('<li[^>]*>', '\n- ')
  h = h:gsub('<div class="para">', '\n\n'):gsub('<p>', '\n\n'):gsub('<br%s*/?>', '\n')
  h = h:gsub('</div>', '\n'):gsub('</p>', '\n')
  h = inline(h)
  local out, blank = {}, true
  for line in (h .. '\n'):gmatch('([^\n]*)\n') do
    line = vim.trim(line)
    local id = line:match('^\1(%d+)\1$')
    if id then
      if not blank then out[#out + 1] = '' end
      out[#out + 1] = '```c'
      for code in (codes[tonumber(id)] .. '\n'):gmatch('([^\n]*)\n') do out[#out + 1] = code end
      while out[#out] == '' do out[#out] = nil end
      out[#out + 1] = '```'
      out[#out + 1] = ''
      blank = true
    elseif line == '' then
      if not blank then out[#out + 1] = '' end
      blank = true
    else
      out[#out + 1] = line
      blank = false
    end
  end
  while out[#out] == '' do out[#out] = nil end
  return out
end

-- <dl> ... </dl> bloğunu iç içe olanları sayarak bulur.
local function balanced_dl(h, from)
  local depth, pos = 0, from
  while true do
    local s, e, close = h:find('<(/?)dl[%s>]', pos)
    if not s then return nil end
    if close == '/' then
      depth = depth - 1
      if depth == 0 then
        local stop = h:find('>', e, true)
        return h:sub(from, stop), stop
      end
    else
      depth = depth + 1
    end
    pos = e + 1
  end
end

-- Sayfadaki tüm tanımları çıkarır: {names, kind, synopsis, md}.
function M.definitions(h)
  local defs, pos, group = {}, 1, nil
  local title = M.text(h:match('<title>(.-)</title>') or '')
  while true do
    local s, e = h:find('<div class="tablo">', pos, true)
    if not s then break end
    local ks, ke, kind = h:find('<div class="sagsutun">(.-)</div>%s*</div>%s*</div>', e + 1)
    if not ks then break end
    local left = h:sub(e + 1, ks - 1)
    local name = left:match('<b><tt>([%w_]+)</tt></b>') or left:match('<tt><b>([%w_]+)</b></tt>')
    if not name then
      local before = h:sub(math.max(1, s - 600), s)
      for n in before:gmatch('name="glibc%-([%w_]+)"') do name = n end
    end
    local synopsis = vim.trim((M.text(left):gsub('%s+', ' ')))
    group = group or {names = {}, kind = vim.trim(M.text(kind)), synopsis = {}, title = title}
    if name then group.names[#group.names + 1] = name end
    group.synopsis[#group.synopsis + 1] = synopsis
    pos = ke + 1
    local next_tablo = h:find('<div class="tablo">', pos, true)
    local next_dl = h:find('<dl[%s>]', pos)
    local between = next_tablo and h:sub(pos, next_tablo - 1) or ''
    local only_anchors = next_tablo and (not next_dl or next_tablo < next_dl)
      and vim.trim((between:gsub('<a [^>]*></a>', ''))) == ''
    if not only_anchors then
      group.md = {}
      if next_dl and (not next_tablo or next_dl < next_tablo) then
        local block, stop = balanced_dl(h, next_dl)
        if block then
          group.md = M.markdown(block)
          pos = stop + 1
        end
      end
      if #group.names > 0 then defs[#defs + 1] = group end
      group = nil
    end
  end
  return defs, title
end

function M.links(h)
  local out = {}
  for href in h:gmatch('href="(glibc%-[^"#/]+%.html)') do out[#out + 1] = href end
  return out
end

return M
