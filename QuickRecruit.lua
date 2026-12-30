-- A confirmed, bounded recruitment session. Never send directly: all commands
-- go through Main's existing allowlisted queue. Wait for one matching entrant
-- before requesting another; no retry, no removal and no role/spec changes.
DHMB_QuickRecruit={}
local Q=DHMB_QuickRecruit
local L=DHMB_L
local C=DHMB_Composition

local function sameMembers(a,b)
    if a.count~=b.count then return false end
    for id,klass in pairs(a.members) do if b.members[id]~=klass then return false end end
    return true
end
local function same(a,b)
    return a.zone==b.zone and a.channel==b.channel and a.limit==b.limit and sameMembers(a,b)
end
local function joined(a,b,klass)
    if a.zone~=b.zone or a.limit~=b.limit or b.count~=a.count+1 then return false end
    if b.channel~=a.channel and not (a.channel=="SOLO" and b.channel=="PARTY") then return false end
    for id,cl in pairs(a.members) do if b.members[id]~=cl then return false end end
    for id,cl in pairs(b.members) do if not a.members[id] and cl~=klass then return false end end
    return true
end
local function nextClass(profile,snapshot)
    local best,need
    for klass,quota in pairs(profile.classes) do
        local missing=quota-(snapshot.classes[klass] or 0)
        if missing>0 and (not need or missing>need or (missing==need and klass<best)) then
            best,need=klass,missing
        end
    end
    return best
end

