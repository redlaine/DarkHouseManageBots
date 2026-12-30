-- Local roster templates. No commands are constructed from stored names,
-- role values or specialization strings. Only the fixed class token map
-- is exposed to the normal, validated recruitment queue.
DHMB_Composition={}
local C=DHMB_Composition
local L=DHMB_L
local classes={
    {"WARRIOR","warrior"},{"PALADIN","paladin"},{"HUNTER","hunter"},{"ROGUE","rogue"},{"PRIEST","priest"},
    {"DEATHKNIGHT","dk"},{"SHAMAN","shaman"},{"MAGE","mage"},{"WARLOCK","warlock"},{"DRUID","druid"},
}
local tokens={}
for _,entry in ipairs(classes) do tokens[entry[1]]=entry[2] end
local roles={"TANK","HEALER","DAMAGER"}
local sizes={[5]=true,[10]=true,[25]=true,[40]=true}
function C.Token(class) return tokens[class] end
function C.IsSize(size) return sizes[size]==true end
local function integer(value,max)
    return type(value)=="number" and value>=0 and value<=max and value==math.floor(value)
end
local function total(t)
    local n=0; for _,v in pairs(t) do n=n+v end; return n
end
local function name(raw)
    if type(raw)~="string" then return end
    local v=raw:match("^%s*(.-)%s*$")
    if #v>0 and #v<=64 and not v:find("[%c|]") then return v end
end
C.Name=name
local function specName(raw)
    return type(raw)=="string" and #raw>0 and #raw<=72 and raw:match("^[%a%- ]+$")
end
-- Reject invalid quotas rather than coercing arbitrary SavedVariables into
-- recruitment requests. Saved snapshots contain counts only, never names/GUIDs.
function C.Validate(raw)
    if type(raw)~="table" or not C.IsSize(raw.size) or
        (raw.mode~="PVE" and raw.mode~="PVP") or type(raw.classes)~="table" or
        type(raw.roles)~="table" or type(raw.specs)~="table" then return end
    local p={size=raw.size,mode=raw.mode,classes={},roles={},specs={}}
    for k,v in pairs(raw.classes) do
        if not tokens[k] or not integer(v,p.size) then return end
        if v>0 then p.classes[k]=v end
    end
    if total(p.classes)>p.size then return end
    for k,v in pairs(raw.roles) do
        if (k~="TANK" and k~="HEALER" and k~="DAMAGER") or not integer(v,p.size) then return end
        if v>0 then p.roles[k]=v end
    end
    if total(p.roles)>p.size then return end
    for class,values in pairs(raw.specs) do
        if not tokens[class] or type(values)~="table" then return end
        local out={}
        for spec,n in pairs(values) do
            if not specName(spec) or not integer(n,p.size) then return end
            if n>0 then out[spec]=n end
        end
        if total(out)>(p.classes[class] or 0) then return end
        if next(out) then p.specs[class]=out end
    end
    return p
