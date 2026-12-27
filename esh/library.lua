-- Local files only. One small JSON file stores both progress and recency.
local mp, u = require 'mp', require 'mp.utils'
local I = require 'i18n'
local path = os.getenv('ESH_STATE') .. '/history.json'
local home = (os.getenv('HOME') or ''):gsub('/+$','')
local L = {history = {}, dir = home ~= '' and home or '/'}
local f = io.open(path, 'r')
if f then
    local saved = u.parse_json(f:read('*a'))
    f:close()
    if type(saved) == 'table' then
        for _, v in ipairs(saved) do
            if type(v) == 'table' and type(v.path) == 'string' and v.path:sub(1,1) == '/'
               and type(v.pos) == 'number' and type(v.duration) == 'number' then
                table.insert(L.history, v)
            end
        end
    end
end

function L.save()
    local tmp = path .. '.' .. u.getpid()
    local out = io.open(tmp, 'w')
    if out then
        local ok = out:write(u.format_json(L.history))
        if out:close() and ok and os.rename(tmp, path) then return end
        os.remove(tmp)
    end
    mp.msg.error(I.get().history_error, path)
end

local current
function L.is_current(row) return current==row end
local function checkpoint()
    if not current then return end
    current.pos = mp.get_property_number('time-pos', current.pos)
    current.duration = mp.get_property_number('duration', current.duration)
    L.save()
end

mp.register_event('file-loaded', function()
    local file = mp.get_property('path', '')
    if file:find('^%a[%w+.-]*://') then return end
    file = mp.command_native({'normalize-path', file})
    local info = u.file_info(file)
    if not info or not info.is_file then return end
    L.dir = u.split_path(file):gsub('/+$','')
    if L.dir == '' then L.dir = '/' end
    local pos = 0
    for i, v in ipairs(L.history) do
        if v.path == file then
            if not v.done then pos = v.pos end
            table.remove(L.history, i)
            break
        end
    end
    local duration = mp.get_property_number('duration', 0)
    if pos >= 2 and pos < duration - 1 and mp.get_property_bool('seekable') then
        mp.commandv('seek', pos, 'absolute+exact')
    else pos = 0 end
    current = {path=file, pos=pos, duration=duration}
    table.insert(L.history, 1, current)
    L.history[81] = nil
    L.save()
end)

mp.add_periodic_timer(15, function()
    if not mp.get_property_bool('pause') then checkpoint() end
end)
mp.observe_property('pause','bool',function(_,paused)
    if paused then checkpoint() end
end)
mp.add_hook('on_unload', 50, checkpoint)
mp.register_event('end-file', function(e)
    if current and e.reason == 'eof' then
        current.done, current.pos = true, 0
        L.save()
    end
    current = nil
end)

local function natural(a,b)
    local function key(s)
        return (s:lower():gsub('%d+',function(n)
            n=n:gsub('^0+','')
            return string.format('%03d',#n)..n
        end))
    end
    return key(a)<key(b)
end

local allowed = {}
for _, kind in ipairs({'video', 'audio'}) do
    for _, ext in ipairs(mp.get_property_native(kind .. '-exts', {})) do allowed[ext] = true end
end
function L.files(dir)
    local folders = u.readdir(dir, 'dirs')
    if not folders then return end
    local files = u.readdir(dir, 'files') or {}
    table.sort(folders,natural)
    table.sort(files,natural)
    L.dir = dir
    local rows = {}
    if dir ~= '/' then
        local parent = dir:match('^(.*)/[^/]+$')
        rows[1] = {name='..', dir=parent and parent ~= '' and parent or '/'}
    end
    for _, name in ipairs(folders) do
        if name:sub(1,1) ~= '.' then
            table.insert(rows, {name=name .. '/', dir=u.join_path(dir,name)})
        end
    end
    for _, name in ipairs(files) do
        if name:sub(1,1) ~= '.' and allowed[name:lower():match('%.(%w+)$')] then
            table.insert(rows, {name=name, path=u.join_path(dir,name)})
        end
    end
    return rows
end
return L
