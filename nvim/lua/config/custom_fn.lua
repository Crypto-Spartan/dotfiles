---@diagnostic disable: undefined-field

-- local function IntToHex(color_table)
--     for k,v in pairs(color_table) do
--         color_table[k] = ('%#x'):format(v)
--     end
--     return color_table
-- end


local uv = vim.uv
local CF = {}

-- colors ----------------------------------------------------------------------
local function clamp(color_val)
    vim.validate('color_val', color_val, 'number')
    return math.min(math.max(color_val, 0), 255)
end

CF.lighten_darken_color = function(color, pct)
    vim.validate('color', color, 'number')
    vim.validate('pct', pct, 'number')

    local r = CF.round_to_int(math.floor(color / 0x10000) * pct)
    local g = CF.round_to_int((math.floor(color / 0x100) % 0x100) * pct)
    local b = CF.round_to_int((color % 0x100) * pct)
    return clamp(r) * 0x10000 + clamp(g) * 0x100 + clamp(b)
end

-- filesystem ------------------------------------------------------------------
CF.format_bytes = function(bytes)
    vim.validate('bytes', bytes, 'number')

    if bytes < 1024 then
        return string.format('%dB', bytes)
    elseif bytes < 1048576 then
        return string.format('%.2fKiB', bytes / 1024)
    elseif bytes < 1073741824 then
        return string.format('%.2fMiB', bytes / 1048576)
    else
        return string.format('%.2fGiB', bytes / 1073741824)
    end
end

CF.get_filesize = function(filepath)
    vim.validate('filepath', filepath, 'string', true)
    if filepath == nil or filepath == '' then
        filepath = vim.fn.getreg('%')
    end
    return vim.fn.getfsize(filepath)
end

CF.get_filesize_str = function(filepath)
    return CF.format_bytes(CF.get_filesize(filepath))
end

CF.get_dir_info = function(dirpath)
    vim.validate('dirpath', dirpath, 'string')

    local dir_handle = uv.fs_scandir(dirpath)
    if not dir_handle then
        return 0, 0, 0
    end

    local total_bytes = 0
    local total_filecount = 0
    local total_dircount = 0

    while true do
        local entry_name, entry_type = uv.fs_scandir_next(dir_handle)
        if not entry_name or not entry_type then
            break
        end

        if entry_name ~= '.' and entry_name ~= '..' then
            local entry_path = vim.fs.joinpath(dirpath, entry_name)
            if entry_type == 'file' then
                total_filecount = total_filecount + 1
                total_bytes = total_bytes + vim.fn.getfsize(entry_path)
            elseif entry_type == 'directory' then
                local bytes, filecount, dircount = CF.get_dir_info(entry_path)
                total_bytes = total_bytes + bytes
                total_filecount = total_filecount + filecount
                total_dircount = total_dircount + dircount + 1
            elseif entry_type == 'link' then
                -- do nothing
            end
        end
    end

    return total_bytes, total_filecount, total_dircount
end

CF.get_parent_dir = function(path)
    vim.validate('path', path, 'string')
    return vim.fs.dirname(vim.fs.abspath(path))
end

CF.get_nvim_cwd = function()
    return CF.get_parent_dir(vim.fn.getcwd())
end

CF.get_buf_cwd = function(bufnr)
    bufnr = bufnr or 0
    local path = vim.api.nvim_buf_get_name(bufnr)

    if path == '' then
        return vim.fn.getcwd()
    end

    if vim.startswith(path, 'oil://') then
        local oil_path = path:sub(7)
        if vim.fn.isdirectory(oil_path) == 1 then
            return vim.fs.abspath(oil_path)
        else
            vim.notify('CF.get_buf_cwd(): `oil_path` not a directory', vim.log.levels.WARN)
            return vim.fn.getcwd()
        end
    end

    if vim.fn.isdirectory(path) == 1 then
        return vim.fs.abspath(path)
    end

    -- handle buffers that aren't files - terminal, quickfix, prompt, nofile, etc
    local buftype = vim.bo[bufnr].buftype
    if buftype ~= '' then
        vim.notify(('CF.get_buf_cwd(): buftype == `%s`'):format(buftype), vim.log.levels.WARN)
        return vim.fn.getcwd()
    end

    return CF.get_parent_dir(path)
