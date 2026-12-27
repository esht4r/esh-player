local u = require 'mp.utils'

local strings = {
    en = {
        home='Home', actions='Menu', files='Files', history='History', queue='Queue',
        audio='Audio', sub='Subtitles', language='Language', auto='System default',
        open='Open file', drop='or drop a video here', recent='Recent',
        all_history='Full history', no_history='No recent files', watched='Watched',
        empty='No items', off='Off', muted='Muted',
        keys='J/K move   Enter select   Esc back', remove='Del remove',
        missing='File unavailable', denied='Cannot open folder', playback='Playback failed',
        save_error='Cannot save language', history_error='Cannot save history',
    },
    ru = {
        home='Главная', actions='Меню', files='Файлы', history='История', queue='Очередь',
        audio='Звук', sub='Субтитры', language='Язык', auto='Как в системе',
        open='Открыть файл', drop='или перетащи видео в окно', recent='Недавние',
        all_history='Вся история', no_history='История пока пуста', watched='просмотрено',
        empty='Список пуст', off='Выключены', muted='Выкл',
        keys='J/K выбор   Enter открыть   Esc назад', remove='Del убрать',
        missing='Файл недоступен', denied='Нет доступа к каталогу', playback='Ошибка воспроизведения',
        save_error='Не удалось сохранить язык', history_error='Не удалось записать историю',
    },
}

local function system_language()
    for _, key in ipairs({'LC_ALL','LC_MESSAGES','LANG'}) do
        local locale = os.getenv(key)
        if locale and locale ~= '' then
            return locale:lower():match('^[a-z]+') == 'ru' and 'ru' or 'en'
        end
    end
    return 'en'
end

local default = system_language()
local names = {en='English', ru='Русский'}
local path = os.getenv('ESH_STATE') .. '/language'
local file = io.open(path, 'r')
local saved = file and file:read('*l')
if file then file:close() end
local mode = strings[saved] and saved or 'auto'

local I = {}
function I.get()
    return strings[mode] or strings[default]
end

function I.options()
    local rows, selected = {}, 1
    for i, code in ipairs({'auto', 'en', 'ru'}) do
        local label = names[code] or I.get().auto .. ' (' .. names[default] .. ')'
        rows[i] = {name=label, language=code, active=mode==code}
        if mode==code then selected=i end
    end
    return rows, selected
end

function I.select(code)
    if code==mode then return true end
    local tmp = path .. '.' .. u.getpid()
    local out = io.open(tmp, 'w')
    if not out then return false end
    local ok = out:write(code, '\n')
    if not out:close() or not ok or not os.rename(tmp,path) then
        os.remove(tmp)
        return false
    end
    mode = code
    return true
end
return I
