local mp, u = require 'mp', require 'mp.utils'
local D, L = require 'draw', require 'library'
local I = require 'i18n'
local T = I.get()
local rect, text = D.rect, D.text
local get, num, bool, cmd = mp.get_property, mp.get_property_number, mp.get_property_bool, mp.commandv
local playing, visible, menu, rows, selected = false, false, nil, {}, 1
local mx,my,drag,targets = -1,-1,nil,{}
local notice, untilTime, lastMove = '',0,0
local render
local function update_language()
    T = I.get()
    mp.set_property('title', 'ESH Player — ${media-title:'..T.home..'}')
end
update_language()
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
local function clock(t)
    t = math.floor(math.max(0,t or 0))
    return (t>=3600 and string.format('%d:',math.floor(t/3600)) or '')
        ..string.format('%02d:%02d', math.floor(t/60)%60,t%60)
end
local function name(path)
    local _,base = u.split_path(path)
    return base
end
local function inside(x,y,w,h) return mx>=x and mx<x+w and my>=y and my<y+h end
local function hit(x,y,w,h,fn,slider)
    targets[#targets+1] = {x=x,y=y,w=w,h=h,fn=fn,slider=slider}
    return inside(x,y,w,h)
end
local function hint(s)
    notice,untilTime = s,mp.get_time()+2.5
    render()
end
local function wake()
    visible,lastMove = true,mp.get_time()
    render()
end
local function open(path)
    if not u.file_info(path) then return hint('!  '..T.missing) end
    menu=nil
    mp.set_property('autocreate-playlist','same')
    cmd('loadfile',path,'replace')
    mp.set_property_bool('pause',false)
end

local function show(key,dir)
    if not key or (menu==key and not dir) then menu=nil; wake(); return end
    local items,sel = {},1
    if key=='actions' then
        for _,id in ipairs({'files','history','queue','audio','sub','language'}) do
            items[#items+1]={name=T[id],submenu=id}
        end
    elseif key=='language' then
        items,sel=I.options()
    elseif key=='files' then
        items=L.files(dir or L.dir)
        if not items then return hint('!  '..T.denied) end
    elseif key=='history' then
        items=L.history
    elseif key=='queue' then
        for i,v in ipairs(mp.get_property_native('playlist',{})) do
            items[i]={name=v.title or name(v.filename),active=v.current}
            if v.current then sel=i end
        end
    else
        local id = key=='audio' and 'aid' or 'sid'
        if key=='sub' then items[1]={name=T.off,id=id,value='no',active=get('sid')=='no'} end
        for _,t in ipairs(mp.get_property_native('track-list',{})) do
            if t.type==key then
                local label = (t.lang or 'und'):upper()..'  '..(t.title or t.codec or '')
                items[#items+1]={name=label,id=id,value=t.id,active=t.selected}
                if t.selected then sel=#items end
            end
        end
    end
    menu,rows,selected=key,items,sel
    wake()
end
local function choose(i)
    local v=rows[i]
    if not v then return end
    if v.language then
        if not I.select(v.language) then return hint('!  '..T.save_error) end
        untilTime=0
        update_language()
        return show(nil)
    end
    if v.submenu then return show(v.submenu) end
    if v.dir then return show('files',v.dir) end
    if v.path then return open(v.path) end
    if v.id then
        mp.set_property(v.id,tostring(v.value))
        if v.id=='sid' then mp.set_property_bool('sub-visibility',true) end
    else
        cmd('playlist-play-index',i-1)
        mp.set_property_bool('pause',false)
    end
    show(nil)
end
local function button(x,y,w,label,fn,active)
    local hover=hit(x,y-15,w,30,fn)
    if hover or active then rect(x,y-15,w,30,D.sel) end
    text(x+w/2,y,label,(active or hover) and D.ice or D.ink,18,5)
end
local function progress(v)
    return v.done and T.watched or clock(v.pos)..' / '..clock(v.duration)
end
local function home(w,h)
    rect(0,0,w,h,D.bg)
    if menu then return end
    local width=math.min(w-36,610)
    local x=math.floor((w-width)/2)
    local tall=h>=370 and width>=480
    local y=math.floor(h/2)-(tall and 146 or 80)
    local left=tall and x+190 or x
    if tall then D.logo(x,y+3) end
    text(left,y+19,'ESH Player',D.ink,31)
    button(x+width-120,y+19,120,T.language..'  F2',function() show('language') end)
    local hot=hit(left,y+56,x+width-left,38,function() show('files') end)
    rect(left,y+56,x+width-left,38,hot and '414141' or D.sel)
    text(left+12,y+75,'>',D.ice,20)
    text(left+36,y+75,T.open)
    text(x+width-14,y+75,'O',D.ice,17,6)
    if tall then text(left,y+119,T.drop,D.dim,17) end
    y=y+(tall and 175 or 120)
    local hover=hit(x,y-16,width,32,function() show('history') end)
    text(x,y,T.recent,hover and D.ink or D.ice)
    text(x+width,y,T.all_history..'  I',hover and D.ink or D.dim,16,6)
    rect(x,y+17,width,1,D.line)
    if #L.history==0 then text(x,y+40,T.no_history,D.dim,17) end
    for i=1,math.min(3,#L.history,math.floor((h-y-20)/36)) do
        local v=L.history[i]
        local yy=y+36*i
        local over=hit(x,yy-16,width,32,function() open(v.path) end)
        if over then rect(x,yy-16,width,32,D.sel) end
        text(x+6,yy,name(v.path),D.ink,18,4,width-160)
        text(x+width-6,yy,progress(v),D.dim,16,6)
    end
end
local function panel(w,h)
    local width=math.min(w,560)
    local x=w-width
    rect(x,0,width,h,D.base)
    rect(x,0,1,h,D.line)
    text(x+18,24,T[menu],D.ice,21)
    text(w-60,24,#rows==0 and '0' or selected..' / '..#rows,D.dim,16,6)
    button(w-48,24,36,'×',function() show(nil) end)
    local y=48
    if menu=='files' then
        text(x+18,57,L.dir,D.dim,16,4,width-36)
        y=78
    end
    rect(x+16,y-1,width-32,1,D.line)
    local count=math.max(1,math.floor((h-y-44)/34))
    local start=clamp(selected-math.floor(count/2),1,#rows-count+1)
    if #rows==0 then text(x+18,y+28,T.empty,D.dim) end
    for i=start,math.min(#rows,start+count-1) do
        local v=rows[i]
        local over=hit(x+8,y,width-16,34,function() choose(i) end)
        if selected==i or over then rect(x+8,y,width-16,34,selected==i and D.sel or '252525') end
        if selected==i then rect(x+8,y,2,34,D.ice) end
        local active=v.active or L.is_current(v)
        text(x+19,y+17,active and '>' or string.format('%02d',i),active and D.ice or D.dim,16)
        local extra=menu=='history' and 150 or 0
        text(x+56,y+17,v.name or name(v.path),v.dir and D.ice or D.ink,18,4,width-76-extra)
        if extra>0 then text(w-18,y+17,progress(v),D.dim,16,6) end
        y=y+34
    end
    rect(x+16,h-39,width-32,1,D.line)
    text(x+18,h-20,T.keys..(menu=='history' and '   '..T.remove or ''),D.dim,16,4,width-36)
end

local function toggle() cmd('cycle','pause'); wake() end
local function full() cmd('cycle','fullscreen') end
local function volume(v)
    mp.set_property_number('volume',clamp(v,0,100))
    mp.set_property_bool('mute',false)
    wake()
end
local function jump(delta)
    cmd('seek',delta,'relative+exact')
    wake()
end
local function step(delta)
    local i=num('playlist-pos',0)+delta
    if i>=0 and i<num('playlist-count',0) then cmd('playlist-play-index',i) end
end
local function slider(x,y,w,ratio,fn)
    local over=hit(x,y-11,w,22,function() fn(clamp((mx-x)/w,0,1)) end,true)
    local n=math.floor(w*clamp(ratio,0,1))
    rect(x,y-2,w,4,'484848')
    rect(x,y-2,n,4,D.ice)
    rect(x+clamp(n-2,0,w-4),y-6,4,12,over and 'FFFFFF' or D.ice)
    return over
end
local function controls(w,h)
    local dur,pos=num('duration',0),num('time-pos',0)
    local y=h-24
    rect(0,0,w,36,D.base)
    text(14,18,get('filename',''),D.ink,18,4,w-138)
    if w<850 then button(w-114,18,104,T.actions,function() show('actions') end)
    else button(w-114,18,104,T.queue..'  P',function() show('queue') end) end
    rect(0,h-62,w,62,D.base)
    if slider(14,h-52,w-28,dur>0 and pos/dur or 0,function(f)
        if dur>0 then cmd('seek',f*dur,'absolute+exact') end
    end) and dur>0 then
        local cx=clamp(mx,52,w-52)
        rect(cx-48,h-95,96,28,D.base)
        text(cx,h-81,clock(dur*(mx-14)/(w-28)),D.ice,17,5)
    end
    button(6,y,36,'|<',function() step(-1) end)
    button(42,y,40,bool('pause') and '▶' or 'Ⅱ',toggle,true)
    button(82,y,36,'>|',function() step(1) end)
    text(131,y,clock(pos)..' / '..clock(dur),D.ink,17)
    local x=w-10
    local function right(size,label,fn)
        x=x-size
        button(x,y,size,label,fn)
    end
    right(44,'[ ]',full)
    local vol=num('volume',0)
    local muted=bool('mute')
    if w>=482 then
        x=x-102
        slider(x+6,y,90,muted and 0 or vol/100,function(f) volume(math.floor(f*100+.5)) end)
    end
    right(58,muted and T.muted or math.floor(vol+.5)..'%',function() cmd('cycle','mute') end)
    if w>=665 then
        right(104,T.sub..' S',function() show('sub') end)
        right(76,T.audio..' A',function() show('audio') end)
    end
    if w>=850 then
        right(104,T.history..' I',function() show('history') end)
        right(92,T.files..' O',function() show('files') end)
    end
end
-- Render the overlay at the output resolution with scaled logical coordinates.
local ui_scale=clamp(tonumber(os.getenv('ESH_UI_SCALE')) or 1, 0.75, 4)
local scale=1
local function paint()
    local w,h=mp.get_osd_size()
    if w<1 or h<1 then return end
    scale=math.min(ui_scale,w/416,h/236)
    w,h=math.floor(w/scale),math.floor(h/scale)
    targets={}
    D.begin(w,h)
    if not playing then home(w,h)
    elseif visible and not menu then controls(w,h) end
    if menu then panel(w,h) end
    if untilTime>mp.get_time() then
        local y=h-100
        rect(w/2-145,y-18,290,36,D.sel)
        text(w/2,y,notice,D.alert,18,5)
    end
    D.finish()
end
local redraw=mp.add_timeout(0,paint)
render=function() if not redraw:is_enabled() then redraw:resume() end end
mp.observe_property('osd-dimensions','native',render)
mp.register_event('playback-restart',render)
for _,prop in ipairs({'volume','mute','pause','playlist-count'}) do
    mp.observe_property(prop,'native',render)
end
mp.add_periodic_timer(.25,function()
    if untilTime>0 and untilTime<=mp.get_time() then untilTime=0; render() end
    if not playing or menu or not visible then return end
    if mp.get_time()-lastMove>2 and not drag and not bool('pause') then
        visible=false
        render()
    elseif not bool('pause') then render() end
end)
mp.register_event('file-loaded',function()
    playing,menu=true,nil
    wake()
end)
mp.register_event('end-file',function(e)
    playing,menu,drag=false,nil,nil
    if e.reason=='error' then hint('!  '..T.playback) end
    render()
end)

local function move(delta)
    if menu then selected=clamp(selected+delta,1,#rows); render()
    elseif playing then volume(num('volume',0)-delta*5) end
end
local function accept()
    if menu then choose(selected)
    elseif playing then toggle()
    else show('files') end
end
local function escape()
    if menu then show(nil)
    elseif bool('fullscreen') then full()
    else visible=false; render() end
end
local function bind(keys,fn,repeatable)
    for k in keys:gmatch('%S+') do mp.add_forced_key_binding(k,'esh-'..k,fn,{repeatable=repeatable}) end
end
for key,keys in pairs({files='o щ',history='i ш',queue='p з',audio='a ф',sub='s ы'}) do
    bind(keys,function() if playing or key=='files' or key=='history' then show(key) end end)
end
bind('F2',function() show('language') end)
bind('j о DOWN WHEEL_DOWN',function() move(1) end,true)
bind('k л UP WHEEL_UP',function() move(-1) end,true)
bind('h р LEFT',function()
    if menu=='files' and rows[1] and rows[1].name=='..' then choose(1)
    elseif menu then show(nil)
    elseif playing then jump(-5) end
end,true)
bind('l д RIGHT',function() if menu then choose(selected) elseif playing then jump(5) end end,true)
bind('n т',function() if playing then step(1) end end)
bind('b и',function() if playing then step(-1) end end)
bind('f а',full)
bind('m ь',function() cmd('cycle','mute'); wake() end)
bind('x ч',function() if playing then cmd('stop') end end)
bind('q й',function() cmd('quit') end)
bind('ENTER SPACE',accept)
bind('ESC',escape)
bind('DEL',function()
    if menu~='history' or not rows[selected] then return end
    table.remove(rows,selected)
    selected=clamp(selected,1,#rows)
    L.save()
    render()
end)
local function pointer()
    local p=mp.get_property_native('mouse-pos')
    if p then mx,my=p.x/scale,p.y/scale end
end
local function target()
    for _,t in ipairs(targets) do if inside(t.x,t.y,t.w,t.h) then return t end end
end
bind('MOUSE_MOVE',function()
    pointer()
    if drag then drag() end
    wake()
end)
bind('MOUSE_LEAVE',function() mx,my,drag=-1,-1,nil; render() end)
bind('MBTN_RIGHT',function() if menu then show(nil) else show(playing and 'actions' or 'files') end end)
mp.add_forced_key_binding('MBTN_LEFT','esh-click',function(e)
    if e.event=='up' then drag=nil; return end
    if e.event~='down' and e.event~='press' then return end
    pointer()
    local t=target()
    if t then
        if t.slider and e.event=='down' then drag=t.fn end
        t.fn()
    elseif menu then
        local w=mp.get_osd_size()
        if mx<math.floor(w/scale)-560 then show(nil) end
    elseif playing then toggle() end
    wake()
end,{complex=true})
bind('MBTN_LEFT_DBL',function()
    if playing and not menu and not target() then full() end
end)

local first=L.history[1]
if os.getenv('ESH_MODE')=='resume' and first and not first.done then open(first.path) end
