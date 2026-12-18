-- Minimal IDE: lazy.nvim + mini.nvim + lspconfig + treesitter

-- Options ====================================================================
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.c_syntax_for_h = true -- treat .h as C, not C++

local o = vim.o
o.number = true
o.relativenumber = true
o.signcolumn = 'yes'
o.cursorline = true
o.mouse = 'a'
o.clipboard = 'unnamedplus'
o.undofile = true
o.ignorecase = true
o.smartcase = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 8
o.wrap = false
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.termguicolors = true
o.winborder = 'rounded'
o.updatetime = 250
o.completeopt = 'menuone,noselect,fuzzy'

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact', 'json', 'lua' },
  callback = function() vim.bo.shiftwidth, vim.bo.tabstop = 2, 2 end,
})

-- lazy.nvim bootstrap ========================================================
local lazypath = vim.fn.stdpath('data') .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({ 'git', 'clone', '--filter=blob:none', '--branch=stable',
    'https://github.com/folke/lazy.nvim.git', lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({ { 'Failed to clone lazy.nvim:\n' .. out, 'ErrorMsg' } }, true, {})
    return
  end
end
vim.opt.rtp:prepend(lazypath)

-- Plugins ====================================================================
require('lazy').setup({
  spec = {
    {
      'nvim-mini/mini.nvim',
      lazy = false,
      priority = 1000,
      config = function()
        vim.cmd.colorscheme('miniwinter')

        -- Editing
        require('mini.ai').setup()
        require('mini.surround').setup()
        require('mini.pairs').setup()
        require('mini.move').setup()
        require('mini.splitjoin').setup()
        require('mini.operators').setup()
        require('mini.bracketed').setup()
        require('mini.jump').setup()
        -- default <CR> trigger hijacks Enter (e.g. in the file explorer)
        require('mini.jump2d').setup({ mappings = { start_jumping = '<Leader>j' } })
        require('mini.bufremove').setup()
        require('mini.trailspace').setup()

        -- Completion + snippets
        local snippets = require('mini.snippets')
        snippets.setup({
          snippets = { snippets.gen_loader.from_lang() },
        })
        require('mini.completion').setup()
        local keymap = require('mini.keymap')
        keymap.setup()
        keymap.map_multistep({ 'i', 's' }, '<Tab>', { 'minisnippets_next', 'pmenu_next' })
        keymap.map_multistep({ 'i', 's' }, '<S-Tab>', { 'minisnippets_prev', 'pmenu_prev' })
        keymap.map_multistep('i', '<CR>', { 'pmenu_accept', 'minipairs_cr' })
        keymap.map_multistep('i', '<BS>', { 'minipairs_bs' })

        -- UI
        require('mini.icons').setup()
        MiniIcons.mock_nvim_web_devicons()
        require('mini.statusline').setup()
        require('mini.tabline').setup()
        require('mini.notify').setup()
        require('mini.indentscope').setup()
        require('mini.cursorword').setup()
        local hipatterns = require('mini.hipatterns')
        hipatterns.setup({
          highlighters = {
            fixme = { pattern = '%f[%w]()FIXME()%f[%W]', group = 'MiniHipatternsFixme' },
            hack = { pattern = '%f[%w]()HACK()%f[%W]', group = 'MiniHipatternsHack' },
            todo = { pattern = '%f[%w]()TODO()%f[%W]', group = 'MiniHipatternsTodo' },
            note = { pattern = '%f[%w]()NOTE()%f[%W]', group = 'MiniHipatternsNote' },
            hex_color = hipatterns.gen_highlighter.hex_color(),
          },
        })

        -- Navigation
        require('mini.pick').setup()
        require('mini.extra').setup()
        require('mini.files').setup({ windows = { preview = true } })
        vim.api.nvim_create_autocmd('User', {
          pattern = 'MiniFilesBufferCreate',
          callback = function(ev)
            vim.keymap.set('n', '<CR>', function() MiniFiles.go_in({ close_on_file = true }) end,
              { buffer = ev.data.buf_id, desc = 'Open' })
          end,
        })
        require('mini.visits').setup()

        -- Git
        require('mini.git').setup()
        require('mini.diff').setup()

        -- Sessions / start screen
        require('mini.sessions').setup()
        require('mini.starter').setup()

        -- Key hints
        local clue = require('mini.clue')
        clue.setup({
          triggers = {
            { mode = 'n', keys = '<Leader>' }, { mode = 'x', keys = '<Leader>' },
            { mode = 'n', keys = 'g' }, { mode = 'x', keys = 'g' },
            { mode = 'n', keys = '[' }, { mode = 'n', keys = ']' },
            { mode = 'n', keys = 'z' }, { mode = 'x', keys = 'z' },
            { mode = 'n', keys = "'" }, { mode = 'n', keys = '`' },
            { mode = 'n', keys = '"' }, { mode = 'x', keys = '"' },
            { mode = 'i', keys = '<C-r>' }, { mode = 'c', keys = '<C-r>' },
            { mode = 'n', keys = '<C-w>' },
          },
          clues = {
            { mode = 'n', keys = '<Leader>b', desc = '+Buffer' },
            { mode = 'n', keys = '<Leader>f', desc = '+Find' },
            { mode = 'n', keys = '<Leader>g', desc = '+Git' },
            { mode = 'n', keys = '<Leader>l', desc = '+LSP' },
            { mode = 'n', keys = '<Leader>s', desc = '+Session' },
            clue.gen_clues.builtin_completion(),
            clue.gen_clues.g(),
            clue.gen_clues.marks(),
            clue.gen_clues.registers(),
            clue.gen_clues.windows(),
            clue.gen_clues.z(),
          },
          window = { delay = 300 },
        })
      end,
    },

    { 'neovim/nvim-lspconfig', lazy = false },

    {
      'nvim-treesitter/nvim-treesitter',
      branch = 'main',
      lazy = false, -- main branch does not support lazy-loading
      build = ':TSUpdate',
      config = function()
        local langs = { 'c', 'cmake', 'make', 'rust', 'javascript', 'typescript', 'tsx', 'lua', 'json', 'toml', 'markdown', 'markdown_inline' }
        require('nvim-treesitter').install(langs)
        vim.api.nvim_create_autocmd('FileType', {
          callback = function(ev)
            if pcall(vim.treesitter.start, ev.buf) then
              vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end,
        })
      end,
    },
  },
  install = { colorscheme = { 'miniwinter' } },
  checker = { enabled = false },
  change_detection = { notify = false },
})

-- LSP ========================================================================
vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})
vim.lsp.config('clangd', {
  cmd = {
    'clangd', '--background-index', '--clang-tidy', '--header-insertion=iwyu',
    '--completion-style=detailed', '--function-arg-placeholders=0',
  },
  -- Used only when the project has no compile_commands.json / compile_flags.txt:
  -- guess the usual header folders so "foo.h" from include/ still resolves.
  before_init = function(params, config)
    local flags = {}
    for _, dir in ipairs({ 'include', 'inc' }) do
      local path = vim.fs.joinpath(config.root_dir, dir)
      if vim.fn.isdirectory(path) == 1 then table.insert(flags, '-I' .. path) end
    end
    params.initializationOptions = vim.tbl_extend('force', params.initializationOptions or {}, { fallbackFlags = flags })
  end,
})
vim.lsp.enable({ 'clangd', 'rust_analyzer', 'ts_ls', 'lua_ls' })

