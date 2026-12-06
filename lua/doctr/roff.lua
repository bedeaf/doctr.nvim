-- Türkçe man sayfalarını (roff) Markdown satırlarına çevirir.
-- Yalnızca TLBP sayfalarında geçen komutlar tanınır, diğerleri atlanır.
-- Böylece mandoc, groff ya da man kurulu olmasa da sayfa okunabilir.
local M = {}

local glyphs = {bu = '•', em = '—', en = '–', aq = "'", dq = '"', lq = '“', rq = '”', mu = '×',
  co = '©', ['<='] = '≤', ['>='] = '≥', ['->'] = '→'}

-- \fB kalın yazı `kod`, \fI eğik yazı *eğik* olur. \fR ve \fP yazıyı düze döndürür.
local function fonts(s)
  local cur
  s = s:gsub('\\f([BIRP])', function(f)
    local out = cur and ('\2' .. cur) or ''
    cur = (f == 'B' or f == 'I') and f or nil
    return out .. (cur and ('\1' .. cur) or '')
  end)
  if cur then s = s .. '\2' .. cur end
  return (s:gsub('\1(%a)(.-)\2%1', function(f, t)
    if not t:match('%S') then return t end
    return f == 'B' and ('`' .. t .. '`') or ('*' .. t .. '*')
  end))
end

-- Satır içindeki kaçış dizileri. code doğruysa yazı tipi işaretleri atılır.
local function inline(s, code)
  s = s:gsub('\\\\', '\0')
  s = s:gsub('\\".*$', '')
  s = s:gsub('\\%((..)', function(g) return glyphs[g] or '' end)
  s = s:gsub('\\%[([^%]]+)%]', function(g) return glyphs[g] or '' end)
  s = s:gsub('\\[&|^%%]', ''):gsub('\\%-', '-'):gsub('\\e', '\\'):gsub('\\[ ~]', ' ')
  s = code and s:gsub('\\f[BIRP]', '') or fonts(s)
  return (s:gsub('%z', '\\'))
end

local function unquote(s)
  return (vim.trim(s or ''):gsub('^"(.*)"$', '%1'))
end

-- .TS ile .TE arasını Markdown tablosuna çevirir. T{ ... T} çok satırlı hücredir.
local function tbl(lines)
  local tab, i = '\t', 1
  if lines[1] and lines[1]:match(';%s*$') then
    tab = lines[1]:match('tab%((.)%)') or tab
    i = 2
  end
  while lines[i] and not lines[i]:match('%.%s*$') do i = i + 1 end
  local body = table.concat(vim.list_slice(lines, i + 1), '\n')
  body = body:gsub('T{\n(.-)T}', function(c) return (c:gsub('\n', ' ')) end)
  local out = {}
  for row in body:gmatch('[^\n]+') do
    if not row:match('^[_=]$') and not row:match('^%.') then
      local cells = vim.split(row, tab, {plain = true})
      for k, c in ipairs(cells) do cells[k] = vim.trim(inline(c, #out == 0)):gsub('|', '\\|') end
      out[#out + 1] = '| ' .. table.concat(cells, ' | ') .. ' |'
      if #out == 1 then out[2] = '|' .. ('---|'):rep(#cells) end
    end
  end
  return out
end

function M.markdown(text)
  local out = {}
  local para        -- yazılmakta olan paragraf (tek satır, pencere kaydırır)
  local mode = 'text' -- text | code (.nf) | synopsis (BİLDİRİM bölümü)
  local tag = false -- .TP: sıradaki satır maddenin etiketi
  local nofill = false
  local skip, table_lines

  local function flush()
    if para then out[#out + 1] = (para:gsub('%s+$', '')) end
    para = nil
  end
  local function blank()
    flush()
    if #out > 0 and out[#out] ~= '' then out[#out + 1] = '' end
  end
  local function close_code()
    flush()
    while out[#out] == '' do out[#out] = nil end
    out[#out + 1] = '```'
  end
  local function add(s)
    if tag then
      para, tag = '- ' .. s .. ':', false
    else
      para = para and (para .. ' ' .. s) or s
    end
  end

  for line in (text .. '\n'):gmatch('([^\n]*)\n') do
    local req, args = line:match('^[.\']%s*(%S*)%s*(.*)$')
    if skip then
      if line:match('^%.%.') then skip = false end
    elseif table_lines then
      if req == 'TE' then
        blank()
        vim.list_extend(out, tbl(table_lines))
        out[#out + 1] = ''
        table_lines = nil
      else
        table_lines[#table_lines + 1] = line
      end
    elseif req == 'ig' then
      skip = true
    elseif req == 'SH' or req == 'SS' then
      if mode ~= 'text' then close_code() end
      mode, tag, nofill = 'text', false, false
      local title = unquote(inline(args, true))
      blank()
      out[#out + 1] = (req == 'SH' and '## ' or '### ') .. title
      out[#out + 1] = ''
      if req == 'SH' and (title == 'BİLDİRİM' or title == 'SYNOPSIS') then
        mode = 'synopsis'
        out[#out + 1] = '```c'
      end
    elseif mode == 'synopsis' then
      if req == 'IP' then
        flush()
        para = inline(unquote(args:match('^(".-")') or args:match('^(%S+)')), true)
      elseif req == 'nf' or req == 'fi' then
        flush()
        nofill = req == 'nf'
      elseif req == 'sp' or req == 'PP' then
        flush()
        if out[#out] ~= '```c' and out[#out] ~= '' then out[#out + 1] = '' end
      elseif not req then
        if nofill then
          flush()
          out[#out + 1] = inline(line, true)
        else
          para = (para or '') .. inline(line, true)
        end
      end
    elseif mode == 'code' then
      if req == 'fi' then
        close_code()
        out[#out + 1] = ''
        mode = 'text'
      elseif req == 'sp' then
        out[#out + 1] = ''
      elseif not req then
        out[#out + 1] = inline(line, true)
      end
    elseif req == 'nf' then
      blank()
      out[#out + 1] = '```c'
      mode = 'code'
    elseif req == 'TS' then
      flush()
      table_lines = {}
    elseif req == 'PP' or req == 'P' or req == 'LP' or req == 'sp' then
      blank()
      tag = false
    elseif req == 'br' then
      flush()
    elseif req == 'TP' then
      blank()
      tag = true
    elseif req == 'IP' then
      blank()
      local t = inline(unquote(args:match('^(".-")') or args:match('^(%S+)')))
      para = (t == '' or t == '•') and '-' or ('- ' .. t .. ':')
    elseif req == 'B' or req == 'I' then
      local t = unquote(inline(args, true))
      add(req == 'B' and ('`' .. t .. '`') or ('*' .. t .. '*'))
    elseif not req then
      if line:match('^%s*$') then blank() else add(inline(line)) end
    end
  end
  if mode ~= 'text' then close_code() end
  flush()
  while out[1] == '' do table.remove(out, 1) end
  while out[#out] == '' do out[#out] = nil end
  return out
end

return M