end

-- numbers ---------------------------------------------------------------------
CF.round_to_int = function(n)
    return math.floor(n + 0.5)
end

-- strings ---------------------------------------------------------------------
CF.string = {}

CF.string.contains = function(str, sub)
    return str:find(sub, 1, true) ~= nil
end

CF.string.startswith = function(str, start)
    return str:sub(1, #start) == start
end

CF.string.endswith = function(str, ending)
    return ending == '' or str:sub(-#ending) == ending
end

CF.string.replace = function(str, old, new)
    vim.validate('str', str, 'string')
    vim.validate('old', old, 'string')
    vim.validate('new', new, 'string')

    local s = str
    local search_start_idx = 1

    while true do
        local start_idx, end_idx = s:find(old, search_start_idx, true)
        if (not start_idx) then
            break
        end

        local postfix = s:sub(end_idx + 1)
        s = s:sub(1, (start_idx - 1)) .. new .. postfix

        search_start_idx = -1 * postfix:len()
    end

    return s
end

CF.string.insert = function(str, pos, text)
    return str:sub(1, pos - 1) .. text .. str:sub(pos)
end

-- sep is optional, will split on whitespace by default
CF.string.split = function(input_str, sep)
    vim.validate('input_str', input_str, 'string')
    if sep == nil then
        sep = '%s'
    else
        vim.validate('sep', sep, 'string')
    end

    local return_table = {}
    for s in string.gmatch(input_str, '([^' .. sep .. ']+)') do
        table.insert(return_table, s)
    end

    return return_table
end

-- sep is optional
CF.string.join = function(str_list, sep)
    vim.validate('str_list', str_list, 'table')
    if sep == nil then
        sep = ''
    else
        vim.validate('sep', sep, 'string')
    end

    local str = ''
    if #str_list > 0 then
        str = table.remove(str_list, 1)
        for _, s in ipairs(str_list) do
            str = ('%s%s%s'):format(str, sep, s)
        end
    end
    return str
end

-- string interpolation
-- usage: CF.string.interp('Hello {x}', { x = 'world' })
CF.string.interp = function(str, vars)
    vim.validate('str', str, 'string')
    vim.validate('vars', vars, 'table')

    return string.gsub(str, '({([^}]+)})',
        function(whole, i)
            return vars[i] or whole
        end
    )
end

CF.format_num = function(n)
    local _, _, minus, int_str, fraction = tostring(n):find('([-]?)(%d+)([.]?%d*)')

    -- reverse the int-string and append a comma to all blocks of 3 digits
    int_str = int_str:reverse():gsub('(%d%d%d)', '%1,')

    -- reverse the int-string back
    -- remove an optional comma
    -- put the optional minus and fractional part back
    return minus .. int_str:reverse():gsub('^,', '') .. fraction
end

-- util/misc -------------------------------------------------------------------
CF.get_visual_selection_text = function()
    local _, srow, scol = unpack(vim.fn.getpos('v'))
    local _, erow, ecol = unpack(vim.fn.getpos('.'))
    local mode = vim.fn.mode()

    -- visual line mode
    if mode == 'V' then
        if srow > erow then
            return vim.api.nvim_buf_get_lines(0, erow - 1, srow, true)
        else
            return vim.api.nvim_buf_get_lines(0, srow - 1, erow, true)
        end
    end

    -- regular visual mode
    if mode == 'v' then
        if srow < erow or (srow == erow and scol <= ecol) then
            return vim.api.nvim_buf_get_text(0, srow - 1, scol - 1, erow - 1, ecol, {})
        else
            return vim.api.nvim_buf_get_text(0, erow - 1, ecol - 1, srow - 1, scol, {})
        end
    end

    -- visual block mode
    if mode == '\22' then
        if srow > erow then
            srow, erow = erow, srow
        end
        if scol > ecol then
            scol, ecol = ecol, scol
        end

        local lines = {}
        for i = srow, erow do
            local i_minus_1 = i - 1
            local scol_minus_1 = scol - 1
            table.insert(
                lines,
                vim.api.nvim_buf_get_text(0, i_minus_1, math.min(scol_minus_1, ecol), i_minus_1, math.max(scol_minus_1, ecol), {})[1]
            )
        end
        return lines
    end
end

CF.current_line_empty = function()
    local current_line = vim.api.nvim_get_current_line()
    -- %g represents all printable characters except whitespace (not in Lua 5.1, but LuaJIT added it)
    return #current_line == 0 or current_line:match('%g') == nil
end

CF.choose_from_func = function(func, val_if_true, val_if_false)
    vim.validate('func', func, 'function')
    if func() then
        return val_if_true
    else
        return val_if_false
    end
end

CF.throttle = function(fn, ms)
    local timer = assert(uv.new_timer())
    local running = false

    local function wrapped_fn(...)
        if not running then
            timer:start(ms, 0, function()
                running = false
            end)
            running = true
            pcall(vim.schedule_wrap(fn), select(1, ...))
        end
    end

    return wrapped_fn--, timer
end

-- Test deferment methods (`{throttle,debounce}_{leading,trailing}()`)
-- -@param bouncer string Bouncer function to test
---@param ms? number Timeout in ms, default 2000
-- -@param firstlast? boolean Whether to use the 'other' fn call strategy
local function test_defer(ms)
    local timeout = ms or 2000

    local bounced, timer = CF.throttle(function(i)
        vim.cmd('echom "' .. 'tl' .. ': ' .. i .. '"')
    end, timeout)
    vim.print('bounced: '..vim.inspect(bounced))
    vim.print('timer: '..vim.inspect(timer))

    for i = 1, 10 do
        bounced(i)
        vim.schedule(function()
            vim.cmd('echom ' .. i)
        end)
        vim.fn.call('wait', { 1000, 'v:false' })
    end
end
-- test_defer(2000)

-- testing ---------------------------------------------------------------------
CF.format_time_ns = function(time_ns)
    vim.validate('time_ns', time_ns, 'number')

    if time_ns >= 1e12 then
        local secs_str = CF.format_num(('%.3f'):format(time_ns / 1e9))
        return ('%s secs'):format(secs_str)
    elseif time_ns >= 1e9 then
        return ('%.3f secs'):format(time_ns / 1e9)
    elseif time_ns >= 1e6 then
        return ('%.3f ms'):format(time_ns / 1e6)
    elseif time_ns >= 1e3 then
        return ('%.3f μs'):format(time_ns / 1e3)
    else
        return ('%d ns'):format(time_ns)
    end
end

CF.benchmark = function(n_iters, func, ...)
    vim.validate('n_iters', n_iters, 'number')
    vim.validate('func', func, 'function')

    -- warmup, do 10% of bench iters
    for _ = 1, math.max(math.floor(n_iters / 10 + 0.5), 1) do
        func(...)
    end

    local before = uv.hrtime()
    for _ = 1, n_iters do
        func(...)
    end
    local after = uv.hrtime()
    local elapsed_ns = after - before

    local result_str = 'Benchmark results:\n  - %s function calls\n  - %s elapsed\n  - %s avg execution time'
    vim.print(result_str:format(
        CF.format_num(n_iters),
        CF.format_time_ns(elapsed_ns),
        CF.format_time_ns(elapsed_ns / n_iters)
    ))
end

vim.custom_fn = CF