-- :CompileDB generates compile_commands.json so clangd sees the real build flags.
-- CMake -> build/compile_commands.json (clangd finds it there); Make -> bear.
vim.api.nvim_create_user_command('CompileDB', function()
  local root = vim.fs.root(0, '.git') or vim.fs.root(0, { 'CMakeLists.txt', 'Makefile', 'makefile' }) or vim.fn.getcwd()
  local cmd
  if vim.uv.fs_stat(root .. '/CMakeLists.txt') then
    cmd = { 'cmake', '-S', root, '-B', root .. '/build', '-DCMAKE_EXPORT_COMPILE_COMMANDS=ON' }
  elseif vim.uv.fs_stat(root .. '/Makefile') or vim.uv.fs_stat(root .. '/makefile') then
    if vim.fn.executable('bear') == 0 then return vim.notify('CompileDB: install bear first', vim.log.levels.ERROR) end
    cmd = { 'bear', '--', 'make', '-B' } -- -B rebuilds everything so every file gets recorded
  else
    return vim.notify('CompileDB: no CMakeLists.txt or Makefile in ' .. root, vim.log.levels.WARN)
  end
  vim.notify('CompileDB: running ' .. table.concat(cmd, ' '))
  vim.system(cmd, { cwd = root }, vim.schedule_wrap(function(res)
    if res.code ~= 0 then
      return vim.notify('CompileDB failed:\n' .. (res.stderr or ''), vim.log.levels.ERROR)
    end
    vim.notify('CompileDB: done, restarting clangd')
    vim.cmd('lsp restart clangd')
  end))
end, { desc = 'Generate compile_commands.json for clangd' })

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = { spacing = 2, source = 'if_many' },
  float = { source = 'if_many' },
})

