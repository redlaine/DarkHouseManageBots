
local addonName = ...
local db, settings, panel, picker, icon, prompt, dashboard
local rosterSelection
local L = DHMB_L
local scanner, botInfo = nil, {}
local gearReader, gearCache = nil, {}
local gearCard, gearSelection
local cat, page, selected = 1, 1, {}
local pageSize = 8
local rows = {}
local serverBots, requests, strategies = {}, {}, {}
local deferredTarget, compositionReport
local GroupChannel
local jobs, lastSend = {}, 0
local recruitment, quickRecruit
local progressRequest
local dcFeedback = {untilTime=0, lines=0}
local report, sender
local protocol = DHMB_Protocol
local pending
local Refresh
local talentClass, talentPage = nil, 1
local talentCatalog, talentStatus = {}, nil
local talentRows, talentTabs = {}, {}
local offhealIntent
local classNames = {}


local function Message(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffdfb768DarkHouse|r " .. text)
end

local function Tooltip(widget, title, description)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(description, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Button(parent, label, width, x, y)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(label)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return button
end

local function Window(name, width, height, parent)
    local frame = CreateFrame("Frame", name, parent or UIParent)
    frame:SetSize(width, height)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetPoint("CENTER")
    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 5, right = 5, top = 5, bottom = 5 }
    })
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    if name~="DHMBPanel" then
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)
        local handle=CreateFrame("Frame",nil,frame)
        handle:SetPoint("TOPLEFT",8,-6)
        handle:SetSize(width-46,32)
        handle:EnableMouse(true)
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart",function() frame:StartMoving() end)
        handle:SetScript("OnDragStop",function() frame:StopMovingOrSizing() end)
    end
    frame:Hide()
    return frame
end

local function Label(parent, font, text, x, y, width)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("TOPLEFT", x, y)
    if width then
        label:SetWidth(width)
        label:SetJustifyH("LEFT")
    end
    label:SetText(text)
    return label
end

local function Toggle(frame)
    if frame:IsShown() then frame:Hide() else frame:Show() end
end

local function Trim(text)
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Main role names, taken from the DarkHouse class strategy implementations.
-- Never guess a hybrid class's role from its class or talent tab alone.
local roleStrategies = {
    WARRIOR={prot="TANK",arms="DAMAGER",fury="DAMAGER"},
    PALADIN={prot="TANK",holy="HEALER",ret="DAMAGER",offheal="DAMAGER"},
    DRUID={bear="TANK",resto="HEALER",cat="DAMAGER",balance="DAMAGER"},
    PRIEST={disc="HEALER",["holy heal"]="HEALER",["holy dps"]="DAMAGER",shadow="DAMAGER"},
    SHAMAN={resto="HEALER",enh="DAMAGER",ele="DAMAGER"},
    DEATHKNIGHT={blood="TANK",frost="DAMAGER",unholy="DAMAGER"},
    MAGE={mage="DAMAGER",arcane="DAMAGER",fire="DAMAGER",frost="DAMAGER",frostfire="DAMAGER"},
    ROGUE={rogue="DAMAGER",combat="DAMAGER",subtlety="DAMAGER",assassination="DAMAGER"},
    WARLOCK={warlock="DAMAGER",affliction="DAMAGER",demonology="DAMAGER",destruction="DAMAGER"},
    HUNTER={hunter="DAMAGER",bm="DAMAGER",mm="DAMAGER",survival="DAMAGER"},
}
local function MemberRole(member)
    local state=member.bot and strategies[member.name] and strategies[member.name].co
    if state then
        local role
        for name, value in pairs(roleStrategies[member.class] or {}) do
            if state[name] then
                if role and role~=value then return nil end
                role=value
            end
        end
        if role then return role end
    end
    if member.role=="TANK" or member.role=="HEALER" or member.role=="DAMAGER" then return member.role end
    if GetPartyAssignment and GetPartyAssignment("MAINTANK",member.unit) then return "TANK" end
end