end
function C.CleanStore(raw)
    local out,keys={},{}
    if type(raw)~="table" then return out end
    for k in pairs(raw) do if name(k)==k and type(k)=="string" then keys[#keys+1]=k end end
    table.sort(keys)
    local n=0
    for _,key in ipairs(keys) do
        local p=C.Validate(raw[key])
        if p and n<20 then out[key]=p; n=n+1 end
    end
    return out
end
-- Targets for the OTHER slots, then add the current player's class.
-- These are editable examples, not optimal-composition or spec promises.
local presets={
    PVE={
        [5] ={{0,1,1,0,1,0,0,1,0,0},{1,1,3}},
        [10]={{1,2,1,0,1,0,1,1,1,1},{2,2,6}},
        [25]={{2,3,2,2,3,2,3,2,2,3},{2,5,18}},
        [40]={{4,5,4,3,5,3,4,4,3,4},{3,8,29}},
    },
    PVP={
        [5] ={{0,1,0,1,1,0,0,1,0,0},{0,2,3}},
        [10]={{0,1,0,1,2,0,1,2,1,1},{0,3,7}},
        [25]={{2,3,2,2,3,2,3,3,2,2},{0,6,19}},
        [40]={{4,5,3,3,5,3,4,5,3,4},{0,10,30}},
    },
}
function C.Preset(size,mode,playerClass)
    local raw=presets[mode] and presets[mode][size]
    if not raw then return end
    local p={size=size,mode=mode,classes={},roles={},specs={}}
    for i,entry in ipairs(classes) do p.classes[entry[1]]=raw[1][i] end
    if tokens[playerClass] then p.classes[playerClass]=p.classes[playerClass]+1 end
    for i,role in ipairs(roles) do p.roles[role]=raw[2][i] end
    return C.Validate(p)
end
function C.Current(api)
    local _,_,members=api.Roster()
    local count,limit,group=api.RecruitmentSlots()
    local current={count=count,limit=limit,group=group,classes={},roles={},specs={},observed=0}
    local function add(class,role,spec)
        if tokens[class] then
            current.classes[class]=(current.classes[class] or 0)+1
            current.observed=current.observed+1
            if specName(spec) then
                local c=current.specs[class] or {}
                current.specs[class]=c; c[spec]=(c[spec] or 0)+1
            end
        end
        if role=="TANK" or role=="HEALER" or role=="DAMAGER" then
            current.roles[role]=(current.roles[role] or 0)+1
        end
    end
    local _,playerClass=UnitClass("player")
    add(playerClass,UnitGroupRolesAssigned and UnitGroupRolesAssigned("player"))
    for _,m in ipairs(members) do
        local info=m.bot and api.Info(m)
        add(m.class,m.role,info and info.spec)
    end
    current.known=current.observed==count and #members+1==count
    return current
end
function C.Capture(current,mode)
    local size
    for _,n in ipairs({5,10,25,40}) do
        if n>=current.count and n>=current.limit then size=n; break end
    end
    if not size then return end
    return C.Validate({size=size,mode=mode,classes=current.classes,roles=current.roles,specs=current.specs})
end
function C.Deficits(p,current)
    local out,n={},0
    for _,entry in ipairs(classes) do
        local class=entry[1]
        local missing=math.max(0,(p.classes[class] or 0)-(current.classes[class] or 0))
        if missing>0 then out[class]=missing; n=n+missing end
    end
    local free=math.max(0,math.min(p.size,current.limit)-current.count)
    return out,n,free
end

function C.Create(api,back)
    local B,Label,Tip=api.Button,api.Label,api.Tooltip
    local frame=api.Window("DHMBComposition",640,505)
    local view={frame=frame,rows={},roleRows={}}
    local store=api.ProfileStore
    local quick=api.Quick
    local _,playerClass=UnitClass("player")
    local current=C.Current(api)
    view.draft=C.Preset(current.limit,"PVE",playerClass) or C.Preset(5,"PVE",playerClass)
    local roleNames={TANK=L("Танк"),HEALER=L("Лекарь"),DAMAGER=L("ДД")}
    Label(frame,"GameFontNormalLarge",L("Шаблоны состава"),18,-16,560)
    view.choose=B(frame,L("Выбрать шаблон"),236,18,-45)
    view.size=B(frame,"",103,264,-45)
    view.mode=B(frame,"",83,376,-45)
    view.capture=B(frame,L("Снять состав"),150,470,-45)
    view.count=Label(frame,"GameFontHighlightSmall","",18,-80,604)
    view.notice=Label(frame,"GameFontHighlightSmall","",18,-98,604)
    Label(frame,"GameFontNormalSmall",L("Класс"),18,-119,128)
    Label(frame,"GameFontNormalSmall",L("План"),151,-119,94)
    Label(frame,"GameFontNormalSmall",L("Есть"),264,-119,47)
    Label(frame,"GameFontNormalSmall",L("Нужно"),317,-119,47)
    Label(frame,"GameFontNormalSmall",L("Роль"),375,-119,105)
    Label(frame,"GameFontNormalSmall",L("План"),482,-119,85)
    Label(frame,"GameFontNormalSmall",L("Есть"),583,-119,36)

    local function dirty()
        quick:ClearNote()
        view.loaded=nil
        view:Refresh()
    end
    local function adjustClass(class,delta)
        local p=view.draft
        local n=(p.classes[class] or 0)+delta
        if n<0 or total(p.classes)+delta>p.size then return end
        if n==0 then p.classes[class]=nil else p.classes[class]=n end
        -- Reducing the class quota invalidates its saved spec snapshot;
        -- increasing it preserves known desired spec counts.
        if delta<0 and p.specs[class] and total(p.specs[class])>n then p.specs[class]=nil end
        dirty()
    end
    local function adjustRole(role,delta)
        local p=view.draft
        local n=(p.roles[role] or 0)+delta
        if n<0 or total(p.roles)+delta>p.size then return end
        if n==0 then p.roles[role]=nil else p.roles[role]=n end
        dirty()
    end
    for i,entry in ipairs(classes) do
        local class=entry[1]
        local row=CreateFrame("Frame",nil,frame)
        local y=-137-(i-1)*24
        row:SetPoint("TOPLEFT",18,y); row:SetSize(132,22); row:EnableMouse(true)
        row.nameText=Label(row,"GameFontHighlightSmall",api.ClassNames[class] or class,0,-5,130)
        local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if color then row.nameText:SetTextColor(color.r,color.g,color.b) end
        row.classToken=class
        row.minus=B(frame,"-",26,151,y)
        row.plus=B(frame,"+",26,221,y)
        row.minus:SetHeight(22); row.plus:SetHeight(22)
        row.want=Label(frame,"GameFontNormal","",182,y-5,38)
        row.have=Label(frame,"GameFontHighlight","",264,y-5,45)
        row.need=Label(frame,"GameFontHighlight","",317,y-5,45)
        row.minus:SetScript("OnClick",function() adjustClass(class,-1) end)
        row.plus:SetScript("OnClick",function() adjustClass(class,1) end)
        view.rows[class]=row
    end
    for i,role in ipairs(roles) do
        local key=role
        local y=-137-(i-1)*26
        local row={}
        Label(frame,"GameFontHighlightSmall",roleNames[key],375,y-5,101)
        row.minus=B(frame,"-",24,482,y)
        row.plus=B(frame,"+",24,543,y)
        row.minus:SetHeight(22); row.plus:SetHeight(22)
        row.want=Label(frame,"GameFontNormal","",513,y-5,28)
        row.have=Label(frame,"GameFontHighlight","",586,y-5,34)
        row.minus:SetScript("OnClick",function() adjustRole(key,-1) end)
        row.plus:SetScript("OnClick",function() adjustRole(key,1) end)
        view.roleRows[key]=row
    end
    view.classTotal=Label(frame,"GameFontHighlightSmall","",375,-226,247)
    view.roleTotal=Label(frame,"GameFontHighlightSmall","",375,-246,247)
    view.specTotal=Label(frame,"GameFontHighlightSmall","",375,-266,247)
    Label(frame,"GameFontHighlightSmall",L("Наведи на класс, чтобы сравнить спеки."),375,-286,247)
    Label(frame,"GameFontHighlightSmall",L("Роли и спеки — ориентиры. Добор только по классу."),375,-323,247)
    Label(frame,"GameFontNormalSmall",L("Имя шаблона"),18,-397,100)
    local input=CreateFrame("EditBox","DHMBCompositionName",frame,"InputBoxTemplate")
    input:SetPoint("TOPLEFT",125,-390); input:SetSize(235,24); input:SetAutoFocus(false); input:SetMaxLetters(32)
    input:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    input:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    view.name=input
    view.save=B(frame,L("Сохранить"),116,369,-390)
    view.delete=B(frame,L("Удалить"),132,490,-390)
    view.recruit=B(frame,L("Добрать одного"),244,18,-429)
    view.quick=B(frame,L("Быстрый набор"),192,272,-429)
    view.quick:SetScript("OnClick",function()
        if quick:Active() then quick:Stop() else quick:Offer(view.draft) end
    end)
    Tip(view.quick,L("Быстрый набор"),L("Набор по классам до выбранного размера. Закрытие окна останавливает набор."))
    frame:SetScript("OnHide",function() quick:Stop() end)
    B(frame,L("Назад"),148,474,-429):SetScript("OnClick",function() frame:Hide(); back() end)
    view.status=Label(frame,"GameFontHighlightSmall","",18,-465,604)
    tinsert(UISpecialFrames,"DHMBComposition")

    local function apply(p,loaded)
        quick:ClearNote()
        view.draft=p; view.loaded=loaded
        input:SetText(loaded or "")
        view:Refresh()
    end
    local function menu(title,items)
        table.insert(items,1,{text=title,isTitle=true,notCheckable=true})
        EasyMenu(items,api.Picker,"cursor",0,0,"MENU",5)
    end
    view.choose:SetScript("OnClick",function()
        local items={}
        for _,mode in ipairs({"PVE","PVP"}) do
            local sub={}
            for _,size in ipairs({5,10,25,40}) do
                local targetMode,targetSize=mode,size
                sub[#sub+1]={text=targetMode.." "..targetSize,notCheckable=true,func=function()
                    local _,class=UnitClass("player")
                    apply(C.Preset(targetSize,targetMode,class),nil)
                end}
            end
            items[#items+1]={text=mode,notCheckable=true,hasArrow=true,menuList=sub}
        end
        local keys={}
        for k in pairs(store) do keys[#keys+1]=k end
        table.sort(keys)
        for i=1,#keys,8 do
            local sub={}
            local last=math.min(i+7,#keys)
            for j=i,last do
                local key=keys[j]
                sub[#sub+1]={text=api.DisplayText(key),notCheckable=true,func=function()
                    local p=C.Validate(store[key])
                    if p then apply(p,key) end
                end}
            end
            items[#items+1]={text=L("Свои шаблоны").." "..i.."-"..last,notCheckable=true,hasArrow=true,menuList=sub}
        end
        menu(L("Выбрать шаблон"),items)
    end)
    view.size:SetScript("OnClick",function()
        local items={}
        for _,size in ipairs({5,10,25,40}) do
            local n=size
            items[#items+1]={text=tostring(n),notCheckable=true,disabled=total(view.draft.classes)>n or total(view.draft.roles)>n,
                func=function()
                    if total(view.draft.classes)<=n and total(view.draft.roles)<=n then view.draft.size=n; dirty() end
                end}
        end
        menu(L("Размер"),items)
    end)
    view.mode:SetScript("OnClick",function()
        view.draft.mode=view.draft.mode=="PVE" and "PVP" or "PVE"; dirty()
    end)
    view.capture:SetScript("OnClick",function()
        local p=C.Capture(C.Current(api),view.draft.mode)
        if p then apply(p,nil)
        else api.Message(L("Не удалось сохранить состав.")) end
    end)

    local function save(key,p)
        if not C.Validate(p) or not name(key) then return end
        local count=0
        for _ in pairs(store) do count=count+1 end
        if not store[key] and count>=20 then api.Message(L("Достигнут лимит шаблонов (20).")); return end
        store[key]=C.Validate(p)
        view.loaded=key; input:SetText(key); input:ClearFocus()
        api.Message(L("Шаблон сохранён: ")..api.DisplayText(key))
        view:Refresh()
    end
    StaticPopupDialogs.DHMB_COMPOSITION_REPLACE={
        text=L("Заменить шаблон «%s»?"),button1=L("Подтвердить"),button2=L("Отмена"),timeout=0,hideOnEscape=true,
        OnAccept=function(_,data) if data and store[data.key] then save(data.key,data.profile) end end,
    }
    StaticPopupDialogs.DHMB_COMPOSITION_DELETE={
        text=L("Удалить шаблон «%s»?"),button1=L("Подтвердить"),button2=L("Отмена"),timeout=0,hideOnEscape=true,
        OnAccept=function(_,data)
            if data and store[data.key] then
                store[data.key]=nil
                if view.loaded==data.key then view.loaded=nil end
                if name(input:GetText())==data.key then input:SetText("") end
                view:Refresh()
            end
        end,
    }
    view.save:SetScript("OnClick",function()
        local key=name(input:GetText())
        local p=C.Validate(view.draft)
        if not key or not p then api.Message(L("Укажи корректное имя шаблона.")); return end
        if store[key] then StaticPopup_Show("DHMB_COMPOSITION_REPLACE",api.DisplayText(key),nil,{key=key,profile=p})
        else save(key,p) end
    end)
    view.delete:SetScript("OnClick",function()
        local key=name(input:GetText())
        if key and store[key] then StaticPopup_Show("DHMB_COMPOSITION_DELETE",api.DisplayText(key),nil,{key=key})
        else api.Message(L("Шаблон не найден.")) end
    end)
    view.recruit:SetScript("OnClick",function()
        local p=C.Validate(view.draft)
        if not p then return end
        local current=C.Current(api)
        local deficits,_,free=C.Deficits(p,current)
        if free<=0 or not current.known then api.Message(L("Добор по шаблону сейчас недоступен.")); return end
        local items={}
        for _,entry in ipairs(classes) do
            local class=entry[1]
            if deficits[class] then
                local size,wanted=p.size,p.classes[class]
                items[#items+1]={text=(api.ClassNames[class] or class).."  +"..deficits[class],notCheckable=true,
                    func=function() api.ConfirmRecruit(class,size,wanted) end}
            end
        end
        if #items>0 then menu(L("Добрать одного"),items)
        else api.Message(L("Нет недостающих классов по шаблону.")) end
    end)

    function view:Refresh()
        if not frame:IsShown() then return end
        local p=self.draft
        local cur=C.Current(api)
        local deficits,missing,free=C.Deficits(p,cur)
        local active=quick:Active()
        local preview,reason
        if not active then preview,reason=quick:Preview(p) end
        local classTotal,roleTotal,specTotal=total(p.classes),total(p.roles),0
        local function specText(values)
            local keys,parts={},{}
            for k in pairs(values or {}) do keys[#keys+1]=k end
            table.sort(keys)
            for _,k in ipairs(keys) do parts[#parts+1]=api.DisplayText(k).." x"..values[k] end
            return #parts>0 and table.concat(parts,", ") or "-"
        end
        self.choose:SetText(self.loaded and api.DisplayText(self.loaded) or p.mode.." "..p.size.." / "..L("Шаблон"))
        self.size:SetText(L("Размер")..": "..p.size); self.mode:SetText(p.mode)
        self.count:SetText(cur.group.." "..cur.count.."/"..cur.limit.."   "..L("План")..": "..p.size)
        self.notice:SetText(L("Не хватает по классам")..": "..missing.."   "..L("Свободно для добора")..": "..(preview and preview.add or free))
        for _,entry in ipairs(classes) do
            local class=entry[1]
            local row=self.rows[class]
            local want,have=p.classes[class] or 0,cur.classes[class] or 0
            local need=deficits[class] or 0
            row.want:SetText(tostring(want)); row.have:SetText(tostring(have)); row.need:SetText(tostring(need))
            if need>0 then row.need:SetTextColor(1,.65,.3) else row.need:SetTextColor(.6,.9,.6) end
            if want>0 and not active then row.minus:Enable() else row.minus:Disable() end
            if classTotal<p.size and not active then row.plus:Enable() else row.plus:Disable() end
            local saved=p.specs[class]
            if saved then specTotal=specTotal+total(saved) end
            Tip(row,api.ClassNames[class] or class,
                L("Спеки шаблона")..": "..specText(saved).."\n"..L("Спеки состава")..": "..specText(cur.specs[class]))
        end
        for _,role in ipairs(roles) do
            local row=self.roleRows[role]
            local want,have=p.roles[role] or 0,cur.roles[role] or 0
            row.want:SetText(tostring(want)); row.have:SetText(tostring(have))
            if have<want then row.have:SetTextColor(1,.65,.3) else row.have:SetTextColor(.6,.9,.6) end
            if want>0 and not active then row.minus:Enable() else row.minus:Disable() end
            if roleTotal<p.size and not active then row.plus:Enable() else row.plus:Disable() end
        end
        self.classTotal:SetText(L("Классы в плане")..": "..classTotal.."/"..p.size)
        self.roleTotal:SetText(L("Роли в плане")..": "..roleTotal.."/"..p.size)
        self.specTotal:SetText(L("Сохранено спеков")..": "..specTotal)
        for _,b in ipairs({self.choose,self.size,self.mode,self.capture,self.save,self.delete}) do
            if active then b:Disable() else b:Enable() end
        end
        if missing>0 and free>0 and cur.known and not active then self.recruit:Enable() else self.recruit:Disable() end
        self.quick:SetText(active and L("Остановить набор") or L("Быстрый набор"))
        if active or preview then self.quick:Enable() else self.quick:Disable() end
        local status=quick:Status()
        if status then self.status:SetText(status)
        elseif preview then self.status:SetText(L("Быстрый набор: +%s ботов после подтверждения."):format(tostring(preview.add)))
        elseif cur.count<p.size and reason then self.status:SetText(reason)
        elseif not cur.known then self.status:SetText(L("Не все классы состава известны. Добор приостановлен."))
        elseif free==0 and missing>0 then self.status:SetText(L("Нет места для добора. Излишние участники не исключаются."))
        else self.status:SetText(L("Ничего не меняется без подтверждения игрока.")) end
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>20 and h>20 then frame:SetScale(math.min(1,(w-20)/640,(h-20)/505)) end
    end
    return view
end
