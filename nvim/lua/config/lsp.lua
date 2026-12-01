if not vim.fn.has('nvim-0.11.2') then
    vim.notify('Neovim version older than v0.11.2, vim.lsp not loaded', vim.log.levels.WARN)
end

local base_capabilities = vim.lsp.protocol.make_client_capabilities()
local custom_capabilities = {
    textDocument = {
        semanticTokens {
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
vim.lsp.config('*' {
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
    local keymap_opts = { desc = 'LSP: '..desc }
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