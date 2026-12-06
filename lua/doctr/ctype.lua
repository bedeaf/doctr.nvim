-- C/C++ türlerini sade Türkçeye çevirir. Yapay zekâ yok: sabit kurallar ve tablo.
local M = {}

-- Göstericisiz (düz) değer olarak türlerin anlamı.
local base = {
  ['int'] = 'tamsayı',
  ['signed'] = 'tamsayı',
  ['signed int'] = 'tamsayı',
  ['unsigned'] = 'işaretsiz tamsayı (negatif olamaz)',
  ['unsigned int'] = 'işaretsiz tamsayı (negatif olamaz)',
  ['short'] = 'küçük tamsayı (2 bayt)',
  ['short int'] = 'küçük tamsayı (2 bayt)',
  ['unsigned short'] = 'küçük işaretsiz tamsayı (0–65535)',
  ['unsigned short int'] = 'küçük işaretsiz tamsayı (0–65535)',
  ['long'] = 'büyük tamsayı (8 bayt)',
  ['long int'] = 'büyük tamsayı (8 bayt)',
  ['unsigned long'] = 'büyük işaretsiz tamsayı (8 bayt)',
  ['unsigned long int'] = 'büyük işaretsiz tamsayı (8 bayt)',
  ['long long'] = 'büyük tamsayı (8 bayt)',
  ['unsigned long long'] = 'büyük işaretsiz tamsayı (8 bayt)',
  ['char'] = 'tek karakter ya da tek bayt',
  ['signed char'] = 'tek bayt (-128–127)',
  ['unsigned char'] = 'tek bayt (0–255)',
  ['bool'] = 'doğru / yanlış (true / false)',
  ['_Bool'] = 'doğru / yanlış',
  ['float'] = 'ondalıklı sayı',
  ['double'] = 'ondalıklı sayı (daha hassas)',
  ['long double'] = 'ondalıklı sayı (en hassas)',
  ['void'] = 'hiçbir şey (değer yok)',
  ['size_t'] = 'boyut, bayt ya da eleman sayısı (negatif olamaz)',
  ['ssize_t'] = 'boyut, hata olursa -1',
  ['off_t'] = 'dosyanın içindeki konum (bayt)',
  ['pid_t'] = 'süreç numarası (PID)',
  ['uid_t'] = 'kullanıcı numarası',
  ['gid_t'] = 'grup numarası',
  ['mode_t'] = 'dosya izinleri, ör. 0644',
  ['time_t'] = 'zaman (saniye)',
  ['socklen_t'] = 'adres yapısının boyutu (bayt)',
  ['sa_family_t'] = 'adres ailesi, ör. AF_INET',
  ['in_addr_t'] = 'IPv4 adresi (4 bayt)',
  ['in_port_t'] = 'port numarası (2 bayt)',
  ['nfds_t'] = 'dizideki eleman sayısı',
  ['uint8_t'] = '1 baytlık işaretsiz sayı (0–255)',
  ['uint16_t'] = '2 baytlık işaretsiz sayı (0–65535)',
  ['uint32_t'] = '4 baytlık işaretsiz sayı',
  ['uint64_t'] = '8 baytlık işaretsiz sayı',
  ['int8_t'] = '1 baytlık işaretli sayı (-128–127)',
  ['int16_t'] = '2 baytlık işaretli sayı',
  ['int32_t'] = '4 baytlık işaretli sayı',
  ['int64_t'] = '8 baytlık işaretli sayı',
  ['FILE'] = 'açık dosya (fopen ile açılan)',
  ['string'] = 'C++ metni (string)',
  ['string_view'] = 'bir metne bakış (kopyalamaz)',
}
M.base = base

-- Tek başına isim olamayacak sözcükler (isim tespiti için).
local type_words = {}
for _, w in ipairs({'int', 'long', 'short', 'char', 'unsigned', 'signed', 'double', 'float', 'void',
  'bool', '_Bool', 'const', 'volatile', 'struct', 'union', 'enum', 'class'}) do type_words[w] = true end
for k in pairs(base) do if not k:find(' ') then type_words[k] = true end end

local function squeeze(s) return vim.trim((s:gsub('%s+', ' '))) end

-- "const char *__file" -> {type = 'const char *', name = 'file'}
function M.split(decl)
  local s = squeeze(decl:gsub('%s*%(aka [^)]*%)', ''))
  if s == '...' then return {type = '...', variadic = true} end
  s = s:gsub('%s*=.*$', '')                       -- varsayılan değer: "int x = 0"
  local array = s:match('%[([^%]]*)%]%s*$')
  if array then s = s:gsub('%s*%[[^%]]*%]%s*$', '') end
  local fname = s:match('%(%s*%*%s*([%a_][%w_]*)%s*%)')
  if fname then return {type = s, name = fname:gsub('^_+', ''), funcptr = true} end
  local head, last = s:match('^(.-)([%a_][%w_]*)$')
  local res = {type = s, array = array}
  if head and vim.trim(head) ~= '' and not type_words[last] then
    local h = vim.trim(head)
    if not (h == 'struct' or h == 'union' or h == 'enum' or h == 'class' or h == 'const') then
      res.type, res.name = h, (last:gsub('^_+', ''))
    end
  end
  return res
end