local function Roster()
    local names, found, entries = {}, {}, {}
    local raid = GetNumRaidMembers()
    local count = raid > 0 and raid or GetNumPartyMembers()
    local prefix = raid > 0 and "raid" or "party"
    for index = 1, count do
        local unit = prefix .. index
        local raidName, subgroup
        if raid > 0 then
            local n, _, g = GetRaidRosterInfo(index)
            raidName, subgroup = n, g
        end
        local name = raidName or UnitName(unit)
        if name and name ~= UnitName("player") and not UnitIsUnit(unit, "player") and not found[name] then
            local _, class = UnitClass(unit)
            local member = { name = name, unit = unit, class = class, subgroup = subgroup,
                online = UnitIsConnected(unit), guid = UnitGUID(unit),
                level = UnitLevel and UnitLevel(unit), role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit),
                bot = serverBots[name] == UnitGUID(unit) and serverBots[name] ~= nil }
            member.role = MemberRole(member)
            names[#names + 1] = name
            entries[#entries + 1] = member
            found[name] = member
        end
    end
    table.sort(entries, function(a, b)
        if a.subgroup ~= b.subgroup then return (a.subgroup or 0) < (b.subgroup or 0) end
        return a.name < b.name
    end)
    return names, found, entries
end

GroupChannel = function()
    if GetNumRaidMembers() > 0 then return "RAID" end
    if GetNumPartyMembers() > 0 then return "PARTY" end
end

local function GroupFingerprint()
    local _, _, members=Roster()
    local expected = GetNumRaidMembers() > 0 and GetNumRaidMembers()-1 or GetNumPartyMembers()
    if #members ~= expected then return nil end
    local ids={}
    for _, m in ipairs(members) do
        -- Some offline/out-of-range raid members have no unit GUID; their
        -- stable roster name still identifies the membership for broadcast.
        ids[#ids+1]=m.name..":"..(m.guid or "")
    end
    table.sort(ids)
    return table.concat(ids,";")
end

-- Combat/control and talent commands always use the actual in-game target.
-- The roster selection below is only a scan/report selection.
local function TargetMember()
    local guid = UnitGUID("target")
    if not guid then return nil end
    local _, members = Roster()
    for _, member in pairs(members) do
        if member.guid == guid then return member end
    end
end

local function RosterMember()
    if not rosterSelection then return TargetMember() end
    local _, members = Roster()
    local member = members[rosterSelection.name]
    if member and member.guid and member.guid == rosterSelection.guid then return member end
end

local function SelectRoster(member)
    if member and not member.guid then return end
    rosterSelection = member and {name=member.name,guid=member.guid} or nil
    Refresh()
end

local function Profile(command)
    local action, name = command:match("^(%a+)%s*(.*)$")
    if action ~= "list" and not protocol.IsText(name) then
        Message(L("Укажи корректное имя профиля."))
        return
    end
    if action == "save" then
        db.profiles[name] = {category = cat}
        Message(L("Профиль сохранён: ") .. name)
    elseif action == "load" then
        local profile = db.profiles[name]
        if type(profile) ~= "table" then Message(L("Профиль не найден.")); return end
        if DHMB_Catalog[profile.category] then
            cat, page = profile.category, 1
            db.category = cat
        end
        Refresh()
        Message(L("Профиль загружен: ") .. name)
    else
        local names = {}
        for profile in pairs(db.profiles) do names[#names + 1] = profile end
        table.sort(names)
        Message(#names > 0 and table.concat(names, ", ") or L("Сохранённых профилей нет."))
    end
end

local function Schedule(command, name, channel, identify, scanId, recruitGuard)
    if type(command) ~= "string" or
        not (channel and protocol.IsBotCommand(command, channel, name, identify) or
        not channel and not name and not identify and protocol.IsServerCommand(command)) then
        Message(L("Команда или её параметры отклонены."))
        return false
    end
    if #jobs >= 20 then Message(L("Очередь заполнена.")); return false end
    for _, job in ipairs(jobs) do
        if job.command == command and job.name == name and job.channel == channel then return end
    end
    local guid
    if name then
        local _, members = Roster()
        local member = members[name]
        guid = member and UnitGUID(member.unit)
        if not guid or not member.online then return false end
        if protocol.IsTalentCommand(command) and command ~= "talents spec list" then
            local namePart = command:sub(14)
            local catalog = talentCatalog[member.class]
            if not catalog or not catalog.allowed[namePart] then
                Message(L("Эта раскладка не подтверждена списком сервера."))
                return false
            end
        end
    end
    local group = channel and not name and GroupFingerprint() or nil
    if channel and not name and not group then
        Message(L("Состав недоступен. Повтори команду."))
        return false
    end
    jobs[#jobs + 1] = {command = command, name = name, channel = channel, identify = identify,
        guid = guid, group = group, deadline = GetTime() + 10, scanId=scanId, recruitGuard=recruitGuard}
    return true
end

-- Every talent/offheal operation is pinned to a single online roster member.
local function WhisperTarget(command, target)
    if not target or not target.online then
        Message(L("Выбери бота из текущей группы или рейда."))
        return false
    end
    if target.bot then return Schedule(command, target.name, "WHISPER") end
    if deferredTarget then
        Message(L("Ожидается подтверждение предыдущей цели."))
        return false
    end
    if Schedule("who", target.name, "WHISPER", true) then
        deferredTarget = {command = command, name = target.name, guid = UnitGUID(target.unit),
            deadline = GetTime() + 15}
        return true
    end
    return false
end

local function RequestTalentList()
    local target = TargetMember()
    if not target or not target.online or not classNames[target.class] then
        Message(L("Выбери бота нужного класса из группы или рейда."))
        return
    end
    if WhisperTarget("talents spec list", target) then
        -- A different class tab never disables the manual request.
        if talentClass and talentClass ~= target.class then talentClass, talentPage = target.class, 1 end
        talentStatus = L("Ожидание списка от ") .. target.name .. "..."
        Refresh()
    end
end

local function ConfirmTalent(spec)
    local target = TargetMember()
    if not target or not target.online or target.class ~= talentClass then
        Message(L("Выбери бота этого класса."))
        return
    end
    local catalog = talentCatalog[target.class]
    if not catalog or not catalog.allowed[spec] then return end
    if UnitAffectingCombat and (UnitAffectingCombat("player") or UnitAffectingCombat(target.unit)) then
        Message(L("Менять таланты можно только вне боя."))
        return
    end
    StaticPopup_Show("DHMB_PICK_TALENT", target.name, spec, {
        name = target.name, guid = UnitGUID(target.unit), class = target.class, spec = spec
    })
end

local function RunHealer()
    local target = TargetMember()
    if not target or not target.online or not DHMB_HealerRoles[target.class] then
        Message(L("Помощь хилеру: выбери жреца, шамана, паладина или друида из состава."))
        return
    end
    if offhealIntent or (requests[target.name] and GetTime() < requests[target.name].untilTime) then
        Message(L("Ожидается ответ бота. Повтори чуть позже."))
        return
    end
    WhisperTarget(DHMB_HealerCommand, target)
end

local function RunOffheal(disable)
    local target = TargetMember()
    if not target or not target.online or (target.class ~= "DRUID" and target.class ~= "PALADIN") then
        Message(L("Подхил: выбери друида-кота или рет-паладина из состава."))
        return
    end
    if offhealIntent or (requests[target.name] and GetTime() < requests[target.name].untilTime) then
        Message(L("Ожидается ответ бота. Повтори чуть позже."))
        return
    end
    if WhisperTarget("co ?", target) then
        offhealIntent = {name = target.name, guid = UnitGUID(target.unit), disable = disable,
            deadline = GetTime() + 25}
    end
end

local function Dispatch(entry, command)
    if not command or #command > 255 or command:find("[\r\n]") then
        Message(L("Команда слишком длинная или содержит перенос строки."))
        return
    end

    if entry[7] then return end
    if entry[9] == "profile" then Profile(command); return end
    if entry[9] == "invite" then
        local name = command:match("^/invite (.+)$")
        if protocol.IsName(name) then InviteUnit(name) else Message(L("Укажи корректное имя персонажа.")) end
        return
    end
    if command:sub(1, 1) == "." then
        Schedule(command)
        return
    end

    local channel = GroupChannel()
    if not channel then
        Message(L("Сначала вступи в группу или рейд."))
        return
    end

    local target = TargetMember()
    if target and not target.online then
        Message(L("Выбранный участник недоступен. Команда не отправлена."))
        return
    end
    if target and target.online and not target.bot then
        if deferredTarget then
            Message(L("Ожидается ответ выбранного участника. Для групповой команды убери цель."))
            return
        end
        if Schedule("who", target.name, "WHISPER", true) then
            deferredTarget = {command = command, name = target.name, guid = UnitGUID(target.unit),
                deadline = GetTime() + 15}
        end
        return
    end
    if target and target.online and target.bot then
        Schedule(command, target.name, "WHISPER")
    elseif entry[6] then
        Message(L("Выбери бота из текущей группы или рейда."))
    else
        Schedule(command, nil, channel)
    end
end

local function Run(entry, disable)
    if entry[2] == DHMB_HealerCommand then
        if not disable then RunHealer() end
        return
    end
    if entry[2] == "co +offheal" then RunOffheal(disable); return end
    local command = disable and entry[4] or entry[2]
    if entry[5] then
        pending = {entry, command}
        prompt.label:SetText(entry[5])
        prompt.edit:SetText("")
        prompt:Show()
        prompt.edit:SetFocus()
    else
        Dispatch(entry, command)
    end
end

local function VisibleCommands()
    local list = {}
    for _, entry in ipairs(DHMB_Catalog[cat].commands) do
        if not entry[7] then
            list[#list + 1] = entry
        end
    end
    return list
end

local function RefreshTalents(target)
    local activeClass = talentClass or (target and target.class)
    local catalog = activeClass and talentCatalog[activeClass]
    local canQuery = target and target.online and classNames[target.class]
    local canApply = canQuery and talentClass == target.class

    panel.heading:SetText(L("Таланты ботов — ") .. (talentClass and classNames[talentClass] or L("Список спек")))
    for _, item in ipairs(talentTabs) do
        if item.class == talentClass then item.button:Disable() else item.button:Enable() end
    end
    if canQuery then panel.talentQuery:Enable() else panel.talentQuery:Disable() end
    local count = catalog and #catalog.specs or 0
    local pages = math.max(1, math.ceil(count / #talentRows))
    talentPage = math.max(1, math.min(talentPage, pages))
    panel.talentCounter:SetText(talentPage .. " / " .. pages)
    if talentPage > 1 then panel.talentPrev:Enable() else panel.talentPrev:Disable() end
    if talentPage < pages then panel.talentNext:Enable() else panel.talentNext:Disable() end
    for i, button in ipairs(talentRows) do
        local spec = catalog and catalog.specs[(talentPage - 1) * #talentRows + i]
        button.spec = spec and spec.name
        if spec then
            button:SetText(protocol.DisplayText(spec.name) .. " (" .. spec.points .. ")")
            button:Show()
            if canApply and spec.selectable then button:Enable() else button:Disable() end
            Tooltip(button, "talents spec " .. protocol.DisplayText(spec.name),
                L("Очки на 80-м уровне: ") .. spec.points .. (spec.selectable and
                L(". Для применения открой вкладку класса и выбери бота этого класса.") or
                L(". Имя раскладки не подходит для безопасной автоматической отправки.")))
        else
            button:Hide()
        end
    end
    local status = talentStatus
    if not status then
        if canQuery and talentClass and not canApply then
            status = L("Запрос откроет класс выбранной игровой цели: ") .. classNames[target.class]
        elseif not catalog then
            status = canQuery and L("Нажми «Запросить список спек», чтобы загрузить раскладки сервера.") or
                L("Для загрузки списка выбери бота нужного класса.")
        elseif count == 0 then
            status = L("Сервер не сообщил доступных раскладок для этого класса.")
        elseif talentClass and canApply then
            status = L("Выбери раскладку, затем подтверди смену талантов выбранного бота.")
        elseif talentClass then
            status = L("Список загружен. Для применения выбери бота этого класса.")
        else
            status = L("Получено раскладок: ") .. count .. L(". Для применения открой вкладку класса.")
        end
    end
    panel.talentDetail:SetText(status)
end

Refresh = function()
    local target = TargetMember()
    local name = target and target.bot and target.name
    local channel = GroupChannel()
    local recipientText
    if target then
        recipientText = (target.online and (target.bot and L("Шёпот: ") or L("Проверка: ")) or L("Недоступен: ")) .. target.name
    else
        recipientText = channel == "RAID" and L("Чат рейда") or (channel == "PARTY" and L("Чат группы") or L("Вне группы"))
    end
    if cat == 4 then recipientText = L("Команды сервера") end
    if cat == 5 then
        local member = RosterMember()
        recipientText = member and (L("Выбран для запроса: ") .. member.name) or L("Состав группы")
    end
    if cat == 7 then recipientText = L("Персонаж: ") .. (UnitName("player") or "") end
    panel.recipient:SetText(recipientText)
    if dashboard then
        if cat==5 then dashboard.frame:Show(); dashboard:Refresh() else dashboard.frame:Hide() end
        dashboard:RefreshOverview()
    end
    if cat==5 then
        panel.rosterActions:Show()
        panel.talentFrame:Hide()
        panel.heading:Hide()
        panel.prev:Hide(); panel.next:Hide(); panel.counter:Hide(); panel.detail:Hide()
        for _, row in ipairs(rows) do row.entry=nil; row.button:Hide(); row.off:Hide() end
        return
    end
    panel.heading:Show()
    if cat == 8 then
        panel.rosterActions:Hide()
        panel.talentFrame:Show()
        panel.prev:Hide(); panel.next:Hide(); panel.counter:Hide(); panel.detail:Hide()
        for _, row in ipairs(rows) do
            row.entry = nil
            row.button:Hide(); row.off:Hide()
        end
        RefreshTalents(target)
        return
    end
    panel.talentFrame:Hide()
    panel.prev:Show(); panel.next:Show(); panel.counter:Show(); panel.detail:Show()
    panel.rosterActions:Hide()
    local list = VisibleCommands()
    local pages = math.max(1, math.ceil(#list / pageSize))
    page = math.min(page, pages)
    panel.counter:SetText(page .. " / " .. pages)
    panel.heading:SetText(DHMB_Catalog[cat].name)
    if page > 1 then panel.prev:Enable() else panel.prev:Disable() end
    if page < pages then panel.next:Enable() else panel.next:Disable() end

    local entry = selected[cat]
    if entry and entry[7] and not db.gm then
        entry = nil
        selected[cat] = nil
    end
    panel.detail:SetText(entry and (entry[2] .. "\n" .. entry[3]) or
        L("Нажми команду для отправки. Наведи курсор, чтобы прочитать описание."))

    for index, row in ipairs(rows) do
        local current = list[(page - 1) * pageSize + index]
        row.entry = current
        if current then
            local mode, sign, strategy = current[2]:match("^(%a%a) ([+-])(.+)$")
            local state = name and strategies[name] and strategies[name][mode]
            local mark = sign and (state and (state[strategy] and "|cff64de76+|r " or "|cff999999−|r ") or "? ") or ""
            if current[2] == DHMB_HealerCommand then
                local role = target and DHMB_HealerRoles[target.class]
                if state and role then
                    local enabled = state[role] and state["save mana"] and not state["healer dps"]
                    mark = enabled and "|cff64de76+|r " or "|cff999999−|r "
                else
                    mark = "? "
                end
            end
            row.button:SetText(mark .. current[1])
            row.button:Show()
            Tooltip(row.button, current[2], current[3] .. L("\nЛКМ — выполнить."))
            if current[4] then
                row.off:Show()
                if current[2] == "co +offheal" then
                    Tooltip(row.off, L("Выключить подхил"),
                        L("Друид: co -offheal. Рет-паладин: co +ret (вернуть обычную боевую роль)."))
                else
                    Tooltip(row.off, current[4], L("Отключить выбранную стратегию."))
                end
            else
                row.off:Hide()
            end
        else
            row.button:Hide()
            row.off:Hide()
        end
    end
end

local function PlaceIcon()
    local angle = math.rad(db.angle)
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * 78, math.sin(angle) * 78)
end

local function MoveIcon()
    local x, y = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = Minimap:GetCenter()
    if not cx then return end
    local dx, dy = x / scale - cx, y / scale - cy
    if dx == 0 then
        db.angle = dy >= 0 and 90 or -90
    else
        db.angle = math.deg(math.atan(dy / dx)) + (dx < 0 and 180 or 0)
    end
    PlaceIcon()
end


local function CanRemove()
    return (GetNumRaidMembers() > 0 and
        ((IsRaidLeader and IsRaidLeader()) or (IsRaidOfficer and IsRaidOfficer()))) or
        (GetNumRaidMembers() == 0 and IsPartyLeader and IsPartyLeader())
end

local function CurrentMember(snapshot)
    if not snapshot then return end
    local _, members=Roster()
    local member=members[snapshot.name]
    if member and member.online and member.guid==snapshot.guid then return member end
end

local function InfoFor(member)
    local info=member and botInfo[member.name]
    if info and info.guid==member.guid then return info end
end

local function StrategiesFor(member)
    if member and member.bot and member.guid and serverBots[member.name]==member.guid then
        return strategies[member.name]
    end
end

local function GearFor(member)
    if member and member.guid then return gearCache[member.guid] end
end

local gearReasons={
    range="Осмотр недоступен: участник далеко.",
    busy="Осмотр недоступен в бою или при открытом окне осмотра.",
    partial="Часть предметов не загрузилась. GS не рассчитан.",
    unavailable="Не удалось получить экипировку.",
}

local function RenderGearCard()
    if not gearCard or not gearCard:IsShown() or not gearSelection then return end
    local member=CurrentMember(gearSelection)
    local data=member and GearFor(member)
    gearCard.title:SetText(protocol.DisplayText(gearSelection.name))
    gearCard.summary:SetText("GS: "..(data and data.gs or "-").."   iLvl: "..(data and data.average or "-"))
    if not member then
        gearCard.status:SetText(L("Выбранный участник недоступен. Команда не отправлена."))
        gearCard.query:Disable()
        if scanner and scanner.state=="running" then gearCard.stop:Enable() else gearCard.stop:Disable() end
    else
        local running=scanner and scanner.state=="running"
        if running then gearCard.query:Disable(); gearCard.stop:Enable()
        else gearCard.query:Enable(); gearCard.stop:Disable() end
        local active=gearReader and gearReader.active
        if active and active.guid==member.guid then gearCard.status:SetText(L("Осмотр экипировки..."))
        elseif data and data.failure then gearCard.status:SetText(L(gearReasons[data.failure] or gearReasons.unavailable))
        elseif data then
            gearCard.status:SetText(L("Предметов: ")..data.count.." / 17   "..L("Данные осмотра"))
        else gearCard.status:SetText(L("Нажми «Осмотреть», чтобы загрузить экипировку.")) end
    end
    for _,row in ipairs(gearCard.rows) do
        local item=data and data.items and data.items[row.slot]
        row.itemref=item and item.itemref
        row.name:SetText(item and (item.pending and L("Загрузка") or item.empty and L("Пусто") or
            protocol.DisplayText(item.name or "")) or "-")
        row.level:SetText(item and item.level and tostring(item.level) or "-")
        local color=item and item.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
        if color then row.name:SetTextColor(color.r,color.g,color.b)
        else row.name:SetTextColor(.8,.8,.8) end
        if item and not item.empty then
            row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.icon:Show()
        else row.icon:Hide() end
    end
end

local function ShowGearCard(member)
    if not gearCard then
        Message(L("Не удалось открыть окно экипировки."))
        return
    end
    if not member or not member.online or not member.guid then
        Message(L("Выбранный участник недоступен. Команда не отправлена."))
        return
    end
    gearSelection={name=member.name,guid=member.guid}
    gearCard:Show()
    if gearCard.Raise then gearCard:Raise() end
    RenderGearCard()
end

local function RenderMemberReport()
    if not compositionReport then return end
    local member=CurrentMember(compositionReport)
    if not member then
        report.text:SetText(L("Выбранный участник недоступен. Команда не отправлена."))
        return
    end
    local info=InfoFor(member)
    local lines={}
    if info then
        lines[#lines+1]=(info.spec or "?").." "..(info.points or "").."  /  iLvl: "..tostring(info.ilvl)
        lines[#lines+1]=info.raw
    end
    local inspected=GearFor(member)
    if inspected and inspected.gs then
        lines[#lines+1]="GS: "..inspected.gs.." / iLvl: "..inspected.average.." ("..L("Данные осмотра")..")"
    end
    local state=member.bot and strategies[member.name]
    if state then
        for _, mode in ipairs({"co","nc"}) do
            if state[mode] then
                local names={}
                for name in pairs(state[mode]) do names[#names+1]=protocol.DisplayText(name) end
                table.sort(names)
                lines[#lines+1]=(mode=="co" and L("Бой") or L("Вне боя"))..": "..table.concat(names,", ")
            end
        end
    end
    report.text:SetText(#lines>0 and table.concat(lines,"\n\n") or L("Нет данных. Выполни запрос выбранного участника."))
    report.content:SetHeight(math.max(26,report.text:GetStringHeight()+8))
end

local function ShowReport(member)
    if not member or not member.online then return end
    progressRequest=nil
    compositionReport={name=member.name,guid=member.guid}
    report.title:SetText(member.name)
    RenderMemberReport()
    report:Show()
    if report.Raise then report:Raise() end
end

-- Viewing cached data must remain available even without a game target
-- or a pinned roster row. Explicit chooser entries are bound to GUIDs.
-- Choosing a member updates only the roster selection, never UnitTarget.
local function OpenMemberView(kind,mouse)
    local open = kind=="gear" and ShowGearCard or ShowReport
    local selectedMember=RosterMember()
    local current=selectedMember and selectedMember.guid and CurrentMember(selectedMember)
    if mouse~="RightButton" and current then
        open(current)
        return
    end
    local _,_,members=Roster()
    local choices={}
    for _,member in ipairs(members) do
        if member.online and member.guid then
            local snapshot={name=member.name,guid=member.guid}
            choices[#choices+1]={
                text=protocol.DisplayText(snapshot.name),
                notCheckable=true,
                func=function()
                    local m=CurrentMember(snapshot)
                    if not m then
                        Message(L("Выбранный участник недоступен. Команда не отправлена."))
                        return
                    end
                    SelectRoster(m)
                    open(m)
                end,
            }
        end
    end
    if #choices==0 then
        Message(L("Нет доступных участников для просмотра."))
        return
    end
    local menu={{text=L("Выбрать участника"),isTitle=true,notCheckable=true}}
    -- Keep a 40-player raid menu compact. Standard EasyMenu submenus have
    -- at most eight entries; every entry retains its original snapshot.
    if #choices<=8 then
        for _,choice in ipairs(choices) do menu[#menu+1]=choice end
    else
        for i=1,#choices,8 do
            local last=math.min(i+7,#choices)
            local sub={}
            for j=i,last do sub[#sub+1]=choices[j] end
            menu[#menu+1]={text=L("Участники").." "..i.."-"..last,
                notCheckable=true,hasArrow=true,menuList=sub}
        end
    end
    EasyMenu(menu,picker,"cursor",0,0,"MENU",5)
end

-- Session-cache coverage, checked again immediately before each phase.
-- Unknown online participants may receive who, never strategy queries
-- unless that same GUID has been confirmed as a bot.
local function MissingData(member)
    local info,state,gear=InfoFor(member),StrategiesFor(member),GearFor(member)
    return {
        who=not member.bot or not info or not info.spec,
        co=not state or not state.co,
        nc=not state or not state.nc,
        gear=not gear or gear.failure~=nil or type(gear.gs)~="number" or type(gear.average)~="number",
    }
end

local function HasMissing(needs)
    return needs.who or needs.co or needs.nc or needs.gear
end

local function StartScan(members,kind)
    if not scanner then
        Message(L("Модуль запросов недоступен. Перезапусти игровой клиент."))
        return
    end
    local ok,reason=scanner:Start(members,kind,GetTime())
    if ok and reason=="complete" then
        Message(L("Все доступные данные уже получены."))
    elseif not ok then
        Message(L("Запрос уже выполняется или нет доступных участников."))
    end
end

-- Independent, movable equipment window, no implicit requests on opening.
local function InitGearCard()
    if not protocol.Gear then return end
    local card=Window("DHMBGearCard",520,500)
    card.title=Label(card,"GameFontNormalLarge","",18,-18,450)
    card.summary=Label(card,"GameFontNormal","GS: -   iLvl: -",18,-42,480)
    card.status=Label(card,"GameFontHighlightSmall","",18,-62,480)
    Label(card,"GameFontNormalSmall",L("Слот"),18,-82,116)
    Label(card,"GameFontNormalSmall",L("Предмет"),156,-82,290)
    Label(card,"GameFontNormalSmall","iLvl",463,-82,42)
    card.rows={}
    for i,entry in ipairs(protocol.Gear.slots) do
        local row=CreateFrame("Frame",nil,card)
        row:SetPoint("TOPLEFT",18,-98-(i-1)*20)
        row:SetSize(482,20)
        row:EnableMouse(true)
        row.slot=entry[1]
        Label(row,"GameFontHighlightSmall",L(entry[2]),0,-3,118)
        row.icon=row:CreateTexture(nil,"ARTWORK")
        row.icon:SetSize(16,16)
        row.icon:SetPoint("TOPLEFT",120,-1)
        row.name=Label(row,"GameFontHighlightSmall","-",139,-3,298)
        row.name:SetHeight(16)
        row.level=Label(row,"GameFontHighlightSmall","-",445,-3,37)
        row:SetScript("OnEnter",function(self)
            if self.itemref and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                local ok=pcall(GameTooltip.SetHyperlink,GameTooltip,self.itemref)
                if ok then GameTooltip:Show() else GameTooltip:Hide() end
            end
        end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
        card.rows[#card.rows+1]=row
    end
    card.query=Button(card,L("Осмотреть"),180,18,-450)
    card.query:SetScript("OnClick",function()
        local m=CurrentMember(gearSelection)
        if m then StartScan({m},"gear") end
    end)
    card.stop=Button(card,L("Стоп"),120,202,-450)
    card.stop:SetScript("OnClick",function() if scanner then scanner:Stop() end end)
    Button(card,L("Закрыть"),130,370,-450):SetScript("OnClick",function() card:Hide() end)
    tinsert(UISpecialFrames,"DHMBGearCard")
    gearCard=card
end

local function ShowScanMenu()
    local member=RosterMember()
    local _, _, members=Roster()
    local busy=scanner and scanner.state=="running"
    local function Group(kind)
        StaticPopup_Show("DHMB_SCAN_GROUP",nil,nil,{members=members,kind=kind})
    end
    local function Single(kind)
        local m=CurrentMember(member)
        if m then StartScan({m},kind)
        else Message(L("Выбранный участник недоступен. Команда не отправлена.")) end
    end
    EasyMenu({
        {text=L("Выбранный участник"),isTitle=true,notCheckable=true},
        {text=L("Спек / iLvl сервера"),notCheckable=true,disabled=busy or not member or not member.online,func=function() Single("info") end},
        {text=L("Экипировка / GS"),notCheckable=true,disabled=busy or not member or not member.online,func=function() Single("gear") end},
        {text=L("Стратегии"),notCheckable=true,disabled=busy or not member or not member.online,func=function() Single("strategies") end},
        {text=L("Полный запрос"),notCheckable=true,disabled=busy or not member or not member.online,func=function() Single("full") end},
        {text=L("Дозапрос данных"),notCheckable=true,disabled=busy or not member or not member.online,func=function() Single("missing") end},
        {text=L("Вся группа"),isTitle=true,notCheckable=true},
        {text=L("Спек / iLvl группы"),notCheckable=true,disabled=busy or #members==0,func=function() Group("info") end},
        {text=L("Экипировка / GS группы"),notCheckable=true,disabled=busy or #members==0,func=function() Group("gear") end},
        {text=L("Стратегии группы"),notCheckable=true,disabled=busy or #members==0,func=function() Group("strategies") end},
        {text=L("Полный запрос группы"),notCheckable=true,disabled=busy or #members==0,func=function() Group("full") end},
        {text=L("Дозапрос группы"),notCheckable=true,disabled=busy or #members==0,func=function() Group("missing") end},
    },picker,"cursor",0,0,"MENU",5)
end

local function StartMemberReport(member,kind)
    ShowReport(member)
    StartScan({member},kind)
end

-- Sequential, manually initiated, read-only roster scan.
-- All packets go through the original, validated command queue.
local function NewScanner(api)
    local self={serial=0,index=0,total=0,failed=0,state="idle"}
    function self:Start(members, kind, now)
        if self.state=="running" then return false end
        if kind~="info" and kind~="strategies" and kind~="full" and kind~="gear" and kind~="missing" then return false end
        local list,seen,skipped={},{},0
        for _, m in ipairs(members) do
            if m.online and m.guid and not seen[m.guid] and #list+skipped<40 then
                local snapshot={name=m.name,guid=m.guid}
                seen[m.guid]=true
                if kind=="missing" then
                    local current=api.Current(snapshot)
                    if current then
                        if HasMissing(api.Needs(current)) then list[#list+1]=snapshot
                        else skipped=skipped+1 end
                    end
                else list[#list+1]=snapshot end
            end
        end
        if #list==0 and skipped==0 then return false end
        self.serial=self.serial+1
        self.members,self.kind=list,kind
        self.index,self.total,self.failed,self.skipped=1,#list,0,skipped
        self.state,self.waiting,self.phase=#list>0 and "running" or "done",nil,nil
        self.memberFailed,self.attempted=nil,{}
        self.nextAt,self.deadline=now,now+1800
        api.Changed()
        return true,#list==0 and "complete" or nil
    end
    function self:Stop()
        if self.state~="running" then return end
        api.Cancel(self.serial)
        self.state,self.waiting="stopped",nil
        api.Changed()
    end
    function self:FinishMember(failed, now)
        if failed or self.memberFailed then self.failed=self.failed+1 end
        self.waiting,self.phase,self.memberFailed,self.attempted=nil,nil,nil,{}
        self.index=self.index+1
        self.nextAt=now+1
        if self.index>self.total then self.state="done" end
        api.Changed()
    end
    function self:FinishChat(failed,now)
        if self.kind=="missing" then
            self.memberFailed=failed or self.memberFailed
            self.waiting,self.phase=nil,nil
            self.nextAt=now+1
            api.Changed()
        elseif self.kind=="full" and api.GearAvailable() then
            self.memberFailed=failed or self.memberFailed
            self.waiting,self.phase=nil,"gear"
            self.nextAt=now+1
            api.Changed()
        else self:FinishMember(failed,now) end
    end
    function self:Reply(name,guid,kind,serial,now)
        local w=self.waiting
        if self.state~="running" or not w or serial~=self.serial or
            name~=w.name or guid~=w.guid or kind~=w.kind then return end
        self.waiting=nil
        if self.kind=="missing" then
            self.phase=nil
            self.nextAt=now+1
            api.Changed()
            return
        end
        if kind=="who" then
            if self.kind=="info" then self:FinishMember(false,now); return end
            self.phase="co"
        elseif kind=="co" then self.phase="nc"
        else self:FinishChat(false,now); return end
        self.nextAt=now+1
        api.Changed()
    end
    function self:Tick(now)
        if self.state~="running" then return end
        if now>=self.deadline then self:Stop(); return end
        local member=api.Current(self.members[self.index])
        if self.waiting then
            if self.waiting.kind=="gear" and member then
                local outcome=api.PollGear(member,now)
                if outcome~="pending" then
                    local incomplete=self.kind=="missing" and HasMissing(api.Needs(member))
                    self:FinishMember(outcome~="done" or incomplete,now)
                    return
                end
            end
            if not member or now>=self.waiting.deadline then
                local kind=self.waiting.kind
                api.Cancel(self.serial)
                if member and kind~="gear" then self:FinishChat(true,now)
                else self:FinishMember(true,now) end
            end
            return
        end
        if now<self.nextAt then return end
        if not member then self:FinishMember(true,now); return end
        if not api.Ready(member.name,now) then return end
        if self.kind=="missing" then
            -- Re-evaluate from the current cache, including a successful who
            -- in this very scan. Each phase is attempted at most once/member.
            self.phase=nil
            local need=api.Needs(member)
            for _,phase in ipairs({"who","co","nc","gear"}) do
                if need[phase] and not self.attempted[phase] and
                    (phase=="who" or phase=="gear" or member.bot) then
                    self.phase=phase
                    break
                end
            end
            if not self.phase then
                self:FinishMember(HasMissing(need),now)
                return
            end
        elseif not self.phase then
            if self.kind=="gear" then self.phase="gear"
            elseif self.kind=="strategies" and member.bot then self.phase="co"
            else self.phase="who" end
        end
        if self.phase=="gear" then
            local accepted=api.StartGear(member,now)
            if accepted then
                self.attempted.gear=true
                self.waiting={name=member.name,guid=member.guid,kind="gear",deadline=now+11}
                api.Changed()
            elseif accepted==nil then self.nextAt=now+.25
            else self:FinishMember(true,now) end
            return
        end
        if self.phase~="who" and not member.bot then self:FinishChat(true,now); return end
        local command=self.phase=="who" and "who" or self.phase.." ?"
        self.attempted[self.phase]=true
        local accepted=api.Queue(command,member,self.serial)
        if accepted then
            self.waiting={name=member.name,guid=member.guid,kind=self.phase,deadline=now+9}
            api.Changed()
        else
            self:FinishChat(true,now)
        end
    end
    return self
end

-- Scanner is ephemeral; only the normal command queue can transmit its packets.
local function InitScanner()
    if protocol.Gear then gearReader=protocol.Gear.NewReader() end
    local function SaveGear(member,result,reason,now)
        result=result or {items={},guid=member.guid,at=now}
        result.failure=reason
        gearCache[member.guid]=result
        if reason then Message(member.name..": "..L(gearReasons[reason] or gearReasons.unavailable)) end
    end
    scanner=NewScanner({
        Current=CurrentMember, Needs=MissingData,
        Ready=function(name,now)
            local req=requests[name]
            return #jobs==0 and not deferredTarget and not offhealIntent and
                (not req or now>=req.untilTime)
        end,
        Queue=function(command,member,id)
            return Schedule(command,member.name,"WHISPER",command=="who",id)
        end,
        GearAvailable=function() return gearReader and protocol.Gear.Available() end,
        StartGear=function(member,now)
            if not gearReader then SaveGear(member,nil,"unavailable",now); return false end
            local ok,reason=gearReader:Start(member,now)
            if ok==false then SaveGear(member,nil,reason,now) end
            return ok
        end,
        PollGear=function(member,now)
            local outcome,result,reason=gearReader:Poll(member,now)
            if outcome~="pending" then SaveGear(member,result,reason,now) end
            return outcome
        end,
        Cancel=function(id)
            if gearReader then gearReader:Cancel() end
            for i=#jobs,1,-1 do if jobs[i].scanId==id then table.remove(jobs,i) end end
        end,
        Changed=function() Refresh(); RenderMemberReport(); RenderGearCard() end,
    })
end

local function ShowMemberActions(member)
    local ready = member.online and member.bot
    local function Current()
        local _, members = Roster()
        local current = members[member.name]
        return current and current.online and current.guid == member.guid and current
    end
    local menu = {
        {text = member.name, isTitle = true, notCheckable = true},
        {text = L("Специализация и данные экипировки"), notCheckable = true, disabled = not member.online,
            func = function() local m=Current(); if m then StartMemberReport(m, "info") end end},
        {text = L("Экипировка"), notCheckable = true, disabled = not member.online,
            func = function() local m=Current(); if m then ShowGearCard(m) end end},
        {text = L("Осмотреть"), notCheckable = true, disabled = not member.online,
            func = function() local m=Current(); if m then ShowGearCard(m); StartScan({m},"gear") end end},
        {text = L("Боевые и внебоевые стратегии"), notCheckable = true, disabled = not member.online,
            func = function() local m=Current(); if m then StartMemberReport(m, "strategies") end end},
        {text = L("Отчёт"), notCheckable=true, disabled=not member.online, func=function() local m=Current(); if m then ShowReport(m) end end},
        {text = L("Призвать на место игрока"), notCheckable = true, disabled = not ready,
            func = function() local m=Current(); if m and m.bot then Schedule("summon", m.name, "WHISPER") end end},
        {text = L("Исключить бота из состава"), notCheckable = true, disabled = not ready or not CanRemove(),
            func = function() local m=Current(); if m and m.bot then StaticPopup_Show("DHMB_REMOVE_BOT", m.name, nil, {name=m.name, guid=m.guid}) end end},
    }
    EasyMenu(menu, picker, "cursor", 0, 0, "MENU", 5)
end


local function RaidLimit(maxPlayers, difficulty)
    if maxPlayers == 10 or maxPlayers == 25 or maxPlayers == 40 then return maxPlayers end
    return (difficulty == 2 or difficulty == 4) and 25 or 10
end

local function RecruitmentSlots()
    local _, instanceType, difficulty, _, maxPlayers = GetInstanceInfo()
    local raidCount = GetNumRaidMembers()
    if raidCount > 0 then
        if instanceType == "raid" then
            return raidCount, RaidLimit(maxPlayers, difficulty), L("Рейд")
        end
        local selectedDifficulty = GetRaidDifficulty and GetRaidDifficulty()
        return raidCount, db.raidLimit or RaidLimit(nil, selectedDifficulty), L("Рейд")
    end

    local isLfg = (IsPartyLFG and IsPartyLFG()) or (PartyIsLFG and PartyIsLFG())
    return GetNumPartyMembers() + 1, 5, isLfg and L("ЛФГ-группа") or L("Группа")
end

local function RecruitPending()
    return recruitment and GetTime() < recruitment.untilTime and
        (recruitment.batch or RecruitmentSlots() <= recruitment.count)
end

local function CanRecruit(batch)
    if quickRecruit and quickRecruit:Active() and not batch then
        Message(L("Быстрый набор уже выполняется.")); return false
    end
    local count, limit, label = RecruitmentSlots()
    if count >= limit then
        Message(label .. ": " .. count .. "/" .. limit .. L(". Нет свободных мест."))
        return false
    end

    if recruitment then
        if RecruitPending() then
            Message(L("Ожидается добавление предыдущего бота."))
            return false
        end
        recruitment = nil
    end
    return true
end

-- Template recruitment is single-shot and bound to the confirmed roster,
-- class shortage and effective capacity. Recheck before queueing AND sending.
local function TemplateRecruitState(class,size,wanted)
    local token=DHMB_Composition.Token(class)
    if not token or not DHMB_Composition.IsSize(size) or type(wanted)~="number" or
        wanted<1 or wanted>size or wanted~=math.floor(wanted) then return end
    if (UnitAffectingCombat and UnitAffectingCombat("player")) or
        (InCombatLockdown and InCombatLockdown()) then return end
    local channel=GroupChannel() or "SOLO"
    if channel~="SOLO" and not CanRemove() then return end
    local current=DHMB_Composition.Current({Roster=Roster,RecruitmentSlots=RecruitmentSlots,Info=InfoFor})
    if not current.known or current.count>=math.min(size,current.limit) or
        (current.classes[class] or 0)>=wanted then return end
    local fingerprint=GroupFingerprint()
    if not fingerprint then return end
    return {class=class,size=size,wanted=wanted,count=current.count,limit=current.limit,
        fingerprint=fingerprint,channel=channel,command=".playerbots bot addclass "..token}
end
local function TemplateRecruitValid(guard,command)
    if not guard then return false end
    local fresh=TemplateRecruitState(guard.class,guard.size,guard.wanted)
    return fresh and fresh.command==command and fresh.count==guard.count and
        fresh.limit==guard.limit and fresh.channel==guard.channel and fresh.fingerprint==guard.fingerprint
end
local function HasQueuedRecruit()
    for _,job in ipairs(jobs) do
        if not job.channel and job.command:match("^%.playerbots bot addclass ") then return true end
    end
end
-- Strict snapshot for the batch; never infer an unknown class or identity.
local function QuickSnapshot(p)
    if (UnitAffectingCombat and UnitAffectingCombat("player")) or
        (InCombatLockdown and InCombatLockdown()) then return nil,L("Набор недоступен в бою.") end
    local count,limit=RecruitmentSlots()
    local channel=GroupChannel() or "SOLO"
    if channel~="SOLO" and not CanRemove() then return nil,L("Нет прав на набор группы.") end
    local zone,kind,difficulty,_,maxPlayers=GetInstanceInfo()
    local outside=kind=="none"
    if kind=="pvp" or kind=="arena" or (kind~="none" and kind~="party" and kind~="raid") then
        return nil,L("Быстрый набор недоступен здесь.")
    end
    local lfg=(IsPartyLFG and IsPartyLFG()) or (PartyIsLFG and PartyIsLFG())
    if p.size>5 and (kind=="party" or lfg or (kind=="raid" and channel~="RAID")) then
        return nil,L("Здесь нельзя перевести группу в рейд.")
    end
    if kind=="raid" and p.size>RaidLimit(maxPlayers,difficulty) then return nil,L("Шаблон превышает лимит подземелья.") end
    if p.size>5 and channel=="PARTY" and not (IsPartyLeader and IsPartyLeader()) then
        return nil,L("Нет прав на набор группы.")
    end
    local _,_,members=Roster()
    local s={count=count,limit=limit,channel=channel,outside=outside,
        zone=tostring(zone)..":"..tostring(kind)..":"..tostring(difficulty)..":"..tostring(maxPlayers),
        classes={},members={}}
    local function add(guid,klass)
        if not guid or s.members[guid] or not DHMB_Composition.Token(klass) then return false end
        s.members[guid]=klass; s.classes[klass]=(s.classes[klass] or 0)+1; return true
    end
    local _,klass=UnitClass("player")
    if #members+1~=count or not add(UnitGUID("player"),klass) then
        return nil,L("Не все классы состава известны. Добор приостановлен."),true
    end
    for _,m in ipairs(members) do
        if not add(m.guid,m.class) then return nil,L("Не все классы состава известны. Добор приостановлен."),true end
    end
    return s
end

local function InitQuickRecruit()
    quickRecruit=DHMB_QuickRecruit.Create({
        Snapshot=QuickSnapshot, Message=Message, Refresh=Refresh,
        ClassName=function(class) return classNames[class] or class end,
        Pending=function() return HasQueuedRecruit() or RecruitPending() end,
        Acknowledge=function(id)
            if recruitment and recruitment.batch==id then recruitment=nil end
        end,
        CancelQueued=function(id)
            for i=#jobs,1,-1 do
                if jobs[i].recruitGuard and jobs[i].recruitGuard.batch==id then table.remove(jobs,i) end
            end
        end,
        Convert=function()
            if GetNumRaidMembers()>0 or GetNumPartyMembers()==0 or not IsPartyLeader() then return false end
            local ok=pcall(ConvertToRaid); return ok
        end,
        SetLimit=function(p,s)
            if s.channel~="RAID" or GetNumRaidMembers()==0 then return false end
            if s.outside then db.raidLimit=p.size; return true end
            return s.limit>=p.size
        end,
        Queue=function(class,size,wanted,id)
            local guard=TemplateRecruitState(class,size,wanted)
            if not guard or HasQueuedRecruit() or RecruitPending() then return end
            guard.batch=id
            if Schedule(guard.command,nil,nil,nil,nil,guard) then return guard end
        end,
    })
end

local function TryRecruitJob(job,now)
    local g=job.recruitGuard
    if g and g.batch and (not quickRecruit or not quickRecruit:CanSend(g)) then
        if quickRecruit and quickRecruit:Active() then quickRecruit:Finish(L("Состав, лимит или права изменились. Добор отменён.")) end
        return false
    end
    if g and not TemplateRecruitValid(g,job.command) then
        if g.batch then quickRecruit:Finish(L("Состав, лимит или права изменились. Добор отменён."))
        else Message(L("Состав, лимит или права изменились. Добор отменён.")) end
        return false
    end
    if not CanRecruit(g and g.batch) then
        if g and g.batch then quickRecruit:Finish(L("Команда набора не отправлена. Набор остановлен.")) end
        return false
    end
    recruitment={count=RecruitmentSlots(),untilTime=now+15,batch=g and g.batch}
    return true
end

local function ConfirmTemplateRecruit(class,size,wanted)
    local guard=TemplateRecruitState(class,size,wanted)
    if not guard then Message(L("Добор по шаблону недоступен: проверь состав, лимит, права и бой.")); return end
    if HasQueuedRecruit() then Message(L("Ожидается добавление предыдущего бота.")); return end
    if CanRecruit() then StaticPopup_Show("DHMB_TEMPLATE_RECRUIT",classNames[class] or class,tostring(size),guard) end
end
local function InitTemplateRecruit()
    StaticPopupDialogs.DHMB_TEMPLATE_RECRUIT={
        text=L("Добрать одного бота класса «%s» в состав на %s участников?"),
        button1=L("Подтвердить"),button2=L("Отмена"),timeout=0,hideOnEscape=true,
        OnAccept=function(_,g)
            if not g or g.confirmed then return end
            if not TemplateRecruitValid(g,g.command) then
                Message(L("Состав, лимит или права изменились. Добор отменён.")); return
            end
            if HasQueuedRecruit() then Message(L("Ожидается добавление предыдущего бота.")); return end
            if CanRecruit() then
                g.confirmed=true
                Schedule(g.command,nil,nil,nil,nil,g)
            end
        end,
    }
end

local function ShowClassMenu()
    if not CanRecruit() then return end
    local classes = {
        {L("Воин"), "warrior"}, {L("Паладин"), "paladin"}, {L("Охотник"), "hunter"}, {L("Разбойник"), "rogue"},
        {L("Жрец"), "priest"}, {L("Рыцарь смерти"), "dk"}, {L("Шаман"), "shaman"}, {L("Маг"), "mage"},
        {L("Чернокнижник"), "warlock"}, {L("Друид"), "druid"},
    }
    local count, limit, label = RecruitmentSlots()
    local menu = {{text = label .. " / " .. count .. "/" .. limit, isTitle = true, notCheckable = true}}
    for _, class in ipairs(classes) do
        local token = class[2]
        menu[#menu + 1] = {text = class[1], notCheckable = true, func = function()
            if CanRecruit() then Schedule(".playerbots bot addclass " .. token) end
        end}
    end
    EasyMenu(menu, picker, "cursor", 0, 0, "MENU", 5)
end

-- Keep settings, prompt and minimap launcher in a separate closure so that
-- additional dashboard features cannot exhaust the client Lua 5.1 limit.
local function InitAuxiliary(OpenRoster)
    settings = Window("DHMBSettings", 480, 235)
    Label(settings, "GameFontNormalLarge", L("Настройки DarkHouse"), 20, -17)
    Label(settings, "GameFontHighlight", L("Playerbots и Dungeon Clear"), 20, -48)
    Label(settings, "GameFontHighlightSmall",  "2.1.1-TEST  |  " .. L("Проект DarkHouse — darkhouse.pro"), 20, -67)
    Label(settings, "GameFontHighlightSmall", L("Исполнитель: Dark™"), 20, -83)
    Label(settings, "GameFontHighlight", L("Язык интерфейса"), 20, -117)
    local chosenLanguage = db.language
    local languageButton = Button(settings, DHMB_Locale.Names[chosenLanguage], 190, 20, -136)
    local applyLanguage = Button(settings, L("Применить язык"), 230, 222, -136)
    applyLanguage:Disable()
    languageButton:SetScript("OnClick", function()
        local menu = {}
        for _, code in ipairs(DHMB_Locale.Order) do
            local value = code
            menu[#menu + 1] = {text=DHMB_Locale.Names[value], checked=chosenLanguage==value, func=function()
                chosenLanguage=value
                languageButton:SetText(DHMB_Locale.Names[value])
                if value==db.language then applyLanguage:Disable() else applyLanguage:Enable() end
            end}
        end
        EasyMenu(menu, picker, "cursor", 0, 0, "MENU", 5)
    end)
    StaticPopupDialogs.DHMB_LANGUAGE = {
        text = L("Применить новый язык и перезагрузить интерфейс? Незавершённые команды будут отменены."),
        button1 = L("Подтвердить"), button2 = L("Отмена"), timeout=0, hideOnEscape=true,
        OnAccept=function(self, code)
            if DHMB_Locale.Names[code] then db.language=code; ReloadUI() end
        end,
    }
    applyLanguage:SetScript("OnClick", function()
        if chosenLanguage~=db.language then StaticPopup_Show("DHMB_LANGUAGE", nil, nil, chosenLanguage) end
    end)
    Label(settings, "GameFontHighlightSmall", L("Изменение языка требует перезагрузки интерфейса."), 20, -167, 432)
    Button(settings, L("Сбросить иконку"), 220, 20, -198):SetScript("OnClick", function()
        db.angle = 225
        PlaceIcon()
        icon:Show()
    end)

    prompt = Window("DHMBArgument", 390, 125)
    prompt.label = Label(prompt, "GameFontNormal", "", 20, -18, 346)
    prompt.edit = CreateFrame("EditBox", "DHMBArgumentEdit", prompt, "InputBoxTemplate")
    prompt.edit:SetSize(340, 26)
    prompt.edit:SetPoint("TOPLEFT", 24, -45)
    prompt.edit:SetAutoFocus(false)
    prompt.edit:SetMaxLetters(200)
    local function Submit()
        if not pending then return end
        local value = Trim(prompt.edit:GetText())
        local entry, command = pending[1], pending[2]
        if value == "" and not entry[8] then
            Message(L("Укажи аргументы команды."))
            return
        end
        prompt:Hide()
        if value ~= "" then command = command .. " " .. value end
        Dispatch(entry, command)
    end
    prompt:SetScript("OnHide", function() pending = nil end)
    prompt.edit:SetScript("OnEnterPressed", Submit)
    prompt.edit:SetScript("OnEscapePressed", function() prompt:Hide() end)
    Button(prompt, L("Отправить"), 115, 255, -83):SetScript("OnClick", Submit)

    icon = CreateFrame("Button", "DHMBMinimapButton", Minimap)
    icon:SetSize(32, 32)
    icon:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    local insignia = icon:CreateTexture(nil, "ARTWORK")
    insignia:SetSize(20, 20)
    insignia:SetPoint("CENTER")
    insignia:SetTexture(DHMB_Catalog[1].icon)
    local border = icon:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    icon:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    icon:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", MoveIcon) end)
    icon:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    icon:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then Toggle(settings) else Toggle(panel) end
    end)
    Tooltip(icon, "DarkHouse Manage Bots", L("ЛКМ — панель. ПКМ — настройки. Перетащи, чтобы переместить иконку."))
    PlaceIcon()
    icon:Show()

    SLASH_DARKHOUSEMANAGEBOTS1 = "/dhmb"
    SlashCmdList.DARKHOUSEMANAGEBOTS = function(text)
        local option = Trim(text)
        if option == "minimap" then db.angle=225; PlaceIcon(); icon:Show()
        elseif option == "settings" then Toggle(settings)
        elseif option == "expanded" or option=="roster" then OpenRoster(); panel:Show()
        elseif option=="compact" then panel:Show()
        else Toggle(panel) end
    end
    tinsert(UISpecialFrames, "DHMBPanel")
    tinsert(UISpecialFrames, "DHMBSettings")
    tinsert(UISpecialFrames, "DHMBArgument")
    tinsert(UISpecialFrames, "DHMBProgressReport")

end

local function InitUI()
    DarkHouseManageBotsDB = type(DarkHouseManageBotsDB)=="table" and DarkHouseManageBotsDB or {}
    db = DarkHouseManageBotsDB
    db.language = DHMB_Locale.Init(db.language)
    DHMB_Locale.LocalizeCatalog()
    for _, class in ipairs(DHMB_TalentClasses) do classNames[class[1]] = class[2] end
    db.mode = nil
    db.angle = tonumber(db.angle) or 225
    if db.angle ~= db.angle or db.angle == math.huge or db.angle == -math.huge then db.angle=225 end

    -- DarkHouse uses fixed literal Playerbots commands, never a saved prefix.
    -- Migrate legacy SavedVariables without deleting profiles or other settings.
    db.prefix = nil
    db.profiles = type(db.profiles) == "table" and db.profiles or {}
    for _, profile in pairs(db.profiles) do
        if type(profile) == "table" then profile.prefix = nil end
    end
    db.compositionProfiles = DHMB_Composition.CleanStore(db.compositionProfiles)
    if db.raidLimit ~= 10 and db.raidLimit ~= 25 and db.raidLimit ~= 40 then db.raidLimit = nil end
    cat = DHMB_Catalog[db.category] and db.category or 1

    panel = Window("DHMBPanel", 560, 500)
    report = Window("DHMBProgressReport", 530, 350)
    report.title = Label(report, "GameFontNormalLarge", "DarkHouse Progressive", 18, -18)
    local scroll = CreateFrame("ScrollFrame", "DHMBProgressReportScroll", report, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, -47)
    scroll:SetPoint("BOTTOMRIGHT", -34, 18)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(462, 1)
    scroll:SetScrollChild(content)
    report.scroll = scroll
    report.content = content
    report.text = Label(content, "GameFontHighlight", "", 0, 0, 458)
    panel:SetMovable(true)
    local drag = CreateFrame("Frame", nil, panel)
    drag:SetPoint("TOPLEFT", 12, -9)
    drag:SetSize(390, 26)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() panel:StartMoving() end)
    drag:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        local x, y = panel:GetCenter()
        local screenX, screenY = UIParent:GetCenter()
        if x and screenX then db.x, db.y = x - screenX, y - screenY end
    end)
    if type(db.x) == "number" and type(db.y) == "number" then
        panel:ClearAllPoints()
        panel:SetPoint("CENTER", UIParent, "CENTER", db.x, db.y)
    end
    panel:SetClampedToScreen(true)
    Label(drag, "GameFontNormalLarge", "DarkHouse Manage Bots", 6, -6)

    picker = CreateFrame("Frame", "DHMBBotPicker", UIParent, "UIDropDownMenuTemplate")
    local function OpenRoster()
        cat,page=5,1
        db.category=cat
        Refresh()
    end
    local screenW,screenH=UIParent:GetWidth(),UIParent:GetHeight()
    if type(screenW)=="number" and type(screenH)=="number" and screenW>0 and screenH>0 then
        panel:SetScale(math.max(0.4,math.min(1,(screenW-20)/560,(screenH-20)/500)))
    end
    Button(panel, L("Настройки"), 103, 416, -13):SetScript("OnClick", function() Toggle(settings) end)
    InitTemplateRecruit()
    InitQuickRecruit()
    StaticPopupDialogs.DHMB_SCAN_GROUP={
        text=L("Запросить данные всей группы? Запросы идут по одному; для проверки ботов используется who, для экипировки — осмотр."),
        button1=L("Подтвердить"),button2=L("Отмена"),timeout=0,hideOnEscape=true,
        OnAccept=function(self,data) if data then StartScan(data.members,data.kind) end end,
    }
    StaticPopupDialogs.DHMB_REMOVE_BOT = {
        text = L("Исключить %s из текущей группы или рейда?"),
        button1 = L("Подтвердить"), button2 = L("Отмена"), timeout = 0, hideOnEscape = true,
        OnAccept = function(self, data)
            local _, members = Roster()
            local member = data and members[data.name]
            if member and member.online and member.bot and member.guid == data.guid and CanRemove() then UninviteUnit(data.name) end
        end,
    }
    StaticPopupDialogs.DHMB_PICK_TALENT = {
        text = L("Бот: %s\nРаскладка: %s\nСменить таланты? Сервер также обновит символы и стратегии."),
        button1 = L("Подтвердить"), button2 = L("Отмена"), timeout = 0, hideOnEscape = true,
        OnAccept = function(self, data)
            if not data then return end
            local target = TargetMember()
            if not target or not target.online or target.name ~= data.name or
                UnitGUID(target.unit) ~= data.guid or target.class ~= data.class then
                Message(L("Цель изменилась. Смена талантов отменена."))
                return
            end
            if UnitAffectingCombat and (UnitAffectingCombat("player") or UnitAffectingCombat(target.unit)) then
                Message(L("Менять таланты можно только вне боя."))
                return
            end
            local catalog = talentCatalog[target.class]
            if catalog and catalog.allowed[data.spec] and WhisperTarget("talents spec " .. data.spec, target) then
                talentStatus = L("Ожидание ответа ") .. target.name .. "..."
                Refresh()
            end
        end,
    }
    panel.recipient = Label(panel, "GameFontHighlight", "", 20, -50, 332)
    panel.rosterActions = CreateFrame("Frame", nil, panel)
    panel.rosterActions:SetAllPoints(panel)
    Button(panel.rosterActions, L("Обновить"), 110, 18, -74):SetScript("OnClick", function()
        Refresh()
    end)
    Button(panel.rosterActions, L("Пригласить"), 110, 137, -74):SetScript("OnClick", function()
        Run(DHMB_Catalog[5].commands[1])
    end)
    Button(panel.rosterActions, L("В рейд"), 110, 256, -74):SetScript("OnClick", function()
        local inside, instanceType = IsInInstance()
        if inside and instanceType == "party" then
            Message(L("Команда не может быть выполнена: вы находитесь в подземелье на 5 человек (обычном или ЛФГ)."))
            return
        end

        if GetNumPartyMembers() > 0 and GetNumRaidMembers() == 0 and IsPartyLeader() then
            ConvertToRaid()
        else
            Message(L("Преобразовать группу в рейд может лидер группы."))
        end
    end)
    local addBot = Button(panel.rosterActions, L("+ Случайный бот"), 166, 375, -74)
    addBot:SetScript("OnClick", ShowClassMenu)
    local raidSize = Button(panel.rosterActions, L("Размер рейда"), 168, 18, -465)
    raidSize:SetScript("OnClick", function()
        local _, instanceType = GetInstanceInfo()
        if GetNumRaidMembers() == 0 or instanceType == "raid" then
            Message(L("Размер можно выбрать для рейда вне рейдового подземелья."))
            return
        end
        local sizes = {}
        for _, size in ipairs({10, 25, 40}) do
            local value = size
            sizes[#sizes + 1] = {text = tostring(value), checked = db.raidLimit == value,
                func = function() db.raidLimit = value; Refresh() end}
        end
        sizes[#sizes + 1] = {text = L("По сложности рейда"), checked = db.raidLimit == nil,
            func = function() db.raidLimit = nil; Refresh() end}
        EasyMenu(sizes, picker, "cursor", 0, 0, "MENU", 5)
    end)
    Tooltip(raidSize, L("Размер рейда"), L("Лимит добора вне рейдового подземелья: 10, 25 или 40. Внутри берётся лимит подземелья."))
    Tooltip(addBot, L("+ Случайный бот"), L("Выбрать класс. Playerbots призывает бота из своего пула. Сервер проверяет доступность и права."))
    Button(panel.rosterActions,L("Сводка"),168,196,-465):SetScript("OnClick",function()
        if dashboard then dashboard:ToggleSummary() end
    end)
    Button(panel.rosterActions, L("Готовность"), 168, 374, -465):SetScript("OnClick", function()
        if GroupChannel() and DoReadyCheck then DoReadyCheck() end
    end)

    for index, group in ipairs(DHMB_Catalog) do
        local category = index
        local button = Button(panel, "", 65, 18 + (index - 1) * 66, -105)
        local texture = button:CreateTexture(nil, "ARTWORK")
        texture:SetSize(17, 17)
        texture:SetPoint("LEFT", 6, 0)
        texture:SetTexture(group.icon)
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", 22, 0)
        text:SetWidth(41)
        text:SetJustifyH("CENTER")
        local labels = { L("Упр."), L("Бой"), L("Вне"), "DC", L("Состав"), L("Проф."), "DHP", L("Талы") }
        text:SetText(labels[index])
        Tooltip(button, group.name, index == 8 and L("Открыть управление талантами выбранного бота.") or L("ЛКМ — открыть список. ПКМ — выполнить выбранную команду этой группы."))
        button:SetScript("OnClick", function(self, mouse)
            if cat ~= category then cat, page = category, 1 end
            db.category = cat
            Refresh()
            if cat ~= 8 and mouse == "RightButton" and selected[cat] then Run(selected[cat]) end
        end)
    end

    panel.heading = Label(panel, "GameFontNormal", "", 20, -138)
    for index = 1, pageSize do
        local y = -158 - (index - 1) * 27
        local row = { button = Button(panel, "", 430, 18, y), off = Button(panel, L("Выкл."), 84, 455, y) }
        rows[index] = row
        row.button:SetScript("OnClick", function(self, mouse)
            if not row.entry then return end
            selected[cat] = row.entry
            Refresh()
            Run(row.entry)
        end)
        row.off:SetScript("OnClick", function() Run(row.entry, true) end)
    end

    panel.prev = Button(panel, "<", 34, 18, -378)
    panel.next = Button(panel, ">", 34, 83, -378)
    panel.counter = Label(panel, "GameFontHighlightSmall", "", 56, -384)
    panel.prev:SetScript("OnClick", function() page = page - 1; Refresh() end)
    panel.next:SetScript("OnClick", function() page = page + 1; Refresh() end)

    panel.detail = Label(panel, "GameFontHighlightSmall", "", 20, -412, 515)

    panel.talentFrame = CreateFrame("Frame", nil, panel)
    panel.talentFrame:SetAllPoints(panel)
    local function TalentTab(index, class, title, fullName)
        local col, row = (index - 1) % 6, math.floor((index - 1) / 6)
        local button = Button(panel.talentFrame, title, 86, 18 + col * 88, -157 - row * 27)
        button:SetNormalFontObject("GameFontHighlightSmall")
        button:SetHighlightFontObject("GameFontHighlightSmall")
        talentTabs[#talentTabs + 1] = {button = button, class = class}
        Tooltip(button, fullName, class and L("Раскладки этого класса, полученные с сервера.") or
            L("Просмотреть список раскладок выбранного бота."))
        button:SetScript("OnClick", function()
            talentClass, talentPage, talentStatus = class, 1, nil
            Refresh()
            local target = TargetMember()
            if class and target and target.online and target.class == class and not talentCatalog[class] then
                RequestTalentList()
            end
        end)
    end
    TalentTab(1, nil, L("Список"), L("Просмотр спек талантов"))
    for i, class in ipairs(DHMB_TalentClasses) do
        TalentTab(i + 1, class[1], class[3] or class[2], class[2])
    end
    panel.talentQuery = Button(panel.talentFrame, L("Запросить список спек"), 250, 18, -215)
    panel.talentQuery:SetScript("OnClick", RequestTalentList)
    Tooltip(panel.talentQuery, "talents spec list", L("Запросить все раскладки выбранного бота с сервера."))
    for i = 1, 10 do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local button = Button(panel.talentFrame, "", 258, 18 + col * 262, -248 - row * 28)
        talentRows[i] = button
        button:SetScript("OnClick", function(self, mouse)
            if mouse == "LeftButton" and talentClass and self.spec then ConfirmTalent(self.spec) end
        end)
    end
    panel.talentPrev = Button(panel.talentFrame, "<", 34, 18, -396)
    panel.talentNext = Button(panel.talentFrame, ">", 34, 83, -396)
    panel.talentCounter = Label(panel.talentFrame, "GameFontHighlightSmall", "", 56, -402)
    panel.talentPrev:SetScript("OnClick", function() talentPage = talentPage - 1; Refresh() end)
    panel.talentNext:SetScript("OnClick", function() talentPage = talentPage + 1; Refresh() end)
    panel.talentDetail = Label(panel.talentFrame, "GameFontHighlightSmall", "", 20, -430, 515)
    panel.talentFrame:Hide()


    dashboard = DHMB_Dashboard.Create(panel, {
        Button=Button, Label=Label, Tooltip=Tooltip, Window=Window, Picker=picker, Roster=Roster,
        Target=RosterMember, Selection=function() return rosterSelection end,
        Select=SelectRoster,
        Clear=function() SelectRoster(nil) end,
        ScanMenu=ShowScanMenu, Stop=function() if scanner then scanner:Stop() end end,
        ScanState=function() return scanner or {state="idle"} end,
        Report=function(_,mouse) OpenMemberView("report",mouse) end, Info=InfoFor,
        Gear=GearFor, GearCard=function(_,mouse) OpenMemberView("gear",mouse) end,
        Strategies=StrategiesFor, DisplayText=protocol.DisplayText, OpenRoster=function() OpenRoster(); panel:Show() end,
        Actions=ShowMemberActions, ClassNames=classNames, RecruitmentSlots=RecruitmentSlots,
        ProfileStore=db.compositionProfiles, Message=Message, ConfirmRecruit=ConfirmTemplateRecruit, Quick=quickRecruit,
    })
    panel:SetScript("OnShow", function() Refresh() end)

    InitAuxiliary(OpenRoster)
end

-- Separate closure: WoW 3.3.5a Lua 5.1 allows at most 60 upvalues.
local function InitEvents()
    sender = CreateFrame("Frame", "DHMBEventFrame")
    sender:RegisterEvent("CHAT_MSG_SYSTEM")
    sender:RegisterEvent("CHAT_MSG_ADDON")
    sender:RegisterEvent("CHAT_MSG_WHISPER")
    sender:RegisterEvent("PARTY_MEMBERS_CHANGED")
    sender:RegisterEvent("RAID_ROSTER_UPDATE")
    sender:RegisterEvent("PLAYER_ENTERING_WORLD")
    sender:RegisterEvent("PLAYER_TARGET_CHANGED")
    pcall(sender.RegisterEvent, sender, "INSPECT_READY")
    pcall(sender.RegisterEvent, sender, "INSPECT_TALENT_READY")
    pcall(sender.RegisterEvent, sender, "UNIT_CONNECTION")
    pcall(sender.RegisterEvent, sender, "PLAYER_ROLES_ASSIGNED")
    sender:SetScript("OnEvent", function(self, event, message, author, distribution, addonSender)
        local now = GetTime()
        if event == "INSPECT_READY" or event == "INSPECT_TALENT_READY" then
            if gearReader then gearReader:Ready(message) end
        elseif event == "CHAT_MSG_ADDON" then
            -- DC replies on the addon channel even for literal .dc chat commands.
            -- Display only bounded text after an explicit command, never act on it.
            if now < dcFeedback.untilTime and dcFeedback.lines < 80 and
                dcFeedback.group and dcFeedback.group == GroupFingerprint() and
                (distribution=="PARTY" or distribution=="RAID") then
                local reply = protocol.ParseDcChat(message, author)
                if reply and addonSender then
                    local _, members = Roster()
                    local member = members[addonSender]
                    if member and member.online then
                        dcFeedback.lines=dcFeedback.lines+1
                        Message("DC: "..protocol.DisplayText(reply))
                    end
                end
            end
        elseif event == "CHAT_MSG_SYSTEM" then
            if protocol.AppendProgressReply(progressRequest, message, now) then
                local text = table.concat(progressRequest.lines, "\n")
                if progressRequest.truncated then
                    text = text .. "\n" .. L("Отчёт сокращён. Полный ответ доступен в чате.")
                end
                report.text:SetText(text)
                report.content:SetHeight(math.max(26, report.text:GetStringHeight() + 8))
            end
        elseif event == "CHAT_MSG_WHISPER" then
            local request = requests[author]
            if not request or now >= request.untilTime then return end
            if request.kind == "talentlist" or request.kind == "talentpick" then
                local _, members = Roster()
                local member = members[author]
                if not member or not member.online or not member.bot or
                    UnitGUID(member.unit) ~= request.guid or member.class ~= request.class then
                    requests[author] = nil
                    return
                end
                if request.kind == "talentlist" then
                    local index, spec = protocol.ParseTalentLine(message)
                    if index then request.specs[index] = spec; return end
                    local total = protocol.ParseTalentTotal(message)
                    if total == nil then return end
                    requests[author] = nil
                    local specs, allowed, seen, complete = {}, {}, {}, true
                    for index = 1, total do
                        local spec = request.specs[index]
                        if not spec or seen[spec.name] then complete = false; break end
                        specs[index], seen[spec.name] = spec, true
                        if spec.selectable then allowed[spec.name] = true end
                    end
                    for index in pairs(request.specs) do
                        if index > total then complete = false end
                    end
                    if complete then
                        talentCatalog[member.class] = {specs = specs, allowed = allowed}
                        talentPage = 1
                        talentStatus = author .. L(": получено раскладок — ") .. total .. "."
                    else
                        talentStatus = author .. L(": неполный список. Повтори запрос чуть позже.")
                    end
                else
                    if message == "Picking " .. request.spec then
                        requests[author] = nil
                        talentStatus = author .. L(": сервер подтвердил выбор ") .. request.spec .. "."
                    elseif message == "Spec " .. request.spec .. " not found" then
                        requests[author] = nil
                        talentCatalog[member.class] = nil
                        talentStatus = author .. L(": раскладка не найдена. Запроси список заново.")
                    else
                        return
                    end
                end
                Refresh()
                return
            end
            local state = protocol.ParseStrategies(message)
            local isWho = request.kind == "who" and protocol.IsBotInfo(message)
            if state and (request.kind == "co" or request.kind == "nc") or isWho then
                requests[author] = nil
                if isWho then
                    local _, members = Roster()
                    local member = members[author]
                    if not member or not member.online or UnitGUID(member.unit) ~= request.guid then return end
                    serverBots[author] = request.guid
                    local info=protocol.ParseBotInfo(message)
                    if info then
                        info.guid=request.guid
                        info.raw=protocol.DisplayText(message):gsub(" GS %("," iLvl (",1)
                        botInfo[author]=info
                    end
                    if scanner then scanner:Reply(author,request.guid,"who",request.scanId,now) end
                    if deferredTarget and deferredTarget.name == author then
                        local job = deferredTarget
                        deferredTarget = nil
                        local current = TargetMember()
                        if current and current.name == author and UnitGUID(current.unit) == job.guid then
                            Schedule(job.command, author, "WHISPER")
                        end
                    end
                    Refresh()
                end
                if state then
                    local _, members = Roster()
                    local member = members[author]
                    if not member or not member.online or not member.bot or member.guid ~= request.guid then return end
                    strategies[author] = strategies[author] or {}
                    strategies[author][request.kind] = state
                    if scanner then scanner:Reply(author,request.guid,request.kind,request.scanId,now) end
                    if request.kind == "co" and offhealIntent and offhealIntent.name == author then
                        local intent = offhealIntent
                        offhealIntent = nil
                        local current = TargetMember()
                        if current and current.online and current.bot and current.name == author and
                            UnitGUID(current.unit) == intent.guid and now < intent.deadline then
                            local command
                            if intent.disable then
                                if state.offheal then
                                    if current.class == "PALADIN" then command = "co +ret"
                                    elseif current.class == "DRUID" then command = "co -offheal" end
                                else Message(L("Подхил уже отключён.")) end
                            elseif state.offheal then
                                Message(L("Подхил уже включён."))
                            elseif (current.class == "PALADIN" and state.ret) or
                                (current.class == "DRUID" and state.cat) then
                                command = "co +offheal"
                            else
                                Message(L("Вспомогательное лечение доступно для рет-паладина и друида-кота."))
                            end
                            if command then Schedule(command, author, "WHISPER") end
                        end
                    end
                    Refresh()
                end
                if compositionReport and compositionReport.name==author then RenderMemberReport() end
            end
        elseif event == "PLAYER_TARGET_CHANGED" then
            talentStatus, talentPage = nil, 1
            local target = TargetMember()
            if deferredTarget and (not target or target.guid ~= deferredTarget.guid) then
                deferredTarget=nil
            end
            if offhealIntent and (not target or UnitGUID(target.unit) ~= offhealIntent.guid) then
                offhealIntent = nil
            end
            Refresh()
        else
            local _, members = Roster()
            for name, guid in pairs(serverBots) do
                local member = members[name]
                if not member or not member.online or UnitGUID(member.unit) ~= guid then
                    serverBots[name], requests[name], strategies[name], botInfo[name] = nil, nil, nil, nil
                end
            end
            if deferredTarget and (not members[deferredTarget.name] or members[deferredTarget.name].guid ~= deferredTarget.guid or not members[deferredTarget.name].online) then
                if protocol.IsTalentCommand(deferredTarget.command) then talentStatus = L("Бот покинул состав.") end
                if offhealIntent and offhealIntent.name == deferredTarget.name then offhealIntent = nil end
                deferredTarget = nil
            end
            local live={}
            for _,m in pairs(members) do if m.guid then live[m.guid]=true end end
            for guid in pairs(gearCache) do if not live[guid] then gearCache[guid]=nil end end
            Refresh()
            RenderMemberReport()
            RenderGearCard()
        end
    end)

    local nextRosterUpdate,nextScanTick=0,0
    sender:SetScript("OnUpdate", function()
        local now = GetTime()
        if (panel:IsShown() or (dashboard and dashboard:IsOverviewShown())) and now>=nextRosterUpdate then
            nextRosterUpdate=now+2
            if cat<=3 or cat==5 or cat==8 or (dashboard and dashboard:IsOverviewShown()) then Refresh() end
        end
        if deferredTarget then
            local request = requests[deferredTarget.name]
            if now >= deferredTarget.deadline or (request and now >= request.untilTime) then
                requests[deferredTarget.name] = nil
                if protocol.IsTalentCommand(deferredTarget.command) then
                    talentStatus = L("Цель не подтвердилась как бот. Команда не отправлена.")
                end
                if offhealIntent and offhealIntent.name == deferredTarget.name then offhealIntent = nil end
                deferredTarget = nil
                Message(L("Цель не ответила как бот. Команда не отправлена."))
                Refresh()
            end
        end
        if offhealIntent and now >= offhealIntent.deadline then
            offhealIntent = nil
            Message(L("Не удалось проверить боевые стратегии. Подхил не изменён."))
        end
        for name, request in pairs(requests) do
            if (request.kind == "talentlist" or request.kind == "talentpick") and now >= request.untilTime then
                requests[name] = nil
                talentStatus = name .. L(": нет полного ответа. Проверь чат и повтори запрос списка позже.")
                Refresh()
            end
        end
        if progressRequest and now >= progressRequest.deadline then
            if #progressRequest.lines == 0 then
                report.text:SetText(L("Ответ DarkHouse Progressive не получен."))
                report.content:SetHeight(math.max(26, report.text:GetStringHeight() + 8))
            end
            progressRequest = nil
        end
        if scanner and scanner.state=="running" and now>=nextScanTick then
            nextScanTick=now+0.25
            scanner:Tick(now)
        end
        if quickRecruit then quickRecruit:Tick(now) end
        if #jobs == 0 or now - lastSend < 0.4 then return end

        local job = jobs[1]
        local command, name = job.command, job.name
        if job.scanId and (not scanner or scanner.state~="running" or scanner.serial~=job.scanId) then
            table.remove(jobs,1); return
        end
        if now >= job.deadline then
            table.remove(jobs, 1)
            if protocol.IsTalentCommand(command) then
                talentStatus = L("Истёк срок команды. Повтори запрос.")
                Refresh()
            end
            return
        end
        local request = name and requests[name]
        if request and now < request.untilTime then return end
        if command:match("^%.dhp") and progressRequest then return end

        table.remove(jobs, 1)
        if command:match("^%.playerbots bot addclass ") and not TryRecruitJob(job,now) then return end
        if job.channel then
            if name then
                local _, members = Roster()
                local member = members[name]
                if not member or not member.online or UnitGUID(member.unit) ~= job.guid or
                    (not member.bot and not job.identify) then
                    if deferredTarget and deferredTarget.name == name then deferredTarget = nil end
                    return
                end

                if command == DHMB_HealerCommand and not DHMB_HealerRoles[member.class] then return end
                if (command == "co +offheal" or command == "co -offheal" or command == "co +ret") and
                    not ((member.class == "DRUID" and command ~= "co +ret") or
                        (member.class == "PALADIN" and command ~= "co -offheal")) then return end
                if protocol.IsTalentCommand(command) then
                    if not classNames[member.class] then return end
                    if command == "talents spec list" then
                        requests[name] = {kind = "talentlist", guid = job.guid, class = member.class,
                            untilTime = now + 10, specs = {}}
                    else
                        local spec = command:sub(14)
                        local catalog = talentCatalog[member.class]
                        if not catalog or not catalog.allowed[spec] then return end
                        if UnitAffectingCombat and (UnitAffectingCombat("player") or UnitAffectingCombat(member.unit)) then
                            Message(L("Смена талантов отменена: начался бой."))
                            return
                        end
                        if strategies[name] then strategies[name].co=nil; strategies[name].nc=nil end
                        botInfo[name]=nil
                        Refresh()
                        requests[name] = {kind = "talentpick", guid = job.guid, class = member.class,
                            untilTime = now + 10, spec = spec}
                    end
                end
                local mode = command:match("^(%a%a) %?$")
                local changedMode = command:match("^(%a%a) [+-]")
                if mode == "co" or mode == "nc" then
                    if strategies[name] then strategies[name][mode] = nil end
                    requests[name] = {kind = mode, guid = job.guid, untilTime = now + 5, scanId=job.scanId}
                elseif command == "who" then
                    requests[name] = {kind = "who", untilTime = now + 5, guid = UnitGUID(member.unit), scanId=job.scanId}
                elseif changedMode == "co" or changedMode == "nc" then
                    if strategies[name] then strategies[name][changedMode] = nil end
                    Schedule(changedMode .. " ?", name, "WHISPER")
                    Refresh()
                end
            elseif job.channel ~= GroupChannel() or not job.group or job.group ~= GroupFingerprint() then
                Message(L("Состав или канал изменился. Повтори команду."))
                return
            else
                local changedMode=command:match("^(%a%a) [+-]")
                if changedMode=="co" or changedMode=="nc" then
                    for _, state in pairs(strategies) do state[changedMode]=nil end
                    Refresh()
                end
            end

            if not protocol.IsBotCommand(command, job.channel, name, job.identify) then
                return
            end
            -- Transmit exactly the string that passed the allowlist. No mutable
            -- SavedVariables, localization, profile or user text may prepend it.
            SendChatMessage(command, job.channel, nil, name)
        else
            if not protocol.IsServerCommand(command) then return end
            if command:match("^%.dhp") then
                compositionReport = nil
                report.title:SetText("DarkHouse Progressive")
                progressRequest = protocol.NewProgressRequest(command, now)
                report.content:SetHeight(26)
                report.scroll:SetVerticalScroll(0)
                report.text:SetText(L("Ожидание ответа сервера..."))
                report:Show()
                if report.Raise then report:Raise() end
            end

            if command:match("^%.dc ") then
                dcFeedback={untilTime=now+8,lines=0,group=GroupFingerprint()}
            end
            SendChatMessage(command, "SAY")
            if job.recruitGuard and job.recruitGuard.batch and quickRecruit then quickRecruit:Sent(job.recruitGuard,now) end
        end
        lastSend = now
        local destination = job.channel=="RAID" and L("Чат рейда") or job.channel=="PARTY" and L("Чат группы") or name
        Message(L("Отправлено: ") .. command .. (destination and (" ["..destination.."]") or ""))
    end)
end

local function Init()
    InitUI()
    InitEvents()
    -- An optional gear card must not block the working control window.
    local ok=pcall(InitGearCard)
    if not ok then Message(L("Не удалось открыть окно экипировки.")) end
    InitScanner()
    Refresh()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
    if name == addonName then
        self:UnregisterEvent("ADDON_LOADED")
        Init()
    end
end)
