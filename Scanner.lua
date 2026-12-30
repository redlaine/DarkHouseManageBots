-- Sequential, manually initiated, read-only roster scan.
-- All packets go through the original, validated command queue.
DHMB_Scanner = {}
function DHMB_Scanner.New(api)
    local self={serial=0,index=0,total=0,failed=0,state="idle"}
    function self:Start(members, kind, now)
        if self.state=="running" then return false end
        if kind~="info" and kind~="strategies" and kind~="full" then return false end
        local list, seen={},{}
        for _, m in ipairs(members) do
            if m.online and m.guid and not seen[m.guid] and #list<40 then
                list[#list+1]={name=m.name,guid=m.guid}
                seen[m.guid]=true
            end
        end
        if #list==0 then return false end
        self.serial=self.serial+1
        self.members,self.kind=list,kind
        self.index,self.total,self.failed=1,#list,0
        self.state,self.waiting,self.phase="running",nil,nil
        self.nextAt,self.deadline=now,now+960
        api.Changed()
        return true
    end
    function self:Stop()
        if self.state~="running" then return end
        api.Cancel(self.serial)
        self.state,self.waiting="stopped",nil
        api.Changed()
    end
    function self:FinishMember(failed, now)
        if failed then self.failed=self.failed+1 end
        self.waiting,self.phase=nil,nil
        self.index=self.index+1
        self.nextAt=now+1
        if self.index>self.total then self.state="done" end
        api.Changed()
    end
    function self:Reply(name,guid,kind,serial,now)
        local w=self.waiting
        if self.state~="running" or not w or serial~=self.serial or
            name~=w.name or guid~=w.guid or kind~=w.kind then return end
        self.waiting=nil
        if kind=="who" then
            if self.kind=="info" then self:FinishMember(false,now); return end
            self.phase="co"
        elseif kind=="co" then self.phase="nc"
        else self:FinishMember(false,now); return end
        self.nextAt=now+1
        api.Changed()
    end
    function self:Tick(now)
        if self.state~="running" then return end
        if now>=self.deadline then self:Stop(); return end
        local member=api.Current(self.members[self.index])
        if self.waiting then
            if not member or now>=self.waiting.deadline then
                api.Cancel(self.serial)
                self:FinishMember(true,now)
            end
            return
        end
        if now<self.nextAt then return end
        if not member then self:FinishMember(true,now); return end
        if not api.Ready(member.name,now) then return end
        if not self.phase then
            if self.kind=="strategies" and member.bot then self.phase="co"
            else self.phase="who" end
        end
        if self.phase~="who" and not member.bot then self:FinishMember(true,now); return end
        local command=self.phase=="who" and "who" or self.phase.." ?"
        local accepted=api.Queue(command,member,self.serial)
        if accepted then
            self.waiting={name=member.name,guid=member.guid,kind=self.phase,deadline=now+9}
            api.Changed()
        else
            self:FinishMember(true,now)
        end
    end
    return self
end
