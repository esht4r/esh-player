local mp = require 'mp'
local overlay = mp.create_osd_overlay('ass-events')
local D = {base='161616', bg='141414', line='343434', ink='E5E5E5',
           dim='AAAEB2', ice='9CBCD5', sel='333333', alert='F5B5B2'}
local events
local fmt = string.format
local function bgr(c) return c:sub(5,6)..c:sub(3,4)..c:sub(1,2) end
function D.begin(w,h)
    events = {}
    overlay.res_x, overlay.res_y = w,h
end
function D.finish()
    overlay.data = table.concat(events, '\n')
    overlay:update()
end
local function shape(x,y,c,path)
    events[#events+1] = fmt('{\\an7\\pos(%d,%d)\\bord0\\shad0\\1c&H%s&\\p1}%s',x,y,bgr(c),path)
end
function D.rect(x,y,w,h,c)
    if w >= 1 and h >= 1 then
        shape(x,y,c,fmt('m 0 0 l %d 0 %d %d 0 %d',w,w,h,h))
    end
end
-- Crop on UTF-8 boundaries and keep the extension/episode number visible.
local function fit(s,n)
    local chars = {}
    for c in s:gmatch('[%z\1-\127\194-\244][\128-\191]*') do chars[#chars+1]=c end
    if #chars <= n then return s end
    local tail = math.floor(n * 0.38)
    return table.concat(chars,'',1,n-tail-1)..'…'..table.concat(chars,'',#chars-tail+1)
end
function D.text(x,y,s,c,size,anchor,width)
    size = size or 18
    s = tostring(s):gsub('%c',' ')
    if width then s = fit(s,math.max(1,math.floor(width/(size*0.47)))) end
    if s:find('[{}\\]') then s = mp.command_native({'escape-ass',s}) end
    events[#events+1] = fmt('{\\an%d\\pos(%d,%d)\\fnJetBrains Mono\\fs%d\\bord0\\shad0\\q2\\1c&H%s&}%s',
                           anchor or 4,x,y,size,bgr(c or D.ink),s)
end

-- Dotted mark from the ESH desktop style, grouped by colour.
local mark = {}
local function band(y,a,b,c)
    mark[c] = mark[c] or {}
    for x=a,b-1 do
        local w = (x-a)/(b-a) > .76 and (x*3+y*7)%11 < 5 and 2 or 3
        local px,py = x*4,y*4
        table.insert(mark[c], fmt('m %d %d l %d %d %d %d %d %d',px,py,px+w,py,px+w,py+2,px,py+2))
    end
end
for y=0,31 do
    local a = math.max(0,math.floor(math.max((17-y)*.59,(y-19)*.6)+.5))
    local b = y<8 and 26-math.floor(y/2) or y<12 and 22-(y-7)*3
        or y<22 and math.max(8,10-math.floor((y-12)/3))
        or y<26 and 10+(y-21)*4 or 32-math.floor((y-26)*.6)
    band(y,a,b,y<11 and 'CED5DB' or y<22 and 'AEB7BF' or 'BDC5CD')
    if y>=3 and y<15 then
        local x=33-math.floor((y-3)*.55)
        band(y,x-2,x+1,'A4C6DF')
    elseif y>=17 and y<26 then
        local x=36-math.floor((y-17)*.58)
        band(y,x-math.min(7,y-16),x+1,'A4C6DF')
    end
end
for c,v in pairs(mark) do mark[c] = table.concat(v,' ') end
function D.logo(x,y)
    for c,v in pairs(mark) do shape(x,y,c,v) end
end
return D