-- Türü çözümler: kaç yıldız, neyin const olduğu, çıplak tür adı.
local function analyze(t)
  local stars = select(2, t:gsub('%*', ''))
  local ref = t:find('&') ~= nil
  local first = t:find('[%*&]')
  local before = first and t:sub(1, first - 1) or t
  local target_const = before:find('%f[%w_]const%f[^%w_]') ~= nil
  local name = t:gsub('[%*&]', ' '):gsub('%f[%w_]const%f[^%w_]', ' '):gsub('%f[%w_]volatile%f[^%w_]', ' ')
    :gsub('__restrict', ' '):gsub('%f[%w_]restrict%f[^%w_]', ' ')
  local tag = name:match('^%s*(struct)%s') or name:match('^%s*(union)%s') or name:match('^%s*(enum)%s')
  name = squeeze(name:gsub('%f[%w_]struct%f[^%w_]', ' '):gsub('%f[%w_]union%f[^%w_]', ' ')
    :gsub('%f[%w_]enum%f[^%w_]', ' '):gsub('std::', ''))
  return {stars = stars, ref = ref, const = target_const, name = name, tag = tag}
end

local function value_meaning(a)
  local m = base[a.name]
  if m then return m end
  if a.tag == 'struct' then return ('`%s` yapısı (birkaç alanı bir arada tutan kutu)'):format(a.name) end
  if a.tag == 'enum' then return ('`%s` seçeneklerinden biri'):format(a.name) end
  return ('`%s` türünde değer'):format(a.name)
end

-- Bir türün anlamı ve çağırırken ne yazılacağı.
-- role: 'param' | 'return' | 'value'
function M.meaning(t, role, array)
  if t == '...' then
    return {text = 'isteğe bağlı ek değerler verilebilir, sayısı ve türü fonksiyona göre değişir'}
  end
  local a = analyze(t)
  if array then
    if a.name == 'char' then
      return {text = ('%s karakterlik metin kutusu'):format(array ~= '' and array or 'birkaç')}
    end
    return {text = ('%s elemanlı `%s` dizisi'):format(array ~= '' and array or 'birkaç', a.name)}
  end
  if a.ref then
    if a.const then return {text = ('`%s` değeri, kopyalanmaz ve değiştirilmez'):format(a.name), pass = 'değerin kendisi'} end
    return {text = ('`%s` değişkeninin kendisi, fonksiyon onu değiştirebilir'):format(a.name), pass = 'değişkenin adı'}
  end
  if a.stars == 0 then
    if role == 'return' and a.name == 'void' then return {text = 'bir şey döndürmez'} end
    return {text = value_meaning(a)}
  end
  if a.stars >= 2 then
    if a.name == 'char' then return {text = 'metinlerden oluşan dizi (ör. argv)'} end
    return {text = ('`%s` adresini tutan bir yerin adresi'):format(a.name), pass = '`&gösterici`'}
  end
  -- tek yıldız: bir adres
  if role == 'return' then
    if a.name == 'char' then return {text = 'metin (adresi)'} end
    if a.name == 'void' then return {text = 'bir bellek alanının adresi'} end
    return {text = ('`%s` adresi'):format(a.name)}
  end
  if a.name == 'char' then
    if a.const then return {text = 'metin, fonksiyon değiştirmez', pass = '`"metin"` ya da char dizisi'} end
    return {text = 'yazılabilir metin alanı, fonksiyon içine yazar', pass = 'char dizisinin adı (ör. `buf`)'}
  end
  if a.name == 'void' then
    if a.const then return {text = 'okunacak bellek alanının adresi (her tür olabilir)', pass = 'dizi adı ya da `&değişken`'} end
    return {text = 'bellek alanının adresi, fonksiyon oraya yazar', pass = 'dizi adı ya da `&değişken`'}
  end
  if a.name == 'FILE' then return {text = 'açık dosya (fopen ile açılan)', pass = '`fopen` sonucu ya da `stdout`'} end
  if a.const then
    return {text = ('okunacak `%s` değerinin adresi'):format(a.name), pass = '`&değişken`'}
  end
  return {text = ('`%s` türündeki değişkenin adresi, fonksiyon oraya yazabilir'):format(a.name), pass = '`&değişken`'}
end

-- Bildirimin parantez içini en üst seviyedeki virgüllerden böler.
function M.params(decl)
  local open = decl:find('%(')
  if not open then return nil end
  local depth, start, out = 0, open + 1, {}
  for i = open, #decl do
    local c = decl:sub(i, i)
    if c == '(' or c == '<' or c == '[' then depth = depth + 1
    elseif c == ')' or c == '>' or c == ']' then
      depth = depth - 1
      if depth == 0 then
        local p = vim.trim(decl:sub(start, i - 1))
        if p ~= '' and p ~= 'void' then out[#out + 1] = p end
        return out, vim.trim(decl:sub(1, open - 1))
      end
    elseif c == ',' and depth == 1 then
      out[#out + 1] = vim.trim(decl:sub(start, i - 1))
      start = i + 1
    end
  end
  return out, vim.trim(decl:sub(1, open - 1))
end

-- Bildirimi okunur hale getirir: extern/noexcept/__ önekleri gider.
function M.clean(decl)
  local s = decl:gsub('^%s*//[^\n]*\n', ''):gsub('\n', ' ')
  s = s:gsub('%f[%w_]extern%s+', ''):gsub('%s*noexcept%b()', ''):gsub('%s*noexcept', '')
    :gsub('%s*__attribute__%b()', ''):gsub('%s*__THROW', ''):gsub('__restrict%s*', '')
    :gsub('%f[%w_]__([%a][%w_]*)', '%1')
  return squeeze(s)
end

return M
