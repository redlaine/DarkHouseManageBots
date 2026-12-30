-- Original DarkHouse roster dashboard. No global chat hooks, no automatic whispers.
DHMB_Dashboard = {}
local L = DHMB_L

-- A separate compact grid keeps every raid subgroup visible, without
-- enlarging the main command panel or touching the in-game target.
local function CreateOverview(api)
    local B, Label, Tip = api.Button, api.Label, api.Tooltip
    local frame = api.Window("DHMBRaidOverview",252,248)
    local view={frame=frame,groups={}}
    Label(frame,"GameFontNormalLarge",L("Обзор состава"),18,-16,204)
    view.count=Label(frame,"GameFontHighlightSmall","",18,-42,216)
    local roles={TANK=L("Танк"),HEALER=L("Лекарь"),DAMAGER=L("ДД")}
    for i=1,8 do
        local group=CreateFrame("Frame",nil,frame)
        group:SetSize(218,140)
        group.heading=Label(group,"GameFontNormalSmall","",3,-1,164)
        Label(group,"GameFontNormalSmall","GS",169,-1,43)
        group.rows={}
        for j=1,5 do
            local row=B(group,"",218,0,-17-(j-1)*24)
            row:SetHeight(23)
            row.nameText=Label(row,"GameFontHighlightSmall","",5,-6,108)
            row.roleText=Label(row,"GameFontHighlightSmall","",116,-6,48)
            row.gsText=Label(row,"GameFontHighlightSmall","",169,-6,43)
            if row.nameText.SetWordWrap then row.nameText:SetWordWrap(false) end
            row:SetScript("OnClick",function(button,mouse)
                local m=button.member
                if not m or m.isSelf or not m.guid then return end
                if mouse=="RightButton" then api.Actions(m) else api.Select(m) end
            end)
            group.rows[j]=row
        end
        view.groups[i]=group
    end
    view.scan=B(frame,L("Запросить"),116,18,-200)
    view.scan:SetScript("OnClick",api.ScanMenu)
    view.stop=B(frame,L("Стоп"),85,139,-200)
    view.stop:SetScript("OnClick",api.Stop)
    view.status=Label(frame,"GameFontHighlightSmall","",18,-230,216)
    tinsert(UISpecialFrames,"DHMBRaidOverview")

    function view:Refresh()
        if not frame:IsShown() then return end
        local _,_,roster=api.Roster()
        local count,limit,groupName=api.RecruitmentSlots()
        local bins={}
        local raid=GetNumRaidMembers()>0
        for i=1,8 do bins[i]={} end
        local selfGroup=1
        if raid then
            for i=1,GetNumRaidMembers() do
                local name,_,subgroup=GetRaidRosterInfo(i)
                if name==UnitName("player") or UnitIsUnit("raid"..i,"player") then selfGroup=tonumber(subgroup) or 1; break end
            end
        end
        local _,class=UnitClass("player")
        local player={name=UnitName("player") or "?",class=class,subgroup=selfGroup,isSelf=true,online=true,
            role=UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")}
        local overflow={}
        local function place(m)
            local n=raid and tonumber(m.subgroup) or 1
            if n and bins[n] and #bins[n]<5 then bins[n][#bins[n]+1]=m
            else overflow[#overflow+1]=m end
        end
        place(player)
        for _,m in ipairs(roster) do place(m) end
        for _,m in ipairs(overflow) do
            for i=1,8 do
                if #bins[i]<5 then bins[i][#bins[i]+1]=m; break end
            end
        end
        local shownGroups={}
        local wanted=raid and math.min(8,math.ceil(math.max(count,limit)/5)) or 1
        -- Keep actual occupied subgroups even when the recruitment limit is
        -- lower or members were placed in a high-numbered subgroup.
        for i=1,8 do if #bins[i]>0 then shownGroups[#shownGroups+1]=i end end
        for i=1,8 do
            if #shownGroups>=wanted then break end
            if #bins[i]==0 then shownGroups[#shownGroups+1]=i end
        end
        table.sort(shownGroups)
        local cols=math.min(4,math.max(1,math.ceil(#shownGroups/2)))
        if #shownGroups==2 then cols=2 end
        local screenWidth,screenHeight=UIParent:GetWidth(),UIParent:GetHeight()
        local width,height=28+224*cols,126+144*math.ceil(#shownGroups/cols)
        frame:SetSize(width,height)
        if screenWidth and screenHeight and screenWidth>20 and screenHeight>20 then
            frame:SetScale(math.min(1,(screenWidth-20)/width,(screenHeight-20)/height))
        end
        view.count:SetWidth(width-36)
        view.count:SetText(groupName.." "..count.."/"..limit)
        local chosen=api.Target()
        for i,g in ipairs(view.groups) do g:Hide() end
        for index,groupId in ipairs(shownGroups) do
            local g,bin=view.groups[groupId],bins[groupId]
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT",14+((index-1)%cols)*224,-63-math.floor((index-1)/cols)*144)
            g.heading:SetText(L("Группа").." "..groupId.."   "..#bin.."/5")
            for j,row in ipairs(g.rows) do
                local m=bin[j]
                row.member=m
                if m then
                    local selected=chosen and chosen.guid and m.guid==chosen.guid
                    local name=(selected and "> " or "")..m.name
                    if m.isSelf then name=name.." ("..L("Вы")..")" end
                    row.nameText:SetText(name)
                    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.class]
                    if not m.online then row.nameText:SetTextColor(.55,.55,.55)
                    elseif color then row.nameText:SetTextColor(color.r,color.g,color.b)
                    else row.nameText:SetTextColor(1,1,1) end
                    row.roleText:SetText(roles[m.role] or "-")
                    local gear=not m.isSelf and api.Gear(m)
                    row.gsText:SetText(gear and gear.gs and tostring(gear.gs) or "-")
                    local info=not m.isSelf and api.Info(m)
                    local ilvl=gear and gear.average or info and info.ilvl
                    local status=m.isSelf and L("Вы") or not m.online and L("Офлайн") or m.bot and L("Бот") or L("Не проверен")
                    Tip(row,m.name,(api.ClassNames[m.class] or "?").." / "..status..
                        "\n"..L("Роль")..": "..(roles[m.role] or "-").." / iLvl: "..(ilvl or "-").." / GS: "..(gear and gear.gs or "-")..
                        (m.isSelf and "" or "\n"..L("ЛКМ — выбрать для запроса. ПКМ — действия участника.")))
                    if not m.isSelf and m.guid then row:Enable() else row:Disable() end
                else
                    row.nameText:SetText(L("Свободно"))
                    row.nameText:SetTextColor(.55,.55,.55)
                    row.roleText:SetText(""); row.gsText:SetText("")
                    row:SetScript("OnEnter",nil); row:SetScript("OnLeave",nil)
                    row:Disable()
                end
            end
            g:Show()
        end
        view.scan:ClearAllPoints(); view.scan:SetPoint("TOPLEFT",18,-height+61)
        view.stop:ClearAllPoints(); view.stop:SetPoint("TOPLEFT",139,-height+61)
        view.status:ClearAllPoints(); view.status:SetPoint("TOPLEFT",18,-height+30)
        view.status:SetWidth(width-36)
        local scan=api.ScanState()
        local busy=scan.state=="running"
        if busy then
            view.scan:Disable(); view.stop:Enable()
            view.status:SetText(L("Запрос: ")..math.min(scan.index,scan.total).."/"..scan.total)
        else
            if #roster>0 then view.scan:Enable() else view.scan:Disable() end
            view.stop:Disable()
            view.status:SetText(chosen and chosen.name or L("Не выбран"))
        end
    end
    return view
end

-- Use one definition for summary, filter and tooltips. A real player or an
-- unverified participant is never labeled a confirmed bot.
local function MemberData(m,api)
    local info,gear,state=api.Info(m),api.Gear(m),api.Strategies(m)
    local inspected=gear and not gear.failure and type(gear.gs)=="number" and type(gear.average)=="number"
    local d={spec=m.bot and info and info.spec~=nil or false,
        co=m.bot and state and state.co~=nil or false,
        nc=m.bot and state and state.nc~=nil or false,
        inspected=inspected and true or false,
        gs=inspected and gear.gs or nil,
        ilvl=inspected and gear.average or nil,
        displayIlvl=inspected and gear.average or info and info.ilvl,
        displaySpec=info and info.spec}
    d.complete=m.bot and d.spec and d.co and d.nc and d.inspected or false
    return d
end

-- Read-only aggregate of exact strategy names from validated bot replies.
-- A missing reply is not treated as an inactive strategy. No changes or
-- automatic chat sends can originate from this view.
local function CreateStrategyView(api,back)
    local B,Label,Tip=api.Button,api.Label,api.Tooltip
    local frame=api.Window("DHMBStrategyView",540,385)
    local view={frame=frame,mode="co",page=1,rows={}}
    Label(frame,"GameFontNormalLarge",L("Стратегии состава"),18,-16,460)
    view.count=Label(frame,"GameFontHighlightSmall","",18,-43,504)
    view.coverage=Label(frame,"GameFontHighlightSmall","",18,-60,504)
    local coButton=B(frame,L("Бой"),145,18,-78)
    local ncButton=B(frame,L("Вне боя"),145,168,-78)
    coButton:SetScript("OnClick",function() view.mode,view.page="co",1; view:Refresh() end)
    ncButton:SetScript("OnClick",function() view.mode,view.page="nc",1; view:Refresh() end)
    Label(frame,"GameFontNormalSmall",L("Активные стратегии"),18,-110,250)
    Label(frame,"GameFontNormalSmall",L("Включено"),276,-110,80)
    Label(frame,"GameFontNormalSmall",L("Не включено"),358,-110,80)
    Label(frame,"GameFontNormalSmall",L("Нет данных"),440,-110,82)
    for i=1,8 do
        local row=CreateFrame("Frame",nil,frame)
        row:SetPoint("TOPLEFT",18,-128-(i-1)*22)
        row:SetSize(504,21); row:EnableMouse(true)
        row.nameText=Label(row,"GameFontHighlightSmall","",0,-3,250)
        if row.nameText.SetWordWrap then row.nameText:SetWordWrap(false) end
        row.onText=Label(row,"GameFontHighlightSmall","",258,-3,72)
        row.offText=Label(row,"GameFontHighlightSmall","",340,-3,72)
        row.unknownText=Label(row,"GameFontHighlightSmall","",422,-3,72)
        row.onText:SetTextColor(.4,1,.5)
        row.offText:SetTextColor(.9,.85,.7)
        row.unknownText:SetTextColor(.8,.8,.8)
        view.rows[i]=row
    end
    view.empty=Label(frame,"GameFontHighlightSmall","",18,-133,504)
    view.prev=B(frame,"<",35,18,-320)
    view.next=B(frame,">",35,99,-320)
    view.pages=Label(frame,"GameFontHighlightSmall","",56,-326,44)
    view.prev:SetScript("OnClick",function() view.page=view.page-1; view:Refresh() end)
    view.next:SetScript("OnClick",function() view.page=view.page+1; view:Refresh() end)
    view.scan=B(frame,L("Запросить"),130,144,-320)
    view.scan:SetScript("OnClick",api.ScanMenu)
    view.stop=B(frame,L("Стоп"),82,279,-320)
    view.stop:SetScript("OnClick",api.Stop)
    B(frame,L("Назад"),145,375,-320):SetScript("OnClick",function() frame:Hide(); back() end)
    view.status=Label(frame,"GameFontHighlightSmall","",18,-351,504)
    tinsert(UISpecialFrames,"DHMBStrategyView")
    function view:Refresh()
        if not frame:IsShown() then return end
        local _,_,members=api.Roster()
        local online,bots=0,0
        local checked,unknown,counts={},{},{}
        for _,m in ipairs(members) do
            if m.online then
                online=online+1
                if m.bot then
                    bots=bots+1
                    local state=api.Strategies(m)
                    local mode=state and state[self.mode]
                    if mode then
                        checked[#checked+1]={name=m.name,state=mode}
                        for name,enabled in pairs(mode) do
                            if type(name)=="string" and enabled then counts[name]=(counts[name] or 0)+1 end
                        end
                    else unknown[#unknown+1]=api.DisplayText(m.name) end
                end
            end
        end
        view.count:SetText(L("Подтверждённые боты")..": "..bots.."/"..online.."   "..L("Не проверены")..": "..(online-bots))
        view.coverage:SetText(L("Получены стратегии")..": "..#checked.."/"..bots.."   "..L("Нет данных")..": "..#unknown)
        local list={}
        for name,n in pairs(counts) do list[#list+1]={name=name,n=n} end
        table.sort(list,function(a,b) if a.n~=b.n then return a.n>b.n end return a.name<b.name end)
        local pages=math.max(1,math.ceil(#list/8))
        view.page=math.max(1,math.min(pages,view.page))
        view.pages:SetText(view.page.." / "..pages)
        if view.page>1 then view.prev:Enable() else view.prev:Disable() end
        if view.page<pages then view.next:Enable() else view.next:Disable() end
        if view.mode=="co" then coButton:Disable(); ncButton:Enable()
        else coButton:Enable(); ncButton:Disable() end
        if #list==0 then
            view.empty:SetText(#checked==0 and L("Запроси стратегии группы, чтобы заполнить список.") or L("В полученных ответах нет активных стратегий."))
            view.empty:Show()
        else view.empty:Hide() end
        local function names(values)
            return #values>0 and table.concat(values,", ") or "-"
        end
        for i,row in ipairs(view.rows) do
            local entry=list[(view.page-1)*8+i]
            row.strategy=entry and entry.name
            if entry then
                local on,off={},{}
                for _,m in ipairs(checked) do
                    local bin=m.state[entry.name] and on or off
                    bin[#bin+1]=api.DisplayText(m.name)
                end
                local title=api.DisplayText(entry.name)
                row.nameText:SetText(title)
                row.onText:SetText(tostring(#on))
                row.offText:SetText(tostring(#off))
                row.unknownText:SetText(tostring(#unknown))
                Tip(row,title,L("Включено")..": "..names(on).."\n"..L("Не включено")..": "..names(off).."\n"..L("Нет данных")..": "..names(unknown))
                row:Show()
            else row:Hide() end
        end
        local scan=api.ScanState()
        if scan.state=="running" then
            view.scan:Disable(); view.stop:Enable()
            view.status:SetText(L("Запрос: ")..math.min(scan.index,scan.total).."/"..scan.total)
        else
            if #members>0 then view.scan:Enable() else view.scan:Disable() end
            view.stop:Disable()
            view.status:SetText(L("Наведи курсор на стратегию, чтобы увидеть участников."))
        end
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>20 and h>20 then frame:SetScale(math.min(1,(w-20)/540,(h-20)/385)) end
    end
    return view
end

-- Read-only summary of received data, not a combat readiness verdict.
local function CreateSummary(api,showIncomplete,showStrategies,showTemplates)
    local B, Label, Tip=api.Button,api.Label,api.Tooltip
    local frame=api.Window("DHMBRosterSummary",540,365)
    local view={frame=frame}
    Label(frame,"GameFontNormalLarge",L("Сводка состава"),18,-16,460)
    view.count=Label(frame,"GameFontHighlightSmall","",18,-43,504)
    Label(frame,"GameFontNormal",L("Роли в составе (включая вас)"),18,-70,504)
    view.roles={}
    local roleLabels={{"TANK",L("Танк")},{"HEALER",L("Лекарь")},{"DAMAGER",L("ДД")},{"NONE",L("Без роли")}}
    for i,r in ipairs(roleLabels) do
        local x=18+(i-1)*126
        Label(frame,"GameFontHighlightSmall",r[2],x,-92,121)
        view.roles[r[1]]=Label(frame,"GameFontNormalLarge","-",x,-109,121)
    end
    Label(frame,"GameFontNormal",L("Данные других участников"),18,-145,504)
    view.online=Label(frame,"GameFontHighlightSmall","",18,-166,504)
    local function metric(key,title,x,y)
        Label(frame,"GameFontHighlightSmall",title,x,y,177)
        view[key]=Label(frame,"GameFontNormal","-",x+180,y-1,67)
    end
    metric("bots",L("Подтверждённые боты"),18,-191)
    metric("gear",L("Успешный осмотр"),276,-191)
    metric("spec",L("Спек"),18,-212)
    metric("co",L("Боевые стратегии"),18,-233)
    metric("nc",L("Внебоевые стратегии"),18,-254)
    metric("complete",L("Полные данные ботов"),18,-275)
    metric("gs",L("Средний GS"),276,-212)
    metric("ilvl",L("Средний iLvl"),276,-233)
    view.missing=Label(frame,"GameFontHighlightSmall","",276,-255,246)
    B(frame,L("Шаблоны"),245,276,-276):SetScript("OnClick",function() frame:Hide(); showTemplates() end)
    Label(frame,"GameFontHighlightSmall",L("Последние данные сессии, не оценка готовности к бою."),18,-305,504)
    view.filter=B(frame,L("Показать неполные"),245,18,-331)
    view.filter:SetScript("OnClick",function() frame:Hide(); showIncomplete() end)
    B(frame,L("Стратегии"),118,272,-331):SetScript("OnClick",function() frame:Hide(); showStrategies() end)
    B(frame,L("Закрыть"),125,395,-331):SetScript("OnClick",function() frame:Hide() end)
    Tip(view.filter,L("Показать неполные"),L("Показать онлайн-участников без полного набора данных; непроверенные игроки тоже могут попасть в список."))
    tinsert(UISpecialFrames,"DHMBRosterSummary")

    function view:Refresh()
        if not frame:IsShown() then return end
        local _,_,members=api.Roster()
        local count,limit,group=api.RecruitmentSlots()
        local roleCounts={TANK=0,HEALER=0,DAMAGER=0,NONE=0}
        local function addRole(role)
            if not role or roleCounts[role]==nil then role="NONE" end
            roleCounts[role]=roleCounts[role]+1
        end
        addRole(UnitGroupRolesAssigned and UnitGroupRolesAssigned("player"))
        local online,bots,gear,spec,co,nc,complete,missing,sumGS,sumIL=0,0,0,0,0,0,0,0,0,0
        for _,m in ipairs(members) do
            addRole(m.role)
            if m.online then
                online=online+1
                local d=MemberData(m,api)
                if m.bot then bots=bots+1 end
                if d.inspected then gear=gear+1; sumGS=sumGS+d.gs; sumIL=sumIL+d.ilvl end
                if d.spec then spec=spec+1 end
                if d.co then co=co+1 end
                if d.nc then nc=nc+1 end
                if d.complete then complete=complete+1 else missing=missing+1 end
            end
        end
        view.count:SetText(group.." "..count.."/"..limit)
        for k,v in pairs(roleCounts) do view.roles[k]:SetText(tostring(v)) end
        view.online:SetText(L("Онлайн (без вас)")..": "..online.."/"..#members.."   "..L("Офлайн")..": "..(#members-online))
        view.bots:SetText(bots.."/"..online)
        view.spec:SetText(spec.."/"..bots)
        view.co:SetText(co.."/"..bots)
        view.nc:SetText(nc.."/"..bots)
        view.complete:SetText(complete.."/"..bots)
        view.gear:SetText(gear.."/"..online)
        view.gs:SetText(gear>0 and tostring(math.floor(sumGS/gear+.5)) or "-")
        view.ilvl:SetText(gear>0 and tostring(math.floor(sumIL/gear+.5)) or "-")
        view.missing:SetText(L("Неполные данные")..": "..missing.."/"..online)
        if missing>0 then view.filter:Enable() else view.filter:Disable() end
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>20 and h>20 then frame:SetScale(math.min(1,(w-20)/540,(h-20)/365)) end
    end
    return view
end

function DHMB_Dashboard.Create(parent, api)
    local self = {page=1, class="ALL", role="ALL", search="", incomplete=false}
    local B, Label, Tip = api.Button, api.Label, api.Tooltip
    local frame = CreateFrame("Frame", "DHMBRosterDashboard", parent)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, -138)
    frame:SetSize(524, 353)
    self.frame = frame
    self.count = Label(frame, "GameFontHighlightSmall", "", 0, -1, 356)
    self.dataFilter=B(frame,L("Все данные"),155,367,0)
    self.dataFilter:SetSize(155,17)
    self.dataFilter:SetNormalFontObject("GameFontHighlightSmall")
    self.dataFilter:SetHighlightFontObject("GameFontHighlightSmall")
    Tip(self.dataFilter,L("Неполные данные"),L("Показать онлайн-участников без полного набора данных; непроверенные игроки тоже могут попасть в список."))
    self.dataFilter:SetScript("OnClick",function()
        self.incomplete=not self.incomplete; self.page=1; self:Refresh()
    end)
    local roles = {{"ALL", L("Все роли")}, {"TANK", L("Танк")}, {"HEALER", L("Лекарь")},
        {"DAMAGER", L("ДД")}, {"NONE", L("Без роли")}}
    local roleNames = {}
    for _, role in ipairs(roles) do roleNames[role[1]] = role[2] end
    local classes = {{"ALL", L("Все классы")}}
    for _, class in ipairs(DHMB_TalentClasses) do classes[#classes+1]={class[1], class[2]} end

    local function filterButton(list, field, x)
        local button = B(frame, list[1][2], 135, x, -18)
        button:SetNormalFontObject("GameFontHighlightSmall")
        button:SetHighlightFontObject("GameFontHighlightSmall")
        button:SetScript("OnClick", function()
            local menu = {}
            for _, item in ipairs(list) do
                local value, title = item[1], item[2]
                menu[#menu+1] = {text=title, checked=self[field]==value, func=function()
                    self[field], self.page = value, 1
                    button:SetText(title)
                    self:Refresh()
                end}
            end
            EasyMenu(menu, api.Picker, "cursor", 0, 0, "MENU", 5)
        end)
        return button
    end
    self.classButton=filterButton(classes,"class",0)
    self.roleButton=filterButton(roles,"role",140)
    Tip(self.roleButton,L("Роль"),L("Роль берётся из проверенных боевых стратегий или назначений группы. Если данных нет, роль неизвестна."))
    Label(frame, "GameFontHighlightSmall", L("Поиск имени"), 280, -24, 98)
    local search = CreateFrame("EditBox", "DHMBRosterSearch", frame, "InputBoxTemplate")
    self.searchBox=search
    search:SetSize(143, 23)
    search:SetPoint("TOPLEFT", 379, -18)
    search:SetAutoFocus(false)
    search:SetMaxLetters(48)
    search:SetScript("OnTextChanged", function(box)
        self.search, self.page = box:GetText() or "", 1
        self:Refresh()
    end)
    search:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
    self.headers={}
    local function title(key,text,x,w,defaultDescending)
        local button=CreateFrame("Button",nil,frame)
        button:SetSize(w,15); button:SetPoint("TOPLEFT",x,-45)
        button.label=Label(button,"GameFontNormalSmall",text,0,-2,w)
        button.title=text
        button.key=key
        button:SetScript("OnClick",function()
            if self.sortKey~=key then self.sortKey,self.descending=key,defaultDescending
            elseif self.descending==defaultDescending then self.descending=not defaultDescending
            else self.sortKey,self.descending=nil,nil end
            self.page=1
            self:Refresh()
        end)
        Tip(button,text,L("ЛКМ — сортировка; повторное нажатие меняет порядок, третье возвращает исходный список."))
        self.headers[key]=button
    end
    title("name",L("Имя / класс"),5,134,false)
    title("level",L("Ур."),141,30,true)
    title("spec",L("Спек"),175,83,false)
    title("ilvl","iLvl",260,40,true)
    title("gs","GS",302,48,true)
    title("role",L("Роль"),354,70,false)
    Label(frame,"GameFontNormalSmall",L("Статус"),425,-47,92)
    self.rows = {}
    local size=7
    for i=1,size do
        local row=B(frame,"",522,0,-62-(i-1)*25)
        row.nameText=Label(row,"GameFontHighlightSmall","",7,-1,136)
        row.classText=Label(row,"GameFontHighlightSmall","",7,-13,136)
        row.levelText=Label(row,"GameFontHighlightSmall","",141,-7,32)
        row.specText=Label(row,"GameFontHighlightSmall","",175,-7,83)
        row.ilvlText=Label(row,"GameFontHighlightSmall","",260,-7,37)
        row.gsText=Label(row,"GameFontHighlightSmall","",302,-7,49)
        row.roleText=Label(row,"GameFontHighlightSmall","",354,-7,68)
        row.statusText=Label(row,"GameFontHighlightSmall","",425,-7,88)
        row:SetScript("OnClick",function(button,mouse)
            if not button.member then return end
            if mouse=="RightButton" then api.Actions(button.member) else api.Select(button.member) end
        end)
        self.rows[i]=row
    end
    self.prev=B(frame,"<",33,0,-241)
    self.next=B(frame,">",33,76,-241)
    self.pages=Label(frame,"GameFontHighlightSmall","",36,-247,39)
    self.prev:SetScript("OnClick",function() self.page=self.page-1; self:Refresh() end)
    self.next:SetScript("OnClick",function() self.page=self.page+1; self:Refresh() end)
    self.verify=B(frame,L("Запросить"),132,115,-241)
    self.verify:SetScript("OnClick",api.ScanMenu)
    Tip(self.verify,L("Запросить"),L("Запросить экипировку, специализацию или стратегии участника либо группы."))
    self.stop=B(frame,L("Стоп"),85,252,-241)
    self.stop:SetScript("OnClick",api.Stop)
    self.clear=B(frame,L("Снять выбор"),178,343,-241)
    self.clear:SetScript("OnClick",api.Clear)
    Tip(self.clear,L("Снять выбор"),L("Сбросить выбор участника для запросов и отчёта."))
    self.status=Label(frame,"GameFontHighlightSmall","",0,-271,520)
    self.overviewButton=B(frame,L("Обзор состава"),168,0,-297)
    self.overviewButton:SetNormalFontObject("GameFontHighlightSmall")
    self.overviewButton:SetHighlightFontObject("GameFontHighlightSmall")
    self.overviewButton:SetScript("OnClick",function()
        if not self.overview then self.overview=CreateOverview(api) end
        if self.overview.frame:IsShown() then self.overview.frame:Hide()
        else self.overview.frame:Show(); self.overview:Refresh() end
    end)
    function self:IsOverviewShown()
        return (self.overview and self.overview.frame:IsShown()) or (self.summary and self.summary.frame:IsShown()) or
            (self.strategyView and self.strategyView.frame:IsShown()) or
            (self.templates and self.templates.frame:IsShown())
    end
    function self:RefreshOverview()
        if self.overview then self.overview:Refresh() end
        if self.summary then self.summary:Refresh() end
        if self.strategyView then self.strategyView:Refresh() end
        if self.templates then self.templates:Refresh() end
    end
    function self:ShowStrategies()
        if not self.strategyView then self.strategyView=CreateStrategyView(api,function() self:ToggleSummary() end) end
        self.strategyView.frame:Show()
        if self.strategyView.frame.Raise then self.strategyView.frame:Raise() end
        self.strategyView:Refresh()
    end
    function self:ShowTemplates()
        if not self.templates then self.templates=DHMB_Composition.Create(api,function() self:ToggleSummary() end) end
        self.templates.frame:Show()
        if self.templates.frame.Raise then self.templates.frame:Raise() end
        self.templates:Refresh()
    end
    function self:ToggleSummary()
        if self.templates and self.templates.frame:IsShown() then self.templates.frame:Hide() end
        if self.strategyView and self.strategyView.frame:IsShown() then self.strategyView.frame:Hide() end
        if not self.summary then
            self.summary=CreateSummary(api,function()
                self.class,self.role,self.search,self.page,self.incomplete="ALL","ALL","",1,true
                self.classButton:SetText(L("Все классы")); self.roleButton:SetText(L("Все роли"))
                self.searchBox:SetText("")
                api.OpenRoster()
                self:Refresh()
            end,function() self:ShowStrategies() end,function() self:ShowTemplates() end)
        end
        if self.summary.frame:IsShown() then self.summary.frame:Hide()
        else self.summary.frame:Show(); self.summary:Refresh() end
    end
    self.report=B(frame,L("Отчёт"),168,178,-297)
    self.report:SetScript("OnClick",api.Report)
    Tip(self.report,L("Отчёт"),L("ЛКМ — открыть для выбранного участника или выбрать его из списка. ПКМ — выбрать другого участника."))
    self.gear=B(frame,L("Экипировка"),168,356,-297)
    self.gear:SetScript("OnClick",api.GearCard)
    Tip(self.gear,L("Экипировка"),L("ЛКМ — открыть для выбранного участника или выбрать его из списка. ПКМ — выбрать другого участника."))
    -- Latin accents and Cyrillic case folding for the five supported languages.
    local uppercase="АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯÀÂÄÆÇÉÈÊËÎÏÔÖŒÙÛÜŸÁÍÑÓÚ"
    local lowercase="абвгдеёжзийклмнопрстуфхцчшщъыьэюяàâäæçéèêëîïôöœùûüÿáíñóú"
    local chars, folded={}, {}
    for char in lowercase:gmatch("[\194-\244][\128-\191]+") do chars[#chars+1]=char end
    local n=0
    for char in uppercase:gmatch("[\194-\244][\128-\191]+") do n=n+1; folded[char]=chars[n] end
    local function fold(s)
        return string.lower(s):gsub("[\194-\244][\128-\191]+",folded)
    end
    function self:Refresh()
        local _, _, roster = api.Roster()
        local selection = api.Selection()
        if selection then self.clear:Enable() else self.clear:Disable() end
        local target = api.Target()
        local count, limit, group = api.RecruitmentSlots()
        local matched,dataByMember = {},{}
        self.dataFilter:SetText(self.incomplete and L("Неполные данные") or L("Все данные"))
        for _, m in ipairs(roster) do
            local role=m.role
            if not roleNames[role] or role=="ALL" then role="NONE" end
            m.displayRole=role
            local d=MemberData(m,api)
            dataByMember[m]=d
            if (not self.incomplete or (m.online and not d.complete)) and (self.class=="ALL" or m.class==self.class) and
                (self.role=="ALL" or role==self.role) and
                (self.search=="" or fold(m.name):find(fold(self.search),1,true)) then
                matched[#matched+1]=m
            end
        end
        -- Sort cache only; the full-roster scan continues to use the original
        -- Roster order. Missing values always go last in both directions.
        if self.sortKey then
            local key=self.sortKey
            local function value(m)
                local d=dataByMember[m]
                if key=="name" then return fold(m.name)
                elseif key=="level" then return m.level and m.level>0 and m.level or nil
                elseif key=="spec" then return d.displaySpec and fold(d.displaySpec)
                elseif key=="ilvl" then return d.displayIlvl
                elseif key=="gs" then return d.gs
                elseif key=="role" then return m.displayRole~="NONE" and fold(roleNames[m.displayRole]) or nil end
            end
            table.sort(matched,function(a,b)
                local av,bv=value(a),value(b)
                if av==bv then return a.name<b.name end
                if av==nil then return false end
                if bv==nil then return true end
                if self.descending then return av>bv end
                return av<bv
            end)
        end
        for key,h in pairs(self.headers) do
            h.label:SetText(h.title..(self.sortKey==key and (self.descending and " v" or " ^") or ""))
        end
        self.count:SetText(group.." "..count.."/"..limit.."   "..L("В списке: ")..#matched.."/"..#roster)
        local pages=math.max(1,math.ceil(#matched/size))
        self.page=math.min(pages,math.max(1,self.page))
        self.pages:SetText(self.page.." / "..pages)
        if self.page>1 then self.prev:Enable() else self.prev:Disable() end
        if self.page<pages then self.next:Enable() else self.next:Disable() end
        for i,row in ipairs(self.rows) do
            local m=matched[(self.page-1)*size+i]
            row.member=m
            if m then
                local chosen=target and target.guid and m.guid==target.guid
                local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.class]
                local prefix=chosen and "> " or ""
                if m.subgroup then prefix=prefix.."["..m.subgroup.."] " end
                row.nameText:SetText(prefix..m.name)
                if chosen then row.nameText:SetTextColor(1,0.83,0.35)
                else row.nameText:SetTextColor(1,1,1) end
                row.classText:SetText(api.ClassNames[m.class] or "?")
                if color then row.classText:SetTextColor(color.r,color.g,color.b)
                else row.classText:SetTextColor(.8,.8,.8) end
                row.levelText:SetText(m.level and m.level>0 and tostring(m.level) or "-")
                local d=dataByMember[m]
                local info=api.Info(m)
                row.specText:SetText(d.displaySpec or "-")
                row.ilvlText:SetText(d.displayIlvl and tostring(d.displayIlvl) or "-")
                row.gsText:SetText(d.gs and tostring(d.gs) or "-")
                row.roleText:SetText(roleNames[m.displayRole])
                row.statusText:SetText(not m.online and L("Офлайн") or m.bot and L("Бот") or L("Не проверен"))
                if not m.online then row.statusText:SetTextColor(.7,.7,.7)
                elseif m.bot then row.statusText:SetTextColor(.4,1,.5)
                else row.statusText:SetTextColor(1,.82,.4) end
                local ilvlSource=d.inspected and L("iLvl: по надетым предметам") or info and L("iLvl: по ответу сервера") or ""
                if d.gs then ilvlSource=ilvlSource.." / GS: "..d.gs end
                local coverage=L("Спек")..": "..(d.spec and "+" or "-").."   "..L("Бой")..": "..(d.co and "+" or "-")..
                    "   "..L("Вне боя")..": "..(d.nc and "+" or "-").."   GS: "..(d.inspected and "+" or "-")
                Tip(row,m.name,(api.ClassNames[m.class] or "?").." / "..roleNames[m.displayRole].."\n"..
                    (ilvlSource~="" and ilvlSource.."\n" or "")..coverage.."\n"..L("ЛКМ — выбрать для запроса. ПКМ — действия участника."))
                row:Show()
            else
                row:Hide()
            end
        end
        local scan=api.ScanState()
        if scan.state=="running" then self.verify:Disable(); self.stop:Enable()
        else
            if #roster>0 then self.verify:Enable() else self.verify:Disable() end
            self.stop:Disable()
        end
        -- A missing or stale selection no longer disables these two actions.
        -- The click handler offers available members or explains why none
        -- can be viewed. The selection itself remains independent of combat.
        self.report:Enable()
        self.gear:Enable()
        local resultSuffix=scan.kind=="missing" and
            ("   "..L("Неполных: ")..(scan.failed or 0).."   "..L("Уже полные: ")..(scan.skipped or 0)) or
            ("   "..L("Без ответа: ")..(scan.failed or 0))
        if scan.state=="running" then
            self.status:SetText(L("Запрос: ")..math.min(scan.index,scan.total).."/"..scan.total..resultSuffix)
        elseif scan.state=="done" or scan.state=="stopped" then
            self.status:SetText((scan.state=="done" and L("Запрос завершён: ") or L("Запрос остановлен: "))..math.min(scan.index-1,scan.total).."/"..scan.total..resultSuffix)
        elseif selection and (not target or not target.online) then
            self.status:SetText(L("Недоступен: ")..selection.name.."\n"..L("Выбери другого участника или сними выбор."))
        elseif #matched==0 then
            self.status:SetText(L("Нет участников по выбранным фильтрам."))
        else
            local scope=target and target.name or L("Не выбран")
            self.status:SetText(L("Выбран для запроса: ")..scope.."\n"..L("ЛКМ — выбрать для запроса. ПКМ — действия участника."))
        end
    end
    return self
end
