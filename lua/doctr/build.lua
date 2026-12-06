-- :DoctrKur — Türkçe kaynakları bir kere indirip dizinler.
--   1. GNU C Kütüphanesi Başvuru Kılavuzu, Türkçe çeviri (belgeler.sourceforge.io/glibc)
--   2. TLBP manpages-tr, 2. ve 3. bölüm (github.com/TLBP/manpages-tr)
-- Kaynaklar eklentinin içinde dağıtılmaz; kullanıcının makinesine iner.
local M = {}

M.glibc_url = 'https://belgeler.sourceforge.io/glibc/'
M.tlbp_url = 'https://codeload.github.com/TLBP/manpages-tr/tar.gz/refs/heads/main'
M.parallel = 4

local function paths()
  local data = vim.fn.stdpath('data') .. '/doctr'
  local cache = vim.fn.stdpath('cache') .. '/doctr'
  return {
    data = data,
    index = data .. '/glibc-tr.json',
    man = data .. '/man-tr',
    pages = cache .. '/glibc-tr',
    cache = cache,
  }
end
M.paths = paths

local function say(msg, level)
  vim.schedule(function() vim.notify('doctr: ' .. msg, level or vim.log.levels.INFO) end)
end

local function read(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local s = f:read('*a')
  f:close()
  return s
end

local function write(path, s)
  local f = assert(io.open(path, 'wb'))
  f:write(s)
  f:close()
end

local function curl(url, out, cb)
  vim.system({'curl', '-sSfL', '--compressed', '--retry', '2', '--retry-all-errors', '--max-time', '60',
    '-A', 'doctr.nvim', '-o', out, url}, {}, function(r) cb(r.code == 0, r.stderr) end)
end

-- Kılavuzun tüm sayfalarını index.html'den başlayarak dolaşır.
function M.crawl(base, dir, done)
  vim.fn.mkdir(dir, 'p')
  local queue, seen, active, count, failed = {'index.html'}, {['index.html'] = true}, 0, 0, {}
  local html = require('doctr.html')
  local finished, retried = false, false
  local function pump()
    if finished then return end
    while active < M.parallel and #queue > 0 do
      local page = table.remove(queue, 1)
      local file = dir .. '/' .. page
      active = active + 1
      local function after(ok)
        active = active - 1
        count = count + 1
        if not ok then
          failed[#failed + 1] = page
          os.remove(file)
        end
        local body = ok and read(file)
        if body then
          for _, link in ipairs(html.links(body)) do
            if not seen[link] then
              seen[link] = true
              queue[#queue + 1] = link
            end
          end
        end
        if count % 50 == 0 then say(('kılavuz: %d sayfa indi'):format(count)) end
        if active == 0 and #queue == 0 then
          if #failed > 0 and not retried then
            -- Site yoğunken bazı sayfalar zaman aşımına düşer; bir kez daha dene.
            retried, queue, failed = true, failed, {}
          else
            finished = true
            return done(count, failed)
          end
        end
        pump()
      end
      if vim.uv.fs_stat(file) then
        vim.schedule(function() after(true) end)
      else
        curl(base .. page, file, function(ok) vim.schedule(function() after(ok) end) end)
      end
    end
  end
  pump()
end

-- İndirilen sayfalardan isim -> tanım dizini kurar.
function M.index(dir, out)
  local html = require('doctr.html')
  local idx, defs_total = {}, 0
  for name, kind in vim.fs.dir(dir) do
    if kind == 'file' and name:match('%.html$') then
      local body = read(dir .. '/' .. name)
      local defs = body and html.definitions(body) or {}
      for _, d in ipairs(defs) do
        defs_total = defs_total + 1
        local entry = {kind = d.kind, synopsis = d.synopsis, md = d.md, title = d.title,
          page = name, names = d.names}
        for _, n in ipairs(d.names) do
          idx[n] = idx[n] or {}
          table.insert(idx[n], entry)
        end
      end
    end
  end
  vim.fn.mkdir(vim.fs.dirname(out), 'p')
  write(out, vim.json.encode(idx))
  return defs_total, vim.tbl_count(idx)
end

-- TLBP arşivini indirir, 2. ve 3. bölüm sayfalarını man-tr altına koyar.
function M.manpages(p, done)
  local tgz = p.cache .. '/manpages-tr.tar.gz'
  local tmp = p.cache .. '/manpages-tr'
  vim.fn.mkdir(p.cache, 'p')
  curl(M.tlbp_url, tgz, vim.schedule_wrap(function(ok, err)
    if not ok then return done(false, err) end
    vim.fn.delete(tmp, 'rf')
    vim.fn.mkdir(tmp, 'p')
    vim.system({'tar', '-xzf', tgz, '-C', tmp}, {}, vim.schedule_wrap(function(r)
      if r.code ~= 0 then return done(false, r.stderr) end
      local root = vim.fn.glob(tmp .. '/*/source', false, true)[1]
      if not root then return done(false, 'arşivde source/ yok') end
      local n, gz = 0, {}
      for _, sec in ipairs({'man2', 'man3'}) do
        local dst = p.man .. '/' .. sec
        vim.fn.delete(dst, 'rf')
        vim.fn.mkdir(dst, 'p')
        for name, kind in vim.fs.dir(root .. '/' .. sec) do
          if kind == 'file' then
            local body = read(root .. '/' .. sec .. '/' .. name)
            if name:match('%.gz$') and body:sub(1, 2) == '\31\139' then
              write(dst .. '/' .. name, body)
              gz[#gz + 1] = dst .. '/' .. name
            else
              -- Bazı .gz dosyaları sıkıştırılmamış ".so" yönlendirmesidir.
              write(dst .. '/' .. name:gsub('%.gz$', ''), body)
            end
            n = n + 1
          end
        end
      end
      local function finish()
        vim.fn.delete(tmp, 'rf')
        vim.fn.delete(tgz)
        done(true, n)
      end
      if #gz == 0 then return finish() end
      vim.system(vim.list_extend({'gzip', '-df'}, gz), {}, vim.schedule_wrap(finish))
    end))
  end))
end

function M.run(opts)
  opts = opts or {}
  local p = paths()
  if vim.fn.executable('curl') == 0 then
    return say('curl bulunamadı; kurulum için curl gerekli', vim.log.levels.ERROR)
  end
  if opts.force then vim.fn.delete(p.pages, 'rf') end
  say('Türkçe kaynaklar indiriliyor (bir kerelik, birkaç dakika sürer)...')
  local pending = 2
  local report = {}
  local function finish()
    pending = pending - 1
    if pending > 0 then return end
    require('doctr.sources').reset()
    say(table.concat(report, ' · ') .. ' — hazır, K ile kullanılabilir.')
    if opts.on_done then opts.on_done() end
  end
  M.crawl(M.glibc_url, p.pages, function(count, failed)
    local _, names = M.index(p.pages, p.index)
    report[#report + 1] = ('kılavuz: %d sayfa, %d isim'):format(count, names)
    if #failed > 0 then
      report[#report + 1] = ('%d sayfa inmedi (:DoctrKur tekrar dener)'):format(#failed)
    end
    finish()
  end)
  M.manpages(p, function(ok, n)
    report[#report + 1] = ok and ('man sayfası: %d'):format(n) or ('man sayfaları inmedi: ' .. tostring(n))
    finish()
  end)
end

return M