function Q.Create(api)
    local self={serial=0,run=nil,note=nil,nextTick=0}
    function self:Active() return self.run~=nil end
    function self:ClearNote() if not self.run then self.note=nil; self.offer=nil end end
    function self:Preview(raw)
        if self.run then return nil,L("Быстрый набор уже выполняется.") end
        local p=C.Validate(raw)
        if not p then return nil,L("Некорректный шаблон состава.") end
        local total=0
        for _,n in pairs(p.classes) do total=total+n end
        if total~=p.size then return nil,L("Заполни план классов до размера шаблона.") end
        local s,reason=api.Snapshot(p)
        if not s then return nil,reason end
        if s.count>=p.size then return nil,L("Размер шаблона уже достигнут.") end
        if api.Pending() then return nil,L("Ожидается добавление предыдущего бота.") end
        return {profile=p,snapshot=s,add=p.size-s.count}
    end
    function self:Offer(raw)
        local data,reason=self:Preview(raw)
        if not data then api.Message(reason); return end
        self.offer=data
        StaticPopup_Show("DHMB_QUICK_RECRUIT",tostring(data.profile.size),tostring(data.add),data)
    end
    function self:Finish(note)
        if not self.run then return end
        local id=self.run.id
        self.run=nil; self.note=note
        api.CancelQueued(id)
        api.Message(note); api.Refresh()
    end
    function self:Stop()
        self.offer=nil
        self:Finish(L("Быстрый набор остановлен."))
    end
    function self:Status()
        local r=self.run
        if not r then return self.note end
        local progress=L("Набор: %s/%s"):format(tostring(r.snapshot.count),tostring(r.profile.size))
        if r.phase=="converting" then return progress.." — "..L("Перевод в рейд...")
        elseif r.phase=="joining" or r.phase=="queued" then
            return progress.." — "..L("Ожидание вступления: ")..api.ClassName(r.klass)
        end
        return progress
    end
    function self:Start(data)
        if not data or data~=self.offer or data.used then return end
        self.offer=nil; data.used=true
        local fresh,reason=self:Preview(data.profile)
        if not fresh then api.Message(reason); return end
        if not same(data.snapshot,fresh.snapshot) then api.Message(L("Состав, лимит или права изменились. Добор отменён.")); return end
        self.serial=self.serial+1
        self.note=nil; self.nextTick=0
        self.run={id=self.serial,profile=fresh.profile,snapshot=fresh.snapshot,phase="ready",next=GetTime()}
        api.Refresh()
        self:Tick(GetTime())
    end
    function self:CanSend(guard)
        local r=self.run
        if not r or r.phase~="queued" or r.guard~=guard or guard.batch~=r.id then return false end
        local actual=api.Snapshot(r.profile)
        return actual and same(r.snapshot,actual)
    end
    function self:Sent(guard,now)
        local r=self.run
        if not r or r.phase~="queued" or r.guard~=guard or guard.batch~=r.id then return end
        r.guard=nil; r.phase="joining"; r.deadline=now+15
        api.Refresh()
    end
    function self:Tick(now)
        local r=self.run
        if not r or now<self.nextTick then return end
        self.nextTick=now+0.25
        local s,reason,transient=api.Snapshot(r.profile)
        if not s then
            if transient and (r.phase=="joining" or r.phase=="converting") and now<r.deadline then return end
            self:Finish(reason); return
        end
        local old=r.snapshot
        if r.phase=="joining" then
            if now>=r.deadline then self:Finish(L("Бот не вступил за 15 секунд. Набор остановлен.")); return end
            if same(old,s) then return end
            if not joined(old,s,r.klass) then self:Finish(L("Состав изменился не по плану. Набор остановлен.")); return end
            api.Acknowledge(r.id)
            r.snapshot=s; r.phase="ready"; r.next=now+1
            api.Refresh()
            -- Complete immediately after the final expected entrant.
            if s.count==r.profile.size then
                self:Finish(nextClass(r.profile,s) and L("Размер набран. Состав по классам отличается от плана.") or L("Быстрый набор завершён.")); return
            end
            return
        elseif r.phase=="converting" then
            if now>=r.deadline then self:Finish(L("Перевод в рейд не подтверждён. Набор остановлен.")); return end
            if s.zone~=old.zone or not sameMembers(old,s) then
                self:Finish(L("Состав изменился не по плану. Набор остановлен.")); return
            end
            if s.channel=="RAID" then
                if not api.SetLimit(r.profile,s) then self:Finish(L("Не удалось выбрать размер рейда.")); return end
                local actual,why=api.Snapshot(r.profile)
                if not actual or actual.channel~="RAID" or not sameMembers(s,actual) or actual.zone~=s.zone then
                    self:Finish(why or L("Состав изменился не по плану. Набор остановлен.")); return
                end
                r.snapshot=actual; r.phase="ready"; r.next=now+1
                api.Refresh(); return
            end
            if s.channel~=old.channel or s.limit~=old.limit then
                self:Finish(L("Состав изменился не по плану. Набор остановлен.")); return
            end
            return
        elseif not same(old,s) then
            self:Finish(L("Состав изменился не по плану. Набор остановлен.")); return
        elseif r.phase=="queued" then
            if now>=r.deadline then self:Finish(L("Команда набора не отправлена. Набор остановлен.")) end
            return
        end

        if now<r.next then return end
        if s.count>=r.profile.size then
            self:Finish(nextClass(r.profile,s) and L("Размер набран. Состав по классам отличается от плана.") or L("Быстрый набор завершён.")); return
        end
        if r.profile.size>5 and s.channel=="PARTY" then
            r.phase="converting"; r.deadline=now+10
            if not api.Convert() then self:Finish(L("Не удалось перевести группу в рейд.")); return end
            api.Refresh(); return
        end
        if r.profile.size>5 and s.channel=="RAID" and s.limit~=r.profile.size and s.outside then
            if not api.SetLimit(r.profile,s) then self:Finish(L("Не удалось выбрать размер рейда.")); return end
            local actual,why=api.Snapshot(r.profile)
            if not actual or actual.channel~="RAID" or actual.zone~=s.zone or not sameMembers(s,actual) then
                self:Finish(why or L("Состав изменился не по плану. Набор остановлен.")); return
            end
            r.snapshot=actual; s=actual; api.Refresh()
        end
        if s.count>=s.limit then self:Finish(L("Нет свободных мест для быстрого набора.")); return end
        local klass=nextClass(r.profile,s)
        if not klass then self:Finish(L("Нет недостающих классов по шаблону.")); return end
        local guard=api.Queue(klass,r.profile.size,r.profile.classes[klass],r.id)
        if not guard then self:Finish(L("Команда набора не отправлена. Набор остановлен.")); return end
        r.klass=klass; r.guard=guard; r.phase="queued"; r.deadline=now+10
        api.Refresh()
    end
    StaticPopupDialogs.DHMB_QUICK_RECRUIT={
        text=L("Набрать до %s участников (+%s ботов)? Для шаблона больше 5 группа будет переведена в рейд. Боты добавляются по одному; набор можно остановить."),
        button1=L("Подтвердить"),button2=L("Отмена"),timeout=0,hideOnEscape=true,
        OnAccept=function(_,data) self:Start(data) end,
    }
    return self
end
