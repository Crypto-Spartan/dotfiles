if not vim.fn.has('nvim-0.11.2') then
    vim.notify('Neovim version older than v0.11.2, vim.lsp not loaded', vim.log.levels.WARN)
end

local base_capabilities = vim.lsp.protocol.make_client_capabilities()
local custom_capabilities = {
    textDocument = {
        semanticTokens = {
            multilineTokenSupport = true
        }
    },
    workspace = {
        didChangeWatchedFiles = {
            dynamicRegistration = true
        }
    }
}
local capabilities = vim.tbl_deep_extend('force', base_capabilities, custom_capabilities)
vim.lsp.config('*', {
    capabilities = capabilities,
    root_markers = { '.git' }
})

vim.lsp.enable({'bashls', 'gopls', 'luals', 'rust-analyzer', 'ty', 'zls'})

-- delete keymaps that conflict with 'gr*' & 'gO'
vim.keymap.del({'n','x'}, 'gra')    -- vim.lsp.buf.code_action()
vim.keymap.del('n', 'gri')          -- vim.lsp.buf.implementation()
vim.keymap.del('n', 'grn')          -- vim.lsp.buf.rename()
vim.keymap.del('n', 'grr')          -- vim.lsp.buf.references()
vim.keymap.del('n', 'grt')          -- vim.lsp.buf.type_definition()
vim.keymap.del('n', 'grx')          -- vim.lsp.codelens.run()
vim.keymap.del('n', 'gO')           -- vim.lsp.buf.document_symbol()

local function lsp_keymap(keys, func, desc, opts)
    local keymap_opts = { desc = 'LSP: ' .. desc }
    local mode
    if opts ~= nil then
        local bufnr = vim.tbl_get(opts, 'bufnr')
        if bufnr ~= nil then
            keymap_opts.buffer = bufnr
        end
        mode = opts.mode
    end
    if mode == nil then
        mode = 'n'
    end
    vim.keymap.set(mode, keys, func, keymap_opts)
end

local function lsp_status_cmd()
    vim.cmd.checkhealth('vim.lsp')
end
lsp_keymap('<leader>ls', lsp_status_cmd, 'Status')
vim.api.nvim_create_user_command('LspInfo', lsp_status_cmd, { desc = 'Alias to `:checkhealth vim.lsp`' })
vim.api.nvim_create_user_command('LspStatus', lsp_status_cmd, { desc = 'Alias to `:checkhealth vim.lsp`' })


