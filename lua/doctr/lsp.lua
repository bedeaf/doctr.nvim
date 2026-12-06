-- İmlecin altındaki isim için dil sunucusundan (clangd) bilgi alır.
local M = {}

local kinds = {
  ['function'] = 'fonksiyon',
  ['method'] = 'üye fonksiyon',
  ['instance-method'] = 'üye fonksiyon',
  ['static-method'] = 'statik üye fonksiyon',
  ['constructor'] = 'kurucu',
  ['macro'] = 'makro (sabit)',
  ['type-alias'] = 'tür takma adı',
  ['typedef'] = 'tür takma adı',
  ['struct'] = 'yapı',
  ['class'] = 'sınıf',
  ['union'] = 'birlik (union)',
  ['enum'] = 'numaralandırma (enum)',
  ['enumerator'] = 'enum değeri',
  ['variable'] = 'değişken',
  ['field'] = 'yapı alanı',
  ['instance-variable'] = 'yapı alanı',
  ['param'] = 'parametre',
  ['namespace'] = 'isim alanı',
}
M.kinds = kinds

-- clangd hover metnini parçalarına ayırır.
function M.parse(md)
  local info = {raw = md}
  if type(md) ~= 'string' or md == '' then return info end
  info.kind, info.name = md:match('^###%s+([%w%-]+)%s+`([^`]+)`')
  info.header = md:match('provided by `<([^>]+)>`') or md:match('provided by `"([^"]+)"`')
  info.ret = md:match('\n→ `([^`]+)`')
  info.type = md:match('\nType: `([^`]+)`')
  info.value = md:match('\nValue = `([^`]+)`')
  local block = md:match('Parameters:%s*\n(.-)\n%-%-%-') or md:match('Parameters:%s*\n(.*)$')
  if block then
    info.params = {}
    for p in block:gmatch('%- `([^`]+)`') do info.params[#info.params + 1] = p end
  end
  local code = md:match('```%w*\n(.-)\n```')
  if code then
    code = code:gsub('\n\n// Expands to.*$', '')
    info.scope = code:match('^// In ([^\n]+)')
    info.decl = vim.trim((code:gsub('^// [^\n]*\n', '')))
  end
  return info
end

-- Hover isteğini gönderir; cb(info) her durumda bir kez çağrılır.
function M.hover(buf, cb)
  local clients = vim.lsp.get_clients({bufnr = buf, method = 'textDocument/hover'})
  if #clients == 0 then return cb(nil) end
  local client = clients[1]
  local params = vim.lsp.util.make_position_params(0, client.offset_encoding)
  local done = false
  local ok = pcall(client.request, client, 'textDocument/hover', params, function(err, result)
    if done then return end
    done = true
    if err or not result or not result.contents then return cb(nil) end
    local c = result.contents
    local text = type(c) == 'string' and c or c.value
    if type(c) == 'table' and not c.value and c[1] then
      local parts = {}
      for _, x in ipairs(c) do parts[#parts + 1] = type(x) == 'string' and x or x.value end
      text = table.concat(parts, '\n')
    end
    cb(M.parse(text or ''))
  end, buf)
  if not ok then cb(nil) end
end

return M