-- Keymaps ====================================================================
local map = function(lhs, rhs, desc, mode) vim.keymap.set(mode or 'n', lhs, rhs, { desc = desc }) end
local pick = function(name, opts) return function() MiniExtra.pickers[name](opts) end end

-- Find
map('<Leader>ff', '<Cmd>Pick files<CR>', 'Files')
map('<Leader>fg', '<Cmd>Pick grep_live<CR>', 'Grep live')
map('<Leader>fw', '<Cmd>Pick grep pattern="<cword>"<CR>', 'Grep word')
map('<Leader>fb', '<Cmd>Pick buffers<CR>', 'Buffers')
map('<Leader>fh', '<Cmd>Pick help<CR>', 'Help')
map('<Leader>fr', '<Cmd>Pick resume<CR>', 'Resume')
map('<Leader>fo', pick('oldfiles'), 'Recent files')
map('<Leader>fv', pick('visit_paths'), 'Visited paths')
map('<Leader>fk', pick('keymaps'), 'Keymaps')
map('<Leader>fd', pick('diagnostic'), 'Diagnostics')

-- Explorer
map('<Leader>e', function() MiniFiles.open(vim.api.nvim_buf_get_name(0)) end, 'Explorer (file)')
map('<Leader>E', function() MiniFiles.open() end, 'Explorer (cwd)')

-- Buffers
map('<Leader>bd', function() MiniBufremove.delete() end, 'Delete')
map('<Leader>bw', function() MiniBufremove.wipeout() end, 'Wipeout')

-- Git
map('<Leader>gd', function() MiniDiff.toggle_overlay() end, 'Diff overlay')
map('<Leader>gb', '<Cmd>vertical Git blame -- %<CR>', 'Blame')
map('<Leader>gl', '<Cmd>Git log --oneline<CR>', 'Log')
map('<Leader>gs', function() MiniGit.show_at_cursor() end, 'Show at cursor', { 'n', 'x' })
map('<Leader>gh', pick('git_hunks'), 'Hunks')
map('<Leader>gc', pick('git_commits'), 'Commits')

-- LSP (0.11+ defaults also exist: grn rename, gra action, grr refs, gri impl, K hover)
map('<Leader>lf', function() vim.lsp.buf.format() end, 'Format', { 'n', 'x' })
map('<Leader>lr', vim.lsp.buf.rename, 'Rename')
map('<Leader>la', vim.lsp.buf.code_action, 'Code action', { 'n', 'x' })
map('<Leader>ld', vim.diagnostic.open_float, 'Line diagnostics')
map('<Leader>ls', pick('lsp', { scope = 'document_symbol' }), 'Document symbols')
map('<Leader>lS', pick('lsp', { scope = 'workspace_symbol' }), 'Workspace symbols')
map('<Leader>lR', pick('lsp', { scope = 'references' }), 'References')
map('<Leader>li', pick('lsp', { scope = 'implementation' }), 'Implementations')
map('gd', pick('lsp', { scope = 'definition' }), 'Goto definition')

-- Sessions
map('<Leader>sw', function() MiniSessions.write(vim.fn.input('Session name: ')) end, 'Write')
map('<Leader>sr', function() MiniSessions.select('read') end, 'Read')
map('<Leader>sd', function() MiniSessions.select('delete') end, 'Delete')

-- Misc
map('<Esc>', '<Cmd>nohlsearch<CR>', 'Clear search')
map('<Leader>w', '<Cmd>write<CR>', 'Write')
map('<Leader>q', '<Cmd>quit<CR>', 'Quit')
map('<Leader>x', function() MiniTrailspace.trim() end, 'Trim trailing space')

-- Terminal: one reusable shell in a bottom split, hidden/shown with the same key
local term = {}
local function toggle_term()
  if term.win and vim.api.nvim_win_is_valid(term.win) then
    vim.api.nvim_win_hide(term.win)
    term.win = nil
    return
  end
  vim.cmd('botright 15split')
  term.win = vim.api.nvim_get_current_win()
  if term.buf and vim.api.nvim_buf_is_valid(term.buf) then
    vim.api.nvim_win_set_buf(term.win, term.buf)
  else
    vim.cmd.terminal()
    term.buf = vim.api.nvim_get_current_buf()
    vim.bo[term.buf].buflisted = false -- keep it out of the tabline and ]b / [b
  end
  vim.cmd.startinsert()
end
map('<A-t>', toggle_term, 'Toggle terminal', { 'n', 't' })
map('<Leader>t', toggle_term, 'Toggle terminal')
map('<Esc><Esc>', '<C-\\><C-n>', 'Exit terminal mode', 't')
