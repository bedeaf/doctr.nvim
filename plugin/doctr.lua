-- Komutlar setup() çağrılmasa da vardır (lazy.nvim build = ':DoctrKur' için).
if vim.g.loaded_doctr then return end
vim.g.loaded_doctr = true

vim.api.nvim_create_user_command('Doctr', function(a)
  if a.args == '' then return require('doctr').explain() end
  require('doctr').show(a.args, nil)
end, {nargs = '?', desc = 'Türkçe açıklama'})

vim.api.nvim_create_user_command('DoctrKur', function(a)
  require('doctr.build').run({force = a.bang})
end, {bang = true, desc = 'Türkçe kaynakları indirir'})

vim.api.nvim_create_user_command('DoctrRehber', function() require('doctr').guide() end,
  {desc = 'C imzası okuma rehberi'})

vim.api.nvim_create_user_command('DoctrNot', function(a)
  require('doctr').note(a.args ~= '' and a.args or vim.fn.expand('<cword>'))
end, {nargs = '?', desc = 'Bir isim için kendi notunu açar'})
