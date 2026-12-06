-- :DoctrKur — Türkçe kaynakları bir kez indirir, Markdown'a çevirir ve tek dosyaya yazar.
-- Yalnızca curl gerekir. Kaynaklar eklentiyle dağıtılmaz, kullanıcının makinesine iner.
--   man:     TLBP manpages-tr içinden Türkçe man sayfaları (soket çağrıları)
--   kılavuz: GNU C Kütüphanesi Başvuru Kılavuzu'nun Türkçe çevirisi (yaklaşık 665 sayfa)
-- İndirilen ham sayfalar önbellekte durur, iş bitince silinir. Geriye doctr.json kalır.
local html = require('doctr.html')
local lookup = require('doctr.lookup')
local roff = require('doctr.roff')

local M = {}

M.man_url = 'https://raw.githubusercontent.com/TLBP/manpages-tr/main/source/'
M.glibc_url = 'https://belgeler.sourceforge.io/glibc/'

-- TLBP'de çevirisi tam olan sayfalar. recvfrom, sendto gibi eşleri lookup.aliases'ta.
M.man_pages = {
  bind = 'man2/bind.2', connect = 'man2/connect.2', listen = 'man2/listen.2',
  recv = 'man2/recv.2', send = 'man2/send.2', shutdown = 'man2/shutdown.2',
  socket = 'man2/socket.2', kill = 'man2/kill.2', system = 'man3/system.3',
}

local function say(msg, level)
  vim.notify('doctr: ' .. msg, level or vim.log.levels.INFO)
end

local function read(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local s = f:read('*a')
  f:close()
  return s
end

-- Önbellekteki dosya adı: 'man2/bind.2' -> 'man2-bind.2'
local function cached(dir, page) return dir .. '/' .. page:gsub('/', '-') end

local function curl(url, out, cb)
  vim.system({'curl', '-sSfL', '--retry', '4', '--max-time', '60', '-A', 'doctr.nvim', '-o', out, url}, {},
    vim.schedule_wrap(function(r) cb(r.code == 0) end))
end

-- Sayfaları aynı anda 2 tane indirir; site çok istek gelince bir süre cevap vermiyor (429).
-- Önbellekte olan yeniden inmez. links(dosya) yeni sayfa adları döndürebilir, onlar da sıraya girer.
-- İnmeyenler 20 saniye sonra bir kez daha denenir. done(inmeyenler) en sonda bir kez çağrılır.
local function download(base, dir, pages, links, done)
  vim.fn.mkdir(dir, 'p')
  local queue, seen, running, failed, retried, count = {}, {}, 0, {}, false, 0
  local function add(page)
    if not seen[page] then
      seen[page] = true
      queue[#queue + 1] = page
    end
  end
  for _, p in ipairs(pages) do add(p) end
  local pump
  local function finished(page, ok)
    running = running - 1
    local file = cached(dir, page)
    if ok then
      for _, p in ipairs(links and links(read(file) or '') or {}) do add(p) end
      count = count + 1
      if count % 100 == 0 then say(('%d sayfa indi'):format(count)) end
    else
      os.remove(file)
      failed[#failed + 1] = page
    end
    pump()
  end
  pump = function()
    while running < 2 and #queue > 0 do
      local page = table.remove(queue, 1)
      local file = cached(dir, page)
      running = running + 1
      if vim.uv.fs_stat(file) then
        vim.schedule(function() finished(page, true) end)
      else
        curl(base .. page, file, function(ok) finished(page, ok) end)
      end
    end
    if running == 0 and #queue == 0 then
      if #failed > 0 and not retried then
        retried, queue, failed = true, failed, {}
        return vim.defer_fn(pump, 20000)
      end
      done(failed)
    end
  end
  pump()
end

-- Kılavuz sayfalarından isim -> satırlar tablosu. Bir isim birkaç yerde anlatılabilir.
function M.glibc_index(dir)
  local index = {}
  for file, kind in vim.fs.dir(dir) do
    if kind == 'file' and file:match('%.html$') then
      for _, def in ipairs(html.definitions(read(dir .. '/' .. file) or '')) do
        local lines = {('*%s · %s*'):format(def.kind or '', def.title or ''), '```c'}
        vim.list_extend(lines, def.synopsis)
        vim.list_extend(lines, {'```', ''})
        vim.list_extend(lines, def.md or {})
        for _, name in ipairs(def.names) do
          if index[name] then vim.list_extend(index[name], {'', '---', ''}) end
          index[name] = vim.list_extend(index[name] or {}, lines)
        end
      end
    end
  end
  return index
end

function M.man_index(dir)
  local index = {}
  for name, page in pairs(M.man_pages) do
    local text = read(cached(dir, page))
    if text then index[name] = roff.markdown(text) end
  end
  return index
end

function M.run(on_done)
  if vim.fn.executable('curl') == 0 then
    return say('curl bulunamadı, Türkçe kaynakların indirilmesi için gerekli', vim.log.levels.ERROR)
  end
  local cache = vim.fn.stdpath('cache') .. '/doctr'
  say('Türkçe kaynaklar indiriliyor, birkaç dakika sürebilir...')
  download(M.man_url, cache .. '/man', vim.tbl_values(M.man_pages), nil, function(man_failed)
    download(M.glibc_url, cache .. '/kilavuz', {'index.html'}, html.links, function(glibc_failed)
      local data = {man = M.man_index(cache .. '/man'), glibc = M.glibc_index(cache .. '/kilavuz')}
      vim.fn.mkdir(lookup.dir, 'p')
      vim.fn.writefile({vim.json.encode(data)}, lookup.file())
      lookup.reset()
      local missing = #man_failed + #glibc_failed
      if missing == 0 then vim.fn.delete(cache, 'rf') end
      say(('%d man sayfası, kılavuzdan %d isim hazır.%s K ile kullanılabilir.'):format(
        vim.tbl_count(data.man), vim.tbl_count(data.glibc),
        missing > 0 and (' %d sayfa inmedi, :DoctrKur yeniden denenebilir.'):format(missing) or ''))
      if on_done then on_done() end
    end)
  end)
end

return M
