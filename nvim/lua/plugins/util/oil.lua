return {
    'stevearc/oil.nvim',
    event = { 'StartWithDir' },
    keys = {
        {
            '<leader>e',
            function()
                package.loaded.oil.open()
            end,
            desc = 'Open File Explorer (Oil)'
        },
        {
            '<leader>E',
            function()
                local path = vim.custom_fn.get_buf_cwd()
                vim.cmd.tabnew()
                package.loaded.oil.open(path)
            end,
            desc = 'Open File Explorer - New Tab (Oil)'
        }
    },
    cmd = { 'Oil' },
    opts = {
        default_file_explorer = true,
        keymaps = {
            ['<leader>l'] = { 'actions.refresh' },
            ['<bs>'] =  { 'actions.parent' },
            ['<C-c>'] = { '<nop>', desc = 'Same as <esc>' },
            ['<C-s>'] = { vim.cmd.write, desc = 'Save the buffer' },
            ['<C-h>'] = { '<C-w><C-h>', desc = 'Move focus to the left window' },
            ['<C-l>'] = { '<C-w><C-l>', desc = 'Move focus to the right window' },
            ['<C-v>'] = { 'actions.select', opts = { vertical = true } },
            ['<C-w>'] = { 'actions.select', opts = { horizontal = true } },
            ['<C-p>'] = {
                callback = function()
                    local oil = package.loaded.oil
                    local entry = oil.get_cursor_entry()
                    if not entry then
                        vim.notify('Could not find entry under cursor', vim.log.levels.ERROR)
                        return
                    end

                    local util = package.loaded['oil.util']
                    local winid = util.get_preview_win()
                    if winid then
                        local cur_id = vim.w[winid].oil_entry_id
                        if entry.id == cur_id then
                            vim.api.nvim_win_close(winid, true)
                            if util.is_floating_win() then
                                local layout = package.loaded['oil.layout']
                                local win_opts = layout.get_fullscreen_win_opts()
                                vim.api.nvim_win_set_config(0, win_opts)
                            end
                            return
                        end
                    end

                    oil.open_preview({ vertical = true, split = 'botright' })
                    vim.api.nvim_exec_autocmds('User', {
                        pattern = 'UserLazyOilPreview',
                        modeline = false,
                    })
                end,
                desc = 'Open the entry under the cursor in a preview window, or close the preview window if already open'
            }
        },
        view_options = {
            show_hidden = true,
        }
    }
}