local function complete_client(arg)
    return vim.iter(vim.lsp.get_clients())
        :map(function(c) return c.name end)
        :filter(function(cn) return cn:sub(1, #arg) == arg end)
        :totable()
end

local function complete_config(arg)
    return vim.iter(vim.api.nvim_get_runtime_file(('lsp/%s*.lua'):format(arg), true))
        :map(function(path)
            local file_name = path:match('[^/]*.lua$')
            return file_name:sub(0, #file_name - 4)
        end)
        :totable()
end

local function lsp_user_cmd_args(func)
    return function(cmd_tbl)
        local args = cmd_tbl.fargs
        func(args)
    end
end

-- Start LSP(s)
local function lsp_start(servers)
    -- default to enabling all servers matching the filetype of the current buffer
    -- this assumes that they've been explicitly configured through `vim.lsp.config`,
    --     otherwise they won't be present in the private `vim.lsp.config._configs` table
    if servers == nil or #servers == 0 then
        local filetype = vim.bo.filetype
        servers = vim.iter(vim.lsp.get_configs())
            :filter(function(config)
                return vim.tbl_contains(config.filetypes or {}, filetype)
            end)
            :map(function(config) return config.name end)
            :totable()

        if #servers == 0 then
            vim.notify(
                ('No LSP configuration matches filetype `%s`'):format(filetype),
                vim.log.levels.WARN
            )
            return
        end
    end

    vim.validate('servers', servers, 'table')
    vim.iter(servers):each(function(s) vim.validate('s', s, 'string') end)
    vim.lsp.enable(servers)
end
vim.api.nvim_create_user_command(
    'LspStart',
    lsp_user_cmd_args(lsp_start),
    {
        desc = 'Enable & Launch a language server',
        nargs = '?',
        complete = complete_config
    }
)

-- Stop LSP(s)
local function lsp_stop(client_names)
    if client_names == nil or #client_names == 0 then
        client_names = vim.iter(vim.lsp.get_clients())
            :map(function(client) return client.name end)
            :totable()
    end
    vim.validate('client_names', client_names, 'table')

    for c_name in vim.iter(client_names) do
        vim.validate('c_name', c_name, 'string')

        if vim.lsp.config[c_name] == nil then
            vim.notify(
                ('Invalid server name `%s`'):format(c_name),
                vim.log.levels.ERROR
            )
        else
            vim.lsp.enable(c_name, false)
            vim.iter(vim.lsp.get_clients({ name = c_name }))
                :filter(function(c) return not c:is_stopped() end)
                :each(function(c) c:stop(true) end)
        end
    end
end
vim.api.nvim_create_user_command(
    'LspStop',
    lsp_user_cmd_args(lsp_stop),
    {
        desc = 'Stop LSP client(s)',
        nargs = '?',
        complete = complete_client
    }
)

-- Restart LSP(s)
local function lsp_restart(client_names)
    if client_names == nil or #client_names == 0 then
        client_names = vim.iter(vim.lsp.get_clients())
            :map(function(client) return client.name end)
            :totable()
    end
    vim.validate('client_names', client_names, 'table')

    local enabled = {}
    local unique_names = {}

    for _, name in ipairs(client_names) do
        if not unique_names[name] then
            unique_names[name] = true

            if vim.lsp.is_enabled(name) then
                enabled[#enabled + 1] = name
                vim.lsp.enable(name, false)
            end
        end
    end

    if #enabled == 0 then
        vim.notify('No enabled LSP clients to restart', vim.log.levels.WARN)
        return
    end

    vim.schedule(function()
        for _, name in ipairs(enabled) do
            vim.lsp.enable(name, true)
        end
    end)

    vim.notify('Restarting: ' .. table.concat(enabled, ', '))
end
vim.keymap.set('n', '<leader>lR', lsp_restart, { desc = 'LSP: Restart' })
vim.api.nvim_create_user_command(
    'LspRestart',
    lsp_user_cmd_args(lsp_restart),
    {
        desc = 'Restart LSP client(s)',
        nargs = '?',
        complete = complete_client
    }
)

-- On LspAttach
vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
    callback = function(event)
        local bufnr = event.buf

        local function open_lsp_log()
            vim.cmd.tabnew(vim.lsp.log.get_filename())
        end
        lsp_keymap('<leader>ll', open_lsp_log, 'Log')
        vim.api.nvim_create_user_command('LspLog', open_lsp_log, { desc = 'Open the LSP Log' })

        local ts_builtin = require('telescope.builtin')

        -- Jump to the definition of the word under your cursor
        --  This is where a variable was first declared, or where a function is defined, etc.
        --  To jump back, press <C-t>.
        lsp_keymap(
            'gd',
            function()
                ts_builtin.lsp_definitions({ initial_mode = 'normal' })
            end,
            'Goto Definition',
            { bufnr = bufnr }
        )

        -- WARN: This is not Goto Definition, this is Goto Declaration
        --  For example, in C this would take you to the header
        lsp_keymap('gD', vim.lsp.buf.declaration, 'Goto Declaration', { bufnr = bufnr })

        -- Find references for the word under your cursor
        lsp_keymap(
            'gr',
            function()
                ts_builtin.lsp_references({ initial_mode = 'normal' })
            end,
            'Goto References',
            { bufnr = bufnr }
        )

        -- Jump to the implementation of the word under your cursor
        --  Useful when your language has ways of declaring types without an actual implementation
        lsp_keymap(
            'gi',
            function()
                ts_builtin.lsp_implementations({ initial_mode = 'normal' })
            end,
            'Goto Implementation',
            { bufnr = bufnr }
        )

        -- Jump to the type of the word under your cursor
        --  Useful when you're not sure what type a variable is and you want to see
        --  the definition of its *type*, not where it was *defined*
        lsp_keymap(
            '<leader>gt',
            function()
                ts_builtin.lsp_type_definitions({ initial_mode = 'normal' })
            end,
            'Type Definition',
            { bufnr = bufnr }
        )

        -- Fuzzy find all the symbols in your current document
        --  Symbols are things like variables, functions, types, etc
        lsp_keymap(
            '<leader>fs',
            function()
                ts_builtin.lsp_document_symbols({ initial_mode = 'normal' })
            end,
            'Find Symbols (Document)',
            { bufnr = bufnr }
        )

        -- Fuzzy find all the symbols in your current workspace
        --  Similar to document symbols, except searches over your entire project
        lsp_keymap(
            '<leader>fS',
            function()
                ts_builtin.lsp_dynamic_workspace_symbols({ initial_mode = 'normal' })
            end,
            'Find Symbols (Workspace)',
            { bufnr = bufnr }
        )

        -- Rename the variable under your cursor
        --  Most LSPs support renaming across files, etc
        lsp_keymap('<leader>lr', vim.lsp.buf.rename, 'Rename', { bufnr = bufnr })

        -- Execute a code action, usually your cursor needs to be on top of an error
        --  or a suggestion from your LSP for this to activate
        lsp_keymap('<leader>la', vim.lsp.buf.code_action, 'Action', { bufnr = bufnr, mode = {'n','x'} })

        local client = assert(vim.lsp.get_client_by_id(event.data.client_id))
        -- The following two autocommands are used to highlight references of the
        -- word under your cursor when your cursor rests there for a little while
        --    See `:help CursorHold` for information about when this is executed
        -- if client and client.supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight) then
        --     local highlight_augroup = vim.api.nvim_create_augroup('lspconfig-lsp-highlight', { clear = false })
        --     vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        --         buffer = event.buf,
        --         group = highlight_augroup,
        --         callback = vim.lsp.buf.document_highlight,
        --     })
        --
        --     -- When you move your cursor, the highlights will be cleared
        --     vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        --         buffer = event.buf,
        --         group = highlight_augroup,
        --         callback = vim.lsp.buf.clear_references,
        --     })
        --
        --     vim.api.nvim_create_autocmd('LspDetach', {
        --         group = vim.api.nvim_create_augroup('lspconfig-lsp-detach', { clear = true }),
        --         callback = function(event2)
        --             vim.lsp.buf.clear_references()
        --             vim.api.nvim_clear_autocmds { group = 'lspconfig-lsp-highlight', buffer = event2.buf }
        --         end,
        --     })
        -- end

        -- this creates a keymap to toggle inlay hints in your code, if the LSP you're using supports them
        -- this may be unwanted, since they displace some of your code
        if client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
            vim.lsp.inlay_hint.enable(true)
            -- snacks.toggle setup
            local toggle_opts = {
                name = 'Inlay Hints (LSP)',
                get = function()
                    return vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
                end,
                set = function(state)
                    if state then
                        vim.lsp.inlay_hint.enable(true)
                    else
                        vim.lsp.inlay_hint.enable(false)
                    end
                end
            }
            package.loaded.snacks.toggle.new(toggle_opts):map('<leader>th')
        end
    end
})


-- Diagnostic Config
-- See :help vim.diagnostic.Opts
lsp_keymap('<leader>ld', vim.diagnostic.open_float, 'Diagnostic Float')
local diagnostic_icons = {
    [vim.diagnostic.severity.ERROR] = '󰅚 ',
    [vim.diagnostic.severity.WARN]  = '󰀪 ',
    [vim.diagnostic.severity.INFO]  = '󰋽 ',
    [vim.diagnostic.severity.HINT]  = '󰌶 '
}
vim.diagnostic.config({
    severity_sort = true,
    underline = {
        severity = { min = vim.diagnostic.severity.WARN }
    },
    signs = vim.g.have_nerd_font and {
        text = diagnostic_icons
    } or {},
    virtual_text = {
        severity = { min = vim.diagnostic.severity.WARN },
        current_line = false,
        source = 'if_many',
        spacing = 2
    },
    float = {
        scope = 'line',
        severity = { min = vim.diagnostic.severity.HINT },
        prefix = vim.g.have_nerd_font and function(diagnostic, i)
            return ('%d: %s'):format(i, diagnostic_icons[diagnostic.severity])
        end or nil,
        border = 'rounded',
        source = 'if_many'
    }
})