-- Headless WoW 3.3.5a UI and chat mock. No live server.
local frames, named, messages, sent = {}, {}, {}, {}
local time, combat, actor, roster, target = 10, false, {name="Owner", class="WARRIOR", guid="owner"}, {}, nil
local popup, menu
local raidMode, reloadCount, removed = false, 0, nil
local methods = {}
local noop = function() end
local function frame(kind, name, parent)
  local f = setmetatable({kind=kind, name=name, parent=parent, scripts={}, shown=true, enabled=true, children={}}, {__index=function(t,k) return methods[k] or (type(k)=="string" and k:match("^[A-Z]") and noop or nil) end})
  frames[#frames+1] = f
  if parent then table.insert(parent.children,f) end
  if name then assert(not named[name],"duplicate frame name: "..name); named[name] = f; _G[name]=f end
  return f
end
function methods:SetScript(event, fn) self.scripts[event]=fn end
function methods:SetText(txt) self.text=txt end
function methods:GetText() return self.text end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetPoint(...) self.point={...} end
function methods:Show() self.shown=true end
function methods:Raise() self.raised=(self.raised or 0)+1 end
function methods:Hide() self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:Enable() self.enabled=true end
function methods:Disable() self.enabled=false end
function methods:CreateTexture() return frame("Texture",nil,self) end
function methods:CreateFontString() return frame("FontString",nil,self) end
function methods:GetName() return self.name end
function methods:GetWidth() return self.width or 1024 end
function methods:GetHeight() return self.height or 768 end
function methods:SetHeight(h) self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:SetScale(scale) self.scale=scale end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:SetScrollChild(child)
  assert(self.kind=="ScrollFrame" and child.parent==self,"invalid scroll child")
  self.scrollChild=child
end
function methods:GetCenter() return 500,500 end
function methods:GetFrameLevel() return 1 end
function methods:GetStringHeight() return 15 end
function methods:SetVerticalScroll(value) self.verticalScroll=value end
function methods:GetEffectiveScale() return 1 end
function CreateFrame(kind,name,parent,template)
  local f=frame(kind,name,parent)
  f.template=template
  -- Wrath FrameXML ScrollFrame_OnLoad constructs a global child name from
  -- self:GetName(); nil is a real loading failure, not a harmless noop.
  if template=="UIPanelScrollFrameTemplate" then
    if name then frame("Slider",name.."ScrollBar",f) end
    f.scrollbar=_G[f:GetName().."ScrollBar"]
    assert(f.scrollbar,"scrollbar child missing")
  elseif template=="InputBoxTemplate" or template=="UIDropDownMenuTemplate" then
    assert(type(name)=="string" and #name>0,"named template required: "..template)
  end
  return f
end
UIParent=frame("Frame","UIParent"); Minimap=frame("Frame","Minimap",UIParent); GameTooltip=frame("Frame","GameTooltip")
DEFAULT_CHAT_FRAME={AddMessage=function(_,text) messages[#messages+1]=text end}
StaticPopupDialogs={}; ACCEPT="Да"; CANCEL="Нет"; UISpecialFrames={}; SlashCmdList={}; tinsert=table.insert
function StaticPopup_Show(key,a,b,data) popup={key=key,data=data,a=a,b=b} end
function EasyMenu(m) menu=m end
function GetTime() return time end
function GetNumRaidMembers() return raidMode and #roster+1 or 0 end
function GetNumPartyMembers() return raidMode and 0 or #roster end
function GetRaidRosterInfo(i) local v=i==1 and actor or roster[i-1]; return v and v.name,0,math.ceil(i/5) end
function ReloadUI() reloadCount=reloadCount+1 end
function GetLocale() return "ruRU" end
function UninviteUnit(name) removed=name end
function IsRaidLeader() return true end
function GetRaidDifficulty() return 2 end
local function unit(u)
  if u=="player" then return actor elseif u=="target" then return target end
  local r=tonumber(u:match("^raid(%d+)$"))
  if r then return r==1 and actor or roster[r-1] end
  local n=tonumber(u:match("^party(%d+)$")); return n and roster[n] or nil
end
function UnitGroupRolesAssigned(u) local v=unit(u); return v and v.role or "NONE" end
function UnitLevel(u) local v=unit(u); return v and v.level or 80 end
function UnitName(u) local v=unit(u); return v and not v.noUnit and v.name or nil end
function UnitClass(u) local v=unit(u); return v and v.class, v and v.class end
function UnitGUID(u) local v=unit(u); return v and v.guid end
function UnitIsConnected(u) local v=unit(u); return v and v.online~=false end
function UnitIsUnit(a,b) return unit(a) and unit(a)==unit(b) end
function GetInstanceInfo() return "World","none",1,nil,0 end
function IsInInstance() return false,"none" end
function IsPartyLeader() return true end
function UnitAffectingCombat() return combat end
function SendChatMessage(text,channel,language,who) sent[#sent+1]={text,channel,who} end
function GetCursorPosition() return 0,0 end
local dir=arg[1]
local testLocale=arg[2]
DarkHouseManageBotsDB={language=testLocale or "ruRU",mode="expanded",prefix="legacy ",
    profiles={Legacy={category=1,prefix="legacy "}}}
-- Load the actual manifest; no hidden prerequisite or global scan factory.
DHMB_Scanner=nil
for line in io.lines(dir.."/DarkHouseManageBots.toc") do
  local file=line:match("^%s*([%w_.-]+%.lua)%s*$")
  if file then assert(loadfile(dir.."/"..file))("DarkHouseManageBots") end
end
assert(DHMB_Scanner==nil,"scanner must not depend on a global module")
local loader=frames[#frames]; assert(loader.scripts.OnEvent,"loader")
loader.scripts.OnEvent(loader,"ADDON_LOADED","DarkHouseManageBots")
local events=assert(named.DHMBEventFrame,"event driver initialized")
local reportScroll=assert(named.DHMBProgressReportScroll,"report scroll frame missing")
assert(reportScroll.template=="UIPanelScrollFrameTemplate" and reportScroll.scrollbar and reportScroll.scrollChild,"FrameXML scroll template initialized")
assert(not named.DHMBCommandPrefixEdit and named.DHMBArgumentEdit and named.DHMBRosterSearch,"only necessary named input templates")
assert(DarkHouseManageBotsDB.prefix==nil and DarkHouseManageBotsDB.profiles.Legacy.prefix==nil and DarkHouseManageBotsDB.mode==nil,"legacy prefix and mode removed")
assert(DarkHouseManageBotsDB.profiles.Legacy.category==1,"legacy profile retained")
print("PASS FrameXML: named scroll frame, scrollbar, scroll child and input boxes")
local minimapButton=assert(named.DHMBMinimapButton,"minimap button created")
assert(minimapButton:IsShown() and minimapButton.parent==Minimap,"minimap launcher visible and anchored")
local launcher=assert(minimapButton.scripts.OnClick,"minimap button callback registered")
assert(SlashCmdList.DARKHOUSEMANAGEBOTS,"/dhmb registered")
assert(not named.DHMBPanel:IsShown() and not named.DHMBSettings:IsShown())
launcher(minimapButton,"LeftButton")
assert(named.DHMBPanel:IsShown())
launcher(minimapButton,"LeftButton")
assert(not named.DHMBPanel:IsShown())
launcher(minimapButton,"RightButton")
assert(named.DHMBSettings:IsShown())
launcher(minimapButton,"RightButton")
assert(not named.DHMBSettings:IsShown())
SlashCmdList.DARKHOUSEMANAGEBOTS("")
assert(named.DHMBPanel:IsShown())
SlashCmdList.DARKHOUSEMANAGEBOTS("")
assert(not named.DHMBPanel:IsShown())
minimapButton:Hide()
DarkHouseManageBotsDB.angle=99
SlashCmdList.DARKHOUSEMANAGEBOTS("minimap")
assert(minimapButton:IsShown() and DarkHouseManageBotsDB.angle==225)
assert(minimapButton.point[1]=="CENTER" and minimapButton.point[2]==Minimap,"minimap anchor restored")
assert(#sent==0,"UI initialization and minimap must not send chat")
for _,name in ipairs({"DHMBSettings","DHMBArgument","DHMBProgressReport"}) do
  local window=named[name]
  local handle
  for _,child in ipairs(window.children) do if child.scripts.OnDragStart and child.scripts.OnDragStop then handle=child; break end end
  assert(handle,"movable window: "..name)
  handle.scripts.OnDragStart(handle); assert(window.moving)
  handle.scripts.OnDragStop(handle); assert(not window.moving)
end
print("PASS startup: icon, left/right clicks, /dhmb, /dhmb minimap and movable secondary windows")
named.DHMBPanel:Show()
local function visible(f)
  if not f.shown then return false end
  return not f.parent or visible(f.parent)
end
local function button(label)
  for _,f in ipairs(frames) do
    if f.kind=="Button" and visible(f) then
      if f.text==label then return f end
      for _,c in ipairs(f.children) do if c.kind=="FontString" and c.text==label then return f end end
    end
  end
end
local function click(label,mouse)
  local b=assert(button(label),"button missing: "..label)
  assert(b.enabled,"button disabled: "..label)
  assert(b.scripts.OnClick,"no click: "..label)(b,mouse or "LeftButton")
end
local function event(kind,a,b,c,d) events.scripts.OnEvent(events,kind,a,b,c,d) end
local function tick(sec) time=time+(sec or .5); events.scripts.OnUpdate(events) end
local function expect(command,name)
  local before=#sent
  tick()
  assert(#sent==before+1,"no new chat send: "..command)
  local e=sent[#sent]
  assert(e and e[1]==command and e[2]=="WHISPER" and e[3]==name, "expected "..command.." / "..name.."; got "..(e and table.concat(e," / ") or "nil"))
end
local function setTarget(name,class)
  target={name=name,class=class,guid="guid-"..name}
  roster={target}
  event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
end
local function tell(message,who) event("CHAT_MSG_WHISPER",message,who or target.name) end
local function who() tell("Test (80 lvl), 4500 GS (role)") end
local function accept()
  assert(popup and popup.key=="DHMB_PICK_TALENT")
  local data=popup.data; popup=nil
  StaticPopupDialogs.DHMB_PICK_TALENT.OnAccept(nil,data)
end
local function lastCount() return #sent end
local function choose(text)
  for _,item in ipairs(menu or {}) do if item.text==text then assert(not item.disabled); item.func(); return end end
  error("menu item missing: "..text)
end
local function rosterRow(name)
  for _,f in ipairs(frames) do
    if f.parent==named.DHMBRosterDashboard and f.kind=="Button" and visible(f) and f.member and f.member.name==name then return f end
  end
end
local function pick(name, mouse)
  local row=assert(rosterRow(name),"roster row not shown: "..name)
  row.scripts.OnClick(row,mouse or "LeftButton")
end
local function textExists(txt)
  for _,f in ipairs(frames) do if visible(f) and f.text==txt then return true end end
end
local L=DHMB_L
local P=DHMB_Protocol
if testLocale then
  assert(DarkHouseManageBotsDB.language==testLocale)
  assert(named.DHMBPanel.width==560 and button(L("Настройки")))
  assert(button(L("Следовать")) and button(L("Талы")))
  click(L("Состав"))
  assert(button(L("Все классы")) and button(L("Все роли")) and button(L("Запросить")))
  click(L("Обзор состава")); assert(named.DHMBRaidOverview:IsShown())
  named.DHMBRaidOverview:Hide()
  click(L("Сводка")); assert(named.DHMBRosterSummary:IsShown())
  click(L("Стратегии")); assert(named.DHMBStrategyView:IsShown() and not named.DHMBRosterSummary:IsShown())
  named.DHMBStrategyView:Hide()
  click(L("Сводка")); click(L("Шаблоны"))
  assert(named.DHMBComposition:IsShown() and named.DHMBCompositionName.template=="InputBoxTemplate")
  assert(button(L("Снять состав")) and button(L("Сохранить")) and button(L("Добрать одного")) and button(L("Быстрый набор")))
  click(L("Назад")); assert(named.DHMBRosterSummary:IsShown())
  named.DHMBRosterSummary:Hide()
  assert(lastCount()==0)
  -- The selected locale is applied at boot and is independent of server payload.
  if testLocale~="ruRU" then assert(L("Помощь хилеру")~="Помощь хилеру" and L("Настройки")~="Настройки") end
  setTarget("LocalePriest","PRIEST")
  click(L("Запросить"))
  local foundMissing=false
  for _,item in ipairs(menu) do if item.text==L("Дозапрос группы") then foundMissing=true end end
  assert(foundMissing and lastCount()==0)
  local localeTarget=target
  target=nil; event("PLAYER_TARGET_CHANGED")
  click(L("Отчёт")); assert(menu[1].text==L("Выбрать участника"))
  choose("LocalePriest"); assert(named.DHMBProgressReport:IsShown())
  named.DHMBProgressReport:Hide()
  click(L("Экипировка"),"RightButton"); choose("LocalePriest")
  assert(named.DHMBGearCard:IsShown())
  named.DHMBGearCard:Hide()
  assert(target==nil and lastCount()==0)
  target=localeTarget
  pick("LocalePriest"); event("PLAYER_TARGET_CHANGED")
  click(L("Бой")); click("? "..L("Помощь хилеру"))
  expect("who","LocalePriest"); tell("Test (80 lvl), 200 GS (role)","LocalePriest")
  expect(DHMB_HealerCommand,"LocalePriest"); expect("co ?","LocalePriest"); tell("Strategies: disc, save mana","LocalePriest")
  assert(button("|cff64de76+|r "..L("Помощь хилеру")))
  click(L("Талы")); click(L("Жрец")); expect("talents spec list","LocalePriest")
  tell("1. disc pve (57-14-0)","LocalePriest"); tell("Total 1 specs found","LocalePriest")
  click("disc pve (57-14-0)"); accept(); expect("talents spec disc pve","LocalePriest"); tell("Picking disc pve","LocalePriest")
  click("DC"); click(L("Состояние")); tick(); assert(sent[#sent][1]==".dc status" and sent[#sent][2]=="SAY")
  click("DHP"); click(L("Личная стадия")); tick(); assert(sent[#sent][1]==".dhp stage" and sent[#sent][2]=="SAY")
  click(L("Настройки"))
  assert(textExists(L("Исполнитель: Dark™")) and not named.DHMBCommandPrefixEdit)
  click(DHMB_Locale.Names[testLocale])
  assert(#menu==5)
  for i,code in ipairs(DHMB_Locale.Order) do assert(menu[i].text==DHMB_Locale.Names[code]) end
  local other=testLocale=="enUS" and "deDE" or "enUS"
  choose(DHMB_Locale.Names[other])
  assert(DarkHouseManageBotsDB.language==testLocale and reloadCount==0)
  click(L("Применить язык"))
  assert(popup.key=="DHMB_LANGUAGE" and popup.data==other and reloadCount==0)
  StaticPopupDialogs.DHMB_LANGUAGE.OnAccept(nil,popup.data)
  assert(DarkHouseManageBotsDB.language==other and reloadCount==1)
  print("PASS locale "..testLocale..": translated controls, exact healer/talent/DC/DHP commands, five language options and confirmed reload")
  return
end
assert(P.IsBotCommand("talents spec list","WHISPER","Bot"))
assert(P.IsBotCommand("talents spec fury pve","WHISPER","Bot"))
assert(not P.IsBotCommand("talents spec fury pve","PARTY"))
assert(not P.IsBotCommand("talents spec list","RAID"))
assert(not P.IsBotCommand("talents spec fury pve; leave","WHISPER","Bot"))
assert(not P.IsBotCommand("talents spec fury pve\nattack","WHISPER","Bot"))
assert(not P.IsBotCommand("talents spec switch 1","WHISPER","Bot"))
assert(not P.IsBotCommand("co +offheal","PARTY"))
assert(not P.IsBotCommand("co +ret","RAID"))
assert(not P.IsBotCommand("leave","RAID") and not P.IsBotCommand("leave","PARTY"))
assert(not P.IsBotCommand("who","RAID"))
assert(not P.IsBotCommand(nil,"WHISPER","Bot"))
-- Defensive protocol regression. No administrative or arbitrary command is reachable.
assert(P.IsServerCommand(".dc status") and P.IsServerCommand(".dc go Lord Marrowgar"))
assert(not P.IsServerCommand(".dc config"),"removed config still accepted")
assert(not button("Адресат"),"persistent recipient override still visible")
assert(P.IsServerCommand(".playerbots bot addclass shaman"))
for _,bad in ipairs({".server restart",".server shutdown",".reload",".playerbots bot reload",
    ".playerbots exec foo",".dc go x; y",".dc go x\\y",".dc go .reload",".dc on lbrs extra",
    ".dc go x\ny","follow; stay","follow\\stay",string.rep("a",256)}) do
  assert(not P.IsServerCommand(bad),"unexpected server payload accepted")
  assert(not P.IsBotCommand(bad,"PARTY"),"unexpected bot payload accepted")
end
assert(not P.IsServerCommand(nil) and not P.IsServerCommand(123))
-- Old profile loading preserves its category but never a prefix, even if reintroduced.
DarkHouseManageBotsDB.profiles.Legacy.prefix="legacy "
DarkHouseManageBotsDB.prefix="legacy "
click("Проф."); click("Загрузить профиль")
named.DHMBArgumentEdit:SetText("Legacy"); click("Отправить")
assert(named.DHMBPanel.width==560)
-- Baseline regular command still reaches the group.
setTarget("War","WARRIOR"); target=nil; event("PLAYER_TARGET_CHANGED")
click("Следовать"); tick(); assert(sent[#sent][1]=="follow" and sent[#sent][2]=="PARTY")
click("Талы")
assert(not button("Запросить список спек").enabled)
assert(button("Список") and button("Воин") and button("Друид") and button("Чернокн."))
-- User's actual six warrior presets; wrong sender ignored; complete list displayed.
setTarget("War","WARRIOR")
click("Запросить список спек"); expect("who","War"); who(); expect("talents spec list","War")
tell("1. rogue bogus (1-1-1)","Other")
local specs={"arms pve","fury pve","prot pve","arms pvp","fury pvp","prot pvp"}
local points={"55-8-8","18-53-0","16-4-51","60-11-0","18-53-0","16-3-52"}
for i,s in ipairs(specs) do tell(i..". "..s.." ("..points[i]..")") end
tell("Total 6 specs found")
for i,s in ipairs(specs) do assert(button(s.." ("..points[i]..")") and not button(s.." ("..points[i]..")").enabled) end
click("Воин")
assert(button("arms pve (55-8-8)").enabled)
click("arms pve (55-8-8)")
assert(popup.a=="War" and popup.b=="arms pve")
local n=lastCount(); tick(); assert(n==lastCount()) -- clicking alone cannot change
accept(); expect("talents spec arms pve","War"); tell("Picking arms pve")
click("fury pvp (18-53-0)")
combat=true; n=lastCount(); accept(); tick(); assert(lastCount()==n); combat=false
click("fury pvp (18-53-0)")
setTarget("WarOther","WARRIOR")
n=lastCount(); accept(); tick(); assert(lastCount()==n)
-- Same class cache can be used on another selected verified bot, identity pinned.
click("fury pvp (18-53-0)"); accept(); expect("who","WarOther"); who()
expect("talents spec fury pvp","WarOther"); tell("Picking fury pvp")
-- Class mismatch cannot apply; incomplete lists don't create bogus buttons.
setTarget("Pri","PRIEST")
assert(not button("arms pve (55-8-8)").enabled)
assert(button("Запросить список спек").enabled,"wrong class tab locked request")
click("Запросить список спек"); expect("who","Pri"); who(); expect("talents spec list","Pri")
assert(not button("Жрец").enabled,"query did not switch to target class")
tell("2. disc pve (57-14-0)"); tell("Total 2 specs found")
assert(not button("disc pve (57-14-0)"))
click("Запросить список спек"); expect("talents spec list","Pri")
tell("1. disc pve (57-14-0)"); tell("Total 1 specs found")
assert(button("disc pve (57-14-0)").enabled)
-- All other eight class tabs, class-specific list generation, 20 result pagination.
local classes={{"Pal","PALADIN","Паладин"},{"Hun","HUNTER","Охотник"},{"Rog","ROGUE","Разбойник"},
 {"DK","DEATHKNIGHT","Рыц. смерти"},{"Sha","SHAMAN","Шаман"},{"Mag","MAGE","Маг"},
 {"Lock","WARLOCK","Чернокн."},{"Dru","DRUID","Друид"}}
for _,c in ipairs(classes) do
  setTarget(c[1],c[2]); click(c[3]); expect("who",c[1]); who(); expect("talents spec list",c[1])
  local num=c[2]=="MAGE" and 20 or 1
  for i=1,num do tell(i..". test"..i.." pve (1-2-3)") end
  tell("Total "..num.." specs found")
  assert(button("test1 pve (1-2-3)").enabled)
  if num==20 then click(">"); assert(button("test20 pve (1-2-3)").enabled); click("<") end
end
-- Unsupported names shown but not executable; rejection and cache invalidation.
click("Запросить список спек"); expect("talents spec list","Dru")
tell("1. custom; attack (1-2-3)"); tell("2. cat pve (1-2-3)"); tell("Total 2 specs found")
assert(button("custom; attack (1-2-3)") and not button("custom; attack (1-2-3)").enabled)
click("cat pve (1-2-3)"); accept(); expect("talents spec cat pve","Dru")
tell("Spec cat pve not found"); assert(not button("cat pve (1-2-3)"))
-- Druid and paladin offheal: use targeted state checks, restore ret for paladin.
click("Бой")
click("? Подхил (offheal)"); expect("co ?","Dru"); tell("Strategies: cat, dps assist")
expect("co +offheal","Dru"); expect("co ?","Dru"); tell("Strategies: cat, offheal")
-- identify row by text and use its paired off button (same vertical anchor).
local function disableOffheal()
  local b=button("|cff64de76+|r Подхил (offheal)") or button("? Подхил (offheal)")
  assert(b,"offheal button")
  for _,f in ipairs(frames) do
    if f.kind=="Button" and visible(f) and f.text=="Выкл." and f.point[3]==b.point[3] then
      f.scripts.OnClick(f,"LeftButton"); return
    end
  end
  error("offheal disable not found")
end
disableOffheal(); expect("co ?","Dru"); tell("Strategies: cat, offheal")
expect("co -offheal","Dru"); expect("co ?","Dru"); tell("Strategies: cat")
setTarget("Pal","PALADIN")
click("? Подхил (offheal)"); expect("who","Pal"); who(); expect("co ?","Pal")
tell("Strategies: holy"); n=lastCount(); tick(); assert(lastCount()==n)
click("|cff999999−|r Подхил (offheal)"); expect("co ?","Pal"); tell("Strategies: ret")
expect("co +offheal","Pal"); expect("co ?","Pal"); tell("Strategies: offheal")
disableOffheal(); expect("co ?","Pal"); tell("Strategies: offheal")
expect("co +ret","Pal"); expect("co ?","Pal"); tell("Strategies: ret")
setTarget("War","WARRIOR"); n=lastCount(); click("? Подхил (offheal)"); tick(); assert(lastCount()==n)
-- Full healer bundle: exact payload and all four WotLK healing classes.
local healer = "co +heal,-dps,-healer dps,-tank,+save mana"
assert(DHMB_HealerCommand==healer)
assert(P.IsBotCommand(healer,"WHISPER","Bot"))
assert(not P.IsBotCommand(healer,"PARTY"))
assert(not P.IsBotCommand(healer,"RAID"))
assert(not P.IsBotCommand(healer,"WHISPER",nil))
assert(not P.IsBotCommand(healer..",+anything","WHISPER","Bot"))
assert(not P.IsBotCommand(healer:gsub(",%+save mana",", +save mana"),"WHISPER","Bot"))
for _,c in ipairs({{"Pheal","PRIEST","disc"},{"Sheal","SHAMAN","resto"},{"Paheal","PALADIN","holy"},{"Dheal","DRUID","resto"}}) do
  setTarget(c[1],c[2])
  click("? Помощь хилеру"); expect("who",c[1]); who()
  expect(healer,c[1]); expect("co ?",c[1])
  tell("Strategies: "..c[3]..", save mana")
  assert(button("|cff64de76+|r Помощь хилеру"),"canonical active marker for "..c[2])
  click("|cff64de76+|r Помощь хилеру"); expect(healer,c[1]); expect("co ?",c[1])
  tell("Strategies: "..c[3]..", save mana, healer dps")
  assert(button("|cff999999−|r Помощь хилеру"),"healer dps re-enabled marker")
end
for _,c in ipairs({"WARRIOR","ROGUE","HUNTER","MAGE","WARLOCK","DEATHKNIGHT"}) do
  setTarget("Nonheal",c)
  n=lastCount(); click("? Помощь хилеру"); tick()
  assert(n==lastCount(),"unsupported class sent command: "..c)
end
target=nil; event("PLAYER_TARGET_CHANGED")
n=lastCount(); click("? Помощь хилеру"); tick()
assert(lastCount()==n,"healer bundle must not be broadcast")
setTarget("Change","SHAMAN")
click("? Помощь хилеру"); expect("who","Change")
target=nil; event("PLAYER_TARGET_CHANGED")
tell("Test (80 lvl), 4500 GS (role)","Change")
n=lastCount(); tick(); assert(lastCount()==n,"changed target must not receive the deferred healer command")
setTarget("Human","PRIEST")
click("? Помощь хилеру"); expect("who","Human")
tell("not a bot")
n=lastCount(); tick(6); assert(lastCount()==n,"unverified target must not receive the healer command")
for _,e in ipairs(sent) do if e[1]:match("^talents") or e[1]:match("offheal") or e[1]=="co +ret" or e[1]==healer then assert(e[2]=="WHISPER" and e[3]) end end
print("PASS: 10 talent classes, 6 warrior presets, pagination, identity and confirmation, druid/paladin offheal, exact full healer bundle for 4 classes, non-healer/no-target rejection, healer markers, no broadcast, group baseline; "..#sent.." chat sends")

-- 2.0.2: a single roster, user-triggered scans and no arbitrary prefix.
SlashCmdList.DARKHOUSEMANAGEBOTS("roster")
assert(named.DHMBPanel.width==560 and named.DHMBRosterDashboard.shown)
local function openRoster() click("Состав") end
local function selectMember(name,mouse) openRoster(); pick(name,mouse) end
local function control(label) click("Упр."); click(label) end
local function expectScan(command,name)
  local before=lastCount()
  for i=1,16 do
    tick(.5)
    if lastCount()>before then
      local e=sent[#sent]
      assert(lastCount()==before+1 and e[1]==command and e[2]=="WHISPER" and e[3]==name,
        "unexpected scanner payload: "..table.concat(e," / "))
      return
    end
  end
  error("no scan send: "..command.." / "..name)
end
local function scanMenu(option)
  openRoster(); click("Запросить"); choose(option)
end
local function groupScan(option)
  scanMenu(option)
  assert(popup and popup.key=="DHMB_SCAN_GROUP")
  local data=popup.data; popup=nil
  StaticPopupDialogs.DHMB_SCAN_GROUP.OnAccept(nil,data)
end
local function fullWho(name, spec, lvl)
  tell("|h|cffffffffBlood Elf [F] "..spec.." (4/37/0) mage ("..lvl.." lvl), 111 GS (9/8), (Dalaran City)",name)
end
local alice={name="Alice",class="PRIEST",guid="a",role="HEALER",level=80}
local bob={name="Bob",class="WARRIOR",guid="b",role="TANK",level=78}
local carol={name="Carol",class="MAGE",guid="c",role="DAMAGER",level=76}
local offline={name="Offline",class="DRUID",guid="d",online=false}
roster={alice,bob,carol,offline}; target=bob
n=lastCount(); event("PARTY_MEMBERS_CHANGED"); tick()
assert(lastCount()==n,"automatic chat send during roster refresh")
assert(rosterRow("Alice") and rosterRow("Bob") and rosterRow("Offline"))
click("Все классы"); choose("Жрец")
assert(rosterRow("Alice") and not rosterRow("Bob"))
click("Жрец"); choose("Все классы")
click("Все роли"); choose("Танк")
assert(rosterRow("Bob") and not rosterRow("Alice"))
click("Танк"); choose("Все роли")
local search=named.DHMBRosterSearch
search:SetText("car"); search.scripts.OnTextChanged(search)
assert(rosterRow("Carol") and not rosterRow("Alice"))
search:SetText(""); search.scripts.OnTextChanged(search)
-- The roster selection is deliberately unrelated to command routing.
pick("Alice"); control("Следовать"); expect("who","Bob")
fullWho("Bob","prot",78); expect("follow","Bob")
-- Even though Bob is the game target, query Alice from the selected roster row.
scanMenu("Спек / iLvl сервера"); expectScan("who","Alice"); fullWho("Alice","disc",80)
assert(rosterRow("Alice").specText.text=="disc" and tostring(rosterRow("Alice").ilvlText.text)=="111")
scanMenu("Стратегии"); expectScan("co ?","Alice"); tell("Strategies: disc, save mana","Alice")
expectScan("nc ?","Alice"); tell("Strategies: follow, loot","Alice")
assert(rosterRow("Alice").roleText.text=="Лекарь" and rosterRow("Alice").statusText.text=="Бот")
click("Отчёт"); assert(named.DHMBProgressReport:IsShown())
assert(named.DHMBProgressReport.text.text:find("iLvl",1,true))
control("Стоять"); expect("stay","Bob")
assert(not named.DHMBRosterDashboard.shown and named.DHMBPanel.width==560)
target=nil; event("PLAYER_TARGET_CHANGED")
control("Следовать"); tick(); assert(sent[#sent][1]=="follow" and sent[#sent][2]=="PARTY" and not sent[#sent][3])
selectMember("Offline"); control("Следовать"); tick()
assert(sent[#sent][1]=="follow" and sent[#sent][2]=="PARTY")
-- Unknown target is identified, but a late reply cannot execute against an old target.
target=carol; event("PLAYER_TARGET_CHANGED"); control("Следовать"); expect("who","Carol")
target=bob; event("PLAYER_TARGET_CHANGED"); fullWho("Carol","fire",76)
n=lastCount(); tick(); assert(lastCount()==n)
-- Queued whisper never widens to the group if the chosen GUID disappears.
target=alice; event("PLAYER_TARGET_CHANGED"); selectMember("Alice"); control("Стоять")
roster={bob,carol,offline}; event("PARTY_MEMBERS_CHANGED"); target=nil; event("PLAYER_TARGET_CHANGED")
n=lastCount(); tick(); assert(lastCount()==n)
local impostor={name="Alice",class="PRIEST",guid="different",role="HEALER"}
roster={impostor,bob,carol,offline}; event("PARTY_MEMBERS_CHANGED")
-- Stale scan row cannot become an unrelated bot with the same name.
openRoster(); click("Запросить")
for _,item in ipairs(menu) do if item.text=="Полный запрос" then assert(item.disabled) end end
click("Снять выбор")
control("Следовать"); roster={bob,carol}; event("PARTY_MEMBERS_CHANGED"); tick()
assert(lastCount()==n,"queued group command sent to changed roster")

-- Full selected read-only scan verifies unknown bot, obtains iLvl/spec and both strategy sets.
local shaman={name="NewShaman",class="SHAMAN",guid="sh",role="NONE"}
roster={shaman,bob}; event("PARTY_MEMBERS_CHANGED"); selectMember("NewShaman")
scanMenu("Полный запрос"); expectScan("who","NewShaman"); fullWho("NewShaman","resto",80)
expectScan("co ?","NewShaman"); tell("Strategies: resto, save mana","NewShaman")
expectScan("nc ?","NewShaman"); tell("Strategies: follow, loot","NewShaman")
assert(rosterRow("NewShaman").roleText.text=="Лекарь" and rosterRow("NewShaman").specText.text=="resto")
click("Все роли"); choose("Лекарь"); assert(rosterRow("NewShaman") and not rosterRow("Bob"))
click("Лекарь"); choose("Все роли")
target=shaman; event("PLAYER_TARGET_CHANGED")
click("Талы"); click("Шаман")
if not button("test1 pve (1-2-3)") then click("Запросить список спек"); expect("talents spec list","NewShaman"); tell("1. test1 pve (1-2-3)","NewShaman"); tell("Total 1 specs found","NewShaman") end
click("test1 pve (1-2-3)"); accept(); expect("talents spec test1 pve","NewShaman"); tell("Picking test1 pve","NewShaman")

-- Group scan is confirmed, sequential, pinned to the roster snapshot, and cancellable.
roster={shaman,bob,carol,offline}; event("PARTY_MEMBERS_CHANGED")
n=lastCount(); scanMenu("Полный запрос группы"); tick(); assert(lastCount()==n,"group scan without confirmation")
local data=popup.data; popup=nil; StaticPopupDialogs.DHMB_SCAN_GROUP.OnAccept(nil,data)
-- roster is sorted alphabetically; Bob comes first.
expectScan("who","Bob"); fullWho("Bob","prot",78)
expectScan("co ?","Bob"); tell("Strategies: prot","Bob")
openRoster(); click("Стоп"); n=lastCount(); tick(3); assert(lastCount()==n,"scan continued after stop")
-- Group info scan, no strategies or extra queries. Skip departed and offline.
groupScan("Спек / iLvl группы"); expectScan("who","Bob"); fullWho("Bob","prot",78)
roster={shaman,bob,offline}; event("PARTY_MEMBERS_CHANGED")
expectScan("who","NewShaman"); fullWho("NewShaman","resto",80)
n=lastCount(); tick(5); assert(lastCount()==n)
-- No reply from an unverified human: never send strategy requests to them.
local human={name="HumanTwo",class="MAGE",guid="human"}
roster={human,shaman}; event("PARTY_MEMBERS_CHANGED"); selectMember("HumanTwo")
scanMenu("Полный запрос"); expectScan("who","HumanTwo"); n=lastCount(); tick(10); tick(2)
assert(lastCount()==n,"strategy scan sent after missing who reply")
-- 40-player raid, 39 other members across six pages, no traffic on filter or page movement.
raidMode=true; roster={}
local function raidName(i) return "Raid"..string.char(97+math.floor((i-1)/26))..string.char(97+(i-1)%26) end
for i=1,39 do roster[i]={name=raidName(i),class="WARRIOR",guid="raid"..i,role="TANK"} end
event("RAID_ROSTER_UPDATE"); openRoster()
local function dashPage(direction)
  for _,f in ipairs(frames) do
    if f.parent==named.DHMBRosterDashboard and f.kind=="Button" and f.text==direction then assert(f.enabled); f.scripts.OnClick(f); return end
  end
  error("roster pager missing")
end
assert(rosterRow(raidName(1)) and not rosterRow(raidName(39))); n=lastCount()
for i=1,5 do dashPage(">") end
assert(rosterRow(raidName(39)) and not rosterRow(raidName(1))); tick(); assert(lastCount()==n)
target=nil; event("PLAYER_TARGET_CHANGED"); control("Следовать"); tick()
assert(sent[#sent][1]=="follow" and sent[#sent][2]=="RAID")
-- Full raid: the scanner feeds the bounded command queue one member at a time.
n=lastCount()
groupScan("Спек / iLvl группы")
for i=1,39 do
  local name=raidName(i)
  expectScan("who",name); fullWho(name,"prot",80)
end
tick(5)
assert(lastCount()==n+39,"unexpected raid scan traffic")
assert(rosterRow(raidName(39)).specText.text=="prot" and rosterRow(raidName(39)).ilvlText.text=="111")
click("DC"); click("Состояние"); tick(); assert(sent[#sent][1]==".dc status" and sent[#sent][2]=="SAY")
click("DHP"); click("Личная стадия"); tick(); assert(sent[#sent][1]==".dhp stage" and sent[#sent][2]=="SAY")
do
  local w=named.DHMBProgressReport
  assert(w:IsShown() and reportScroll.verticalScroll==0)
  assert(w.text.text==L("Ожидание ответа сервера..."))
  event("CHAT_MSG_SYSTEM","Your auction has sold.")
  event("CHAT_MSG_WHISPER","=== PvE-прогрессия DarkHouse ===","Unknown")
  assert(w.text.text==L("Ожидание ответа сервера..."))
  tick(5) -- the first response may arrive later than the old four-second window
  local ru={"=== PvE-прогрессия DarkHouse ===",
    "Персонаж: Owner | Личная стадия: 1 | Общая стадия: 11 | Эффективная: 1",
    "Открыто по прогрессии:", "Наксрамас (10/25); Око Вечности (10)",
    "[Не выполнено] Очищение Стратхольма (героич.) (500)"}
  for _,line in ipairs(ru) do event("CHAT_MSG_SYSTEM",line) end
  local expected={}; for _,line in ipairs(ru) do expected[#expected+1]=P.DisplayText(line) end
  assert(w.text.text==table.concat(expected,"\n"),"Russian DHP report not rendered")
  click("PvP"); tick(.5); assert(sent[#sent][1]==".dhp stage","overlapping DHP requests")
  tick(2); assert(sent[#sent][1]==".dhp pvp")
  assert(w.text.text==L("Ожидание ответа сервера...") and reportScroll.verticalScroll==0)
  event("CHAT_MSG_SYSTEM","=== DarkHouse PvP progression ===\nCurrent season: S5 | PvP gear up to ilvl 200")
  assert(w.text.text:find("Current season: S5",1,true) and not w.text.text:find("Стратхольма",1,true))
  tick(2)
  for _,test in ipairs({
    {"Состояние",".dhp status","DarkHouse Progression: enabled=true access=true dry_run=false safe_mode=false"},
    {"Проверка правил",".dhp validate","DarkHouse Progression validation: OK"},
    {"Справка",".dhp help","DarkHouse Progression commands:"}
  }) do
    click(test[1]); tick(.5); assert(sent[#sent][1]==test[2])
    event("CHAT_MSG_SYSTEM",test[3]); assert(w.text.text==test[3])
    tick(2)
  end
  click("Личная стадия"); tick(.5); tick(8)
  assert(w.text.text==L("Ответ DarkHouse Progressive не получен."))
  event("CHAT_MSG_SYSTEM",ru[1]); assert(w.text.text==L("Ответ DarkHouse Progressive не получен."))
  click("Личная стадия"); tick(.5); event("CHAT_MSG_SYSTEM",ru[1])
  assert(w.text.text==ru[1],"retry after timeout")
  tick(2)
  print("PASS 2.1.1 DHP UI: five buttons, delayed RU/EN replies, multiline, request isolation, timeout/retry and scroll reset")
end
print("PASS 2.0.2: one roster, filters, iLvl/spec, full/partial group scan, stop, no reply, identity and 40-member raid; "..#sent.." total sends")
-- 2.0.2.1: original automatic routing, real raid roster with an offline
-- member without a unit GUID, and the controls from the reported screenshot.
local rbot={name="RaidTank",class="WARRIOR",guid="testtank",role="TANK",level=80}
local rout={name="RaidOffline",class="MAGE",online=false,noUnit=true}
roster={rbot,rout}
target=nil; event("RAID_ROSTER_UPDATE"); event("PLAYER_TARGET_CHANGED")
local function expectGroup(label,command,channel)
  local before=lastCount()
  click(label); tick()
  assert(lastCount()==before+1,"group button not sent: "..label)
  local e=sent[#sent]
  assert(e[1]==command and e[2]==channel and not e[3],"wrong group route: "..label)
end
click("Упр.")
expectGroup("Следовать","follow","RAID")
expectGroup("Стоять","stay","RAID")
expectGroup("Отступить","flee","RAID")
expectGroup("Атаковать","attack","RAID")
expectGroup("Пул","pull","RAID")
expectGroup("Пул по метке","pull rti","RAID")
expectGroup("Череп как цель","rti skull","RAID")
expectGroup("Призвать","summon","RAID")
click(">") -- second control page
expectGroup("Луна для контроля","rti cc moon","RAID")
expectGroup("Компактный строй","formation near","RAID")
expectGroup("Строй в линию","formation line","RAID")
expectGroup("Готовность","ready","RAID")
expectGroup("Обновить бафы","rebuff","RAID")
n=lastCount(); click("Выйти из группы"); tick(); assert(lastCount()==n,"leave broadcast")
target=rbot; event("PLAYER_TARGET_CHANGED")
click("Компактный строй"); expect("who","RaidTank"); fullWho("RaidTank","prot",80); expect("formation near","RaidTank")
click("Строй в линию"); expect("formation line","RaidTank")
target=nil; event("PLAYER_TARGET_CHANGED")
expectGroup("Обновить бафы","rebuff","RAID")
-- Raid roster selection must not override the actual selected bot.
target=rbot; event("PLAYER_TARGET_CHANGED"); selectMember("RaidTank")
control("Следовать"); expect("follow","RaidTank")
target=nil; event("PLAYER_TARGET_CHANGED")
expectGroup("Следовать","follow","RAID")
-- Party uses the actual party channel again after leaving the raid.
target=nil; raidMode=false; roster={rbot}; event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
expectGroup("Следовать","follow","PARTY")
click("Бой"); expectGroup("? Ульдуар","co +ulduar","PARTY")
click("Вне"); expectGroup("? Следование","nc +follow","PARTY")
print("PASS 2.0.2.1: manifest startup without scanner global, all ordinary controls in RAID, offline no GUID, auto WHISPER, explicit RAID and PARTY, "..#sent.." sends")


-- Exhaustive catalog routing for ordinary commands and each enable/disable button.
-- Simulate target=verified bot, no target, and an enemy (not a roster member).
local routeBot={name="RouteBot",class="WARRIOR",guid="router",role="TANK",level=80}
local routeOther={name="RouteOther",class="MAGE",guid="routeother"}
local enemy={name="Enemy",class="WARRIOR",guid="enemy"}
raidMode=false; roster={routeBot,routeOther}; target=routeBot
event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
click("Упр."); click("Следовать"); expect("who","RouteBot"); fullWho("RouteBot","prot",80); expect("follow","RouteBot")
-- Explicitly select a different member for scanning: this must never override the actual target.
selectMember("RouteOther")
local function catalogButton(label)
  for _,f in ipairs(frames) do
    if f.kind=="Button" and f.parent==named.DHMBPanel and visible(f) and type(f.text)=="string" and
      (f.text==label or f.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^[?+%-] ",""):gsub("^− ","")==label) then return f end
  end
end
local function rowOff(b)
  for _,f in ipairs(frames) do
    if f.kind=="Button" and visible(f) and f.text=="Выкл." and f.point[3]==b.point[3] then return f end
  end
end
local function invoke(b,command,channel)
  local before=lastCount()
  b.scripts.OnClick(b,"LeftButton"); tick()
  assert(lastCount()==before+1,"catalog action not sent: "..command)
  local e=sent[#sent]
  assert(e[1]==command and e[2]==channel and e[3]==(channel=="WHISPER" and "RouteBot" or nil),"wrong catalog routing: "..command.."/"..channel)
  if channel=="WHISPER" then
    local mode=command:match("^(%a%a) %?")
    local change=command:match("^(%a%a) [+-]")
    if mode then tell("Strategies: prot","RouteBot")
    elseif change then expect(change.." ?","RouteBot"); tell("Strategies: prot","RouteBot") end
  end
end
local function catalogSweep(channel)
  for cat,tab in ipairs({"Упр.","Бой","Вне"}) do
    click(tab)
    for i,e in ipairs(DHMB_Catalog[cat].commands) do
      if i>1 and (i-1)%8==0 then click(">") end
      -- The healer bundle and offheal are covered individually by the earlier
      -- class-sensitive tests. leave is intentionally not broadcast.
      if not e[6] or (channel=="WHISPER" and e[2]=="leave") then
        local b=assert(catalogButton(e[1]),"missing catalog row "..e[1])
        invoke(b,e[2],channel)
        if e[4] then invoke(assert(rowOff(b),"missing off button "..e[1]),e[4],channel) end
      end
    end
  end
end
catalogSweep("WHISPER")
target=nil; event("PLAYER_TARGET_CHANGED"); catalogSweep("PARTY")
raidMode=true; target=enemy; event("RAID_ROSTER_UPDATE"); event("PLAYER_TARGET_CHANGED")
catalogSweep("RAID")
-- Talents must activate from the real game target even with a stale selection in roster.
target=routeBot; event("PLAYER_TARGET_CHANGED")
click("Талы"); click("Маг")
assert(button("Запросить список спек").enabled)
click("Запросить список спек"); expect("talents spec list","RouteBot")
tell("1. prot pve (16-4-51)","RouteBot"); tell("Total 1 specs found","RouteBot")
assert(button("prot pve (16-4-51)").enabled and not button("Воин").enabled)
target=nil; event("PLAYER_TARGET_CHANGED")
assert(not button("Запросить список спек").enabled)
-- DC text feedback is display-only: no traffic, no untrusted settings/pushes,
-- no unrelated sender, and no text outside the command's response window.
click("DC"); click("Состояние"); tick()
assert(sent[#sent][1]==".dc status" and sent[#sent][2]=="SAY")
local m,n=#messages,lastCount()
event("CHAT_MSG_ADDON","OTHER","CHAT\tignored","PARTY","RouteBot")
event("CHAT_MSG_ADDON","DC","SETTINGS\tignored","PARTY","RouteBot")
event("CHAT_MSG_ADDON","DC","CHAT\tnot in group","PARTY","Stranger")
assert(#messages==m)
event("CHAT_MSG_ADDON","DC","CHAT\tDungeon clear: on. Next boss: Test.","PARTY","RouteBot")
assert(#messages==m+1 and messages[#messages]:find("Dungeon clear: on",1,true) and lastCount()==n)
tick(9); m=#messages
event("CHAT_MSG_ADDON","DC","CHAT\tlate","PARTY","RouteBot")
assert(#messages==m and lastCount()==n)
assert(not P.IsServerCommand(".dc config"))
for _,e in ipairs(DHMB_Catalog[4].commands) do assert(e[2]~=".dc config") end
print("PASS 2.0.2.2: entire ordinary catalog on WHISPER/PARTY/RAID (including off switches), independent roster queries, target-class talent query, DC reply display, "..#sent.." total sends")

-- 2.0.3: native gear inspection, no server chat or target switch.
local G=DHMB_Protocol.Gear
local function blank()
  local items={}
  for _,slot in ipairs(G.slots) do items[slot[1]]={empty=true} end
  return items
end
local function gearItem(loc,q,level,link)
  return {loc=loc,quality=q,level=level,link=link or ("item:"..loc)}
end
assert(G.ItemScore(gearItem("INVTYPE_HEAD",4,200))==310)
assert(G.ItemScore(gearItem("INVTYPE_HEAD",4,120))==145)
assert(G.ItemScore(gearItem("INVTYPE_HEAD",5,200))==404)
local items=blank()
items[16]=gearItem("INVTYPE_2HWEAPON",4,200,"same2h")
items[17]=gearItem("INVTYPE_2HWEAPON",4,200,"same2h")
local one=G.Summarize(items,"PALADIN")
assert(one.gs==621 and one.average==200 and one.count==1 and one.items[17].mirrored)
items=blank()
items[16]=gearItem("INVTYPE_2HWEAPON",4,200,"same2h")
items[17]=gearItem("INVTYPE_2HWEAPON",4,200,"same2h")
local two=G.Summarize(items,"WARRIOR")
assert(two.gs==621 and two.count==2,"Titan's Grip must keep both actual weapons")
items=blank()
items[16]=gearItem("INVTYPE_2HWEAPON",4,200)
items[18]=gearItem("INVTYPE_RANGED",4,200)
assert(G.Summarize(items,"HUNTER").gs==math.floor(621*.3164+98*5.3224))
items[1]={pending=true}
assert(not G.Summarize(items,"HUNTER").gs,"partial gear must not yield GS")

local requestsInspect={}
local fixtures={
  [1001]={name="Helm of Tests",q=4,level=200,loc="INVTYPE_HEAD"},
  [1002]={name="Two-Handed Test Blade",q=4,level=200,loc="INVTYPE_2HWEAPON"},
  [1003]={name="Test Relic",q=4,level=200,loc="INVTYPE_RELIC"},
  [1004]={name="Uncached Test Ring",q=4,level=187,loc="INVTYPE_FINGER",cached=false},
  [1005]={name="Test Chest",q=3,level=187,loc="INVTYPE_CHEST"},
}
local function itemId(link) return tonumber(link:match("item:(%d+)")) end
function GetItemInfo(link)
  local f=fixtures[itemId(link)]
  if not f or f.cached==false then return nil end
  return f.name,link,f.q,f.level,80,"Armor","Test",1,f.loc,"Interface\\Icons\\INV_Misc_QuestionMark"
end
function GetInventoryItemID(u,slot)
  local v=unit(u); return v and v.gear and v.gear[slot]
end
function GetInventoryItemLink(u,slot)
  local v=unit(u); local id=GetInventoryItemID(u,slot)
  if id and not (v.missingLink and v.missingLink[slot]) then
    return "|cffa335ee|Hitem:"..id..":0:0:0:0:0:0:0|h["..fixtures[id].name.."]|h|r"
  end
end
function CanInspect(u) local v=unit(u); return v and not v.far and v.online~=false end
function CheckInteractDistance(u,index) assert(index==1); return CanInspect(u) end
function UnitIsVisible(u) return CanInspect(u) end
function NotifyInspect(u)
  local v=assert(unit(u))
  requestsInspect[#requestsInspect+1]={name=v.name,guid=v.guid,time=time,unit=u}
end
function ClearInspectPlayer() error("must not clear shared inspection state") end
function TargetUnit() error("must not change player's target") end
function InspectUnit() error("must not open stock inspect window") end
local tank={name="GearTank",class="PALADIN",guid="gtank",gear={[1]=1001,[16]=1002,[17]=1002,[18]=1003}}
local mage={name="GearMage",class="MAGE",guid="gmage",gear={[5]=1005}}
local far={name="GearFar",class="WARRIOR",guid="gfar",gear={[1]=1001},far=true}
raidMode=false; roster={tank,mage,far}; target=mage
event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED"); selectMember("GearTank")
local baseChat=lastCount()
assert(named.DHMBGearCard,"optional gear window failed to initialize")
-- Opening a card or selecting a member is read-only, no native request.
click("Экипировка"); assert(named.DHMBGearCard:IsShown() and #requestsInspect==0)
click("Осмотреть"); tick(.5)
assert(#requestsInspect==1 and requestsInspect[1].guid=="gtank" and target==mage)
event("INSPECT_READY","wrong-guid"); tick(.7); tick(.7)
assert(rosterRow("GearTank").gsText.text=="-","unrelated inspect event accelerated capture")
tick(1.2); tick(.7)
assert(rosterRow("GearTank").gsText.text=="1029" and rosterRow("GearTank").ilvlText.text=="200")
assert(textExists("Helm of Tests") and textExists("Two-Handed Test Blade"))
assert(lastCount()==baseChat and target==mage)
local tooltip
for _,f in ipairs(frames) do if f.parent==named.DHMBGearCard and f.slot==1 then tooltip=f end end
assert(tooltip and tooltip.itemref=="item:1001:0:0:0:0:0:0:0")
click("Закрыть")
-- Group gear requests are confirmed, sequential, skip distant participants.
local b=#requestsInspect
scanMenu("Экипировка / GS группы")
assert(popup and popup.key=="DHMB_SCAN_GROUP"); tick(); assert(#requestsInspect==b)
local gd=popup.data; popup=nil; StaticPopupDialogs.DHMB_SCAN_GROUP.OnAccept(nil,gd)
for i=1,40 do tick(.5) end
assert(#requestsInspect==b+2 and requestsInspect[b+1].name=="GearMage" and requestsInspect[b+2].name=="GearTank")
assert(requestsInspect[b+2].time-requestsInspect[b+1].time>=2)
assert(rosterRow("GearFar").gsText.text=="-" and rosterRow("GearMage").gsText.text~="-")
assert(lastCount()==baseChat and target==mage)
-- Pending cached data becomes valid without resending NotifyInspect.
mage.gear[11]=1004
selectMember("GearMage"); b=#requestsInspect
scanMenu("Экипировка / GS"); tick(.5); tick(3); assert(#requestsInspect==b+1)
fixtures[1004].cached=true
tick(.7); tick(.7); tick(.7)
assert(rosterRow("GearMage").gsText.text~="-" and #requestsInspect==b+1)
-- Permanent cache miss => partial list, no estimated GS or misleading iLvl.
fixtures[1004].cached=false
scanMenu("Экипировка / GS"); tick(.5); for i=1,25 do tick(.5) end
assert(rosterRow("GearMage").gsText.text=="-")
click("Экипировка"); assert(textExists(L("Часть предметов не загрузилась. GS не рассчитан."))); click("Закрыть")
-- Combat and another open inspection UI: no request at all.
b=#requestsInspect; combat=true
scanMenu("Экипировка / GS"); tick(.5); combat=false
assert(#requestsInspect==b)
InspectFrame=frame("Frame","InspectFrame")
scanMenu("Экипировка / GS"); tick(.5)
assert(#requestsInspect==b); InspectFrame:Hide()
-- Stop scan after first request; no next member even with late event.
groupScan("Экипировка / GS группы"); for i=1,8 do tick(.5); if #requestsInspect>b then break end end
assert(#requestsInspect==b+1)
click("Стоп"); event("INSPECT_READY",requestsInspect[#requestsInspect].guid); tick(15)
assert(#requestsInspect==b+1 and lastCount()==baseChat)
-- Target token reuse / departed unit cannot overwrite new member's data.
roster={tank,mage}; event("PARTY_MEMBERS_CHANGED"); selectMember("GearTank")
b=#requestsInspect; scanMenu("Экипировка / GS"); tick(.5)
assert(#requestsInspect==b+1)
local replacement={name="GearTank",class="PALADIN",guid="replacement",gear={[1]=1001}}
roster={replacement,mage}; event("PARTY_MEMBERS_CHANGED"); tick(5)
assert(rosterRow("GearTank").gsText.text=="-")
-- Full scan combines the original server queries and native inspection.
selectMember("GearTank")
b=#requestsInspect; scanMenu("Полный запрос")
expectScan("who","GearTank"); fullWho("GearTank","prot",80)
expectScan("co ?","GearTank"); tell("Strategies: prot","GearTank")
expectScan("nc ?","GearTank"); tell("Strategies: follow","GearTank")
tick(1.2); tick(3); tick(.7)
assert(#requestsInspect==b+1 and rosterRow("GearTank").gsText.text=="310")
assert(lastCount()==baseChat+3 and target==mage)
print("PASS 2.0.3: classic GS math, 17 gear slots, card, single/group/full inspect, cache retries, range/combat/busy/stop, wrong GUID and same-name replacement; "..#requestsInspect.." native inspection calls; "..#sent.." chat sends")

-- 39 members in a forty-player raid: native inspect requests are bounded,
-- paced, and independent of chat; every name/GUID is inspected once.
raidMode=true; roster={}
for i=1,39 do roster[i]={name=raidName(i),class="WARRIOR",guid="gearraid"..i,gear={[1]=1001}} end
target=roster[39]; local gameTarget=target
event("RAID_ROSTER_UPDATE"); event("PLAYER_TARGET_CHANGED"); openRoster()
local beforeChat,beforeInspect=lastCount(),#requestsInspect
groupScan("Экипировка / GS группы")
for i=1,500 do tick(.5) end
assert(#requestsInspect==beforeInspect+39 and lastCount()==beforeChat and target==gameTarget)
for i=1,39 do
  local req=requestsInspect[beforeInspect+i]
  assert(req.guid=="gearraid"..i)
  if i>1 then assert(req.time-requestsInspect[beforeInspect+i-1].time>=2) end
end
assert(rosterRow(raidName(1)).gsText.text=="310")
for i=1,5 do dashPage(">") end
assert(rosterRow(raidName(39)).gsText.text=="310")
print("PASS 2.0.3 raid: 39 additional native inspections, no chat sends, unchanged actual target, one request per GUID, all six pages updated; "..#requestsInspect.." total native inspections")

-- Aggregations use the complete roster, not the seven visible rows or filters.
click("Сводка")
local raidSummary=assert(named.DHMBRosterSummary)
local foundCoverage,foundAverage=false,false
for _,child in ipairs(raidSummary.children) do
  if child.kind=="FontString" and child.text=="Успешный осмотр" then
    for _,other in ipairs(raidSummary.children) do
      if other.kind=="FontString" and other.point[2]==child.point[2]+180 and other.point[3]==child.point[3]-1 then
        assert(other.text=="39/39"); foundCoverage=true
      end
    end
  elseif child.kind=="FontString" and child.text=="Средний GS" then
    for _,other in ipairs(raidSummary.children) do
      if other.kind=="FontString" and other.point[2]==child.point[2]+180 and other.point[3]==child.point[3]-1 then
        assert(other.text=="310"); foundAverage=true
      end
    end
  end
end
assert(foundCoverage and foundAverage and lastCount()==beforeChat and #requestsInspect==beforeInspect+39)
raidSummary:Hide()

-- Independent all-member overview, including the real player, for party
-- and 10/25/40 raids. Opening, resizing and selecting rows do not scan or
-- alter the actual target. Real subgroups and cached GS remain visible.
click("Обзор состава")
local overview=assert(named.DHMBRaidOverview)
assert(visible(overview))
local function overviewRows()
  local seen,groups,empty={},{},0
  for _,g in ipairs(overview.children) do
    if visible(g) and g.kind=="Frame" then
      local countRows=0
      for _,row in ipairs(g.children) do
        if visible(row) and row.kind=="Button" and row.nameText then
          countRows=countRows+1
          if row.member then
            assert(not seen[row.member.name],"duplicated participant")
            seen[row.member.name]=row
          else empty=empty+1 end
        end
      end
      if countRows>0 then assert(countRows==5); groups[#groups+1]=g end
    end
  end
  return seen,#groups,empty
end
local function checkOverview(size,groupCount,emptySlots)
  local seen,groups,empty=overviewRows()
  local n=0
  for _ in pairs(seen) do n=n+1 end
  assert(n==size and groups==groupCount and empty==emptySlots,
     "bad overview: "..n.." members, "..groups.." groups, "..empty.." empty")
  assert(seen.Owner and seen.Owner.member.isSelf and not seen.Owner.enabled)
  assert(overview.width*(overview.scale or 1)<=UIParent:GetWidth())
  assert(overview.height*(overview.scale or 1)<=UIParent:GetHeight())
  return seen
end
local seen=checkOverview(40,8,0)
assert(seen[raidName(39)].gsText.text=="310")
seen[raidName(1)].scripts.OnClick(seen[raidName(1)],"LeftButton")
assert(target==gameTarget and lastCount()==beforeChat and #requestsInspect==beforeInspect+39)
-- Shared context menu respects the clicked member without retargeting.
seen[raidName(39)].scripts.OnClick(seen[raidName(39)],"RightButton")
assert(menu and #menu>0 and target==gameTarget)
local function resizeRaid(size)
  DarkHouseManageBotsDB.raidLimit=size
  while #roster>size-1 do table.remove(roster) end
  event("RAID_ROSTER_UPDATE")
end
resizeRaid(25); checkOverview(25,5,0)
resizeRaid(10); checkOverview(10,2,0)
DarkHouseManageBotsDB.raidLimit=40; tick(2.5); checkOverview(10,8,30)
-- Two actual subgroups can be numbered far apart; never lose members.
local originalRaidInfo=GetRaidRosterInfo
function GetRaidRosterInfo(i)
  local name,rank,group=originalRaidInfo(i)
  return name,rank,group==2 and 8 or group
end
DarkHouseManageBotsDB.raidLimit=10; event("RAID_ROSTER_UPDATE")
local scattered=checkOverview(10,2,0)
assert(scattered[raidName(9)].member.subgroup==8)
GetRaidRosterInfo=originalRaidInfo
raidMode=false
while #roster>4 do table.remove(roster) end
target=roster[4]; event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
checkOverview(5,1,0)
-- On very low effective screen sizes the whole overview scales to fit.
UIParent:SetSize(320,240); tick(2.5); checkOverview(5,1,0)
UIParent:SetSize(1024,768)
local handle
for _,child in ipairs(overview.children) do
  if child.scripts.OnDragStart then handle=child; break end
end
assert(handle); handle.scripts.OnDragStart(handle); assert(overview.moving)
handle.scripts.OnDragStop(handle); assert(not overview.moving)
-- Even when the main panel is closed, the overview responds to changes.
named.DHMBPanel:Hide()
roster={roster[1],roster[2]}; event("PARTY_MEMBERS_CHANGED"); tick(2.5)
checkOverview(3,1,2)
assert(lastCount()==beforeChat and #requestsInspect==beforeInspect+39)
overview:Hide()
print("PASS all-member overview: party, 10/25/40 raids, free slots, actual subgroup 8, small display, draggable window, GS cache and independent targeting; zero automatic requests")

-- 2.0.4: screen geometry, summary metrics, filters, sort and cache updates.
named.DHMBPanel:Show(); openRoster()
local function buttonRect(label)
  local b=assert(button(label),"missing control "..label)
  local x,y=b.point[2],b.point[3]
  assert(type(x)=="number" and type(y)=="number")
  if b.parent==named.DHMBRosterDashboard then x=x+18; y=y-138 end
  return {x=x,y=y,w=b:GetWidth(),h=b:GetHeight()}
end
local rects={}
for _,label in ipairs({"Обзор состава","Отчёт","Экипировка","Размер рейда","Сводка","Готовность"}) do
  local r=buttonRect(label)
  assert(r.x>=10 and r.x+r.w<=550 and r.y<=-434 and r.y-r.h>=-490,label.." outside bottom area")
  for _,other in ipairs(rects) do
    assert(r.x>=other.x+other.w or other.x>=r.x+r.w or r.y-r.h>=other.y or other.y-other.h>=r.y,
        "overlapping controls: "..label.." / "..other.label)
  end
  r.label=label; rects[#rects+1]=r
end
assert(#rects==6)
local a={name="AuditTank",class="PALADIN",guid="audit-tank",role="TANK",gear={[1]=1001,[16]=1002}}
local c={name="AuditMage",class="MAGE",guid="audit-mage",role="DAMAGER",gear={[5]=1005}}
local f={name="AuditFar",class="PRIEST",guid="audit-far",role="HEALER",far=true}
local o={name="AuditOffline",class="WARRIOR",guid="audit-offline",online=false}
roster={a,c,f,o}; actor.role="DAMAGER"; target=c
event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
local auditChat,auditInspect=lastCount(),#requestsInspect
click("Сводка")
local summary=assert(named.DHMBRosterSummary)
assert(summary:IsShown() and lastCount()==auditChat and #requestsInspect==auditInspect)
local function summaryValue(label,role)
  for _,ele in ipairs(summary.children) do
    if ele.kind=="FontString" and ele.text==label then
      local x,y=ele.point[2],ele.point[3]
      local vx,vy=role and x or x+180,role and y-17 or y-1
      for _,v in ipairs(summary.children) do
        if v.kind=="FontString" and v.point[2]==vx and v.point[3]==vy then return v.text end
      end
    end
  end
  error("summary field not found: "..label)
end
assert(summaryValue("Танк",true)=="1" and summaryValue("Лекарь",true)=="1" and summaryValue("ДД",true)=="2" and summaryValue("Без роли",true)=="1")
assert(summaryValue("Подтверждённые боты")=="0/3" and summaryValue("Успешный осмотр")=="0/3")
assert(summaryValue("Средний GS")=="-" and summaryValue("Средний iLvl")=="-")
assert(textExists("Онлайн (без вас): 3/4   Офлайн: 1"))
summary:Hide()
-- One full bot scan and one explicit gear-only scan of an unverified member.
selectMember("AuditTank")
scanMenu("Полный запрос")
expectScan("who","AuditTank"); fullWho("AuditTank","prot",80)
expectScan("co ?","AuditTank"); tell("Strategies: prot","AuditTank")
expectScan("nc ?","AuditTank"); tell("Strategies: follow","AuditTank")
tick(1.2); tick(3); tick(.7)
selectMember("AuditMage")
scanMenu("Экипировка / GS"); tick(.5); tick(3); tick(.7)
local tankGS=tonumber(rosterRow("AuditTank").gsText.text)
local mageGS=tonumber(rosterRow("AuditMage").gsText.text)
assert(tankGS and mageGS and tankGS>mageGS)
local afterAuditChat,afterAuditInspect=lastCount(),#requestsInspect
assert(afterAuditChat==auditChat+3 and afterAuditInspect==auditInspect+2)
click("Сводка")
assert(summaryValue("Подтверждённые боты")=="1/3" and summaryValue("Успешный осмотр")=="2/3")
assert(summaryValue("Спек")=="1/1" and summaryValue("Боевые стратегии")=="1/1" and summaryValue("Внебоевые стратегии")=="1/1")
assert(summaryValue("Полные данные ботов")=="1/1")
assert(summaryValue("Средний GS")==tostring(math.floor((tankGS+mageGS)/2+.5)))
assert(summaryValue("Средний iLvl")=="194" and textExists("Неполные данные: 2/3"))
click("Показать неполные")
assert(not summary:IsShown() and rosterRow("AuditMage") and rosterRow("AuditFar") and not rosterRow("AuditTank") and not rosterRow("AuditOffline"))
click("Неполные данные")
assert(rosterRow("AuditTank") and rosterRow("AuditOffline"))
local function order()
  local t={}
  for _,row in ipairs(named.DHMBRosterDashboard.children) do
    if row.kind=="Button" and row.member and visible(row) then t[#t+1]=row.member.name end
  end
  return table.concat(t,",")
end
click("GS")
assert(order()=="AuditTank,AuditMage,AuditFar,AuditOffline",order())
click("GS v")
assert(order()=="AuditMage,AuditTank,AuditFar,AuditOffline",order())
click("GS ^")
assert(order()=="AuditFar,AuditMage,AuditOffline,AuditTank",order())
click("iLvl")
assert(order()=="AuditTank,AuditMage,AuditFar,AuditOffline",order())
click("iLvl v"); click("iLvl ^")
assert(target==c and lastCount()==afterAuditChat and #requestsInspect==afterAuditInspect)
-- Changing a combat strategy invalidates that field for the summary.
click("Сводка")
target=nil; event("PLAYER_TARGET_CHANGED"); click("Бой"); click("? Ульдуар"); tick(.5)
assert(sent[#sent][1]=="co +ulduar" and sent[#sent][2]=="PARTY")
assert(summaryValue("Боевые стратегии")=="0/1" and summaryValue("Полные данные ботов")=="0/1")
local prevAuditChat=lastCount()
-- Live removal/replacement clears the departed bot facts, even with same name.
a={name="AuditTank",class="PALADIN",guid="different-audit-tank",role="TANK"}
roster={a,c,f,o}; event("PARTY_MEMBERS_CHANGED")
assert(summaryValue("Подтверждённые боты")=="0/3" and summaryValue("Успешный осмотр")=="1/3")
assert(summaryValue("Средний GS")==tostring(mageGS))
-- Summary updates with main panel hidden and fits small effective UI size.
named.DHMBPanel:Hide(); UIParent:SetSize(360,240)
roster={c}; event("PARTY_MEMBERS_CHANGED"); tick(2.5)
assert(summary:IsShown() and summary.width*summary.scale<=360 and summary.height*summary.scale<=240)
assert(summaryValue("Успешный осмотр")=="1/1")
assert(lastCount()==prevAuditChat and #requestsInspect==afterAuditInspect)
summary:Hide(); UIParent:SetSize(1024,768)
print("PASS 2.0.4: 6 distinct bottom controls; summary, online/offline roles, confirmed-bot coverage, gear means, incomplete filter, GS/iLvl sorting and reset, strategy invalidation, GUID replacement and small UI; "..#sent.." chat sends, "..#requestsInspect.." native inspections")


-- 2.0.4.1: reproduce the user's disabled buttons after a group scan.
-- Viewing cached data does not require any game target or prior row choice.
do
  named.DHMBPanel:Show(); openRoster()
  named.DHMBProgressReport:Hide(); named.DHMBGearCard:Hide()
  if button("Снять выбор").enabled then click("Снять выбор") end
  local inspected={name="AuditMage",class="MAGE",guid="audit-mage",role="DAMAGER",gear={[5]=1005}}
  local other={name="ViewOther",class="PALADIN",guid="view-other",role="TANK"}
  local offline={name="ViewOffline",class="PRIEST",guid="view-offline",online=false}
  local noGuid={name="ViewNoGUID",class="WARRIOR",online=true}
  roster={inspected,other,offline,noGuid}; target=nil
  event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
  local initialChat,initialInspect=lastCount(),#requestsInspect
  assert(button("Отчёт").enabled and button("Экипировка").enabled)
  click("Отчёт")
  assert(not named.DHMBProgressReport:IsShown() and #menu==3)
  assert(menu[1].text=="Выбрать участника")
  choose("AuditMage")
  assert(named.DHMBProgressReport:IsShown() and named.DHMBProgressReport.title.text=="AuditMage")
  assert(named.DHMBProgressReport.text.text:find("GS:",1,true))
  assert(named.DHMBProgressReport.raised>0 and target==nil)
  named.DHMBProgressReport:Hide()
  -- Clear selection again: equipment button itself offers the chooser.
  click("Снять выбор"); click("Экипировка")
  assert(not named.DHMBGearCard:IsShown() and #menu==3)
  choose("AuditMage")
  local card=named.DHMBGearCard
  assert(card:IsShown() and card.title.text=="AuditMage" and card.summary.text:find("GS:",1,true))
  assert(#card.rows==17 and card.rows[5].name.text=="Test Chest")
  assert(card.raised>0 and target==nil)
  card:Hide()
  -- Direct open with a row selected. Right-click always opens a chooser.
  click("Экипировка"); assert(card:IsShown() and card.title.text=="AuditMage")
  target=inspected; event("PLAYER_TARGET_CHANGED")
  click("Экипировка","RightButton"); choose("ViewOther")
  assert(card.title.text=="ViewOther" and card.query.enabled and target==inspected)
  card:Hide()
  click("Отчёт")
  assert(named.DHMBProgressReport.title.text=="ViewOther" and target==inspected)
  named.DHMBProgressReport:Hide()
  -- An entry cannot be used after logout/departure or same-name GUID reuse.
  click("Отчёт","RightButton")
  local previousChoice
  for _,entry in ipairs(menu) do if entry.text=="ViewOther" then previousChoice=entry end end
  assert(previousChoice)
  roster={inspected,{name="ViewOther",class="PALADIN",guid="new-guid"},offline,noGuid}
  event("PARTY_MEMBERS_CHANGED")
  previousChoice.func()
  assert(not named.DHMBProgressReport:IsShown() and target==inspected)
  assert(messages[#messages]:find("Выбранный участник недоступен",1,true))
  -- Stale selection opens the chooser; no implicit inspection or command.
  click("Отчёт"); assert(menu[1].text=="Выбрать участника")
  choose("AuditMage"); named.DHMBProgressReport:Hide()
  assert(target==inspected and lastCount()==initialChat and #requestsInspect==initialInspect)
  -- A full raid is chunked into native submenus, with all 39 members reachable.
  raidMode=true; roster={}
  for i=1,39 do roster[i]={name=raidName(i),class="WARRIOR",guid="cardraid"..i} end
  target=nil; event("RAID_ROSTER_UPDATE"); event("PLAYER_TARGET_CHANGED")
  click("Экипировка")
  assert(#menu==6 and menu[1].isTitle)
  local byName,count={},0
  for i=2,#menu do
    local root=menu[i]
    assert(root.hasArrow and #root.menuList<=8)
    for _,choice in ipairs(root.menuList) do
      assert(not byName[choice.text])
      byName[choice.text]=choice; count=count+1
    end
  end
  assert(count==39 and not byName.Owner)
  byName[raidName(39)].func()
  assert(card:IsShown() and card.title.text==raidName(39) and target==nil)
  card:Hide()
  -- Empty group and all-offline group respond with a visible chat explanation.
  raidMode=false; roster={offline,noGuid}; event("PARTY_MEMBERS_CHANGED")
  click("Отчёт"); assert(messages[#messages]:find("Нет доступных участников для просмотра.",1,true))
  roster={}; event("PARTY_MEMBERS_CHANGED")
  click("Экипировка"); assert(messages[#messages]:find("Нет доступных участников для просмотра.",1,true))
  assert(not card:IsShown() and lastCount()==initialChat and #requestsInspect==initialInspect)
  print("PASS 2.0.4.1: report/gear buttons without a selection or target, cached card with 17 slots, direct open, right-click chooser, GUID rejection, 39-member menu, no available participants and zero implicit sends/inspections")
end

-- 2.0.5: smart read-only rescan and aggregate strategy coverage.
do
  named.DHMBPanel:Show(); openRoster()
  local a={name="SmartA",class="PALADIN",guid="smart-a",gear={[1]=1001}}
  local b={name="SmartB",class="PRIEST",guid="smart-b",gear={[1]=1001}}
  local c={name="SmartC",class="MAGE",guid="smart-c",gear={[5]=1005}}
  local d={name="SmartD",class="WARRIOR",guid="smart-d",gear={[1]=1001},online=false}
  roster={a,b,c,d}; target=c; event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
  selectMember("SmartA"); scanMenu("Полный запрос")
  expectScan("who","SmartA"); fullWho("SmartA","prot",80)
  expectScan("co ?","SmartA"); tell("Strategies: prot, shared, alpha, beta, gamma, delta, epsilon, zeta, theta, omega","SmartA")
  expectScan("nc ?","SmartA"); tell("Strategies: follow, loot","SmartA")
  tick(1.2); tick(3); tick(.7)
  assert(rosterRow("SmartA").gsText.text=="310")

  -- B has who/co and gear, but no nc: stop before that phase.
  selectMember("SmartB"); scanMenu("Стратегии")
  expectScan("who","SmartB"); fullWho("SmartB","disc",80)
  expectScan("co ?","SmartB"); tell("Strategies: disc, shared, save mana","SmartB")
  click("Стоп")
  selectMember("SmartB"); scanMenu("Экипировка / GS"); tick(.5); tick(3); tick(.7)
  assert(rosterRow("SmartB").gsText.text=="310")
  -- Unknown participant has gear; a missing scan may attempt who, not co/nc.
  selectMember("SmartC"); scanMenu("Экипировка / GS"); tick(.5); tick(3); tick(.7)
  assert(rosterRow("SmartC").gsText.text~="-")
  local initialChat,initialGear=lastCount(),#requestsInspect
  click("Сводка"); assert(named.DHMBRosterSummary:IsShown())
  click("Стратегии"); local view=assert(named.DHMBStrategyView)
  assert(view:IsShown() and not named.DHMBRosterSummary:IsShown())
  assert(textExists("Подтверждённые боты: 2/3   Не проверены: 1"))
  assert(textExists("Получены стратегии: 2/2   Нет данных: 0"))
  local function scoped(label)
    for _,child in ipairs(view.children) do if child.kind=="Button" and child.text==label then return child end end
    error("view control not found: "..label)
  end
  local function viewClick(label)
    local ctl=scoped(label); assert(ctl.enabled,label.." not enabled"); ctl.scripts.OnClick(ctl,"LeftButton")
  end
  local function strat(name)
    for _,row in ipairs(view.children) do if row.strategy==name and visible(row) then return row end end
  end
  assert(strat("shared") and strat("shared").onText.text=="2" and strat("shared").offText.text=="0" and strat("shared").unknownText.text=="0")
  assert(scoped(">").enabled)
  viewClick(">"); assert(textExists("2 / 2"))
  viewClick("<"); assert(textExists("1 / 2"))
  viewClick("Вне боя")
  assert(textExists("Получены стратегии: 1/2   Нет данных: 1"))
  assert(strat("follow").onText.text=="1" and strat("follow").offText.text=="0" and strat("follow").unknownText.text=="1")
  local oldAddLine=GameTooltip.AddLine
  local detail
  GameTooltip.AddLine=function(_,desc) detail=desc end
  strat("follow").scripts.OnEnter(strat("follow"))
  assert(detail:find("Включено: SmartA",1,true) and detail:find("Нет данных: SmartB",1,true) and not detail:find("SmartC",1,true))
  GameTooltip.AddLine=oldAddLine
  assert(lastCount()==initialChat and #requestsInspect==initialGear and target==c)
  viewClick("Назад")
  assert(not view:IsShown() and named.DHMBRosterSummary:IsShown())
  named.DHMBRosterSummary:Hide()

  -- Group rescan: A skipped; B only nc; C only who (no response); D offline.
  scanMenu("Дозапрос группы")
  assert(popup and popup.key=="DHMB_SCAN_GROUP")
  tick(.5); assert(lastCount()==initialChat and #requestsInspect==initialGear)
  local choice=popup.data; popup=nil
  StaticPopupDialogs.DHMB_SCAN_GROUP.OnAccept(nil,choice)
  expectScan("nc ?","SmartB"); tell("Strategies: follow, drink","SmartB")
  expectScan("who","SmartC")
  tick(10); tick(2); tick(2)
  assert(lastCount()==initialChat+2 and #requestsInspect==initialGear)
  assert(textExists("Запрос завершён: 2/2   Неполных: 1   Уже полные: 1"))
  assert(target==c)
  -- Re-open read-only aggregate: received nc is no longer unknown.
  click("Сводка"); click("Стратегии")
  assert(textExists("Получены стратегии: 2/2   Нет данных: 0"))
  assert(strat("follow").onText.text=="2" and strat("follow").unknownText.text=="0")
  viewClick("Назад"); named.DHMBRosterSummary:Hide()

  -- Complete selected bot triggers no network traffic.
  selectMember("SmartA")
  local before=lastCount()
  scanMenu("Дозапрос данных"); tick(2)
  assert(messages[#messages]:find("Все доступные данные уже получены.",1,true))
  assert(lastCount()==before and #requestsInspect==initialGear)
  -- C finally identifies as a bot, only missing who/co/nc are queried, not gear.
  selectMember("SmartC"); scanMenu("Дозапрос данных")
  expectScan("who","SmartC"); fullWho("SmartC","fire",80)
  expectScan("co ?","SmartC"); tell("Strategies: fire, shared","SmartC")
  expectScan("nc ?","SmartC"); tell("Strategies: follow","SmartC"); tick(2)
  assert(lastCount()==before+3 and #requestsInspect==initialGear)
  local completeChat=lastCount()
  groupScan("Дозапрос группы"); tick(5)
  assert(lastCount()==completeChat and #requestsInspect==initialGear)
  assert(textExists("Запрос завершён: 0/0   Неполных: 0   Уже полные: 3"))

  -- D obtains only chat data; the smart group request inspects D only.
  d.online=true; event("PARTY_MEMBERS_CHANGED")
  selectMember("SmartD"); scanMenu("Стратегии")
  expectScan("who","SmartD"); fullWho("SmartD","prot",80)
  expectScan("co ?","SmartD"); tell("Strategies: prot","SmartD")
  expectScan("nc ?","SmartD"); tell("Strategies: follow","SmartD")
  tick(2)
  local gearOnlyChat,gearOnlyInspect=lastCount(),#requestsInspect
  groupScan("Дозапрос группы")
  tick(.5); tick(3); tick(.7); tick(2)
  assert(lastCount()==gearOnlyChat and #requestsInspect==gearOnlyInspect+1 and requestsInspect[#requestsInspect].name=="SmartD")
  assert(textExists("Запрос завершён: 1/1   Неполных: 0   Уже полные: 3"))
  -- A real strategy change invalidates only co. No who, nc or inspect.
  target=nil; event("PLAYER_TARGET_CHANGED"); click("Бой"); click("? Ульдуар"); tick(.5)
  local changeChat,changeInspect=lastCount(),#requestsInspect
  assert(sent[#sent][1]=="co +ulduar" and sent[#sent][2]=="PARTY")
  groupScan("Дозапрос группы")
  expectScan("co ?","SmartA"); tick(10); tick(1.5) -- A times out, next member is still queried.
  -- expectScan returns only new sends; after a long tick SmartB might already be queued/sent.
  if lastCount()==changeChat+1 then expectScan("co ?","SmartB")
  else assert(lastCount()==changeChat+2 and sent[#sent][1]=="co ?" and sent[#sent][3]=="SmartB") end
  tell("Strategies: disc, shared, ulduar","SmartB")
  expectScan("co ?","SmartC"); tell("Strategies: fire, shared, ulduar","SmartC")
  expectScan("co ?","SmartD"); tell("Strategies: prot, ulduar","SmartD"); tick(2)
  assert(lastCount()==changeChat+4 and #requestsInspect==changeInspect)
  assert(textExists("Запрос завершён: 4/4   Неполных: 1   Уже полные: 0"))
  -- Stop after a single missing phase; late reply may update the cache,
  -- but cannot advance the stopped scan or generate requests.
  selectMember("SmartA"); scanMenu("Дозапрос данных")
  expectScan("co ?","SmartA"); click("Стоп")
  local stoppedChat=lastCount()
  tell("Strategies: prot, shared, ulduar","SmartA"); tick(20)
  assert(lastCount()==stoppedChat and #requestsInspect==changeInspect)
  assert(textExists("Запрос остановлен: 0/1   Неполных: 0   Уже полные: 0"))
  print("PASS 2.0.5: missing-only phase selection, unknown identity timeout, gear-only backlog, skip complete, re-scan invalidated co, stop, and strategy coverage/pagination; no implicit traffic")
end

-- A malformed but valid identity reply must not cause an infinite retry
-- when spec itself was absent. On next manual missing scan only who remains.
do
  local member={name="SpecMissing",class="MAGE",guid="spec-missing",gear={[5]=1005}}
  roster={member}; target=nil; event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
  selectMember(member.name)
  local beforeChat,beforeGear=lastCount(),#requestsInspect
  scanMenu("Дозапрос данных")
  expectScan("who",member.name); tell("Test (80 lvl), 111 GS (role)",member.name)
  expectScan("co ?",member.name); tell("Strategies: fire",member.name)
  expectScan("nc ?",member.name); tell("Strategies: follow",member.name)
  tick(1.2); tick(3); tick(.7); tick(10)
  assert(lastCount()==beforeChat+3 and #requestsInspect==beforeGear+1)
  assert(textExists("Запрос завершён: 1/1   Неполных: 1   Уже полные: 0"))
  scanMenu("Дозапрос данных")
  expectScan("who",member.name); fullWho(member.name,"fire",80); tick(2)
  assert(lastCount()==beforeChat+4 and #requestsInspect==beforeGear+1)
  assert(textExists("Запрос завершён: 1/1   Неполных: 0   Уже полные: 0"))
  -- A stale group confirmation cannot target a replacement with the same name.
  local old={name="OldChoice",class="PALADIN",guid="old-smart"}
  roster={old}; event("PARTY_MEMBERS_CHANGED")
  scanMenu("Дозапрос группы")
  assert(popup and popup.key=="DHMB_SCAN_GROUP")
  local data=popup.data; popup=nil
  roster={{name="OldChoice",class="PALADIN",guid="new-smart"}}; event("PARTY_MEMBERS_CHANGED")
  StaticPopupDialogs.DHMB_SCAN_GROUP.OnAccept(nil,data)
  tick(12)
  assert(lastCount()==beforeChat+4 and #requestsInspect==beforeGear+1)
  print("PASS 2.0.5: missing spec retried only once per explicit scan, stale group GUID rejected")
end

-- Whole 40-player raid: aggregate and rescan all 39 confirmed, complete bots.
do
  raidMode=true; roster={}
  for i=1,39 do roster[i]={name=raidName(i),class="WARRIOR",guid="smart-raid"..i,gear={[1]=1001}} end
  target=roster[39]; local actualTarget=target
  event("RAID_ROSTER_UPDATE"); event("PLAYER_TARGET_CHANGED"); openRoster()
  local beforeChat,beforeInspect=lastCount(),#requestsInspect
  groupScan("Полный запрос группы")
  for i=1,39 do
    local name=raidName(i)
    expectScan("who",name); fullWho(name,"prot",80)
    expectScan("co ?",name); tell(i%2==0 and "Strategies: prot, shared" or "Strategies: prot",name)
    expectScan("nc ?",name); tell("Strategies: follow",name)
    tick(1.2); tick(3); tick(.7)
  end
  assert(lastCount()==beforeChat+117 and #requestsInspect==beforeInspect+39 and target==actualTarget)
  local afterChat,afterInspect=lastCount(),#requestsInspect
  groupScan("Дозапрос группы"); tick(30)
  assert(lastCount()==afterChat and #requestsInspect==afterInspect)
  assert(textExists("Запрос завершён: 0/0   Неполных: 0   Уже полные: 39"))
  click("Сводка"); click("Стратегии")
  local view=named.DHMBStrategyView
  for _,button in ipairs(view.children) do if button.kind=="Button" and button.text=="Бой" and button.enabled then button.scripts.OnClick(button,"LeftButton") end end
  assert(textExists("Подтверждённые боты: 39/39   Не проверены: 0"))
  assert(textExists("Получены стратегии: 39/39   Нет данных: 0"))
  for _,row in ipairs(view.children) do
    if row.strategy=="prot" then assert(row.onText.text=="39" and row.offText.text=="0" and row.unknownText.text=="0")
    elseif row.strategy=="shared" then assert(row.onText.text=="19" and row.offText.text=="20" and row.unknownText.text=="0") end
  end
  assert(lastCount()==afterChat and #requestsInspect==afterInspect and target==actualTarget)
  view:Hide()
  print("PASS 2.0.5 raid: 39 full results, missing-only group rescan sent ZERO additional chats/inspections, coverage aggregated across all 39; "..#sent.." chat sends, "..#requestsInspect.." inspections")
end

-- 2.0.6: local templates, confirmed one-at-a-time class recruitment.
do
  local C=DHMB_Composition
  local function count(t) local n=0; for _,v in pairs(t) do n=n+v end; return n end
  for _,mode in ipairs({"PVE","PVP"}) do
    for _,size in ipairs({5,10,25,40}) do
      local p=assert(C.Preset(size,mode,"WARRIOR"))
      assert(count(p.classes)==size and count(p.roles)==size and p.classes.WARRIOR>=1)
      assert(C.Validate(p) and p.mode==mode and p.size==size)
    end
  end
  local p=C.Preset(5,"PVE","WARRIOR")
  p.classes.HACK=1; assert(not C.Validate(p)); p.classes.HACK=nil
  p.specs.WARRIOR={prot=2}; assert(not C.Validate(p)); p.specs.WARRIOR=nil
  p.roles.TANK=99; assert(not C.Validate(p))
  local raw={["bad|name"]=C.Preset(5,"PVE","WARRIOR"),invalid=p}
  for i=1,24 do raw["profile"..i]=C.Preset(5,"PVE","WARRIOR") end
  local cleaned=C.CleanStore(raw); local n=0
  for _ in pairs(cleaned) do n=n+1 end
  assert(n==20 and not cleaned.invalid and not cleaned["bad|name"])
  local afterChat,afterInspect=lastCount(),#requestsInspect
  -- All 40 members, including self and stored observed spec counts.
  click("Сводка"); click("Шаблоны")
  local window=assert(named.DHMBComposition)
  local name=assert(named.DHMBCompositionName)
  local store=DarkHouseManageBotsDB.compositionProfiles
  assert(window:IsShown() and not named.DHMBRosterSummary:IsShown())
  click("Снять состав"); name:SetText("Raid40"); click("Сохранить")
  local snap=assert(store.Raid40)
  assert(snap.size==40 and snap.classes.WARRIOR==40 and snap.specs.WARRIOR.prot==39)
  assert(not button("Добрать одного").enabled)
  local row
  for _,child in ipairs(window.children) do if child.classToken=="WARRIOR" then row=child end end
  assert(row and row.want.text=="40" and row.have.text=="40" and row.need.text=="0")
  assert(lastCount()==afterChat and #requestsInspect==afterInspect)
  -- Local edit, overwrite under confirmation, and select saved profile.
  row.minus.scripts.OnClick(row.minus)
  assert(row.want.text=="39" and store.Raid40.classes.WARRIOR==40)
  click("Сохранить"); assert(popup.key=="DHMB_COMPOSITION_REPLACE")
  StaticPopupDialogs[popup.key].OnAccept(nil,popup.data); popup=nil
  assert(store.Raid40.classes.WARRIOR==39)
  click("Raid40")
  local loaded=false
  for _,item in ipairs(menu) do
    for _,sub in ipairs(item.menuList or {}) do
      if sub.text=="Raid40" then sub.func(); loaded=true end
    end
  end
  assert(loaded and row.want.text=="39")
  click("Удалить"); assert(popup.key=="DHMB_COMPOSITION_DELETE")
  StaticPopupDialogs[popup.key].OnAccept(nil,popup.data); popup=nil
  assert(not store.Raid40 and DarkHouseManageBotsDB.profiles.Legacy)
  -- Dragging works and scaled viewport never grows past screen.
  local drag
  for _,child in ipairs(window.children) do if child.scripts.OnDragStart then drag=child; break end end
  assert(drag); drag.scripts.OnDragStart(drag); assert(window.moving)
  drag.scripts.OnDragStop(drag); assert(not window.moving)
  UIParent.width,UIParent.height=480,350
  event("RAID_ROSTER_UPDATE"); assert(window.scale<1 and window.scale*window.width<=480)
  UIParent.width,UIParent.height=1024,768
  click("Назад"); assert(named.DHMBRosterSummary:IsShown())
  named.DHMBRosterSummary:Hide()

  -- Solo template, then group changes between selection, confirmation and send.
  raidMode=false; roster={}; target=nil; event("PARTY_MEMBERS_CHANGED"); event("PLAYER_TARGET_CHANGED")
  click("Сводка"); click("Шаблоны")
  local function preset(mode,size)
    for _,b in ipairs(window.children) do
      if b.kind=="Button" and b.width==236 then b.scripts.OnClick(b); break end
    end
    for _,item in ipairs(menu) do if item.text==mode then
      for _,sub in ipairs(item.menuList) do if sub.text==mode.." "..size then sub.func(); return end end
    end end
    error("preset unavailable")
  end
  preset("PVE",5)
  assert(row.want.text=="1" and row.have.text=="1")
  local function recruit(class)
    popup=nil; click("Добрать одного"); choose(class.."  +1")
  end
  local function confirm()
    assert(popup and popup.key=="DHMB_TEMPLATE_RECRUIT")
    local data=popup.data; popup=nil; StaticPopupDialogs.DHMB_TEMPLATE_RECRUIT.OnAccept(nil,data)
  end
  recruit("Паладин"); assert(popup and lastCount()==afterChat)
  popup=nil; tick(1); assert(lastCount()==afterChat) -- cancel
  recruit("Паладин"); combat=true; confirm(); combat=false; tick(1)
  assert(lastCount()==afterChat)
  recruit("Паладин")
  roster={{name="Joined",class="MAGE",guid="joined"}}; event("PARTY_MEMBERS_CHANGED")
  confirm(); tick(1); assert(lastCount()==afterChat)
  recruit("Паладин"); confirm()
  roster[1]={name="Joined",class="MAGE",guid="replacement"}; event("PARTY_MEMBERS_CHANGED")
  tick(1); assert(lastCount()==afterChat)
  recruit("Паладин"); confirm(); combat=true; tick(1); combat=false
  assert(lastCount()==afterChat)
  local oldLeader=IsPartyLeader; IsPartyLeader=function() return false end
  recruit("Паладин"); assert(not popup); tick(1); assert(lastCount()==afterChat)
  IsPartyLeader=oldLeader
  recruit("Паладин"); confirm(); tick()
  assert(lastCount()==afterChat+1 and sent[#sent][1]==".playerbots bot addclass paladin" and sent[#sent][2]=="SAY")
  recruit("Охотник"); assert(not popup); tick(1)
  assert(lastCount()==afterChat+1)
  roster[#roster+1]={name="NewPaladin",class="PALADIN",guid="new-paladin"}; event("PARTY_MEMBERS_CHANGED")
  recruit("Охотник"); confirm(); tick()
  assert(lastCount()==afterChat+2 and sent[#sent][1]==".playerbots bot addclass hunter")
  -- No implicit follow-up or changes to target or inspected gear.
  tick(30); assert(lastCount()==afterChat+2 and #requestsInspect==afterInspect and target==nil)
  -- Local template size cannot increase the actual cap.
  raidMode=true; DarkHouseManageBotsDB.raidLimit=10
  roster={}; for i=1,9 do roster[i]={name="Limit"..i,class="WARRIOR",guid="limit"..i} end
  event("RAID_ROSTER_UPDATE"); preset("PVP",25)
  assert(not button("Добрать одного").enabled)
  -- Missing class data disables recruitment instead of guessing.
  raidMode=false; roster={{name="Unknown",guid="unknown"}}; event("PARTY_MEMBERS_CHANGED")
  preset("PVE",5); assert(not button("Добрать одного").enabled)
  assert(lastCount()==afterChat+2)
  print("PASS 2.0.6: eight presets, schema/20-profile bound, 40-player snapshot, saved specs, edit/replace/delete, drag/scale, confirm/cancel, combat/permission/roster revalidation, pending recruitment, actual capacity, class unknown; only 2 explicitly confirmed class commands")
end

-- 2.0.7: exact batch size; no flood, retries, silent replacement, or implicit
-- difficulty change. Simulate native group conversion separately from response.
do
  local C=DHMB_Composition
  local window=assert(named.DHMBComposition)
  local conversions=0
  local delayed=false
  local originalInstance,originalLeader=GetInstanceInfo,IsPartyLeader
  function ConvertToRaid()
    assert(not combat and not raidMode and #roster>0 and IsPartyLeader())
    conversions=conversions+1
    if not delayed then raidMode=true end
  end
  local function refreshGroup() event(raidMode and "RAID_ROSTER_UPDATE" or "PARTY_MEMBERS_CHANGED") end
  local function preset(mode,size)
    for _,b in ipairs(window.children) do
      if b.kind=="Button" and b.width==236 then assert(b.enabled); b.scripts.OnClick(b); break end
    end
    for _,item in ipairs(menu) do if item.text==mode then
      for _,sub in ipairs(item.menuList) do if sub.text==mode.." "..size then sub.func(); return end end
    end end
    error("preset unavailable")
  end
  local function reset(n,raid,size)
    if button("Остановить набор") then click("Остановить набор") end
    raidMode=raid or false; roster={}; target=nil; combat=false
    for i=1,n do roster[i]={name="Present"..i,class="WARRIOR",guid="present"..i} end
    tick(20); refreshGroup(); event("PLAYER_TARGET_CHANGED")
    if not window:IsShown() then click("Сводка"); click("Шаблоны") end
    preset("PVE",size or 5)
  end
  local function offer(size,add)
    popup=nil; click("Быстрый набор")
    assert(popup and popup.key=="DHMB_QUICK_RECRUIT" and popup.a==tostring(size) and popup.b==tostring(add),
      "wrong confirmation "..tostring(popup and popup.a).."/"..tostring(popup and popup.b))
    local data=popup.data; popup=nil
    return data
  end
  local function accept(data) StaticPopupDialogs.DHMB_QUICK_RECRUIT.OnAccept(nil,data) end
  local tokenToClass={}
  for _,class in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT","SHAMAN","MAGE","WARLOCK","DRUID"}) do
    tokenToClass[C.Token(class)]=class
  end
  local serial=0
  local function joinLast(wrong)
    local e=sent[#sent]
    assert(e[2]=="SAY")
    local token=e[1]:match("^%.playerbots bot addclass (%a+)$")
    local class=assert(tokenToClass[token],"only allowlisted recruitment commands")
    serial=serial+1
    if wrong then class=class=="WARRIOR" and "MAGE" or "WARRIOR" end
    roster[#roster+1]={name="New"..serial,class=class,guid="quick"..serial}
    refreshGroup()
  end
  local function fill(n,raid,size)
    reset(n,raid,size)
    local base,conv=lastCount(),conversions
    local profile=C.Preset(size,"PVE",actor.class)
    local expected=size-(n+1)
    local data=offer(size,expected)
    assert(lastCount()==base)
    accept(data)
    assert(button("Остановить набор") and not button("Добрать одного").enabled)
    local sentSoFar=0
    for i=1,2000 do
      local old=lastCount()
      tick(.5)
      if lastCount()>old then
        assert(lastCount()==old+1 and sentSoFar<expected)
        local klass=assert(tokenToClass[sent[#sent][1]:match("^%.playerbots bot addclass (%a+)$")])
        local actual=actor.class==klass and 1 or 0
        for _,m in ipairs(roster) do if m.class==klass then actual=actual+1 end end
        assert(actual<(profile.classes[klass] or 0),"requested class not deficient")
        sentSoFar=sentSoFar+1
        tick(.5); tick(.5); assert(lastCount()==old+1,"sent before matching member joined")
        joinLast()
      end
      if not button("Остановить набор") then break end
    end
    assert(#roster+1==size and lastCount()==base+expected and sentSoFar==expected,
      "wrong final size "..(#roster+1).." sent "..sentSoFar)
    assert(conversions==conv+((size>5 and not raid) and 1 or 0))
    if size>5 then assert(raidMode and DarkHouseManageBotsDB.raidLimit==size) end
    tick(20); assert(lastCount()==base+expected and not button("Остановить набор"))
  end
  fill(0,false,5)     -- +4
  fill(0,false,10)    -- +9 and solo -> group -> raid
  fill(1,false,10)    -- +8 and group -> raid
  fill(4,false,10)    -- +5 from full party
  fill(4,false,25)    -- +20 from a full group
  fill(0,false,40)    -- +39 from solo
  fill(9,true,25)     -- existing 10-player raid, +15, no conversion
  -- Existing class surplus is retained; still fill to requested size.
  fill(3,false,5)     -- +1
  assert(textExists("Размер набран. Состав по классам отличается от плана."))

  reset(0,false,5)
  local base=lastCount()
  offer(5,4); tick(20); assert(lastCount()==base) -- no confirmation
  local data=offer(5,4); accept(data); click("Остановить набор")
  tick(20); assert(lastCount()==base,"queued command leaked after stop")
  reset(0,false,5); data=offer(5,4); accept(data); window:Hide()
  tick(20); assert(lastCount()==base,"queued command leaked after close")
  reset(0,false,5); data=offer(5,4); accept(data); tick(.5)
  assert(lastCount()==base+1); click("Остановить набор"); joinLast(); tick(.5)
  assert(not button("Быстрый набор").enabled,"late entrant unlocked stopped request")
  tick(20)
  assert(lastCount()==base+1)
  reset(0,false,5); base=lastCount(); accept(offer(5,4)); tick(.5)
  assert(lastCount()==base+1)
  tick(16); tick(30); assert(lastCount()==base+1 and textExists("Бот не вступил за 15 секунд. Набор остановлен."))
  reset(0,false,5); base=lastCount(); accept(offer(5,4)); tick(.5)
  joinLast(true); tick(.5); tick(30)
  assert(lastCount()==base+1 and textExists("Состав изменился не по плану. Набор остановлен."))
  reset(1,false,5); base=lastCount(); accept(offer(5,3)); tick(.5)
  roster[1].guid="replaced"; refreshGroup(); tick(.5); tick(20)
  assert(lastCount()==base+1 and not button("Остановить набор"))
  reset(0,false,5); base=lastCount(); accept(offer(5,4)); combat=true
  tick(.5); combat=false; tick(20); assert(lastCount()==base)
  reset(1,false,5); data=offer(5,3); IsPartyLeader=function() return false end
  accept(data); tick(1); assert(lastCount()==base and not button("Остановить набор"))
  IsPartyLeader=originalLeader
  reset(1,false,10); base=lastCount(); delayed=true
  accept(offer(10,8)); assert(button("Остановить набор")); tick(1); assert(lastCount()==base)
  raidMode=true; refreshGroup(); tick(.5); tick(1.5); assert(lastCount()==base+1)
  click("Остановить набор"); tick(20)
  reset(1,false,10); base=lastCount(); accept(offer(10,8)); tick(11); tick(20)
  assert(lastCount()==base and textExists("Перевод в рейд не подтверждён. Набор остановлен."))
  delayed=false
  reset(1,false,10)
  GetInstanceInfo=function() return "Dungeon","party",1,nil,5 end
  refreshGroup(); assert(not button("Быстрый набор").enabled)
  GetInstanceInfo=originalInstance
  IsPartyLFG=function() return true end
  refreshGroup(); assert(not button("Быстрый набор").enabled)
  IsPartyLFG=nil
  reset(9,true,25)
  GetInstanceInfo=function() return "Raid","raid",1,nil,10 end
  refreshGroup(); assert(not button("Быстрый набор").enabled)
  GetInstanceInfo=originalInstance
  reset(0,false,5); base=lastCount()
  data=offer(5,4); roster={{name="Changed",class="MAGE",guid="changed"}}; refreshGroup()
  accept(data); tick(20); assert(lastCount()==base)
  -- Incomplete custom class quotas cannot start an unexplained filler batch.
  reset(0,false,5)
  for _,r in ipairs(window.children) do if r.classToken=="WARRIOR" then r.minus.scripts.OnClick(r.minus) end end
  assert(not button("Быстрый набор").enabled)
  print("PASS 2.0.7: +4/+9/+8/+20/+39/+15/+1, class deficits, group conversion, cancel/stop/close, no retry, wrong class/replacement, combat/rights, conversion timeout, LFG and instance caps, stale confirmation, incomplete plan")
end
