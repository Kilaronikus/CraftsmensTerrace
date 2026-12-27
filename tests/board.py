from lupa.lua51 import LuaRuntime
from pathlib import Path
import json
code=(Path(__file__).resolve().parents[1] / "Core.lua").read_text(encoding="utf-8")
def run(r,check,expected,enum=True,old=None):
    vm=LuaRuntime()
    vm.execute("""
    SlashCmdList={}; events={}; name="CraftsmensTerrace"
    function CreateFrame(kind,key,parent)
      local f=setmetatable({
        RegisterEvent=function(_,e) events[e]=true end,
        SetScript=function(self,e,fn)
          self[e]=fn
          if self==networkFrame then
            if e=="OnEvent" then fire=fn elseif e=="OnUpdate" then networkTick=fn end
          end
        end,
        CreateTexture=CreateFrame, CreateFontString=CreateFrame,
        SetText=function(_,s) report=s end
      },{__index=function() return function() end end})
      if not networkFrame then networkFrame=f elseif kind=="Frame" then diagnostics=f end
      return f
    end
    function GetBuildInfo() return '1.60.1','71542','date',16001 end
    function GetLocale() return 'enUS' end
    function itemInfo(title,id,icon,bind,classID)
        return title,"item:"..id,nil,nil,nil,nil,nil,nil,nil,icon,nil,classID or 7,0,bind or 0
    end
    function IsInGuild() return true end
    function GetTime() return 50 end
    function time() return 1234 end
    function print(s) log=s end
    C_Timer={After=function(_,f) timer=f end}
    C_ChatInfo={SendAddonMessage=function(p,m,c) assert(p=='CTerrace01' and c=='GUILD'); message=m; return sendCode end}
    sendCode=0
    """)
    if enum: vm.execute("Enum={RegisterAddonMessagePrefixResult={Success=7,DuplicatePrefix=8,InvalidPrefix=9,MaxPrefixes=10},SendAddonMessageResult={Success=0,NotInGuild=10}}")
    for key,value in [('RegisterAddonMessagePrefix',r),('IsAddonMessagePrefixRegistered',check)]:
        if value: vm.execute('C_ChatInfo.'+key+'=function(p) assert(p=="CTerrace01"); '+value+' end')
    g=vm.globals()
    if old: g.CraftsmensTerraceDB=vm.table_from(old,recursive=True)
    vm.execute(code,"CraftsmensTerrace")
    vm.execute("fire(nil,'ADDON_LOADED',name); cmd=SlashCmdList.CRAFTSMENSTERRACE; cmd('debug')")
    assert bool(g.events.CHAT_MSG_ADDON)==expected and 'Prefix registered = '+str(expected).lower() in g.report,g.report
    return vm
for r,c,e in [('return 7',None,1),('return 8',None,1),('return 9',None,0),('return 10',None,0),('return 7','return false',0),('return false','return true',1),('return true','error(1)',1),('error(1)',None,0),('return nil',None,0),(None,None,0),('return 42',None,0)]:
    run(r,c,bool(e))
run('return true',None,True,False)
run('return false',None,False,False)
v=run('return 0','return true',True,False,dict(loads=1,test='OPEN x1 #100',keep=99))
v.execute("assert(CraftsmensTerraceDB.test=='OPEN x1 #100'); cmd('test'); cmd('debug'); assert(report:find('pending')); fire(nil,'PLAYER_LOGOUT')")
def snapshot(value):
    if hasattr(value, 'items'):
        return {k:snapshot(v) for k,v in value.items()}
    return value
db=snapshot(v.globals().CraftsmensTerraceDB)
w=run('return 7','return true',True,True,db)
assert db['test'] in w.globals().report and w.globals().CraftsmensTerraceDB.keep==99
w.execute("""
assert(report:find('restored') and report:find('Loads = 3'))
cmd('ping'); assert(timer and message:match('^QP'))
local id=message:sub(2)
for i=1,2 do fire(nil,'CHAT_MSG_ADDON','CTerrace01','R'..id,'GUILD','Bob') end
timer(); cmd('debug'); assert(report:find('Peers = 1'))
sendCode=10; fire(nil,'CHAT_MSG_ADDON','CTerrace01','QS123456','GUILD','A')
cmd('debug'); assert(report:find('NotInGuild'))
cmd('clearlogs'); cmd('debug'); assert(report:find('restored'))
""")
# Route actual addon messages between independent Lua states.
def client(name):
    vm=run('return 7','return true',True)
    g=vm.globals()
    g.player=name
    vm.execute("""
    clock=100; guild='A'; out={}; lines={}
    function UnitName() return player end
    function GetNormalizedRealmName() return 'Forever' end
    function GetTime() return clock end
    function IsInGuild() return guild~=nil end
    function GetGuildInfo() return guild end
    function print(s) table.insert(lines,s) end
    C_ChatInfo.SendAddonMessage=function(p,m,c)
        assert(p=='CTerrace01' and c=='GUILD')
        table.insert(out,m)
        return sendCode
    end
    assert(events.PLAYER_LOGIN and events.PLAYER_GUILD_UPDATE)
    fire(nil,'PLAYER_LOGIN')
    clock=104; timer()
    """)
    return g

def deliver(target,msg,sender,channel='GUILD',prefix='CTerrace01'):
    target.fire(None,'CHAT_MSG_ADDON',prefix,msg,channel,sender+'-Forever')

def status(g,*fields):
    g.cmd('debug')
    assert all(field in g.report for field in fields),g.report

solo=client('Sarinn')
query=solo.out[1]
solo.fire(None,'CHAT_MSG_ADDON','CTerrace01',query,'GUILD','Sarinn Naarazan')
assert len(solo.out)==1, 'Answered our own guild probe'
solo.timer()
status(solo,'Self echoes = 1','Peers = 0','Received = 0','No replies')
solo.GetNormalizedRealmName=lambda: 'Naarazan'
for sender in ('Sarinn','Sarinn-Naarazan','Sarinn Naarazan'):
    solo.fire(None,'CHAT_MSG_ADDON','CTerrace01','QP123456:1:0.9.5b','GUILD',sender)
status(solo,'Self echoes = 4','Send attempts = 1')
for sender in ('Sarinn-Other','Sarinna Naarazan'):
    solo.fire(None,'CHAT_MSG_ADDON','CTerrace01','QP123456:1:0.9.5b','GUILD',sender)
status(solo,'Send attempts = 3','Received = 2')

a,b=client('Alice'),client('Bob')
q=a.out[1]
assert len(a.out)==1 and q.startswith('QP') and q[2:8].isdigit() and q[8:]==':1:0.9.5b'
deliver(a,q,'Alice')
deliver(b,q,'Alice','PARTY')
deliver(b,q,'Alice',prefix='Other')
deliver(b,q+'|bad','Alice')
deliver(b,q.replace(':1:',':2:'),'Alice')
assert len(b.out)==1
deliver(b,q,'Alice')
deliver(b,q,'Alice')
assert len(b.out)==2 and b.out[2]=='R'+q[1:]+':6'
b.cmd('users')
assert 'Alice-Forever  v0.9.5b (incoming request)' in b.lines[len(b.lines)]
deliver(a,'RS'+q[2:],'Bob')
deliver(a,b.out[2],'Alice')
status(a,'Peers = 0','Self echoes = 2')
for _ in range(2):
    deliver(a,b.out[2],'Bob')
a.clock=b.clock=114
deliver(a,b.out[2],'Late')
a.timer(); b.timer()
status(a,'Peers = 1','Received = 1','Replies: 1')
status(b,'Peers = 0','Incoming only')
a.cmd('users')
assert 'Bob-Forever  v0.9.5b' in a.lines[len(a.lines)]
b.clock=165
status(b,'No replies')
b.cmd('sync'); b.cmd('ping')
assert len(b.out)==3 and b.out[3].startswith('QS')
deliver(a,b.out[3],'Bob')
deliver(b,a.out[2],'Alice')
b.timer()
status(b,'Peers = 1')
b.guild=None
b.fire(None,'PLAYER_GUILD_UPDATE','player')
b.cmd('ping')
status(b,'No guild','Peers = 0','Send attempts = 0')
b.guild='B'
b.fire(None,'PLAYER_GUILD_UPDATE','player')
b.sendCode=10
b.timer()
status(b,'Send failed','NotInGuild')
a.cmd('clearlogs')
status(a,'Peers = 0','Self echoes = 0','Guild probe = Idle')
print('Two Lua clients: discovery, versions, echo, duplicates, timeout, sync, guild change and send failure passed')

ui="""
UISpecialFrames={}; stamp=100000; function GetServerTime() return stamp end
function UnitGUID() return "me" end
function UnitName() return "Arthur" end
function apiLevel() return 2 end
elements={}; slots={}; buttons={}
api={GetFrameLevel=apiLevel}
function api:SetHighlightTexture() end
function api:SetScript(key,f) self[key]=f end
function api:SetMultiLine(on) self.multiline=on end
function api:SetFontObject(font) self.font=font end
function api:SetScrollChild(child) self.child=child end
function api:SetVerticalScroll(n) self.scrollY=n end
function api:GetVerticalScroll() return self.scrollY or 0 end
function api:GetVerticalScrollRange() return 90 end
function api:HasFocus() return true end
function api:SetText(s) self.text=s; if self.kind=="Button" then buttons[s]=self end end
function api:GetText() return self.text end
function api:SetWidth(width) self.width=width end
function api:GetStringWidth()
    local digits,icons=self.text:gsub("|T.-|t","")
    return #digits*7+icons*11
end
function api:Hide() self.visible=false; if self.OnHide then self:OnHide() end end
function api:Show() self.visible=true; if self.OnShow then self:OnShow() end end
function api:IsShown() return self.visible end
function api:GetWidth() return self.w or 1024 end
function api:ClearAllPoints() self.anchor,self.px,self.py=nil,nil,nil end
function api:GetHeight() return self.h or 768 end
function api:SetScale(n) self.scale=n end
function api:GetScale() return self.scale end
function CreateFrame(kind,key,parent)
 local f=setmetatable({visible=true,kind=kind,parent=parent},{__index=api})
 if key then _G[key]=f end
 table.insert(elements,f)
 return f
end
for method in ("HighlightText SetOrientation SetValueStep SetObeyStepOnDrag SetThumbTexture SetMinMaxValues EnableKeyboard SetAllPoints SetFrameLevel SetAutoFocus SetMaxLetters SetCursorPosition SetEnabled SetFocus ClearFocus SetPoint SetSize SetFrameStrata EnableMouse SetMovable SetClampedToScreen SetClampRectInsets SetBackdrop SetBackdropColor SetBackdropBorderColor SetShadowOffset SetTexCoord SetDrawLayer SetAlpha RegisterForDrag SetHeight SetJustifyV SetJustifyH SetWordWrap SetColorTexture HideTexture SetTexture SetTextColor EnableMouseWheel IsMouseOver IsOwned SetOwner AddLine AddDoubleLine"):gmatch("%w+") do api[method]=function() end end
function api:HookScript(key,fn) local prior=self[key]; self[key]=function(...) if prior then prior(...) end; fn(...) end end
function api:SetTexCoord(...) self.uv={...} end
function api:SetParent(p) self.parent=p end
function api:SetHeight(h) self.h=h end
function api:SetEnabled(enabled) self.enabled=enabled end
function api:SetBackdrop(spec) self.backdrop=spec end
function api:SetPoint(anchor,x,y) self.anchor,self.px,self.py=anchor,x,y end
function api:SetSize(w,h) self.w,self.h=w,h end
function api:SetTextInsets(l,r,t,b) self.insets={l,r,t,b} end
function api:SetJustifyH(align) self.align=align end
function api:SetRotation(angle) self.angle=angle end
function api:SetBlendMode(mode) self.blend=mode end
function api:SetVertexColor(r,g,b,a) self.tint={r,g,b,a} end
function api:SetChecked(v) self.checked=v end
function api:GetChecked() return self.checked end
function api:GetThumbTexture()
    self.thumb=self.thumb or self:CreateTexture(nil,"ARTWORK")
    return self.thumb
end
function api:SetValue(v) self.val=v; if self.OnValueChanged then self:OnValueChanged(v) end end
function api:CreateTexture(_,layer)
 local t=CreateFrame('Texture',nil,self)
 t.layer=layer
 return t
end
function api:SetDrawLayer(layer,level) self.layer,self.level=layer,level end
function api:SetTexture(texture) self.texture=texture end
function api:CreateFontString() return CreateFrame('FontString') end
UIParent=CreateFrame('Root'); GameTooltip=CreateFrame('Tooltip')
cmd('')
board=CraftsmensTerraceBoard
for _,f in ipairs(elements) do if f.clock then table.insert(slots,f) end end
assert(#slots==18 and board.scale<=1 and #UISpecialFrames==1)
"""
w.execute(ui)
icons=run('return 7','return true',True)
icons.execute(ui+"""
local function details(slot,expected)
    assert(slots[slot].icon.texture==expected)
    slots[slot]:OnMouseUp("LeftButton")
    local dialog=buttons.Duplicate.parent
    local art,background
    for _,e in ipairs(elements) do
        if e.parent==dialog and e.layer=="ARTWORK" then
            if e.texture==expected then art=e.level
            else background=math.max(background or -8,e.level or 0) end
        end
    end
    assert(art and background and art>background)
end
buttons['+ New Order']:OnClick()
for _,e in ipairs(elements) do
    if e.OnReceiveDrag and e.kind=='EditBox' then e:SetText("Healing Potion") end
end
buttons['Create Order']:OnClick()
local row=slots[1].order
local original=row.icon
details(1,original)
buttons['Take Order']:OnClick()
details(7,original)
row.icon=nil
row.itemID=123
C_Item={GetItemIconByID=function(id) assert(id==123); return 987 end}
buttons['Mark as Ready']:OnClick()
details(13,987)
row.itemID=nil
buttons['Back to Work']:OnClick()
details(7,[[Interface\\Icons\\INV_Misc_Note_01]])
""")
print("Order icon layers, status changes, item ID recovery and fallback passed")
fake=dict(id="L0001",root="L0001",item="фвіф",qty=30,stage=1,customer="Arthur",posted=99000)
validation=run("return 7","return true",True,old=dict(localBoards={"me":dict(serial=1,orders=[fake])}))
validation.execute(ui+"""
local data=CraftsmensTerraceDB.localBoards.me
local fields={}
for _,e in ipairs(elements) do
    if e.kind=="EditBox" and (e.OnReceiveDrag or not e.OnEnterPressed) then table.insert(fields,e) end
end
buttons["+ New Order"]:OnClick()
fields[2]:SetText("17"); fields[3]:SetText("Keep me")
for _,bad in ipairs({"фвіф","Healing Pot","Enchant Nothing - Foo","Unknown"}) do
    fields[1]:SetText(bad); fields[1]:OnTextChanged(true)
    buttons["Create Order"]:OnClick()
    assert(#data.orders==1 and data.serial==1 and data.orders[1].qty==30)
    assert(fields[2].text=="17" and fields[3].text=="Keep me")
    for _,e in ipairs(elements) do assert(not e.entry or e.entry.title~="фвіф") end
end
buttons.Close:OnClick()
slots[1]:OnMouseUp("LeftButton"); buttons.Duplicate:OnClick()
buttons["Create Order"]:OnClick(); assert(data.orders[1].qty==30 and #data.orders==1)
buttons.Close:OnClick()
slots[1]:OnMouseUp("LeftButton"); buttons.Edit:OnClick()
fields[1]:SetText("Missing"); buttons.Save:OnClick(); assert(data.orders[1].item=="фвіф")
fields[1]:SetText(" healing potion "); buttons.Save:OnClick(); assert(data.orders[1].item=="Healing Potion")
C_Item={GetItemInfo=function() return itemInfo("Runecloth",14047,123) end}
buttons["+ New Order"]:OnClick()
fields[1]:SetText("Rune"); buttons["Create Order"]:OnClick(); assert(#data.orders==1)
fields[1]:SetText("Runecloth"); buttons["Create Order"]:OnClick()
assert(data.orders[1].itemID==14047 and data.orders[1].icon==123)
C_Spell={GetSpellInfo=function() return {name="Enchant Weapon - Crusader",spellID=20034,iconID=321} end}
buttons["+ New Order"]:OnClick()
fields[1]:SetText("Enchant Weapon - Crusader"); buttons["Create Order"]:OnClick()
assert(data.orders[1].spellID==20034 and data.orders[1].icon==321)
""")
print("Unknown names, legacy data, edit, duplicate, exact client item and enchant passed")
stone=dict(id="L0001",root="L0001",item="Hearthstone",itemID=6948,qty=1,stage=1,customer="Arthur",posted=99000)
bound=run("return 0","return true",True,False,dict(
    localBoards={"me":dict(serial=1,orders=[stone])},
    catalog={"enUS":{"i6948":dict(id=6948,title="Hearthstone",icon=123)}}))
bound.execute(ui+"""
local data=CraftsmensTerraceDB.localBoards.me
local catalog=CraftsmensTerraceDB.catalog.enUS
local items={[6948]={"Hearthstone",1},[101]={"Quest Token",4},[102]={"Quest Class",0,12},
 [103]={"Account",7},[104]={"Battle.net",8},[105]={"Warbound",9},
 [106]={"Leather Gloves",2},[107]={"Usable",3},[108]={"Herb",0}}
C_Item={GetItemInfo=function(value)
 for id,row in pairs(items) do
   if value==id or value==row[1] or value=="item:"..id then
     return itemInfo(row[1],id,123,row[2],row[3])
   end
 end
end}
C_Container={GetContainerNumSlots=function(b) return b==0 and 8 or 0 end,
 GetContainerItemLink=function(_,s) return "item:"..(100+s) end}
fire(nil,"PLAYER_LOGIN")
assert(not catalog.i6948 and #data.orders==1 and data.orders[1].itemID==6948)
for i=101,105 do assert(not catalog["i"..i]) end
assert(catalog.i106 and catalog.i107 and catalog.i108)
local field
for _,e in ipairs(elements) do if e.OnReceiveDrag then field=e end end
buttons["+ New Order"]:OnClick()
field:SetText("He"); field:OnTextChanged(true)
for _,e in ipairs(elements) do assert(not e.entry or e.entry.id~=6948) end
function GetCursorInfo() return "item",6948,"item:6948" end
field:OnReceiveDrag(); assert(field.text=="He")
for _,title in ipairs({"Hearthstone","Quest Class","Quest Token","Warbound"}) do
 field:SetText(title); buttons["Create Order"]:OnClick()
 assert(#data.orders==1 and data.orders[1].qty==1)
end
buttons.Close:OnClick()
slots[1]:OnMouseUp("LeftButton"); buttons.Duplicate:OnClick()
buttons["Create Order"]:OnClick(); assert(#data.orders==1 and data.orders[1].qty==1)
field:SetText("Leather Gloves"); buttons["Create Order"]:OnClick()
assert(data.orders[1].itemID==106 and #data.orders==2)
""")
print("Bind filtering, quest class, legacy catalog, drag, exact input and duplicate passed")
catalog_vm=run("return 0","return true",True,False)
catalog_vm.execute(ui+"""
local list=CraftsmensTerraceDB.catalog.enUS
local ids={}; for i=1,26 do ids[i]=i end
local ready=false
C_Item={GetItemInfo=function(id)
 if id=="item:91" then return itemInfo("Bank Herb",91,123) end
 if id==501 and not ready then return nil end
 if id==501 then return itemInfo("Rare Herb",501,123) end
 return itemInfo("Brew "..id,id,2000+id)
end}
C_Container={GetContainerNumSlots=function(bag) return bag==-1 and 1 or 0 end,
 GetContainerItemLink=function() return "item:91" end}
fire(nil,"BANKFRAME_OPENED"); assert(list.i91.title=="Bank Herb")
C_TradeSkillUI={
 GetFilteredRecipeIDs=function() return ids end,
 GetBaseProfessionInfo=function() return {professionName="Alchemy"} end,
 GetRecipeInfo=function(id) return {learned=id~=2,name=id==26 and "Enchant Weapon - Test" or "Brew"} end,
 GetRecipeSchematic=function(id)
   if id==26 then return {} end
   return {outputItemID=100+id,reagentSlotSchematics={{reagents={{itemID=501}}}}}
 end}
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(list.i124 and not list.i125); timer()
local known=CraftsmensTerraceDB.learnedRecipes.me
assert(known[1]==101 and not known[2] and known[26] and list.s26.spellID==26)
assert(list.i125.createdBy.Alchemy and not list.i501)
ready=true; fire(nil,"GET_ITEM_INFO_RECEIVED",501,true); assert(list.i501.title=="Rare Herb")
ids={2}; fire(nil,"TRADE_SKILL_LIST_UPDATE"); timer(); assert(known[1]==101)
ids={27}; C_TradeSkillUI.IsTradeSkillLinked=function() return true end
fire(nil,"TRADE_SKILL_SHOW"); timer(); assert(list.i127 and not known[27])
ids={28}; fire(nil,"TRADE_SKILL_SHOW"); fire(nil,"TRADE_SKILL_CLOSE"); timer(); assert(not list.i128)
cmd("catalog"); assert(log:find("Learned = 25"))
""")
catalog_reload=run("return 0","return true",True,False,snapshot(catalog_vm.globals().CraftsmensTerraceDB))
catalog_reload.execute(ui.replace('return "me"','return "alt"')+"""
cmd("catalog"); assert(log:find("Learned = 0"))
buttons["+ New Order"]:OnClick()
local field
for _,e in ipairs(elements) do if e.OnReceiveDrag then field=e end end
local function search(q)
 field:SetText(q); field:OnTextChanged(true)
 local rows={}
 for _,b in ipairs(elements) do if b.entry and b.visible then table.insert(rows,b) end end
 return rows
end
local rows=search("healing")
assert(rows[1].entry.title=="Healing Potion" and rows[2].entry.title=="Greater Healing Potion")
assert(search("erb")[1].entry.title=="Bank Herb")
assert(search("Brew 101")[1].entry.id==101)
rows=search("brew")
assert(#rows==6 and rows[1].trade.text=="Alchemy")
rows[1]:OnMouseWheel(-1); assert(rows[1].entry.id==102)
field:OnKeyDown("DOWN"); field:OnEnterPressed()
assert(field.text=="Brew 103")
buttons["Create Order"]:OnClick()
assert(slots[1].order.itemID==103)
""")
print("Profession batches, bank, cache misses, filtered scans, alt lookup and search controls passed")
minimap_ui="""
Minimap=CreateFrame('Frame')
function Minimap:GetWidth() return 160 end
function Minimap:GetHeight() return 160 end
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return .5 end
function GetCursorPosition() return 100,50 end
function api:RegisterForClicks(a,b) assert(a=='LeftButtonUp' and b=='RightButtonUp') end
function api:SetHighlightTexture() end
function api:ClearAllPoints() end
local point=api.SetPoint
function api:SetPoint(anchor,parent,other,x,y)
    if parent==Minimap then self.x,self.y=x,y end
    point(self,anchor,parent,other,x,y)
end
fire(nil,'PLAYER_LOGIN')
mini=CraftsmensTerraceMinimapButton
"""
mini_vm=run('return 7','return true',True)
mini_vm.execute(ui+minimap_ui+"""
assert(mini.x<0 and mini.y<0)
mini:OnEnter(); mini:OnLeave()
mini:OnClick('LeftButton'); assert(not board.visible)
mini:OnClick('LeftButton'); assert(board.visible)
mini:OnClick('RightButton'); assert(not board.visible and report:find('Guild probe'))
mini:OnDragStart(); mini:OnUpdate(); mini:OnDragStop()
assert(not mini.OnUpdate and mini.x==85 and mini.y==0)
""")
pos=dict(mini_vm.globals().CraftsmensTerraceDB.minimap)
mini_reload=run('return 7','return true',True,old={'minimap':pos})
mini_reload.execute(ui+minimap_ui+"""
assert(mini.x==85 and mini.y==0)
cmd('minimap reset'); assert(mini.x<0 and mini.y<0)
""")
print('Minimap clicks, scaled drag, reload and reset passed')
navigation=run("return 0","return true",True,False)
navigation.execute(ui+"""
assert(not buttons["Diagnostics"].parent.visible)
board.sideTabs.Settings:OnClick()
assert(buttons["Diagnostics"].parent.parent.visible)
buttons["Show Samples"]:OnClick()
board.sideTabs.Orders:OnClick()
assert(not buttons["Hide Samples"].parent.parent.visible)
board.sideTabs.Settings:OnClick()
buttons["Diagnostics"]:OnClick()
assert(not board.visible and report:find("Guild probe"))
""")
w.execute('buttons["Show Samples"]:OnClick()')
w.execute("""
assert(slots[1].qty.text=="500" and slots[1].tag.text=="Open" and slots[2].tag.text=="Open")
assert(slots[1].clock.text=="01:24:15" and slots[8].clock.text=="1d 01:20:34")
for _,label in ipairs({slots[8].clock,slots[8].phase}) do
    assert(label.px+label.width<=246 and -label.py+12<=56)
end
assert(not slots[19])
stamp=stamp+1; board:OnUpdate(1)
assert(slots[1].clock.text=="01:24:16")
slots[1]:OnEnter()
assert(slots[7].glow.visible and slots[13].glow.visible and not slots[2].glow.visible)
local setOwner,isOwned,hide=GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.Hide
local mouseOver=slots[1].IsMouseOver
slots[1].IsMouseOver=function() return true end
function GameTooltip:SetOwner(owner) self.testOwner=owner end
function GameTooltip:IsOwned(owner) return self.testOwner==owner end
function GameTooltip:Hide() self.visible=false self.testOwner=nil end
slots[1]:OnEnter()
assert(GameTooltip:IsOwned(slots[1]) and GameTooltip.visible)
assert(slots[7].glow.visible and slots[13].glow.visible)
slots[1]:OnMouseWheel(-1)
assert(slots[1].order.id=="0128" and slots[7].order.id=="0127-1")
assert(GameTooltip.text:find("Healing Potion",1,true))
assert(slots[1].glow.visible and not slots[7].glow.visible and not slots[13].glow.visible)
slots[1]:OnMouseWheel(-1); slots[1]:OnMouseWheel(-1)
assert(slots[5].order.id=="0134" and slots[6].order.spellID==20034)
buttons["Hide Samples"]:OnClick()
assert(not GameTooltip.visible and not GameTooltip:IsOwned(slots[1]))
for _,c in ipairs(slots) do assert(not c.visible and not c.order and not c.glow.visible) end
-- A tooltip claimed by another widget is not ours to hide.
buttons["Show Samples"]:OnClick()
slots[1]:OnEnter()
GameTooltip:SetOwner(board)
slots[1]:OnLeave()
assert(GameTooltip:IsOwned(board) and GameTooltip.visible)
slots[1]:OnEnter()
GameTooltip:SetOwner(board)
cmd('')
assert(not board.visible and GameTooltip:IsOwned(board) and GameTooltip.visible)
for _,c in ipairs(slots) do assert(not c.glow.visible) end
cmd('')
buttons["Hide Samples"]:OnClick()
assert(GameTooltip:IsOwned(board) and GameTooltip.visible)
for _,c in ipairs(slots) do assert(not c.glow.visible) end
GameTooltip:Hide()
GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.Hide=setOwner,isOwned,hide
slots[1].IsMouseOver=mouseOver
cmd(''); assert(not board.visible); cmd(''); assert(board.visible)
assert(CraftsmensTerraceDB.preview.hidden)
""")
saved=dict(w.globals().CraftsmensTerraceDB)
saved["preview"]=dict(saved["preview"])
z=run('return 0','return true',True,False)
z.globals().CraftsmensTerraceDB.preview=z.table_from(saved["preview"])
z.execute(ui.replace('stamp=100000','stamp=100100'))
z.execute("""
assert(not slots[1].visible)
buttons["Show Samples"]:OnClick()
assert(slots[1].clock.text=="01:24:15")
buttons["Diagnostics"]:OnClick(); assert(not board.visible)
""")
w.execute("""
fields={}
for _,f in ipairs(elements) do if f.kind=='EditBox' then if f.OnEnterPressed and not f.OnReceiveDrag then amount=f else table.insert(fields,f) end end; if f.kind=='Slider' then if slider then orderSlider=f else slider=f end end end
function click(key) local b=buttons[key]; assert(b and b.visible and b.text==key,key); b:OnClick() end
function action(i,key) slots[i]:OnMouseUp("RightButton"); click(key); if amount.parent.parent.visible then click("Accept") end end
click("+ New Order")
local data=CraftsmensTerraceDB.localBoards.me
click("Create Order"); assert(#data.orders==0)
fields[1]:SetText(" Healing Potion ")
for _,q in ipairs({"0","-10","1.2","1e3","10000"}) do
 fields[2]:SetText(q); click("Create Order"); assert(#data.orders==0)
end
assert(not buttons.Supply and not buttons.Craft and not buttons.Service)
assert(orderSlider.w==144 and orderSlider.h==17 and orderSlider.py<=fields[2].py-fields[2].h)
assert(orderSlider.backdrop.bgFile:find("UI%-SliderBar%-Background") and orderSlider.backdrop.edgeFile:find("UI%-SliderBar%-Border"))
for _,e in ipairs(elements) do assert(not (e.text or ""):find("Slider up to")) end
local seen,last={},0
for pos=0,1000 do
 orderSlider:SetValue(pos)
 local n=tonumber(fields[2].text)
 local step=n<=20 and 1 or n<=50 and 5 or n<=100 and 10 or n<=200 and 20 or 50
 assert(n>=last and n>=1 and n<=200 and n%step==0)
 seen[n],last=true,n
end
for i=1,20 do assert(seen[i]) end
for _,n in ipairs({25,50,60,90,100,120,140,160,180,200}) do assert(seen[n]) end
orderSlider:SetValue(402); assert(fields[2].text=="25")
click("+"); assert(fields[2].text=="26")
click("-"); assert(fields[2].text=="25")
orderSlider:SetValue(1000); click("+"); assert(fields[2].text=="201")
fields[2]:SetText("9999"); fields[2]:OnTextChanged(true); click("+"); assert(fields[2].text=="9999")
fields[2]:SetText("20"); fields[3]:SetText("Test"); click("Create Order")
local o=slots[1].order; assert(o.item=="Healing Potion" and o.kind==nil and o.qty==20)
action(1,"Edit"); fields[2]:SetText("957"); fields[2]:OnTextChanged(true)
assert(orderSlider.val==1000 and fields[2].text=="957")
click("Save"); assert(o.qty==957)
action(1,"Edit"); assert(orderSlider.val==1000 and fields[2].text=="957")
fields[2]:SetText("29"); fields[2]:OnTextChanged(true)
assert(orderSlider.val<1000 and fields[2].text=="29")
click("+"); click("Save"); assert(o.qty==30)
slots[1]:OnMouseUp("LeftButton")
click("+"); assert(fields[2].text=="30")
fields[2]:SetText("31"); click("Take Order"); assert(o.stage==1 and o.qty==30)
orderSlider:SetValue(1); click("-"); assert(fields[2].text=="1")
click("Close")
action(1,"Take Order"); assert(slots[7].order==o and o.crafter=="Arthur")
action(7,"Release Order"); assert(o.stage==1 and not o.crafter)
action(1,"Take Order"); action(7,"Mark as Ready"); action(13,"Back to Work")
action(7,"Mark as Ready"); stamp=stamp+80
action(13,"Duplicate"); click("Create Order")
action(13,"Confirm Receipt")
stamp=stamp+25; board:OnUpdate(1); assert(o.stage==5 and o.archived==o.finished and o.finished-o.posted==80 and not slots[13].visible)
assert(#data.orders==2 and slots[1].order.id~=o.id and data.comments[slots[1].order.root][1].text=="Test")
action(1,"Cancel Order"); assert(slots[1].visible); click("Cancel Order"); assert(not slots[1].visible)
""")
w.execute("""
function GetCursorPosition() return 100,200 end
C_Container={GetContainerNumSlots=function(b) return b==0 and 1 or 0 end, GetContainerItemLink=function() return "item:111" end}
C_Item={GetItemInfo=function() return itemInfo("Healing Brew",111,123) end}
click("+ New Order")
fields[1]:SetText("HEa"); fields[1]:OnTextChanged(true)
local n=0
for _,el in ipairs(elements) do
 if el.entry and el.visible then assert(el.entry.title:find("Hea")); n=n+1 end
 if el.kind=="CheckButton" and el.parent==board then mine=el end
end
assert(n==4); fields[1]:OnEnterPressed(); assert(fields[1].text=="Healing Brew")
click("Create Order")
local o=slots[1].order; assert(o.itemID==111)
function api:GetEffectiveScale() return 1 end
function api:ClearAllPoints() end
function api:IsMouseOver() return self==target end
function drag(a,b)
 target=slots[b].parent; slots[a]:OnMouseDown(); slots[a]:OnDragStart(); slots[a]:OnDragStop(); if amount.parent.parent.visible then click("Accept") end
end
stamp=stamp+20; drag(1,13); assert(o.stage==1)
drag(1,7); assert(o.stage==2 and o.accepted-o.posted==20)
stamp=stamp+10; drag(7,1); assert(not o.accepted and slots[1].clock.text=="00:00:30")
stamp=stamp+3; drag(1,7); assert(slots[7].phase.text=="00:00:00" and slots[7].clock.text=="00:00:33")
stamp=stamp+8; drag(7,13); assert(o.ready-o.accepted==8)
stamp=stamp+4; drag(13,7); assert(slots[7].phase.text=="00:00:12" and slots[7].clock.text=="00:00:45")
stamp=stamp+5; drag(7,13); assert(o.ready-o.accepted==17)
slots[13]:OnMouseDown(); action(13,"Confirm Receipt")
assert(o.stage==5 and o.finished-o.posted==50 and not slots[13].visible)
click("Show Samples")
local demo=slots[1].order
assert(demo.sample)
drag(1,7); assert(slots[7].order==demo and slots[7].phase.text=="00:00:00")
local frozen=demo.accepted
local tooltip={}
function GameTooltip:IsOwned(c) return c==slots[7] end
function GameTooltip:AddDoubleLine(k,v) tooltip[k]=v end
slots[7]:OnEnter(); stamp=stamp+6; board:OnUpdate(0.01)
assert(tooltip["In Progress"]=="00:00:06" and slots[7].phase.text=="00:00:06")
assert(tooltip["Time since posted"]==slots[7].clock.text and demo.accepted==frozen)
slots[7]:OnLeave()
drag(7,13); stamp=stamp+4; slots[13]:OnMouseDown(); slots[13]:OnMouseUp("LeftButton")
stamp=stamp+2; board:OnUpdate(0.1)
local found=false
for _,e in ipairs(elements) do if e.text and e.text:find("Total "..slots[13].clock.text,1,true) then found=true end end
assert(found)
click("Confirm Receipt")
assert(demo.stage==5 and demo.finished-demo.ready==6 and demo.ready-demo.accepted==6 and #CraftsmensTerraceDB.localBoards.me.orders==3)
mine.GetChecked=function() return true end; mine:OnClick()
assert(not slots[1].visible and not slots[13].visible)
function GetCursorInfo() return "item",111,"item:111" end
function ClearCursor() dropped=true end
click("+ New Order"); fields[1]:OnReceiveDrag(); assert(dropped and fields[1].text=="Healing Brew")
click("Close")
""")
savedOrder=dict(w.globals().CraftsmensTerraceDB.localBoards.me.orders[3])
legacy=dict(savedOrder,stage=4,archived=None)
active=dict(savedOrder,stage=2,accepted=199970,since=199998,spent=[100,3,0],ready=None,finished=None,archived=None)
u=run('return 0','return true',True,False,dict(localBoards={"me":{"serial":3,"orders":[legacy,savedOrder,active]}}))
u.execute(ui.replace("stamp=100000","stamp=200000"))
u.execute("""
local orders=CraftsmensTerraceDB.localBoards.me.orders
assert(orders[1].stage==5 and orders[1].archived==orders[1].finished and orders[1].qty==30)
assert(orders[2].stage==5 and slots[7].order==orders[3] and slots[7].phase.text=="00:00:30")
assert(not slots[1].visible and not slots[13].visible and not slots[8].visible)
""")
w.execute("""
function part(idx,command,n)
 slots[idx]:OnMouseDown()
 slots[idx]:OnMouseUp("RightButton")
 assert(not amount.parent.parent.visible)
 orderSlider:SetValue(n); assert(fields[2].text==tostring(n)); click(command)
end
click("+ New Order"); fields[1]:SetText("Iron Bar"); fields[2]:SetText("500"); click("Create Order")
local root=slots[1].order
target=slots[7].parent; slots[1]:OnMouseDown(); slots[1]:OnDragStart(); slots[1]:OnDragStop()
assert(amount.text=="500")
slider:SetValue(210); assert(amount.text=="210")
for _,b in ipairs(elements) do
 if b.parent==amount.parent and b.text=="-" then b:OnClick(); assert(amount.text=="209") end
 if b.parent==amount.parent and b.text=="+" then b:OnClick(); assert(amount.text=="210") end
end
click("Max"); assert(amount.text=="500")
for _,bad in ipairs({"0","-1","12.2","501","1e1",""}) do
 amount:SetText(bad); click("Accept"); assert(root.qty==500 and amount.parent.parent.visible)
end
click("Cancel"); assert(root.qty==500 and not slots[7].visible)
stamp=stamp+10; part(1,"Take Order",200)
local a=slots[7].order
assert(a.root==root.id and a.id~=root.id and root.qty==300 and a.qty==200 and a.posted==root.posted)
stamp=stamp+15; part(7,"Mark as Ready",80)
local ready=slots[13].order
assert(ready.qty==80 and a.qty==120 and ready.accepted==a.accepted and ready.id~=a.id)
stamp=stamp+5; part(7,"Release Order",20)
assert(root.qty==320 and a.qty==100 and a.accepted==ready.accepted)
part(13,"Back to Work",30)
assert(slots[7].order.qty==130 and #slots[7].order.parts==2 and slots[7].phase.text=="00:00:20" and ready.qty==50)
part(13,"Confirm Receipt",25)
assert(ready.qty==25)
local total,ids=0,{}
for _,o in ipairs(CraftsmensTerraceDB.localBoards.me.orders) do
 if o.root==root.id then
 assert(not ids[o.id] and o.qty>0 and o.posted==root.posted)
 ids[o.id]=true; total=total+o.qty
 end
end
assert(total==500)
click("+ New Order"); fields[1]:SetText("Silk Cloth"); fields[2]:SetText("90")
for _,el in ipairs(elements) do if el.kind=="CheckButton" and el~=mine then el:SetChecked(false) end end
click("Create Order"); action(1,"Take Order")
assert(slots[7].order.qty==90 and slots[7].order.partial==false)
""")
store=w.globals().CraftsmensTerraceDB.localBoards.me
plain=snapshot(store)
z=run('return 0','return true',True,False,dict(localBoards={"me":plain}))
z.execute(ui.replace('stamp=100000','stamp=100500'))
z.execute("""
assert(slots[1].order.qty==320 and slots[13].order.qty==25 and slots[7].order.qty==90)
local previous=CraftsmensTerraceDB.localBoards.me.partSerial
slots[1]:OnMouseUp('LeftButton')
for _,e in ipairs(elements) do if e.kind=="Slider" then lastSlider=e end end
lastSlider:SetValue(10); buttons["Take Order"]:OnClick()
assert(slots[1].order.qty==310 and slots[7].order.qty==140 and CraftsmensTerraceDB.localBoards.me.partSerial==previous+1)
""")
print("Split, return, rework, partial archive, validation, opt-out and reload passed")
w.execute("""
local checks={}
for _,e in ipairs(elements) do if e.kind=="CheckButton" then table.insert(checks,e) end end
local grouping,merge=checks[1],checks[4]
local data=CraftsmensTerraceDB.localBoards.me
function create(n,msg,stack)
 click("+ New Order"); fields[1]:SetText("Copper Bar"); fields[2]:SetText(tostring(n)); fields[3]:SetText(msg or "")
 if stack==false then merge:SetChecked(false) end
 fields[2]:OnTextChanged(true)
 click("Create Order")
end
create(20)
local base=slots[1].order
base.kind=3 -- legacy service orders must still merge
local len=#data.orders
stamp=stamp+20; create(10)
assert(base.qty==30 and slots[1].order==base and #data.orders==len and base.posted==stamp-20)
part(1,"Take Order",20)
local work=slots[7].order
stamp=stamp+19
create(5)
assert(work.qty==20 and base.qty==15)
part(1,"Take Order",15)
assert(slots[7].order.qty==35 and #slots[7].order.parts==2 and slots[7].phase.text=="00:00:19")
stamp=stamp+10; create(10)
local newer=slots[1].order
assert(newer.posted==stamp and newer.root~=base.root and newer.qty==10)
create(2,"Different")
assert(newer.qty==12 and slots[1].scroll.visible)
create(3,"",false)
assert(slots[1].order.qty==3 and not slots[1].scroll.visible and slots[2].order==newer)
grouping:SetChecked(true); grouping:OnClick()
assert(slots[1].order.qty==3 and slots[2].order==newer)
assert(slots[7].order.qty==35 and slots[7].order.parts and not slots[7].order.members)
local tip={}
function GameTooltip:AddDoubleLine(label,value) tip[label]=value end
slots[7]:OnEnter()
assert(tip["Total requested  #"..base.root]=="35" and tip["In Progress qty"]=="35" and slots[7].glow.visible)
assert(tip["#"..work.id.."  ×20"]=="00:00:29")
slots[7]:OnLeave()
grouping:SetChecked(false); grouping:OnClick()
assert(slots[1].order.qty==3 and slots[7].order.parts[1]==work and work.qty==20)
part(7,"Mark as Ready",25)
assert(work.stage==3 and work.qty==20 and base.qty==10 and base.stage==2)
assert(slots[7].order==base and slots[7].phase.text=="00:00:10")
assert(slots[13].order.qty==25 and slots[13].order.parts[1]==work)
stamp=stamp+6
part(13,"Confirm Receipt",22)
assert(work.stage==5 and slots[13].order.qty==3 and slots[13].phase.text=="00:00:06")
assert(slots[7].order.qty==10)
create(9999,"Limit"); create(1,"Limit"); assert(newer.qty==13 and slots[1].order.qty==9999)
""")
print("Merge, new root, opt-out, limits, grouping and stats passed")
w.execute("""
function potions(n,text)
 click("+ New Order"); fields[1]:SetText("Healing Potion")
 fields[2]:SetText(tostring(n)); fields[3]:SetText(text); click("Create Order")
end
local data=CraftsmensTerraceDB.localBoards.me
potions(110,"Raid")
local root=slots[1].order
stamp=stamp+60; potions(17,"Alts")
assert(slots[1].order==root and root.qty==127 and root.posted==stamp-60)
local list=data.comments[root.root]
assert(#list==2 and list[1].qty==110 and list[2].qty==17 and list[2].at==stamp)
potions(3,"  Alts "); potions(1,"  ")
assert(#list==2 and list[2].qty==20 and root.qty==131)
slots[1]:OnMouseUp("LeftButton")
assert(buttons[">"].visible)
click(">"); click("Edit"); assert(fields[3].text=="Alts")
fields[3]:SetText("Alt raid"); click("Save")
assert(list[1].text=="Raid" and list[2].text=="Alt raid" and list[2].qty==20)
part(1,"Take Order",30)
assert(slots[7].scroll.visible and slots[1].scroll.visible)
part(7,"Release Order",30)
assert(root.qty==131 and #list==2 and list[1].qty==110)
""")
reload_state=snapshot(w.globals().CraftsmensTerraceDB.localBoards.me)
check=run("return 0","return true",True,False,dict(localBoards={"me":reload_state}))
check.execute(ui+"""
local list=CraftsmensTerraceDB.localBoards.me.comments[slots[1].order.root]
assert(slots[1].scroll.visible and #list==2 and list[2].text=="Alt raid" and list[2].qty==20)
""")
print("Comment history, paging, editing, split, release and reload passed")
# Verify multi-customer demo groups, collapse and independent persistence.
demo=run("return 0","return true",True,False)
demo.execute(ui)
demo.execute("""
buttons["Show Samples"]:OnClick()
for _,el in ipairs(elements) do
 if el.kind=="CheckButton" and el.parent==board then
  group=el
  break
 end
end
group:SetChecked(true); group:OnClick()
local h=slots[2].order
assert(h.qty==50 and h.count==2 and #h.members==2)
slots[2]:OnMouseUp("LeftButton")
assert(slots[3].order.qty==30 and slots[4].order.qty==20)
slots[2]:OnMouseUp("LeftButton")
assert(slots[2].order.qty==50 and #CraftsmensTerraceDB.localBoards.me.orders==0)
""")
print("Multi-customer sample groups passed")

officers=run("return 0","return true",True,False)
officers.execute("""
officer=false; leader=false; inGuild=true
function IsInGuild() return inGuild end
function GetGuildInfo() return "A" end
C_GuildInfo={IsGuildOfficer=function() return officer end,IsGuildLeader=function() return leader end}
GuildMicroButton={GetNormalTexture=function() return {
    GetTexture=function() return 765432 end,
    GetTexCoord=function() return .2,.3,.2,.7,.6,.3,.6,.7 end
} end}
"""+ui.replace("cmd('')", """
function api:SetSize(w,h) self.w,self.h=w,h end
function api:SetColorTexture(r,g,b,a) self.color={r,g,b,a} end
cmd('')
""")+"""
local data=CraftsmensTerraceDB.localBoards.me
local check=CraftsmensTerraceGuildOrder
local fields={}
for _,e in ipairs(elements) do
    if e.kind=="EditBox" and (e.OnReceiveDrag or not e.OnEnterPressed) then table.insert(fields,e) end
end
local function start(n)
    buttons["+ New Order"]:OnClick()
    fields[1]:SetText("Healing Potion"); fields[2]:SetText(tostring(n))
end
start(20); assert(not check.visible)
check:SetChecked(true); buttons["Create Order"]:OnClick(); assert(#data.orders==0)
buttons.Close:OnClick()
officer=true
start(12); assert(check.visible and not check.checked)
check:SetChecked(true); officer=false; stamp=stamp+1; board:OnUpdate()
assert(not check.visible); buttons["Create Order"]:OnClick(); assert(#data.orders==0)
buttons.Close:OnClick()
officer=true
local function create(n,guild)
    start(n); assert(not check.checked)
    check:SetChecked(guild); check:OnClick(); buttons["Create Order"]:OnClick()
end
create(12,true); create(3,false); create(6,true)
assert(#data.orders==2 and slots[1].order.guild and slots[1].order.qty==18 and slots[2].order.qty==3)
local function flagged(i) return slots[i].flag and slots[i].flag.visible end
assert(flagged(1) and not flagged(2) and slots[1].edge.color[2]==.73)
assert(slots[1].flag.scale==.8)
local art,glows,up,down,spread=0,0,false,false,0
for _,t in ipairs(elements) do
    if t.parent==slots[1].flag then
        if t.layer=="BACKGROUND" then
            assert(t.blend=="ADD" and t.color[1]>t.color[2] and t.color[4]<.25)
            glows=glows+1
            spread=math.max(spread,t.h)
            up=up or (t.angle>0 and t.angle<1)
            down=down or t.angle<0
        elseif t.layer=="ARTWORK" then
            assert(t.texture==765432 and #t.uv==8 and not t.tint)
            assert(t.uv[1]>=.2 and t.uv[7]<=.6 and t.uv[2]>=.3 and t.uv[8]<=.7)
            art=art+1
        end
    end
end
assert(art>1 and glows>0 and up and down and spread>=15)
GuildMicroButton=nil
local function act(i,key) slots[i]:OnMouseUp("LeftButton"); buttons[key]:OnClick() end
act(1,"Take Order"); act(1,"Take Order")
assert(not flagged(1) and flagged(7) and not flagged(8))
local purple,gold=0,0
for _,t in ipairs(elements) do
    if t.parent==slots[7].flag and t.layer=="BORDER" then
        assert(t.color[4]==1)
        if t.color[3]>t.color[1] then purple=purple+1 else gold=gold+1 end
    end
end
assert(purple>1 and gold>0)
act(7,"Mark as Ready"); act(7,"Mark as Ready")
assert(not flagged(7) and flagged(13) and not flagged(14))
act(13,"Duplicate"); assert(not check.checked); buttons.Close:OnClick()
officer=false; leader=true; start(1); assert(check.visible); buttons.Close:OnClick()
inGuild=false; start(1); assert(not check.visible); buttons.Close:OnClick()
inGuild=true; leader=false; C_GuildInfo={}; start(1); assert(not check.visible)
""")
print("Guild permissions, demotion, isolated merge, gold priority and flag across columns passed")

# Existing 0.2.2c records arrive newest first. Rebuild after /reload without
# serializing the temporary card. Different terms and identities stay separate.
def work_board(records, grouped=False, serial=3):
    state = dict(serial=4, partSerial=serial, orders=records, grouped=grouped)
    vm = run("return 0", "return true", True, False, dict(localBoards={"me": state}))
    vm.execute(ui)
    vm.execute("""
    function move(slot,label,n)
        slots[slot]:OnMouseUp("LeftButton")
        local slider
        for _,e in ipairs(elements) do if e.kind=="Slider" then slider=e end end
        slider:SetValue(n)
        buttons[label]:OnClick()
    end
    """)
    return vm

oldest = dict(id="L0004-P2", root="L0004", stage=2, qty=20, kind=1, item="Healing Potion",
              customer="Sarinn", crafter="Sarinn", posted=99000, accepted=99937)
latest = dict(oldest, id="L0004-P3", qty=15, accepted=99956)
priority=work_board([latest,dict(oldest,guild=True),dict(oldest,guild=True,customer="Uther",root="L0005",id="L0005")],True)
priority.execute("""
assert(slots[7].order.members and slots[7].flag.visible and slots[7].order.qty==40)
assert(slots[8].order.qty==15 and not slots[8].flag)
""")
legacy_notes=work_board([dict(latest,note="COD"),dict(oldest,note="COD")])
legacy_notes.execute("""
local data=CraftsmensTerraceDB.localBoards.me
assert(data.comments.L0004[1].qty==35 and #data.comments.L0004==1 and not data.orders[1].note)
assert(slots[7].scroll.visible and slots[7].order.qty==35)
""")
for change in (dict(crafter="Jaina"), dict(root="L0005"), dict(customer="Uther"),
               dict(item="Mana Potion"), dict(partial=False)):
    case = work_board([dict(latest, **change), oldest])
    case.execute("assert(slots[7].order.qty==15 and slots[8].order.qty==20)")

fifo = work_board([dict(latest,kind=2), oldest], True)
fifo.execute("""
assert(slots[7].qty.text=="35" and not slots[8].visible)
assert(slots[7].phase.text=="00:01:03")
move(7,"Mark as Ready",25)
assert(slots[7].qty.text=="10" and slots[7].phase.text=="00:00:44")
assert(slots[13].qty.text=="25" and slots[13].order.parts[1].id=="L0004-P2")
""")
stored = fifo.globals().CraftsmensTerraceDB.localBoards.me
records = [dict(row) for row in stored.orders.values()]
assert len(records)==3 and all("parts" not in row for row in records)
restored = work_board(records, False, stored.partSerial)
restored.execute("""
assert(slots[13].qty.text=="25" and slots[7].qty.text=="10")
stamp=stamp+10
move(13,"Back to Work",22)
assert(slots[13].order.qty==3 and slots[7].order.qty==32)
assert(slots[7].phase.text=="00:01:13")
move(7,"Release Order",25)
assert(slots[1].order.qty==25 and slots[7].order.qty==7)
assert(slots[7].phase.text=="00:00:54" and slots[13].order.qty==3)
""")
mixed = work_board([latest, oldest, dict(latest, id="L0005",root="L0005",customer="Uther")],True)
mixed.execute("""
assert(slots[7].order.count==2 and slots[7].order.qty==50)
slots[7]:OnMouseUp("LeftButton")
assert(slots[8].order.qty==35 and slots[9].order.qty==15)
local group
for _,e in ipairs(elements) do
    if e.kind=="CheckButton" and e.parent==board and e.px==174 then group=e end
end
assert(group)
local owned
function GameTooltip:SetOwner(owner) owned=owner end
function GameTooltip:IsOwned(owner) return owned==owner end
slots[7]:OnEnter()
assert(GameTooltip.text:find("50",1,true))
group:SetChecked(false); group:OnClick()
assert(not slots[7].order.members)
assert(GameTooltip:IsOwned(slots[7]) and GameTooltip.text:find(tostring(slots[7].order.qty),1,true))
assert(slots[7].glow.visible)
""")
print("FIFO by active stage, reload, release, identity and nested grouping passed")
# Separate clients with independent clocks, frame trees and SavedVariables.
def guild_client(player, saved=None, closed=False, realm='Forever', server='123', elapsed=0, setup=""):
    vm=run("return 0","return true",True,False,saved)
    g=vm.globals()
    g.player,g.realm,g.server=player,realm,server
    g.initialTime=elapsed
    if setup: vm.execute(setup)
    before,after=ui.split("cmd('')",1)
    vm.execute(before+"""
    function UnitName() return player end
    function UnitGUID() return "Player-"..server.."-"..player end
    guild="Terrace"
    function GetGuildInfo() return guild end
    function GetNormalizedRealmName() return realm end
    function GetRealmName() return realm end
    function IsInGuild() return guild~=nil end
    clock=initialTime; stamp=100000+math.floor(clock); out={}
    function GetTime() return clock end
    function step(dt) clock=clock+dt; stamp=math.floor(100000+clock); networkTick(nil,dt) end
    C_ChatInfo.SendAddonMessage=function(p,m,c)
        assert(#m<=250 and p=="CTerrace01" and c=="GUILD")
        if sendCode==0 then out[#out+1]=m end
        return sendCode
    end
    fire(nil,"PLAYER_LOGIN")
    function ledger() return CraftsmensTerraceDB.guildBoards["Forever/"..guild.."/"..UnitGUID()] end
    function openBoard()
        cmd('')
    """+after+"""
        fields={}
        for _,e in ipairs(elements) do
            if e.kind=="EditBox" and (e.OnReceiveDrag or not e.OnEnterPressed) then table.insert(fields,e) end
        end
    end
    function create(n,text)
        buttons["+ New Order"]:OnClick()
        fields[1]:SetText("Healing Potion")
        fields[2]:SetText(tostring(n))
        fields[3]:SetText(text or "")
        buttons["Create Order"]:OnClick()
    end
    function settle()
        for i=1,20 do clock=clock+.25; networkTick(nil,.25) end
    end
    function act(i,key,n)
        slots[i]:OnMouseUp("LeftButton")
        if n then fields[2]:SetText(tostring(n)) end
        buttons[key]:OnClick()
    end
    """)
    if not closed: g.openBoard()
    return vm

def pump(clients,ticks=32,drop=None):
    # The guild roster comes from each simulated player's own identity,
    # independently of the GUID inside any received packet.
    for vm in clients:
        g=vm.globals()
        if g.GetGuildRosterInfo is None or g.simRoster is not None:
            g.simRoster=vm.table_from([(other.globals().player+"-Forever",other.globals().UnitGUID())
                                       for other in clients if other!=vm],recursive=True)
            vm.execute("""
            function GetNumGuildMembers() return #simRoster end
            function GetGuildRosterInfo(i)
                return simRoster[i][1],"Member",4,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,simRoster[i][2]
            end
            fire(nil,"GUILD_ROSTER_UPDATE")
            """)
    for _ in range(ticks):
        for vm in clients:
            g=vm.globals()
            g.step(.25)
            for msg in g.out.values():
                for other in clients:
                    if not drop or not drop(g.player,other.globals().player,msg):
                        deliver(other.globals(),msg,g.player)
            g.out=vm.table()

# Local UI names must never replace the title in the guild ledger.
uallf_mock="""
C_AddOns={IsAddOnLoaded=function(n) return n=="UALLF" end,
 GetAddOnMetadata=function() return "1.0" end}
"""
ua=guild_client("Sarinn",dict(uaCache=dict(key="enUS/old",items={929:"Old"},spells={}),
    catalog=dict(enUS=dict(i929=dict(id=929,title="Healing Potion",icon=123,orderable=True)))),setup=uallf_mock)
ua.execute("""
local db=CraftsmensTerraceDB
assert(db.uaCache.key=="enUS/1.0" and not db.uaCache.items[929])
C_Item={GetItemInfo=function(id) if id==929 then return itemInfo("Healing Potion",929,123) end end}
ItemRefTooltipTextLeft1={GetText=api.GetText,SetText=api.SetText}
ItemRefTooltip=CreateFrame("GameTooltip")
function ItemRefTooltip:SetOwner() end
function ItemRefTooltip:ClearLines() end
function ItemRefTooltip:SetItemByID(id)
 self.id=id
 ItemRefTooltipTextLeft1:SetText("Зілля Зцілення")
end
function ItemRefTooltip:GetItem() return "Healing Potion","item:"..self.id end
step(3)
assert(not ItemRefTooltip.id)
ItemRefTooltip:Hide()
step(.5)
assert(db.uaCache.items[929]=="Зілля Зцілення")
buttons["+ Замовлення"]:OnClick()
for _,s in ipairs({"Healing","ЗІЛЛЯ"}) do
 fields[1]:SetText(s); fields[1]:OnTextChanged(true)
 local found
 for _,e in ipairs(elements) do
  if e.entry and e.entry.id==929 and e.label and e:IsShown() then
   assert(e.label.text=="Зілля Зцілення")
   e:OnClick(); found=true; break
  end
 end
 assert(found,s)
end
buttons["Замовити"]:OnClick()
assert(slots[1].order.item=="Healing Potion" and slots[1].name.text=="Зілля Зцілення")
board.sideTabs.Settings:OnClick()
buttons["Автоматично"]:OnClick()
assert(db.language=="enUS")
""")
english=guild_client("Sarinn",snapshot(ua.globals().CraftsmensTerraceDB),setup=uallf_mock)
english.execute('assert(buttons["+ New Order"] and slots[1].name.text=="Healing Potion")')
ru=guild_client("Sarinn",setup='function GetLocale() return "ruRU" end')
ru.execute('assert(buttons["+ Заказ"])')
print("UALLF queue, cache invalidation, bilingual search, order identity and language overrides passed")

# Restore a board before its local catalog is available. A failed translation
# should get one delayed retry, even when repeated redraws occur.
saved_ua=snapshot(ua.globals().CraftsmensTerraceDB)
saved_ua.pop("language")
saved_ua.pop("uaCache")
saved_ua.pop("catalog")
for translated in (True,False):
    retry_client=guild_client("Sarinn",saved_ua,setup=uallf_mock)
    retry_client.globals().translated=translated
    retry_client.execute("""
    probes=0
    C_Item={GetItemInfo=function(id) if id==929 then return itemInfo("Healing Potion",929,123) end end}
    ItemRefTooltipTextLeft1={GetText=api.GetText,SetText=api.SetText}
    ItemRefTooltip=CreateFrame("GameTooltip")
    function ItemRefTooltip:SetOwner() end
    function ItemRefTooltip:ClearLines() end
    function ItemRefTooltip:SetItemByID(id)
        assert(id==929)
        probes=probes+1
        ItemRefTooltipTextLeft1:SetText(probes>1 and translated and "Зілля Зцілення" or "Healing Potion")
    end
    function ItemRefTooltip:GetItem() return "Healing Potion","item:929" end
    ItemRefTooltip:Hide()
    step(3)
    assert(probes==1)
    for i=1,29 do step(1); board:OnUpdate() end
    assert(probes==1)
    InCombatLockdown=function() return true end
    step(2); assert(probes==1)
    InCombatLockdown=nil
    step(1); step(1); board:OnUpdate()
    assert(slots[1].name.text==(translated and "Зілля Зцілення" or "Healing Potion"))
    assert(slots[1].order.item=="Healing Potion")
    step(60); board:OnUpdate(); step(60)
    assert(probes==2)
    cmd("ua status")
    """)
print("Restored board UALLF retry, combat pause, repaint and bounded misses passed")

fresh=guild_client("Sarinn",dict(catalog=dict(enUS=dict(
    i929=dict(id=929,title="Healing Potion",icon=123,orderable=True)))),setup=uallf_mock)
fresh.execute("""
C_Item={GetItemInfo=function(id) if id==929 then return itemInfo("Healing Potion",929,123) end end}
ItemRefTooltipTextLeft1={GetText=api.GetText,SetText=api.SetText}
ItemRefTooltip=CreateFrame("GameTooltip")
function ItemRefTooltip:SetOwner() end
function ItemRefTooltip:ClearLines() end
function ItemRefTooltip:SetItemByID(id)
    ItemRefTooltipTextLeft1:SetText(available and "Зілля Зцілення" or "Healing Potion")
end
function ItemRefTooltip:GetItem() return "Healing Potion","item:929" end
ItemRefTooltip:Hide()
step(3)
assert(not CraftsmensTerraceDB.uaCache.items[929])
available=true
buttons["+ Замовлення"]:OnClick()
fields[1]:SetText("Healing Potion")
buttons["Замовити"]:OnClick()
step(.5); step(1); board:OnUpdate()
assert(slots[1].name.text=="Зілля Зцілення")
""")
print("New board entry rescans a previous catalog miss immediately")
fresh.execute("""
local scans=0
C_Container={GetContainerNumSlots=function() scans=scans+1; return 0 end,
             GetContainerItemLink=function() end}
buttons["+ Замовлення"]:OnClick()
local initial=scans
assert(initial>0)
local function lookup(s)
    fields[1]:SetText(s); fields[1]:OnTextChanged(true)
    for _,e in ipairs(elements) do
        if e.entry and e.entry.id==929 and e.label and e:IsShown() and e.parent:IsShown() then return true end
    end
end
assert(lookup("ЗІЛЛЯ"))
function ItemRefTooltip:SetItemByID(id) ItemRefTooltipTextLeft1:SetText("Настій") end
cmd("ua 929")
assert(lookup("настій") and not lookup("ЗІЛЛЯ") and lookup("healing"))
assert(scans==initial)
local e=CraftsmensTerraceDB.catalog.enUS.i929
assert(not e.folded and not e.translated and not e.alias)
""")
idle_guard=guild_client("Guard")
idle_guard.execute("""
settle(); out={}
local checks=0
function GetGuildInfo() checks=checks+1; return guild end
for i=1,100 do step(.1) end
assert(checks>0 and checks<=11)
create(1)
guild="Other"
step(.1)
assert(#out==0 and #ledger().orders==0)
""")
print("Search alias changes without bag rescans, idle polling and pre-send guild guard passed")

# Receive a newly posted English order without an entry in the Russian catalog.
poster=guild_client("Poster",dict(catalog=dict(enUS=dict(
    i929=dict(id=929,title="Healing Potion",icon=123,orderable=True)))))
ru_setup="""
function GetLocale() return "ruRU" end
C_Item={GetItemInfo=function(id)
    if id==929 and loaded then return itemInfo("Лечебное зелье",929,123) end
end}
"""
reader=guild_client("Reader",setup=ru_setup+"loaded=true")
late_ru=guild_client("Later",setup=ru_setup)
poster.execute("create(5)")
pump([poster,reader,late_ru])
reader.execute("""
assert(slots[1].order.itemID==929 and slots[1].order.item=="Healing Potion")
assert(slots[1].name.text=="Лечебное зелье",slots[1].name.text)
""")
late_ru.execute("""
assert(slots[1].name.text=="Healing Potion")
loaded=true
fire(nil,"GET_ITEM_INFO_RECEIVED",929,true)
step(1); board:OnUpdate()
assert(slots[1].name.text=="Лечебное зелье")
assert(slots[1].order.item=="Healing Potion")
""")
restored_ru=guild_client("Reader",snapshot(reader.globals().CraftsmensTerraceDB),setup=ru_setup+"loaded=true")
restored_ru.execute('assert(slots[1].name.text=="Лечебное зелье")')
print("New and restored cross-locale guild orders, immediate and delayed client names passed")

chief=guild_client("Chief")
reader=guild_client("Reader")
chief.execute("""
function IsGuildOfficer() return true end
buttons["+ New Order"]:OnClick()
fields[1]:SetText("Healing Potion")
fields[2]:SetText("30")
CraftsmensTerraceGuildOrder:SetChecked(true)
buttons["Create Order"]:OnClick()
assert(slots[1].flag.visible)
""")
roster_ui="""
rank=2
swap=false
function GetNumGuildMembers() return twins and 2 or 1 end
function GetGuildRosterInfo(i)
    local name=i==1 and "Chief-Forever" or "Chief-Other"
    local id=(i==1)~=swap and "Player-123-Chief" or "Player-456-Chief"
    return name,"Custom",rank,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,id
end
C_GuildInfo={GuildControlGetRankFlags=function(i) return {[4]=i==3 and speak==true} end}
function checkRank(expected)
    fire(nil,"GUILD_ROSTER_UPDATE")
    board:OnUpdate()
    assert(slots[1].order.guild and slots[1].order.qty==30)
    assert((slots[1].flag and slots[1].flag.visible or false)==expected)
end
"""
pump([chief,reader])
reader.execute("simRoster=nil; "+roster_ui+"""
checkRank(false)
speak=true checkRank(true)
twins=true checkRank(true)
swap=true checkRank(false)
swap=false
twins=false rank=3 checkRank(false)
rank=0 checkRank(true)
C_GuildInfo={} rank=2 checkRank(false)
""")
late=guild_client("Late")
late.execute(roster_ui+"speak=true")
pump([reader,late],100)
late.execute("checkRank(false)")
pump([chief,late],400)
late.execute("checkRank(true)")
short_reader=guild_client("Short")
short_reader.globals().step(chief.globals().clock)
short_reader.execute(roster_ui+"speak=true twins=true")
def short_sender(src,dst,msg):
    if src=="Chief" and dst=="Short":
        short_reader.globals().fire(None,"CHAT_MSG_ADDON","CTerrace01",msg,"GUILD",src)
        return True
    return False
pump([chief,short_reader],400,short_sender)
short_reader.execute('assert(#ledger().orders==0); twins=false; fire(nil,"GUILD_ROSTER_UPDATE"); cmd("sync")')
pump([chief,short_reader],100,short_sender)
short_reader.execute("checkRank(true)")
print("Guild priority follows roster rights, name ambiguity, relay and live confirmation")

notice_ui="""
notices={}; sounds=0
function print(s) notices[#notices+1]=s end
function PlaySound(id,channel) assert(id and channel=="SFX"); sounds=sounds+1 end
function countNotice(fragment)
    local n=0
    for _,s in ipairs(notices) do if s:find(fragment,1,true) then n=n+1 end end
    return n
end
function chooseOption(label,on)
    for _,c in ipairs(elements) do
        if c.kind=="CheckButton" and c.caption and c.caption.text==label then
            assert(c.enabled~=false,label)
            c:SetChecked(on); c:OnClick(); return
        end
    end
    error(label)
end
"""
poster,artisan,third=[guild_client(s) for s in ("Poster","Artisan","Third")]
for vm in (poster,artisan,third): vm.execute(notice_ui)
poster.execute(minimap_ui+"""
local tabs=board.sideTabs
tabs.Catalog:OnClick(); tabs.Settings:OnClick()
assert(tabs.Settings.gold.visible and not tabs.Catalog.gold.visible)
chooseOption("Sound effect",true)
buttons["Test Notification"]:OnClick()
assert(sounds==1 and mini.alert.visible and countNotice("Test notification")==1)
tabs.Orders:OnClick(); assert(not mini.alert.visible)
create(12); cmd("")
""")
artisan.execute("""
board.sideTabs.Settings:OnClick(); chooseOption("Matching Orders",true)
board.sideTabs.Orders:OnClick()
""")
party=[poster,artisan,third]
pump(party)
artisan.execute('assert(countNotice("requested")==0); act(1,"Take Order",5)')
pump(party)
poster.execute("""
assert(countNotice("Artisan took Healing Potion ×5")==1 and sounds==2 and mini.alert.visible)
cmd(""); assert(not mini.alert.visible); create(3)
""")
pump(party)
artisan.execute('assert(countNotice("Poster added Healing Potion ×3")==1 and countNotice("Open: 10")==1)')
third.execute('create(4)')
pump(party)
artisan.execute('assert(countNotice("Third requested Healing Potion ×4")==1); act(7,"Release Order",2)')
pump(party)
poster.execute('assert(countNotice("Artisan released Healing Potion ×2")==1)')
artisan.execute('act(7,"Mark as Ready",3)')
pump(party)
poster.execute('assert(countNotice("Artisan marked ready: Healing Potion ×3")==1 and sounds==4)')
third.execute('assert(countNotice("Artisan")==0 and countNotice("requested")==0)')
print("Settings, test sound, closed board glow, partial claims, top-ups and matching orders passed")

saved_alerts=snapshot(poster.globals().CraftsmensTerraceDB)
awake=guild_client("Poster",saved_alerts)
awake.execute(notice_ui+"""
assert(CraftsmensTerraceDB.notifications[UnitGUID()].sound)
cmd("sync")
""")
pump([awake,artisan,third],76)
awake.execute('assert(countNotice("Artisan")==0 and sounds==0)')
alt=guild_client("Alt",saved_alerts)
alt.execute(notice_ui+"""
board.sideTabs.Settings:OnClick()
assert(not CraftsmensTerraceDB.notifications[UnitGUID()].sound)
chooseOption("A crafter takes my order",false)
board.sideTabs.Orders:OnClick()
""")
pump([alt,artisan],90)
alt.execute('assert(countNotice("Artisan")==0 and #ledger().orders>0)')
print("Silent replay, relay catch-up and separate character preferences passed")

quiet,helper=guild_client("Quiet"),guild_client("Helper")
quiet.execute(notice_ui+"""
board.sideTabs.Settings:OnClick()
chooseOption("A crafter takes my order",false)
board.sideTabs.Orders:OnClick()
create(8)
""")
pump([quiet,helper])
helper.execute('act(1,"Take Order",4)')
pump([quiet,helper])
quiet.execute('assert(slots[7].order.qty==4 and countNotice("Helper took")==0)')
helper.execute('out={}; act(7,"Mark as Ready",4); settle()')
quiet.execute('step(95)')
for m in helper.globals().out.values(): deliver(quiet.globals(),m,"Helper")
quiet.execute('assert(slots[13].order.qty==4 and countNotice("Helper marked ready")==0)')
print("Muted customer action and late direct event update the board silently passed")

# Exercise real settings and live B6 delivery, including partial work during combat.
customer,maker=[guild_client(s) for s in ("Raider","Maker")]
customer.execute(notice_ui+minimap_ui+"""
function UnitAffectingCombat(unit) assert(unit=="player"); return fighting end
function InCombatLockdown() return locked end
board.sideTabs.Settings:OnClick()
assert(not CraftsmensTerraceDB.notifications[UnitGUID()].banner)
chooseOption("Achievement-style banner",true)
chooseOption("Sound effect",true)
buttons["Test Notification"]:OnClick()
toast=CraftsmensTerraceBanner
assert(toast.visible and toast.item.text=="Healing Potion ×5" and sounds==1)
fire(nil,"PLAYER_REGEN_DISABLED")
assert(not toast.visible)
board.sideTabs.Orders:OnClick()
create(8); cmd("")
""")
pair=[customer,maker]
pump(pair)
maker.execute('act(1,"Take Order",5)')
pump(pair)
maker.execute('act(7,"Mark as Ready",5)')
pump(pair)
customer.execute("""
assert(sounds==1 and countNotice("Maker")==0 and not mini.alert.visible and not toast.visible)
fighting=true; fire(nil,"PLAYER_REGEN_ENABLED"); step(3)
assert(sounds==1 and not toast.visible)
fighting=false; locked=true; step(3)
assert(sounds==1 and not toast.visible)
locked=false; step(1); assert(not toast.visible)
step(1)
assert(toast.visible and toast.title.text=="Your order is ready" and toast.item.text=="Healing Potion ×5")
assert(sounds==2 and mini.alert.visible and countNotice("Maker")==1 and countNotice("took")==0)
step(6); assert(not toast.visible)
""")
maker.execute('act(1,"Take Order",3)')
pump(pair,12)
customer.execute("""
assert(toast.visible and toast.title.text=="Your order was taken" and toast.item.text=="Healing Potion ×3")
cmd(""); board.sideTabs.Settings:OnClick()
chooseOption("Achievement-style banner",false)
assert(not toast.visible)
chooseOption("Chat message",false); chooseOption("Sound effect",false)
chooseOption("Highlight the minimap button",false)
buttons["Test Notification"]:OnClick()
assert(not toast.visible and sounds==3 and countNotice("Test notification")==1 and not mini.alert.visible)
""")
print("Achievement banner, combat events, lockdown, outdated take, ready, partial and mute passed")

basket_ui="""
function myBasket()
    local _,b=next(CraftsmensTerraceDB.baskets)
    return b
end
function basketForm(q,n)
    fields[1]:SetText("Healing Potion")
    fields[2]:SetText(tostring(q))
    fields[3]:SetText(n)
    fields[4]:SetText("1")
end
function selectRow(i)
    for _,e in ipairs(elements) do
        if e.index==i and e.edit and e.visible then return e end
    end
    error("missing basket row")
end
function pickTemplate(key)
    for _,e in ipairs(elements) do
        if e.key==key and e.visible and e.OnClick then e:OnClick(); return end
    end
    error("missing template")
end
"""
cart=guild_client("Shopper")
cart.execute(basket_ui+"""
buttons["+ New Order"]:OnClick(); basketForm(5,"First")
buttons["Add to Basket"]:OnClick()
board.sideTabs.Basket:OnClick()
assert(board.basket.visible and #myBasket().rows==1 and #ledger().orders==0)
buttons["+ Add Item"]:OnClick(); basketForm(5,"Second")
buttons["Add Item"]:OnClick()
assert(#myBasket().rows==2)
board.basket.templateName:SetText("Raid")
buttons["Save Template"]:OnClick()
selectRow(1).edit:OnClick()
assert(fields[2].text=="5" and fields[3].text=="First" and fields[4].text=="1")
fields[2]:SetText("10"); buttons["Save Item"]:OnClick()
assert(myBasket().rows[1].qty==10 and myBasket().rows[1].reward==10000)
assert(myBasket().templates.Raid[1].qty==5)
selectRow(2).remove:OnClick()
assert(#myBasket().rows==1 and #ledger().orders==0)
""")
saved_cart=snapshot(cart.globals().CraftsmensTerraceDB)
cart=guild_client("Shopper",saved_cart)
observer=guild_client("CartReader")
cart.execute(basket_ui+"""
board.sideTabs.Basket:OnClick()
assert(#myBasket().rows==1 and myBasket().rows[1].qty==10)
pickTemplate("Raid")
buttons.Load:OnClick(); assert(#myBasket().rows==1)
buttons.Load:OnClick(); assert(#myBasket().rows==2)
buttons["Publish All"]:OnClick()
assert(#myBasket().rows==0 and #myBasket().templates.Raid==2 and #ledger().orders==1)
buttons["Publish All"]:OnClick()
assert(ledger().orders[1].qty==10)
""")
pump([cart,observer],60)
for vm in (cart,observer):
    vm.execute("""
    local o=ledger().orders[1]
    assert(#ledger().orders==1 and o.qty==10 and o.reward==20000)
    assert(#ledger().comments[o.root]==2)
    """)
print("Basket edits, reward, removal, template isolation, reload and B6 merged publication passed")
cart.execute("""
buttons.Load:OnClick()
buttons.Delete:OnClick(); buttons.Delete:OnClick(); assert(not myBasket().templates.Raid)
buttons["Clear Basket"]:OnClick(); buttons["Clear Basket"]:OnClick()
function IsGuildOfficer() return true end
for i=1,2 do
    buttons["+ Add Item"]:OnClick(); basketForm(5,"Draft")
    CraftsmensTerraceGuildOrder:SetChecked(i==2)
    buttons["Add Item"]:OnClick()
end
function IsGuildOfficer() return false end
buttons["Publish All"]:OnClick()
assert(#myBasket().rows==2 and #ledger().orders==1 and ledger().orders[1].qty==10)
guild="Other"; fire(nil,"PLAYER_GUILD_UPDATE"); cmd("")
local other=CraftsmensTerraceBoard2
other.sideTabs.Basket:OnClick()
assert(not buttons["Publish All"].enabled)
""")
print("Basket template deletion, permission loss, batch preflight and guild isolation passed")
bulk=guild_client("Bulk")
bulk.execute(basket_ui+"""
settle()
buttons["+ New Order"]:OnClick(); basketForm(1,"Batch")
buttons["Add to Basket"]:OnClick()
local rows=myBasket().rows
rows[1].merge=false
for i=2,76 do
    rows[i]={}
    for k,v in pairs(rows[1]) do rows[i][k]=v end
end
board.sideTabs.Basket:OnClick()
buttons["Publish first 75"]:OnClick()
assert(#ledger().orders==75 and #rows==1)
for i=1,180 do step(.25) end
buttons["Publish All"]:OnClick()
assert(#ledger().orders==76 and #rows==0)
""")
print("Large guild basket keeps unpublished drafts for the next batch passed")

customer=guild_client('Daelus',dict(localBoards={'Player-123-Daelus':dict(serial=1,orders=[fake])}))
worker=guild_client('Sarinn',closed=True)
rival=guild_client('Arthur')
clients=[customer,worker,rival]
pump(clients,8)
customer.execute('assert(#ledger().orders==0); create(30,string.rep("зілля ~ % ",11))')
pump(clients)
worker.execute('assert(not board and #ledger().orders==1); openBoard(); assert(slots[1].order.qty==30)')
for vm in clients:
    vm.execute('assert(ledger().comments[slots[1].order.root][1].text==string.rep("зілля ~ % ",11):sub(1,-2))')
customer.execute("cmd('')")
worker.execute('act(1,"Take Order",15)')
pump(clients)
for vm in clients:
    vm.execute('assert(slots[1].order.qty==15 and slots[7].order.qty==15 and slots[7].order.crafter=="Sarinn")')
worker.execute('act(7,"Mark as Ready",10)')
pump(clients)
customer.execute('cmd(""); assert(slots[13].order.qty==10); act(13,"Confirm Receipt",10)')
pump(clients)
for vm in clients:
    vm.execute('assert(not slots[13].visible and slots[7].order.qty==5)')
worker.execute('act(7,"Release Order",5)')
pump(clients)
for vm in clients: vm.execute('assert(slots[1].order.qty==20 and not slots[7].visible)')
customer.execute('create(7,"recovery")')
pump(clients,12,lambda src,dst,msg: dst=="Sarinn")
worker.execute('assert(slots[1].order.qty==20)')
pump(clients,310)
worker.execute('assert(slots[1].order.qty==27)')
saved=snapshot(worker.globals().CraftsmensTerraceDB)
customer.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()')
pump([customer,rival])
worker=guild_client("Sarinn",saved)
worker.execute('assert(slots[1].order.qty==27)')
pump([customer,worker],52)
worker.execute('assert(not slots[1].visible)')
customer.execute('create(5,"catch-up")')
pump([customer])
late=guild_client("Late",closed=True)
pump([customer,late],52)
late.execute('local active=0; for _,o in ipairs(ledger().orders) do if o.stage<=3 then active=active+1; assert(o.qty==5) end end; assert(active==1)')
late.execute('guild="Other"; fire(nil,"PLAYER_GUILD_UPDATE"); assert(#ledger().orders==0)')
print("Guild live orders: closed UI, split, receipt, release, packet loss, reload, cancel, join and guild change passed")

# Only one crafter can take the last batch, even with interleaved requests.
late.execute('guild="Terrace"; fire(nil,"PLAYER_GUILD_UPDATE"); openBoard()')
pump([customer,late,worker])
# Advance all clocks past the trust TTL without injecting a future event.
for vm in (worker,late,customer): vm.execute("clock=100000; stamp=200000")
for vm in [worker,late]: vm.execute('act(1,"Take Order",5); assert(buttons["Take Anyway"].parent.visible); buttons["Take Anyway"]:OnClick()')
pump([customer,late,worker])
for vm in [customer,late,worker]:
    vm.execute('assert(not slots[1].visible and slots[7].order.qty==5 and slots[7].order.crafter=="Late" and not slots[8].visible)')
print("Contested last batch passed")

# Forever may hide the realm, and guildmates can have different server IDs.
daelus=guild_client("Daelus",realm="",server="7041")
sarinn=guild_client("Sarinn",realm="",server="6942")
daelus.execute('create(20); assert(ledger() and ledger().orders[1].id:match("^Player%-7041"))')
pump([daelus,sarinn])
sarinn.execute('assert(slots[1].order.qty==20); act(1,"Take Order",10)')
pump([daelus,sarinn])
for vm in [daelus,sarinn]:
    vm.execute('assert(slots[1].order.qty==10 and slots[7].order.crafter=="Sarinn")')
other=guild_client("Other",realm="NamedRealm",server="8888",closed=True)
pump([daelus,other])
other.execute('assert(#ledger().orders==2)')
print("Forever empty and inconsistent realm names, different GUID servers and live orders passed")
# An old live board must survive the change of key. Never import local orders.
old_key="NamedRealm/Terrace/Player-8888-Other"
new_key="Forever/Terrace/Player-8888-Other"
saved=snapshot(other.globals().CraftsmensTerraceDB)
saved['guildBoards'][old_key]=saved['guildBoards'].pop(new_key)
restored=guild_client("Other",saved,realm="NamedRealm",server="8888",closed=True)
restored.execute('assert(#ledger().orders==2); guild=""; fire(nil,"PLAYER_GUILD_UPDATE"); fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("Waiting for guild name"))')
restored.execute('guild="Terrace"; step(4); fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("B6 = Guild key") and #ledger().orders==2)')
print("Legacy board migration, delayed guild name and diagnostics passed")

# A disconnected owner, two isolated crafters and a new peer with no history.
owner=guild_client("Daelus")
a=guild_client("Sarinn")
b=guild_client("Arthur")
owner.execute('create(100,"urgent")')
pump([owner,a,b])
a.execute('stamp=100100; act(1,"Take Order",70); assert(not buttons["Take Anyway"].parent.visible); settle(); act(7,"Mark as Ready",70)')
b.execute('stamp=100101; act(1,"Take Order",50); assert(not buttons["Take Anyway"].parent.visible); settle(); act(7,"Mark as Ready",50)')
pump([a])
pump([b])
pump([a,b],320)
def check_split(vm):
    vm.execute("""
    local quantities={}
    for _,o in ipairs(ledger().orders) do
        assert(o.stage==3)
        quantities[o.crafter]=(quantities[o.crafter] or 0)+o.qty
    end
    assert(quantities.Sarinn==70 and quantities.Arthur==30)
    """)
for vm in [a,b]: check_split(vm)
assert '30 of 50' in b.globals().log
observer=guild_client('Jaina',closed=True)
pump([b,observer],60)
check_split(observer)
observer=guild_client("Jaina",snapshot(observer.globals().CraftsmensTerraceDB),closed=True)
pump([observer,owner],60)
check_split(owner)
owner.execute('act(13,"Confirm Receipt"); act(13,"Confirm Receipt")')
pump([owner,observer])
a=guild_client('Sarinn',snapshot(a.globals().CraftsmensTerraceDB))
pump([observer,a],60)
a.execute('assert(not slots[1].visible and not slots[7].visible and not slots[13].visible)')
print("Offline 70+50 conflict, partial Ready, relay, reload and relayed receipt passed")

# A TAKE replayed twice cannot double-spend. READY may arrive before TAKE.
owner=guild_client("Daelus")
a=guild_client("Sarinn")
b=guild_client("Arthur")
owner.execute('create(30); act(1,"Edit"); fields[2]:SetText("40"); buttons["Save"]:OnClick()')
pump([owner,a,b])
a.execute('assert(slots[1].order.qty==40); act(1,"Take Order",15); settle(); act(7,"Mark as Ready",15)')
events=[]
pump([a,b],12,lambda src,dst,msg: dst=="Arthur" and src=="Sarinn" and not events.append(msg))
assert len(events)>=2
for msg in reversed(events):
    for _ in range(2): deliver(b.globals(),msg,"Sarinn")
b.execute('assert(slots[1].order.qty==25 and slots[13].order.qty==15)')
b.execute('act(13,"Confirm Receipt"); assert(slots[13].order.qty==15)')
a.execute('act(13,"Back to Work",15); act(7,"Release Order",15)')
pump([a,b])
for vm in [a,b]:
    vm.execute('assert(slots[1].order.qty==40 and not slots[7].visible and not slots[13].visible)')
print("Offline return, owner edit, reverse delivery, duplicates and receipt permissions passed")

# Import the old customer's split B2 board exactly once, never a cached copy.
root='Player-123-Daelus.10000.4'
row=dict(id=root,root=root,item='Healing Potion',itemID=929,qty=20,customer='Daelus',stage=1,posted=10000,rev=3)
legacy=dict(serial=4,orders=[row,dict(row,id=root+'-P1',qty=5,stage=2,crafter='Sarinn',accepted=10001)],
            versions={root:dict(owner='Daelus',active=True,rev=3)},comments={root:[dict(at=10000,qty=25,text='legacy')]})
def migrate(name):
    return guild_client(name,dict(guildBoards={'Forever/Terrace/Player-123-'+name:legacy}))
owner=migrate("Daelus")
a=migrate("Sarinn")
a.execute('assert(#ledger().orders==0)')
pump([owner,a])
a.execute('assert(#ledger().orders==2 and ledger().comments[slots[1].order.root][1].text=="legacy"); act(7,"Release Order",5)')
pump([owner,a])
owner=guild_client("Daelus",snapshot(owner.globals().CraftsmensTerraceDB))
owner.execute('assert(slots[1].order.qty==25 and #ledger().orders==1)')
print("B2 import from owner only, partial release and repeat login passed")

# Concurrent claims that fit should both stand. Numeric part IDs can change
# on replay, so each crafter must retain control of their own contribution.
owner,a,b=[guild_client(name) for name in ("Daelus","Sarinn","Arthur")]
owner.execute('create(30)')
pump([owner,a,b])
for vm in (a,b): vm.execute('act(1,"Take Order",15)')
pump([a,b])
for vm in (a,b):
    vm.execute('assert(not slots[1].visible and slots[7].order.qty==15 and slots[8].order.qty==15 and slots[7].order.crafter~=slots[8].order.crafter)')
print("Independent simultaneous claims within the available quantity passed")

# Missing history spans several repair pages, including edits and old comments.
owner=guild_client('Customer')
owner.execute('create(1,"first"); for i=1,52 do create(1,"more") end')
pump([owner],180)
a=guild_client("Worker")
pump([owner,a],220)
a.execute('assert(slots[1].order.qty==53 and ledger().comments[slots[1].order.root][2].qty==52)')
assert snapshot(a.globals().ledger().journal)==snapshot(owner.globals().ledger().journal)
print("Multi-page automatic recovery and merged comments passed")

peer=guild_client("Sarinn",closed=True)
g=peer.globals()
g.cmd('ping')
probe=next(m for m in g.out.values() if m.startswith("QP"))
deliver(g,"R"+probe[1:].replace("0.9.5b","0.3.0c"),"Daelus")
g.timer()
peer.execute('fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("Compatible: 0/1"))')
print("Old discovery peer does not imply compatible order protocol passed")

# Reward input, exact copper allocation, merging, UI round trips and replication.
owner=guild_client("Daelus")
worker=guild_client("Sarinn")
owner.execute("""
function priced(n,g,s,c)
    buttons["+ New Order"]:OnClick()
    fields[1]:SetText("Healing Potion")
    fields[2]:SetText(tostring(n))
    fields[4]:SetText(g); fields[5]:SetText(s); fields[6]:SetText(c)
    buttons["Create Order"]:OnClick()
end
priced(3,"1","100","0")
assert(#ledger().orders==0)
priced(3,"1","2","4")
assert(slots[1].order.reward==10204 and slots[1].coin.visible)
assert(slots[1].coin.text:gsub("|T.-|t","")=="1 2 4")
assert(slots[1].coin.text:find("GoldIcon") and slots[1].coin.text:find("SilverIcon") and slots[1].coin.text:find("CopperIcon"))
act(1,"Edit")
assert(fields[4].text=="1" and fields[5].text=="2" and fields[6].text=="4")
fields[6]:SetText("5"); buttons["Save"]:OnClick()
assert(slots[1].order.reward==10205)
""")
pump([owner,worker])
worker.execute("""
assert(slots[1].order.reward==10205)
act(1,"Take Order",1)
assert(slots[7].order.reward==3401 and slots[1].order.reward==6804)
act(1,"Take Order",1)
assert(not buttons["Take Anyway"].parent.visible)
assert(slots[7].order.reward==6803 and slots[1].order.reward==3402)
settle(); act(7,"Mark as Ready",1)
assert(slots[13].order.reward==3401 and slots[7].order.reward==3402)
act(7,"Release Order",1)
assert(slots[1].order.reward==6804)
""")
pump([owner,worker])
owner.execute('assert(slots[1].order.reward==6804); act(13,"Confirm Receipt",1)')
pump([owner,worker])
worker=guild_client("Sarinn",snapshot(worker.globals().CraftsmensTerraceDB))
worker.execute("""
local total=0
for _,o in ipairs(ledger().orders) do total=total+o.reward end
assert(total==10205 and slots[1].order.reward==6804)
""")
owner.execute("""
priced(1,"","34","2")
assert(slots[1].order.qty==3 and slots[1].order.reward==10206)
priced(1,"","34","3")
assert(slots[1].order.reward==3403 and slots[2].order.reward==10206)
""")
pump([owner,worker])
worker.execute('assert(slots[1].order.reward==3403 and slots[2].order.reward==10206)')
print("Rewards: validation, edit, split, FIFO, release, receipt, merge, relay and reload passed")

# An offline price edit invalidates a later claim made against the old price.
a,b=guild_client("Customer"),guild_client("Worker")
a.execute('create(5)')
pump([a,b])
a.execute('stamp=100100; act(1,"Edit"); fields[4]:SetText("2"); buttons["Save"]:OnClick()')
b.execute('stamp=100101; act(1,"Take Order",5); assert(not buttons["Take Anyway"].parent.visible)')
pump([a,b])
for vm in (a,b):
    vm.execute('assert(slots[1].order.reward==20000 and not slots[7].visible)')
b.execute('act(1,"Take Order",5)')
pump([a,b])
a.execute('assert(slots[7].order.reward==20000)')
print("Concurrent price change and renewed claim passed")

masked=run('return 7','return true',True)
masked.execute(ui+"""
function api:CreateMaskTexture() return self:CreateTexture(nil,'MASK') end
function api:AddMaskTexture(t) self.mask=t end
"""+minimap_ui+"""
local rings,maskedIcon,paper=0,false,0
for _,e in ipairs(elements) do
    if e.texture and e.texture:find('TrackingBorder') then
        assert(e.parent==mini); rings=rings+1
    end
    if e.texture and e.texture:find('QuestBG') then assert(e.uv[4]<=.60 and e.tint[4]>=.18); paper=paper+1 end
    if e.parent==mini and e.mask and e.mask.texture:find('PortraitAlphaMask') then maskedIcon=true end
end
assert(rings==1 and maskedIcon and paper>=6)
""")
print("Parchment layers, ring-free header and masked minimap button passed")

# Full-width price with a note, short copper-only price and reused slots.
owner.execute("""
local card=slots[1]
act(1,"Edit")
fields[3]:SetText("Deliver by mail")
fields[4]:SetText("999999"); fields[5]:SetText("99"); fields[6]:SetText("99")
buttons["Save"]:OnClick()
assert(card.scroll.visible and card.coin.visible)
assert(card.coin.text:gsub("|T.-|t","")=="999999 99 99")
assert(card.name.width+card.coin:GetStringWidth()<=169)
act(1,"Edit")
fields[4]:SetText(""); fields[5]:SetText(""); fields[6]:SetText("7")
buttons["Save"]:OnClick()
assert(card.coin.text:find("^7|T") and card.coin.text:find("CopperIcon") and not card.coin.text:find("GoldIcon"))
act(1,"Edit"); fields[6]:SetText(""); buttons["Save"]:OnClick()
assert(not card.coin.visible and card.name.width==169)
""")
print("Inline gold, silver, copper, comment spacing and unpriced card reuse passed")

long_name="Major Healing Potion with an exceptionally long item name"
long_card=work_board([dict(oldest,item=long_name,reward=9999999999,note="COD")])
long_card.execute("""
local card=slots[7]
assert(card.scroll.visible and card.coin.visible and card.name.text==card.order.item)
assert(card.name.width>0 and card.name.width+card.coin:GetStringWidth()<=169)
""")
group_price=work_board([dict(oldest,reward=10000),dict(latest,reward=505)])
group_price.execute('assert(slots[7].coin.text:gsub("|T.-|t","")=="1 5 5")')
print("Long item name and combined part prices passed")

# Legacy labels refer to outputs. A later scan must preserve all associations,
# including when the game has yet to return data for the reagent.
roles=run('return 0','return true',True,False,dict(catalog=dict(enUS=dict(
    i7076=dict(title='Essence of Earth',id=7076,orderable=True,profession='Alchemy')))))
roles.execute(ui+"""
local list=CraftsmensTerraceDB.catalog.enUS
assert(list.i7076.createdBy.Alchemy and not list.i7076.profession)
local ready=false
C_Item={GetItemInfo=function(id)
    if id==7078 and ready then return itemInfo("Essence of Fire",id,123) end
end}
local trade,output
C_TradeSkillUI={
    GetFilteredRecipeIDs=function() return {100} end,
    GetBaseProfessionInfo=function() return {professionName=trade} end,
    GetRecipeInfo=function() return {name="Recipe"} end,
    GetRecipeSchematic=function()
        return {outputItemID=output,reagentSlotSchematics={{reagents={{itemID=7078},{itemID=7076}}}}}
    end
}
function scan(label)
    trade=label
    fire(nil,"TRADE_SKILL_SHOW"); timer()
end
buttons["+ New Order"]:OnClick()
function lookupRow(name)
    for _,e in ipairs(elements) do
        if e.OnReceiveDrag then e:SetText(name); e:OnTextChanged(true); break end
    end
    for _,e in ipairs(elements) do if e.visible and e.entry and e.entry.title==name then return e.trade.text end end
end
assert(lookupRow("Essence of Earth")=="Alchemy")
scan("Engineering")
assert(lookupRow("Essence of Earth")=="Alchemy/Engineering")
scan("Blacksmithing"); scan("Engineering")
assert(not list.i7078)
ready=true; fire(nil,"GET_ITEM_INFO_RECEIVED",7078,true)
assert(list.i7078.usedBy.Engineering and list.i7078.usedBy.Blacksmithing)
assert(lookupRow("Essence of Fire")=="Blacksmithing/Engineering")
assert(lookupRow("Essence of Earth")=="Alchemy/Blacksmithing +1")
buttons["Create Order"]:OnClick()
assert(not list.i7076.createdBy["Blacksmithing +1"])
""")
roles2=run('return 0','return true',True,False,snapshot(roles.globals().CraftsmensTerraceDB))
roles2.execute("""
local e=CraftsmensTerraceDB.catalog.enUS.i7076
assert(e.usedBy.Engineering and e.usedBy.Blacksmithing and e.createdBy.Alchemy)
""")
print("Producer and consumer labels, multiple professions, delayed item data, migration and reload passed")

gather=run('return 0','return true',True,False,dict(catalog=dict(enUS={
    'i2772':dict(id=2772,title='Iron Ore',orderable=True,usedBy={'Blacksmithing':True}),
    'i3575':dict(id=3575,title='Iron Bar',orderable=True,createdBy={'Mining':True}),
    'i2447':dict(id=2447,title='Peacebloom',orderable=True,usedBy={'Alchemy':True}),
    'i8949':dict(id=8949,title='Elixir of Agility',orderable=True,createdBy={'Alchemy':True},usedBy={'Leatherworking':True,'Alchemy':True}),
    'i2318':dict(id=2318,title='Light Leather',orderable=True),
    'i6291':dict(id=6291,title='Raw Brilliant Smallfish',orderable=True)})))
gather.execute(ui+"""
buttons["+ New Order"]:OnClick()
local input
for _,e in ipairs(elements) do if e.OnReceiveDrag then input=e end end
local function verify(q,label)
    input:SetText(q); input:OnTextChanged(true)
    for _,row in ipairs(elements) do
        if row.visible and row.entry and row.entry.title==q then
            assert(row.trade.text==label)
            assert(row.gather==nil and row.icon.visible and row.label.width+row.trade:GetStringWidth()<=318)
            return
        end
    end
    error(q)
end
verify("Iron Ore","Mining/Blacksmithing")
verify("Iron Bar","Mining")
verify("Peacebloom","Herbalism/Alchemy")
verify("Elixir of Agility","Alchemy/Leatherworking")
verify("Light Leather","Skinning")
verify("Raw Brilliant Smallfish","Fishing")
""")
print("Gathering sources, recipe precedence, processed materials and row reuse passed")

owner=guild_client("Daelus")
worker=guild_client("Sarinn")
letter="Raid %20 ~ 50%\nДругий рядок\nFinal line"
owner.globals().letter=letter
worker.globals().letter=letter
owner.execute(r"""
local note=fields[3]
local scroll=note.parent
assert(note.multiline and scroll.child==note and scroll.h==46)
create(1,"bad|escape"); assert(#ledger().orders==0)
buttons.Close:OnClick()
create(1,"bad\tcontrol"); assert(#ledger().orders==0)
buttons.Close:OnClick()
create(1,letter:gsub("\n","\r\n"))
assert(ledger().comments[slots[1].order.root][1].text==letter)
""")
pump([owner,worker])
worker.execute("""
slots[1]:OnMouseUp("LeftButton")
local note=fields[3]
assert(note.text==letter)
note.parent:OnMouseWheel(-1)
assert(note.parent.scrollY==15)
buttons.Close:OnClick()
""")
owner.execute(r"""
act(1,"Edit")
local note=fields[3]
note:OnCursorChanged(0,-90,1,15)
assert(note.parent.scrollY==59)
note:SetText(letter.."\nEdited")
buttons.Save:OnClick()
""")
pump([owner,worker])
saved=snapshot(worker.globals().CraftsmensTerraceDB)
worker=guild_client("Sarinn",saved)
worker.globals().letter=letter
worker.execute(r"""
slots[1]:OnMouseUp("LeftButton")
assert(fields[3].text==letter.."\nEdited" and fields[3].parent.scrollY==0)
""")
print("Letter field, scroll, CRLF, control rejection, Unicode, edit, sync and reload passed")

layout=guild_client("Arthur")
layout.execute("""
buttons["+ New Order"]:OnClick()
local dialog=fields[1].parent
assert(dialog.w==490 and dialog.h==402)
local controls=dialog.supply.controls
assert(controls.visible and not controls.mode.enabled and controls.reason.text=="Select an item")
fields[1]:SetText("Iron Bar"); fields[1]:OnTextChanged(true)
assert(controls.visible and not controls.mode.enabled and controls.reason.text=="No recipe in guild catalog")
assert(dialog.h==402 and not dialog.supply.visible)
local function centered(label)
    local left,right=buttons[label],buttons.Close
    assert(left.px>=16 and math.abs(left.px-(dialog.w-right.px-right.w))<=1)
end
centered("Create Order")
local gold,silver,copper=fields[4],fields[5],fields[6]
local coinCount=0
for _,e in ipairs(elements) do
    if e.parent==gold or e.parent==silver or e.parent==copper then
        if e.texture and e.texture:find("MoneyFrame") then
            assert(e.w==14 and e.h==14)
            coinCount=coinCount+1
        end
    end
end
assert(coinCount==3)
local qty=fields[2]
local minus,plus=buttons["-"],buttons["+"]
assert(minus.py==plus.py and minus.w==plus.w)
assert(qty.px-5-minus.px-minus.w==plus.px-qty.px-qty.w)
assert((minus.px+plus.px+plus.w)/2==110)
for _,field in ipairs({gold,silver,copper}) do
    assert(field.w==36 and field.h==24)
    assert(field.align=="CENTER" and field.insets[1]==field.insets[2])
    assert(field.py==gold.py and field.py-fields[2].py<fields[2].h)
    assert(field.px>=210+12 and field.px+field.w+19<=468-12)
end
assert(math.abs((gold.px-210)-(468-copper.px-copper.w-19))<=1)
assert(silver.px-gold.px-gold.w==copper.px-silver.px-silver.w)
local focused
function api:SetFocus() focused=self end
local route={fields[2],gold,silver,copper,fields[3],fields[1]}
for i=1,#route-1 do route[i]:OnTabPressed(); assert(focused==route[i+1]) end
fields[1]:SetText("Healing Potion")
gold:SetText("999999"); silver:SetText("99"); copper:SetText("99")
gold:OnTextChanged(true)
local full
for _,el in ipairs(elements) do if el.text=="Total reward  (999999g)" then full=el end end
assert(full)
buttons["Create Order"]:OnClick()
assert(slots[1].order.reward==9999999999)
slots[1]:OnMouseUp("LeftButton")
centered("Take Order")
buttons.Edit:OnClick()
centered("Save")
assert(gold.text=="999999" and silver.text=="99" and copper.text=="99")
""")
print("Compact dialog, coin bounds and centering, tab order and full reward passed")

# A local copy survives logout. Live evidence must not survive it.
owner,worker,peer=[guild_client(n) for n in ("Daelus","Sarinn","Arthur")]
owner.execute("create(20)")
pump([owner,worker,peer])
def trust(vm,level):
    vm.execute('board:OnUpdate(); assert(slots[1].tag.text:find("'+level+'"),slots[1].tag.text)')
trust(worker,"Verified")
stale=snapshot(worker.globals().CraftsmensTerraceDB)
# The last two replicas can agree after the customer has gone away.
pump([worker,peer],400)
trust(worker,"Witnessed")
# A late joiner gets the order by repair. Witnessing cannot be delegated.
worker=guild_client("LateWitness")
worker.execute("clock=108; stamp=100108")
peer.execute('cmd("sync")')
pump([worker,peer],64)
trust(worker,"Replicated")
pump([worker],400)
trust(worker,"Unverified")
worker.execute("""
act(1,"Take Order",7)
local warning=buttons["Take Anyway"].parent
assert(warning.visible and slots[1].order.qty==20 and not slots[7].visible)
for _,e in ipairs(elements) do
    if e.parent==warning and e.text=="Cancel" then e:OnClick() end
end
assert(not warning.visible and slots[1].order.qty==20)
function GetCursorPosition() return 10,10 end
function api:GetEffectiveScale() return 1 end
function api:IsMouseOver() return self==slots[7].parent end
slots[1]:OnMouseDown(); slots[1]:OnDragStart(); slots[1]:OnDragStop()
buttons.Accept:OnClick()
assert(warning.visible and not slots[7].visible)
buttons["Take Anyway"]:OnClick()
assert(slots[7].order.qty==20 and not warning.visible)
""")
# Customer cancelled during a gap between sessions.
owner.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()')
pump([owner])
worker=guild_client("Sarinn",stale)
trust(worker,"Unverified")
worker.execute('act(1,"Take Order",6); assert(buttons["Take Anyway"].parent.visible)')
pump([worker,owner],80)
worker.execute('assert(not slots[1].visible and not buttons["Take Anyway"].parent.visible); buttons["Take Anyway"]:OnClick(); assert(not slots[7].visible)')
print("Verified, replicated, expiry, drag, cancel, reload and stale confirmation passed")

# Drop all V reports. A direct CREATE is enough, a forwarded CREATE is not.
owner,worker,other=[guild_client(n) for n in ("Daelus","Sarinn","Arthur")]
owner.execute("create(20)")
pump([owner,worker,other],32,lambda src,dst,msg: ":V~" in msg)
trust(worker,"Verified")
pump([worker,other],400)
trust(worker,"Witnessed")
other.execute('act(1,"Take Order",4); assert(not buttons["Take Anyway"].parent.visible)')
pump([worker,other])
worker.execute('assert(slots[1].order.qty==16)')
trust(worker,"Witnessed")
worker.execute('act(1,"Take Order",3); assert(not buttons["Take Anyway"].parent.visible and slots[1].order.qty==13)')
trust(worker,"Witnessed")
worker=guild_client("Sarinn",snapshot(worker.globals().CraftsmensTerraceDB))
trust(worker,"Unverified")
print("Direct CREATE, remote and local partial claims, warning bypass and reload passed")

# A matching owner report after a late join also establishes a witness.
owner,worker=guild_client("Daelus"),guild_client("Sarinn")
owner.execute("create(3)")
pump([owner])
worker.execute("clock=8; stamp=100008")
pump([owner,worker],60)
trust(worker,"Verified")
pump([worker],400)
trust(worker,"Witnessed")
worker.execute('guild="Other"; fire(nil,"PLAYER_GUILD_UPDATE"); guild="Terrace"; fire(nil,"PLAYER_GUILD_UPDATE"); elements={}; slots={}; UISpecialFrames={}; openBoard()')
trust(worker,"Unverified")
print("Late owner confirmation, expiry and guild switch passed")

# Customer mismatch invalidates a recent match even if the edit is lost.
owner,worker=guild_client("Daelus"),guild_client("Sarinn")
owner.execute('create(1)')
pump([owner,worker])
trust(worker,"Verified")
owner.execute('act(1,"Edit"); fields[4]:SetText("5"); buttons["Save"]:OnClick()')
pump([owner,worker],16,lambda src,dst,msg: dst=="Sarinn" and ":E~" in msg)
trust(worker,"Conflict")
worker.execute('act(1,"Take Order",1); assert(buttons["Take Anyway"].parent.visible and not slots[7].visible)')
pump([owner,worker],340)
worker.execute('assert(slots[1].order.reward==50000 and not buttons["Take Anyway"].parent.visible)')
trust(worker,"Verified")
print("Dropped price edit, conflicting customer evidence and recovery passed")

# A restored backup starts an independent session even in the same second.
owner,worker=guild_client("Daelus"),guild_client("Sarinn")
backup=snapshot(owner.globals().CraftsmensTerraceDB)
owner.execute('create(20)')
pump([owner,worker])
restored=guild_client("Daelus",backup)
restored.execute('create(50); clock=8; stamp=100008; cmd("sync")')
assert restored.globals().ledger().origin!=owner.globals().ledger().origin
pump([restored,worker],120)
for vm in (worker,restored):
    vm.execute('assert(#ledger().orders==2 and ledger().orders[1].qty+ledger().orders[2].qty==70)')
assert snapshot(worker.globals().ledger().journal)==snapshot(restored.globals().ledger().journal)
print("Restored session keeps both orders and converges passed")

# Ownership does not require an echo from another client.
owner=guild_client("Sarinn")
owner.execute("create(17)")
trust(owner,"Your order")
owner=guild_client("Sarinn",snapshot(owner.globals().CraftsmensTerraceDB))
trust(owner,"Your order")
other=guild_client("Arthur")
pump([owner,other])
trust(owner,"Your order")
trust(other,"Verified")
pump([owner],400)
trust(owner,"Your order")
owner.execute('act(1,"Take Order",7); assert(not buttons["Take Anyway"].parent.visible and slots[7].order.qty==7 and slots[1].order.qty==10)')
trust(owner,"Your order")
print("Own order label, reload, peer verification, expiry and partial self-claim passed")

# Old B4 sequence keys can collide. Two bodies for one action must never
# both affect the balance. Separate roots with one sequence both survive.
def legacy_journal(actor, bodies):
    guid='Player-123-'+actor
    old=dict(serial=2,origin=guid+'-777',journal={str(i):v for i,v in enumerate(bodies)})
    return guild_client(actor,{'guildBoards':{'Forever/Terrace/'+guid:old}})

def old_order(qty,serial=1):
    return f"E~Player-123-Daelus-777~1~Player-123-Daelus.99900.{serial}~Daelus~99900~0~CREATE~0~P~~1~{qty}~99900~~~~~0~1~929~~~Healing Potion~base~T~0~0"
a=legacy_journal("Daelus",[old_order(20)])
b=legacy_journal("Sarinn",[old_order(50)])
pump([a,b],90)
for vm in (a,b):
    vm.execute('assert(#ledger().orders==1 and (slots[1].order.qty==20 or slots[1].order.qty==50)); fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("Conflicts = 1"))')
trust(a,"Conflict")
trust(b,"Conflict")
assert a.globals().slots[1].order.qty==b.globals().slots[1].order.qty
assert len(list(a.globals().ledger().journal.keys()))==2
assert snapshot(a.globals().ledger().journal)==snapshot(b.globals().ledger().journal)
a=guild_client("Daelus",snapshot(a.globals().CraftsmensTerraceDB))
assert a.globals().slots[1].order.qty==b.globals().slots[1].order.qty
c=legacy_journal("Jaina",[old_order(10,2)])
pump([a,c],90)
assert snapshot(a.globals().ledger().journal)==snapshot(c.globals().ledger().journal)
assert len(c.globals().ledger().orders)==2
print("Legacy journal conflict, duplicate sequence, replay and reload passed")

# A same-name character on another server cannot edit or complete an order.
a=guild_client("Twin",server="123")
b=guild_client("Twin",server="456")
a.execute("create(10)")
pump([a,b])
trust(a,"Your order")
trust(b,"Verified")
b.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick(); assert(slots[1].order.qty==10); act(1,"Take Order",4); board:OnUpdate(); assert(slots[7].tag.text=="Pending"); act(7,"Mark as Ready",4); assert(not slots[13].visible)')
pump([a,b])
a.execute('act(7,"Mark as Ready",4); assert(not slots[13].visible)')
b.execute('act(7,"Mark as Ready",4); assert(slots[13].order.qty==4)')
pump([a,b])
b.execute('act(13,"Confirm Receipt",4); assert(slots[13].order.qty==4)')
a.execute('act(13,"Confirm Receipt",4); assert(not slots[13].visible)')
pump([a,b])
assert snapshot(a.globals().ledger().journal)==snapshot(b.globals().ledger().journal)
print("Same-name GUID ownership, pending window, crafter and customer rights passed")

# Probe compatibility is negotiated independently from the version label.
vm=guild_client("Probe",closed=True)
g=vm.globals()
g.cmd("ping")
q=next(v for v in g.out.values() if v.startswith("QP"))
deliver(g,"R"+q[1:].replace("0.9.5b","0.3.3a"),"Older")
deliver(g,"R"+q[1:].replace("0.9.5b","0.9.6")+":6","Future")
g.timer()
vm.execute('fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("Compatible: 1/2"))')
vm.execute("""
cmd("")
local lamp=CraftsmensTerraceBoard.connection
local line
function GameTooltip:AddLine(value) line=value end
lamp:OnEnter()
assert(lamp.state=="Online" and line:find("Compatible: 1/2"))
lamp:OnLeave()
""")
print("Explicit board compatibility and status tooltip passed")

# Isolated replicas contribute different changes during the same login.
owners=[guild_client("Owner"+str(i)) for i in range(4)]
for i,v in enumerate(owners):
    v.execute("create("+str(i+1)+")")
observer=guild_client("Observer")
pump(owners+[observer],150,lambda src,dst,msg: ":E~" in msg)
observer.execute('assert(#ledger().orders==4)')
print("Four disjoint sources recovered during one login passed")

owner,worker=guild_client("Daelus"),guild_client("Sarinn")
owner.execute("create(1)")
pump([owner,worker])
worker.execute('sendCode=10; act(1,"Take Order",1); settle(); act(7,"Mark as Ready",1); assert(not slots[13].visible); sendCode=0')
pump([worker,owner])
worker.execute('act(7,"Mark as Ready",1); assert(slots[13].order.qty==1)')
print("Failed send keeps local claim pending until transmission and grace period passed")

# The real request/response path advertises the wire revision even if
# requests still use discovery protocol 1 for older clients.
a,b=guild_client("Foo"),guild_client("Bar")
a.execute('cmd("ping")')
pump([a,b])
a.execute('timer(); fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("B6 Compatible: 1/1"))')
print("B6 peer negotiation over GUILD passed")

# A legacy discovery reply is advisory. A real B6 sender takes precedence.
owner=guild_client("Daelus")
worker=guild_client("Sarinn")
owner.execute("create(4)")
pump([owner,worker])
worker=guild_client("Sarinn",snapshot(worker.globals().CraftsmensTerraceDB))
worker.execute('cmd("ping")')
q=next(m for m in worker.globals().out.values() if m.startswith("QP"))
deliver(worker.globals(),"R"+q[1:].replace("0.9.5b","0.3.3a"),"Daelus")
worker.execute('step(1)')
trust(worker,"Ver. mismatch")
worker.execute('act(1,"Take Order",1); assert(buttons["Take Anyway"].parent.visible and slots[1].order.qty==4)')
pump([worker],380)
trust(worker,"Unverified")
print("Legacy customer warning, blocked accidental take and expiry passed")

# Queue a historical repair and then publish a live order while a multi-
# fragment reply is in progress. The next packet must start the new event.
server=legacy_journal("Supplier",[old_order(1,i) for i in range(1,25)])
server.execute("for i=1,32 do step(.25) end; out={}")
g=server.globals()
g.cmd("sync")
g.step(.25)
header=next(m for m in g.out.values() if ":H~" in m)
guildtag=header.split(":")[1]
def packet(n,body):
    return "B6:"+guildtag+":Player-123-Sarinn:"+str(n)+":1:1:"+body
deliver(g,packet(11,"G~Player-123-Supplier~1"),"Sarinn")
g.step(.25)
assert ":K~" in g.out[len(g.out)]
server.execute('create(5); step(.25)')
assert ":E~" in g.out[len(g.out)]
server.execute('for i=1,24 do step(.25) end')
assert any(":2:3:" in m for m in g.out.values())
print("Live order bypasses a partially transmitted repair page passed")

def receive_stats(vm):
    vm.execute('fire(nil,"PLAYER_LOGOUT")')
    return vm.globals().CraftsmensTerraceDB.report.split("B6 pending = ")[1].splitlines()[0]

writer=guild_client("Writer")
writer.execute('create(10,string.rep("a",110)); settle()')
messages=list(writer.globals().out.values())
first=next(m for m in messages if ":E~" in m)
parts=[m for m in messages if m.split(":",4)[:4]==first.split(":",4)[:4]]
assert len(parts)>1
reader=guild_client("Reader")
receiver=reader.globals()
for _ in range(2):
    deliver(receiver,parts[-1],"Writer")
assert receive_stats(reader).startswith("1 ")
receiver.step(91)
assert receive_stats(reader)=="0   Limited = 0   Invalid = 0   Expired = 1"
for m in reversed(parts):
    deliver(receiver,m,"Writer")
reader.execute("assert(#ledger().orders==1 and ledger().orders[1].qty==10)")
receiver.cmd("clearlogs")
for _ in range(50):
    deliver(receiver,header,"Supplier")
assert receive_stats(reader)=="0   Limited = 2   Invalid = 0   Expired = 0"
receiver.step(1)
deliver(receiver,header,"Supplier")
assert "Limited = 2 " in receive_stats(reader)
print("B6 duplicate fragments, expiry, reversed delivery, burst allowance and refill passed")

reader=guild_client("Reader")
receiver=reader.globals()
for i in range(9):
    writer.execute('out={}; create(1,string.rep("b",110)); settle()')
    event=next(m for m in writer.globals().out.values() if ":E~" in m)
    assert event.split(":")[5]!="1"
    deliver(receiver,event,"Writer")
assert receive_stats(reader).startswith("8   Limited = 1 ")
deliver(receiver,header,"Supplier")
assert receive_stats(reader).startswith("8   Limited = 1 ")
receiver.step(91)
assert receive_stats(reader)=="0   Limited = 1   Invalid = 0   Expired = 8"
print("B6 per-sender pending limit and cleanup passed")

# Keep the events that close orders even when the rendered cache is gone.
for finish in ("cancel","complete"):
    owner,worker=guild_client("Daelus"),guild_client("Sarinn")
    owner.execute('create(4,"keep me")')
    pump([owner,worker])
    stale=snapshot(worker.globals().CraftsmensTerraceDB)
    if finish=="cancel":
        owner.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()')
    else:
        worker.execute('act(1,"Take Order",4); settle(); act(7,"Mark as Ready",4)')
        pump([owner,worker])
        owner.execute('act(13,"Confirm Receipt",4)')
    owner.execute('fire(nil,"PLAYER_LOGOUT"); assert(#ledger().orders==0 and not next(ledger().comments) and not next(ledger().versions))')
    closed=snapshot(owner.globals().CraftsmensTerraceDB)
    restored=guild_client("Daelus",closed)
    old=guild_client("Sarinn",stale)
    old.execute("assert(#ledger().orders==1)")
    # Even a new claim on a stale copy must replay against the close event.
    old.execute('stamp=100200; act(1,"Take Order",2); buttons["Take Anyway"]:OnClick()')
    pump([restored,old],140)
    for v in (restored,old):
        v.execute('assert(#ledger().orders==0 and not slots[1].visible and not slots[7].visible and not slots[13].visible)')
    assert snapshot(restored.globals().ledger().journal)==snapshot(old.globals().ledger().journal)
print("Stale replica after cancellation or completion, cache removal, reload and repair passed")

def journal(vm):
    return snapshot(vm.globals().ledger().journal)

day=86400
for finish in ("complete","cancel"):
    a,b=guild_client("Daelus"),guild_client("Sarinn")
    a.execute('create(4,"private note")')
    pump([a,b])
    stale=snapshot(b.globals().CraftsmensTerraceDB)
    stale_owner=snapshot(a.globals().CraftsmensTerraceDB)
    if finish=="complete":
        b.execute('act(1,"Take Order",4); settle(); act(7,"Mark as Ready",4)')
        pump([a,b])
        a.execute('act(13,"Confirm Receipt",4)')
    else:
        a.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()')
    pump([a,b])
    saved=snapshot(a.globals().CraftsmensTerraceDB)
    a.execute("""
    function checkHistory()
        board.sideTabs.History:OnClick()
        local h=board.history
        while h.loading do h:OnUpdate() end
        for _,e in ipairs(elements) do
            if e.parent==h and e.entry then return e.entry end
        end
    end
    local r=checkHistory()
    assert(r and r.notes[1].text=="private note" and r.done+r.cancel==4 and r.mine)
    local h=board.history
    h.search:SetText("absent"); h.search:OnTextChanged()
    for _,e in ipairs(elements) do if e.parent==h then assert(not e.entry) end end
    buttons["Reset Filters"]:OnClick()
    buttons["Repeat Order"]:OnClick()
    assert(not h.visible and fields[1].text=="Healing Potion" and fields[2].text=="4")
    buttons.Close:OnClick()
    """)
    assert snapshot(a.globals().CraftsmensTerraceDB)==saved
    end=max(int(e.split("~")[5]) for e in journal(a).values())-100000
    assert journal(guild_client("Daelus",saved,elapsed=end+7*day-1))==journal(a)
    at=end+7*day
    compact=guild_client("Daelus",saved,elapsed=at)
    assert len(journal(compact))==1
    summary=next(iter(journal(compact).values()))
    assert summary.startswith("Z~") and "private" not in summary and "Healing Potion" in summary
    assert summary.endswith("~4~0~0~Sarinn~4" if finish=="complete" else "~0~4~0")
    relay=guild_client("Sarinn",stale,elapsed=at)
    pump([compact,relay],120)
    assert journal(relay)==journal(compact)
    relay.globals().complete=finish=="complete"
    relay.execute("""
    board.sideTabs.History:OnClick()
    local h=board.history
    h:OnUpdate()
    local first
    for _,e in ipairs(elements) do if e.parent==h and e.entry then first=e end end
    assert(first.entry.compact and not first.entry.notes)
    buttons["All Orders"]:OnClick()
    assert(not first.entry)
    buttons["My Orders"]:OnClick()
    assert((first.entry~=nil)==complete)
    if complete then assert(first.entry.workers.Sarinn==4) end
    board.sideTabs.Orders:OnClick()
    assert(not first.entry)
    """)
    relay.execute("assert(#ledger().orders==0 and not slots[1].visible)")
    old=guild_client("Arthur",elapsed=at+30)
    pump([relay,old],120)
    assert journal(old)==journal(compact)
    rollback=guild_client("Daelus",stale_owner,elapsed=at+60)
    pump([old,rollback],120)
    assert journal(rollback)==journal(compact)
    rollback.execute("assert(#ledger().orders==0)")
    reload=guild_client("Arthur",snapshot(old.globals().CraftsmensTerraceDB),elapsed=end+90*day-1)
    assert journal(reload)==journal(compact)
    reload.globals().step(3601)
    marker=next(iter(journal(reload).values()))
    reload.execute("""
    board.sideTabs.History:OnClick()
    local h=board.history
    h:OnUpdate()
    for _,e in ipairs(elements) do if e.parent==h then assert(not e.entry) end end
    """)
    assert marker=="~".join(summary.split("~")[:3])
    late=guild_client("Sarinn",stale,elapsed=end+91*day)
    pump([reload,late],120)
    assert journal(late)==journal(reload)
    print(f"B6 {finish}: {len(summary)} summary bytes, {len(marker)} marker bytes, stale copies and relay passed")

active=guild_client("Daelus",stale_owner,elapsed=120*day)
active.execute("assert(#ledger().orders==1 and slots[1].order.qty==4)")
assert len(journal(active))==1
print("B6 active orders never expire")

owner,worker=guild_client("Daelus"),guild_client("Sarinn")
owner.execute('create(10,"split")')
pump([owner,worker])
worker.execute('act(1,"Take Order",4); settle(); act(7,"Mark as Ready",4)')
pump([owner,worker])
owner.execute("""
act(13,"Confirm Receipt",4)
board.sideTabs.History:OnClick()
local h=board.history
h:OnUpdate()
for _,e in ipairs(elements) do if e.parent==h then assert(not e.entry) end end
board.sideTabs.Orders:OnClick()
act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()
board.sideTabs.History:OnClick()
h:OnUpdate()
h.search:SetText("sarinn"); h.search:OnTextChanged()
local n=0
for _,e in ipairs(elements) do
    if e.parent==h and e.entry then
        n=n+1
        assert(e.entry.done==4 and e.entry.cancel==6 and e.entry.workers.Sarinn==4)
    end
end
assert(n==1)
""")
print("History: full and compact records, repeat, filters, partial completion and hidden markers passed")

def volume(active=500, closed=2500):
    total=active+closed
    rows=[]
    for i in range(1,total+1):
        rows.append(old_order(10,i).replace("777~1~","777~"+str(i)+"~"))
        if i<=closed:
            rows.append(f"E~Player-123-Daelus-777~{total+i}~Player-123-Daelus.99900.{i}~Daelus~99901~0~CANCEL~10~id%3A929%3AP~base~10")
    from time import perf_counter
    start=perf_counter()
    test=legacy_journal("Listener",rows)
    elapsed=perf_counter()-start
    test.execute("collectgarbage('collect')")
    print(f"Fixture creation + load: {elapsed:.2f}s, Lua VM incl. mocks: {round(test.globals().collectgarbage('count'))} KiB")
    g=test.globals()
    g.expected=active; g.archivedCount=closed
    test.execute('assert(#ledger().orders==expected and not ledger().invalid); fire(nil,"PLAYER_LOGOUT"); assert(CraftsmensTerraceDB.report:find("Archived = "..archivedCount))')
    assert len(list(g.ledger().journal.keys()))==total+closed
    # Run the actual Diagnostics button through every incremental slice.
    test.execute("""
    buttons["Diagnostics"]:OnClick()
    assert(report:find("checking"))
    for i=1,4000 do
        local nextSlice=rawget(diagnostics,"OnUpdate")
        if not nextSlice then break end
        nextSlice()
    end
    assert(report:find("Integrity = OK") and report:find("Active roots = "..expected),report)
    """)
    size=len(json.dumps(snapshot(g.ledger()),separators=(',',':')).encode())
    archived_owner=legacy_journal("Daelus",rows)
    archived_owner.globals().expected=active
    archived_owner.globals().step(8*day)
    archived_owner.execute('assert(#ledger().orders==expected and not ledger().invalid)')
    packed=journal(archived_owner)
    assert len(packed)==total and sum(v.startswith("Z~") for v in packed.values())==closed
    packed_size=len(json.dumps(snapshot(archived_owner.globals().ledger()),separators=(',',':')).encode())
    assert packed_size<size
    archived_owner.execute("""
    board.sideTabs.History:OnClick()
    local h=board.history
    for i=1,600 do h:OnUpdate() end
    assert(not h.loading)
    local first,n=nil,0
    for _,e in ipairs(elements) do
        if e.parent==h and e.entry then first=first or e; n=n+1 end
    end
    assert(n==8)
    local r=first.entry
    h:OnMouseWheel(-1); assert(first.entry~=r)
    h:OnMouseWheel(1); assert(first.entry==r)
    board.sideTabs.Orders:OnClick()
    assert(not first.entry)
    """)
    print(f"B6 volume: {size} to {packed_size} JSON bytes with {active} active orders")
    # Sample seconds (50, 110] so a manifest scheduled at exactly 60s
    # isn't discarded together with the initial sync. Jitter is 0..10s.
    test.execute("for i=1,200 do step(.25) end; out={}; for i=1,240 do step(.25) end")
    assert len(g.out)==1 and ":M~" in g.out[1]
    print(f"{total} orders, {total+closed} events, {closed} archived, {size} JSON bytes, one {len(g.out[1])}-byte periodic packet passed")


# Catalog uses item data supplied by the receiving game, not remote names.
book_owner,reader=[guild_client(n) for n in ("Alchemist","Collector")]
item_api="""
C_Item={
 GetItemInfo=function(id)
   if id==929 then return itemInfo("Healing Potion",929,101) end
   if id==2450 then return itemInfo("Briarthorn",2450,102) end
   if id==118 then return itemInfo("Minor Healing Potion",118,103) end
 end,
 GetItemCount=function(id) return 3 end
}
function directory()
 for _,t in pairs(CraftsmensTerraceDB.directories) do
    if t['Player-123-Alchemist/Alchemy'] then return t['Player-123-Alchemist/Alchemy'] end
 end
end
"""
for vm in (book_owner,reader): vm.execute(item_api)
book_owner.execute("""
C_TradeSkillUI={
 GetAllRecipeIDs=function() return {123,124} end,
 GetBaseProfessionInfo=function() return {professionName="Alchemy",skillLevel=225,maxSkillLevel=300} end,
 GetRecipeInfo=function(id) return {name="Potion",learned=id==123} end,
 GetRecipeSchematic=function(id) return {outputItemID=id==123 and 929 or 118,quantityMin=1,quantityMax=2,
   reagentSlotSchematics={{quantityRequired=2,reagents={{itemID=2450}}}}} end
}
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(directory().rank==225 and directory().recipes[123].materials[2450]==2 and not directory().recipes[124])
""")
reader.execute("""
buttons["+ New Order"]:OnClick()
fields[1]:SetText("Healing Potion"); fields[1]:OnTextChanged(false)
fields[2]:SetText("19")
local controls=fields[1].parent.supply.controls
assert(controls.visible and not controls.mode.enabled)
""")
pump([book_owner,reader],60)
reader.execute("""
assert(directory().recipes[123].low==1 and directory().recipes[123].high==2)
board:OnUpdate()
local dialog=fields[1].parent
assert(dialog.supply.controls.mode.enabled and dialog.h==402 and fields[2].text=="19")
buttons.Close:OnClick()
""")
print("New Order stays fixed and enables Materials on incoming guild recipe passed")
reader.execute("""
local tabs=CraftsmensTerraceBoard.sideTabs
assert(tabs.Orders.gold:IsShown() and not tabs.Catalog.gold:IsShown())
tabs.Craftsmen:OnClick()
assert(tabs.Craftsmen.gold:IsShown())
tabs.Orders:OnClick()
assert(tabs.Orders.gold:IsShown())
tabs.Catalog:OnClick()
assert(tabs.Catalog.gold:IsShown() and not tabs.Orders.gold:IsShown())
function findRow(label)
 for _,e in ipairs(elements) do
    if e.visible and e.row and e.row.label==label then return e end
 end
end
assert(findRow("Alchemy") and findRow("Healing Potion").row.right=="1/1")
findRow("Healing Potion"):OnClick()
assert(findRow("Briarthorn") and findRow("Healing Potion"))
tabs.Craftsmen:OnClick()
findRow("Alchemist"):OnClick()
buttons["New Order"]:OnClick()
assert(fields[1].text=="Healing Potion")
tabs.Catalog:OnClick()
assert(tabs.Orders.gold:IsShown() and not tabs.Catalog.gold:IsShown())
buttons["Create Order"]:OnClick()
assert(slots[1].order.itemID==929 and slots[1].order.customer=="Collector")
""")
late=guild_client("Visitor")
late.execute(item_api)
pump([reader,late],96)
late.execute('assert(directory().name=="Alchemist" and directory().recipes[123].materials[2450]==2)')
print("Local schematic, guild snapshot, offline relay, craftsmen view and order creation passed")

# Directory privacy must survive a rescan, an offline relay and re-enabling
# the public profile without opening the profession again.
private=guild_client("Alchemist",snapshot(book_owner.globals().CraftsmensTerraceDB))
private.execute(item_api+notice_ui+"""
board.sideTabs.Settings:OnClick()
chooseOption("Anonymous crafter",true)
assert(directory().name=="-" and directory().rank==225)
function GetTradeSkillLine() return "Alchemy",226,300 end
function GetNumTradeSkills() return 1 end
function GetTradeSkillInfo(i) return "Potion","optimal" end
function GetTradeSkillItemLink(i) return "item:929" end
function GetTradeSkillRecipeLink(i) return "enchant:123" end
function GetTradeSkillNumMade() return 1,2 end
function GetTradeSkillNumReagents() return 1 end
function GetTradeSkillReagentInfo() return "Briarthorn",nil,2 end
function GetTradeSkillReagentItemLink() return "item:2450" end
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(directory().name=="-" and directory().recipes[123])
""")
observer=guild_client("Collector",snapshot(reader.globals().CraftsmensTerraceDB))
lookup=item_api+"""
function findRow(label)
    for _,e in ipairs(elements) do
        if e.visible and e.row and e.row.label==label then return e end
    end
end
board.sideTabs.Craftsmen:OnClick()
"""
observer.execute(lookup+'assert(findRow("Alchemist")); findRow("Alchemist"):OnClick()')
pump([private,observer],64)
private_view="""
assert(directory().name=="-" and directory().rank==0 and directory().cap==0)
board.sideTabs.Catalog:OnClick()
local row=findRow("Healing Potion").row
assert(row.total==1 and #row.people==0 and row.recipe.materials[2450]==2)
assert(not findRow("Alchemist") and not findRow("-"))
board.sideTabs.Craftsmen:OnClick()
assert(not findRow("Alchemist") and not findRow("-") and not findRow("Healing Potion"))
"""
observer.execute(private_view+'assert(row.right=="1/1",row.right)')
visitor=guild_client("Visitor")
visitor.execute(lookup)
pump([observer,visitor],96)
visitor.execute(private_view+'assert(row.right=="0/1",row.right)')
private_saved=snapshot(private.globals().CraftsmensTerraceDB)
public=guild_client("VisibleMaker")
public.execute(item_api+"""
function GetTradeSkillLine() return "Alchemy",226,300 end
function GetNumTradeSkills() return 1 end
function GetTradeSkillInfo(i) return "Potion","optimal" end
function GetTradeSkillItemLink(i) return "item:929" end
function GetTradeSkillRecipeLink(i) return "enchant:123" end
function GetTradeSkillNumMade() return 1,2 end
function GetTradeSkillNumReagents() return 1 end
function GetTradeSkillReagentInfo() return "Briarthorn",nil,2 end
function GetTradeSkillReagentItemLink() return "item:2450" end
fire(nil,"TRADE_SKILL_SHOW"); timer()
""")
mixed=guild_client("Mixed")
mixed.execute(lookup)
pump([private,public,mixed],96)
mixed.execute("""
board.sideTabs.Catalog:OnClick()
local item=findRow("Healing Potion")
assert(item.row.right=="2/2" and #item.row.people==1 and item.row.people[1].name=="VisibleMaker")
item:OnClick()
assert(findRow("Briarthorn"))
board.sideTabs.Craftsmen:OnClick()
assert(findRow("VisibleMaker") and not findRow("Alchemist") and not findRow("-"))
""")
private=guild_client("Alchemist",private_saved)
private.execute(item_api+notice_ui+"""
assert(directory().name=="-")
board.sideTabs.Settings:OnClick()
chooseOption("Anonymous crafter",false)
assert(directory().name=="Alchemist")
""")
pump([private,observer,visitor],72)
for viewer in (observer,visitor):
    viewer.execute("""
    board.sideTabs.Craftsmen:OnClick()
    assert(findRow("Alchemist") and directory().rank>0)
    findRow("Alchemist"):OnClick()
    assert(findRow("Healing Potion").row.right=="1/1")
    """)
print("Private guild counts, named filters, rescan, relay, reload and opt-out passed")
# Reuse a real scan and repeat live packets, including name-only starter orders.
watcher=guild_client("Alchemist",snapshot(book_owner.globals().CraftsmensTerraceDB))
buyer,other_maker=guild_client("Buyer"),guild_client("OtherMaker")
group=[watcher,buyer,other_maker]
watcher.execute(notice_ui+"""
board.sideTabs.Settings:OnClick()
chooseOption("My Professions",true)
chooseOption("Achievement-style banner",true)
chooseOption("Alchemy",true)
cmd("")
fire(nil,"PLAYER_REGEN_DISABLED")
""")
buyer.execute("create(10)")
pump(group)
other_maker.execute('act(1,"Take Order",6)')
pump(group)
watcher.execute("""
assert(not CraftsmensTerraceBanner and countNotice("Buyer")==0)
fire(nil,"PLAYER_REGEN_ENABLED"); step(2)
assert(CraftsmensTerraceBanner.item.text=="Healing Potion ×4")
assert(countNotice("Open: 4")==1)
fire(nil,"PLAYER_REGEN_DISABLED")
""")
buyer.execute("create(2)")
pump(group)
other_maker.execute('act(1,"Take Order",6)')
pump(group)
watcher.execute("""
fire(nil,"PLAYER_REGEN_ENABLED"); step(2)
assert(not CraftsmensTerraceBanner.visible and countNotice("Buyer")==1)
""")
print("Combat backlog reports the remaining quantity and skips fully claimed work")

alch=guild_client("Alchemist",snapshot(book_owner.globals().CraftsmensTerraceDB))
origin=guild_client("Sender")
pump([origin,alch],0)
alch.execute(notice_ui+"""
board.sideTabs.Settings:OnClick()
chooseOption("My Professions",true)
chooseOption("Known recipes only",true)
chooseOption("Alchemy",true)
chooseOption("Achievement-style banner",true)
cmd("")
""")
origin.execute('create(8); settle()')
packets=[m for m in origin.globals().out.values() if m.startswith("B6:")]
for _ in range(2):
    for m in packets: deliver(alch.globals(),m,"Sender")
alch.execute('assert(countNotice("Sender requested Healing Potion ×8")==1)')
alch.execute("""
local f=CraftsmensTerraceBanner
assert(f.visible and f.title.text=="New work available" and f.item.text=="Healing Potion ×8")
step(6); assert(not f.visible)
""")
def top_up():
    origin.execute("out={}; create(2); settle()")
    alch.execute("settle()")
    for m in origin.globals().out.values(): deliver(alch.globals(),m,"Sender")
top_up()
alch.execute("""
assert(countNotice("Sender added Healing Potion ×2")==1)
cmd(""); board.sideTabs.Settings:OnClick(); chooseOption("Alchemy",false)
""")
top_up()
alch.execute('assert(countNotice("Sender added")==1); chooseOption("Alchemy",true); chooseOption("Include additional quantities",false)')
top_up()
alch.execute('assert(countNotice("Sender added")==1); chooseOption("Include additional quantities",true)')
top_up()
alch.execute('assert(countNotice("Sender added")==2 and countNotice("Open: 16")==1)')
print("Profession matching, repeated live packets, profession exclusions and optional additions passed")

enchanter,buyer=guild_client("Enchanter"),guild_client("Buyer")
for vm in (enchanter,buyer):
    vm.execute(item_api+"""
    function hasText(s)
        for _,e in ipairs(elements) do
            if e.text and e.text:find(s,1,true) then return true end
        end
    end
    """)
enchanter.execute("""
Enum=Enum or {}; Enum.TradeskillRecipeType={Enchant=8}
C_TradeSkillUI={
 GetAllRecipeIDs=function() return {20034,20035} end,
 GetBaseProfessionInfo=function() return {professionName="Enchanting",skillLevel=300,maxSkillLevel=300} end,
 GetRecipeInfo=function(id) return {name="Crusader",recipeType=8,learned=id==20034,iconID=321} end,
 GetRecipeSchematic=function() return {outputItemID=0,quantityMin=0,quantityMax=0,
   reagentSlotSchematics={{quantityRequired=2,reagents={{itemID=2450}}}}} end
}
fire(nil,"TRADE_SKILL_SHOW"); timer()
""")
enchanter.execute(notice_ui+"""
board.sideTabs.Settings:OnClick()
chooseOption("My Professions",true)
chooseOption("Known recipes only",true)
board.sideTabs.Orders:OnClick()
""")
buyer.execute("""
C_Spell={GetSpellInfo=function(id)
 if loaded and id==20034 then return {name="Enchant Weapon - Crusader",iconID=321,spellID=id} end
end,RequestLoadSpellData=function(id) requested=id end}
""")
pump([enchanter,buyer],64)
restored_buyer=guild_client("Buyer",snapshot(buyer.globals().CraftsmensTerraceDB))
restored_buyer.execute("""
function GetSpellInfo(id)
    if id==20034 then return "Enchant Weapon - Crusader",nil,321,nil,nil,nil,id end
end
timer()
assert(CraftsmensTerraceDB.catalog.enUS.s20034.createdBy.Enchanting)
""")
print("Unresolved enchant restored from a saved guild directory without a peer passed")
buyer.execute("""
assert(requested==20034)
loaded=true; fire(nil,"SPELL_DATA_LOAD_RESULT",20034,true)
local list=CraftsmensTerraceDB.catalog.enUS
assert(list.s20034.createdBy.Enchanting and not list.s20035)
CraftsmensTerraceBoard.sideTabs.Catalog:OnClick()
assert(hasText("Reagents per cast") and hasText("Spell #20034"))
buttons["New Order"]:OnClick()
assert(fields[1].text=="Enchant Weapon - Crusader" and hasText("Applications"))
fields[2]:SetText("2")
local panel=fields[1].parent.supply
assert(panel.controls.mode.enabled)
panel.controls.mode:OnClick()
assert(panel:pack()=="Materials Customer #20034 x1-1 2450=2/2")
buttons["Create Order"]:OnClick()
assert(slots[1].order.spellID==20034 and not slots[1].order.itemID)
""")
pump([enchanter,buyer])
enchanter.execute("""
assert(slots[1].order.spellID==20034 and slots[1].order.icon==321)
assert(countNotice("Buyer requested Enchant Weapon - Crusader ×2")==1)
act(1,"Take Order",2)
assert(hasText("2 enchants") and hasText("Customer 4   Crafter 0"))
""")
pump([enchanter,buyer])
enchanter.execute('act(7,"Mark as Ready",2)')
pump([enchanter,buyer])
buyer.execute('act(13,"Confirm Enchant",2)')
pump([enchanter,buyer])
for vm in (enchanter,buyer):
    vm.execute('assert(not slots[13].visible and not slots[7].visible and not slots[1].visible)')
print("Direct enchant, delayed spell data, guild catalog, per-cast materials and confirmation passed")

legacy=guild_client("Legacy")
legacy.execute(item_api+"""
function GetNumCrafts() return 3 end
function GetCraftInfo(i) return i==3 and "Pet skill" or "Enchant Weapon - Test",nil,"optimal" end
function GetCraftItemLink(i) return "spell:"..(100+i) end
function GetCraftNumReagents() return 1 end
function GetCraftReagentItemLink() return "item:2450" end
function GetCraftReagentInfo() return "Briarthorn",102,3 end
function GetSpellInfo(id) return "Enchant Weapon - Test",nil,999,nil,nil,nil,id end
fire(nil,"CRAFT_SHOW"); timer()
local list=CraftsmensTerraceDB.catalog.enUS
assert(list.s101 and list.s102 and not list.s103)
for i=1,2 do
    buttons["+ New Order"]:OnClick()
    fields[1]:SetText("Enchant Weapon - Test"); fields[1]:OnTextChanged(true)
    if i==2 then fields[1]:OnKeyDown("DOWN") end
    fields[1]:OnEnterPressed()
    buttons["Create Order"]:OnClick()
    assert(#ledger().orders==i)
end
assert(slots[1].order.spellID~=slots[2].order.spellID)
""")
print("Classic Craft window, spell fallback and distinct IDs with the same name passed")

trial=guild_client("Tester")
trial.execute("""
buttons["Show Samples"]:OnClick()
assert(slots[10].order.spellID==13898 and slots[15].order.spellID==13890)
local tabs=CraftsmensTerraceBoard.sideTabs
tabs.Catalog:OnClick()
local function row(label)
    for _,e in ipairs(elements) do
        if e.visible and e.row and e.row.label==label then return e end
    end
end
row("Enchanting [Demo]"):OnClick()
row("Enchant Weapon - Crusader [Demo]"):OnClick()
assert(row("Large Brilliant Shard") and row("Righteous Orb"))
buttons["New Order"]:OnClick()
fields[2]:SetText("3"); fields[2]:OnTextChanged(true)
local panel=fields[1].parent.supply
panel.controls.mode:OnClick()
assert(panel:pack()=="Materials Customer #20034 x1-1 12811=2/2 14344=4/4")
buttons["Create Order"]:OnClick()
assert(slots[2].order.sample and slots[2].order.spellID==20034 and slots[2].order.qty==3)
act(2,"Take Order",3)
assert(slots[8].order.spellID==20034)
act(8,"Mark as Ready",3)
act(14,"Confirm Enchant",3)
buttons["Hide Samples"]:OnClick()
assert(not slots[1].visible and not slots[7].visible and not slots[13].visible)
settle()
assert(#ledger().orders==0 and not next(ledger().journal))
assert(not CraftsmensTerraceDB.catalog.enUS.s20034)
for _,t in pairs(CraftsmensTerraceDB.directories) do assert(not next(t)) end
for _,m in ipairs(out) do assert(not m:find(":E~") and not m:find(":J~")) end
""")
print("Three demo enchants, catalog creation, materials, completion and guild isolation passed")
reader.execute("""
function planOrder(n)
    buttons["+ New Order"]:OnClick()
    fields[1]:SetText("Healing Potion"); fields[1]:OnTextChanged(true)
    fields[2]:SetText(tostring(n)); fields[2]:OnTextChanged(true)
    panel=fields[1].parent.supply
    assert(not panel.visible and panel.controls.visible and not panel:pack())
end
function shows(fragment)
    for _,e in ipairs(elements) do
        if e.kind=="FontString" and e.text and e.text:find(fragment,1,true) then return true end
    end
end
function contribute()
    for i=1,3 do
        if panel.controls.mix.visible then break end
        panel.controls.mode:OnClick()
    end
    assert(panel.controls.mix.visible and panel.controls.label.text=="Briarthorn")
    panel.controls.more:OnClick()
end
planOrder(5)
assert(panel.controls.mode.enabled and panel.controls.reason.text=="")
assert(fields[1].parent.h==402)
fields[1]:SetText("Iron Bar"); fields[1]:OnTextChanged(true)
assert(not panel.controls.mode.enabled and panel.controls.visible and fields[1].parent.h==402)
assert(not panel.controls.mix.visible and not panel:pack())
fields[1]:SetText("Healing Potion"); fields[1]:OnTextChanged(true)
assert(panel.controls.mode.enabled and fields[1].parent.h==402)
panel.controls.mode:OnClick()
assert(panel:pack()=="Materials Customer #123 x1-2 2450=2/2")
panel.controls.mode:OnClick()
assert(panel:pack()=="Materials Crafter #123 x1-2 2450=0/2")
contribute()
fields[2]:SetText("7"); fields[2]:OnTextChanged(true)
assert(not panel.visible)
mixed=panel:pack()
assert(mixed=="Materials Mixed #123 x1-2 2450=1/2")
fields[3]:SetText("Pickup tonight")
buttons["Create Order"]:OnClick()
assert(#ledger().orders==2)
planOrder(3); contribute(); buttons["Create Order"]:OnClick()
assert(#ledger().orders==2)
""")
smith=guild_client("Smith")
smith.execute(item_api)
pump([reader,smith],64)
smith.execute("""
for i=1,2 do if slots[i].order.supply then pick=i end end
local o=slots[pick].order
assert(o.qty==10 and o.supply=="Materials Mixed #123 x1-2 2450=1/2")
assert(#ledger().comments[o.root]==1 and ledger().comments[o.root][1].text=="Pickup tonight")
function GetCursorPosition() return 10,10 end
function api:GetEffectiveScale() return 1 end
function api:IsMouseOver() return self==slots[7].parent end
local original=o.supply
o.supply=original.." 2451=0/1 2452=0/1 2453=0/1 2454=0/1"
slots[pick]:OnMouseDown(); slots[pick]:OnDragStart(); slots[pick]:OnDragStop()
local drag=buttons.Accept.parent.parent.supply
assert(drag.visible and drag:pack()==o.supply)
assert(drag.h==254 and drag.h==buttons.Accept.parent.h)
local function checkRows(start)
    local count=0
    for _,e in ipairs(elements) do
        if e.parent==drag and e.row and e.visible then
            assert(e.row.item==start+count and -e.py+e.h < drag.h-54)
            count=count+1
        end
    end
    assert(count==3)
end
checkRows(2450)
drag:OnMouseWheel(-1); checkRows(2451)
drag:OnMouseWheel(-1); checkRows(2452)
drag:OnMouseWheel(1); checkRows(2451)
buttons.Cancel:OnClick()
o.supply=original
slots[pick].moved=false
slots[pick]:OnMouseUp("LeftButton")
local panel=fields[1].parent.supply
assert(panel.h==374 and panel.h==fields[1].parent.h)
assert(panel.visible and not panel.controls.visible and panel:pack()==o.supply)
local line
for _,e in ipairs(elements) do if e.parent==panel and e.row then line=e end end
assert(line.detail.text:find("Short 7"))
fields[2]:SetText("4"); fields[2]:OnTextChanged(true)
assert(line.detail.text:find("Short 1"))
buttons["Take Order"]:OnClick()
if buttons["Take Anyway"].parent.visible then buttons["Take Anyway"]:OnClick() end
assert(slots[7].order,"missing local claim")
""")
pump([reader,smith])
for vm in (reader,smith,guild_client("Smith",snapshot(smith.globals().CraftsmensTerraceDB))):
    vm.execute("""
    assert(slots[7].order.qty==4 and slots[7].order.supply=="Materials Mixed #123 x1-2 2450=1/2")
    slots[7]:OnMouseUp("LeftButton")
    assert(fields[1].parent.supply.visible)
    buttons.Close:OnClick()
    for _,o in ipairs(ledger().orders) do
        if o.stage==1 and o.supply then assert(o.qty==6 and o.supply==slots[7].order.supply) end
    end
    """)
print("Reagent contributions, bag deficit, compatible merge, B6 sync, split and reload passed")
workshop=guild_client("Smith",snapshot(smith.globals().CraftsmensTerraceDB))
workshop.execute(item_api+"""
local tabs=board.sideTabs
tabs.Workshop:OnClick()
local page=board.workshop
assert(page.visible and tabs.Workshop.gold.visible)
assert(#page.work.items==1 and page.work.items[1].qty==4)
local mat=page.work.materials[1]
assert(mat.need==4 and mat.bag==3 and mat.missing==1)
buttons["Order Missing (1)"]:OnClick()
assert(buttons["Confirm (1)"].enabled)
C_Item.GetItemCount=function() return 1 end
buttons["Confirm (1)"]:OnClick()
assert(page.work.materials[1].missing==3 and buttons["Order Missing (1)"].text=="Order Missing (1)")
buttons["Order Missing (1)"]:OnClick(); buttons["Confirm (1)"]:OnClick()
assert(page.work.materials[1].incoming==3 and page.work.materials[1].missing==0)
assert(not buttons["Order Missing (0)"].enabled)
C_Item.GetItemCount=function() return 0 end
fire(nil,"BAG_UPDATE_DELAYED"); step(1); page:OnUpdate()
assert(page.work.materials[1].missing==1)
buttons["Order Missing (1)"]:OnClick(); buttons["Confirm (1)"]:OnClick()
assert(page.work.materials[1].incoming==4 and page.work.materials[1].missing==0)
tabs.Settings:OnClick(); assert(not page.visible)
tabs.Orders:OnClick()
""")
observer=guild_client("Observer")
pump([workshop,observer],100)
for vm in (workshop,observer,guild_client("Smith",snapshot(workshop.globals().CraftsmensTerraceDB))):
    vm.execute("""
    local n=0
    for _,o in ipairs(ledger().orders) do
        if o.itemID==2450 then
            assert(o.customer=="Smith" and o.qty==4 and not o.guild and o.stage==1)
            n=n+1
        end
    end
    assert(n==1)
    """)
print("Workshop mixed supply, stale confirmation, bag updates, stacking, B6 sync and reload passed")

workshop.execute("""
local tabs=board.sideTabs
local orders=ledger().orders
function job(id,qty,stage,mode)
    local o={id=id,root=id,customer="Other",crafter="Smith",stage=stage,qty=qty,item="Healing Potion",
        itemID=929,supply=mode,posted=90000,accepted=90001}
    orders[#orders+1]=o
    return o
end
job("x1",5,2,"Materials Crafter #123 x2-2 118=0/1 2450=0/2")
job("x2",5,2,"Materials Customer #123 x2-2 118=1/1 2450=2/2")
job("x3",6,3,"Materials Crafter #123 x2-2 118=0/1 2450=0/2")
job("x4",9,2,nil).itemID=999
job("x5",3,2,nil)
job("x6",50,2,nil).crafter="Someone"
job("x7",100,2,nil).sample=true
tabs.Workshop:OnClick()
local page=board.workshop
local w=page.work
assert(w.ready==1 and w.unknown==1 and #w.items==6)
assert(w.materials[1].need==16 and w.materials[1].missing==12 and w.materials[2].need==3)
for _,e in ipairs(elements) do
    if e.parent==page and e.kind=="CheckButton" then e:SetChecked(false); e:OnClick() end
end
assert(page.work.materials[1].need==10)
for _,e in ipairs(elements) do
    if e.row and e.row.id==118 and e.check then e:OnClick() end
end
assert(buttons["Order Missing (1)"].text=="Order Missing (1)")
for _,e in ipairs(elements) do
    if e.row and e.row.id==118 and e.check then e:OnClick() end
end
assert(buttons["Order Missing (2)"].enabled)
buttons["Order Missing (2)"]:OnClick()
buttons["Confirm (2)"]:OnClick()
assert(page.work.materials[1].missing==0 and page.work.materials[2].missing==0)
assert(page.work.materials[1].incoming==10 and page.work.materials[2].incoming==3)
C_Item.GetItemCount=function() return nil end
fire(nil,"BAG_UPDATE_DELAYED"); step(1); page:OnUpdate()
assert(page.work.blocked==2 and not buttons["Order Missing (0)"].enabled)
""")
print("Workshop multiple jobs, customer contribution, batch rounding, unknown recipes and selection passed")
smith.execute("""
act(7,"Mark as Ready",4)
slots[13]:OnMouseUp("LeftButton")
local panel=fields[1].parent.supply
assert(not panel.visible and not panel.controls.visible)
buttons.Close:OnClick()
slots[13]:OnMouseDown(); slots[13]:OnDragStart()
function api:IsMouseOver() return self==slots[7].parent end
slots[13]:OnDragStop()
assert(not buttons.Accept.parent.parent.supply.visible)
buttons.Accept:OnClick()
slots[7]:OnMouseUp("LeftButton")
assert(panel.visible and panel:pack()==slots[7].order.supply)
""")
print("Materials hidden for Ready and restored for rework passed")
reader.execute("""
local r=directory().recipes[123]
r.low=3; r.high=3
planOrder(7)
panel.controls.mode:OnClick()
assert(panel:pack()=="Materials Customer #123 x3-3 2450=2/2")
buttons["Create Order"]:OnClick()
for i=1,3 do if slots[i].order.qty==7 then slots[i]:OnMouseUp("LeftButton") end end
assert(panel.visible and shows("3 crafts") and shows("Short 3"))
buttons.Edit:OnClick()
assert(not panel.visible and not panel.controls.visible)
buttons.Close:OnClick()
r.partial=true
planOrder(7)
assert(not panel.visible and panel:pack()==nil)
assert(not panel.controls.mode.enabled and panel.controls.reason.text=="Incomplete recipe data")
buttons["Create Order"]:OnClick()
for i=1,3 do if not slots[i].order.supply then slots[i]:OnMouseUp("LeftButton") end end
assert(panel.visible and shows("Incomplete data"))
buttons.Close:OnClick()
""")
print("Batch rounding and incomplete recipe preview passed")
book_owner.execute("""
C_TradeSkillUI.GetAllRecipeIDs=nil
C_TradeSkillUI.GetFilteredRecipeIDs=function() return {124} end
C_TradeSkillUI.GetRecipeInfo=function(id) return {learned=true,name="Potion"} end
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(directory().recipes[123] and directory().recipes[124])
C_TradeSkillUI.IsTradeSkillLinked=function() return true end
C_TradeSkillUI.GetRecipeInfo=function(id) return {learned=false,name="Potion"} end
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(directory().recipes[124])
""")
print("Filtered scan preserves unrelated recipes and ignores linked trades passed")
classic=guild_client("Alchemist")
classic.execute(item_api+"""
function GetTradeSkillLine() return "Alchemy",150,225 end
function GetNumTradeSkills() return 2 end
function GetTradeSkillInfo(i) return "Potion",i==1 and "header" or "optimal" end
function GetTradeSkillItemLink(i) return "item:929" end
function GetTradeSkillRecipeLink(i) return "enchant:123" end
function GetTradeSkillNumMade(i) return 1,1 end
function GetTradeSkillNumReagents(i) return 1 end
function GetTradeSkillReagentItemLink(i,j) return "item:2450" end
function GetTradeSkillReagentInfo(i,j) return "Briarthorn",102,2 end
fire(nil,"TRADE_SKILL_SHOW"); timer()
assert(directory().source=="classic" and directory().recipes[123].materials[2450]==2)
""")
print("Classic profession window, header exclusion and ingredient counts passed")

# A complete profession must be applied atomically, behind live order traffic.
producer,viewer=guild_client("Alchemist"),guild_client("Apprentice")
for vm in (producer,viewer): vm.execute(item_api)
pump([producer,viewer])
producer.execute("""
C_TradeSkillUI={
 GetAllRecipeIDs=function() local ids={} for i=1,200 do ids[i]=i end return ids end,
 GetBaseProfessionInfo=function() return {name="Alchemy",skillLevel=300,maxSkillLevel=300} end,
 GetRecipeInfo=function(id) return {name="Recipe",learned=true} end,
 GetRecipeSchematic=function(id) return {outputItemID=929,quantityMin=1,quantityMax=1,
  reagentSlotSchematics={{quantityRequired=1,reagents={{itemID=2450}}}}} end
}
fire(nil,"TRADE_SKILL_SHOW")
for i=1,8 do timer(); assert(not directory()) end
timer(); assert(directory().recipes[200])
""")
pump([producer,viewer],5)
viewer.execute('assert(not directory())')
producer.execute("create(5)")
pump([producer,viewer],6)
viewer.execute('assert(not directory() and slots[1].order.qty==5)')
pump([producer,viewer],100)
viewer.execute('assert(directory().recipes[200] and directory().recipes[1])')
before=snapshot(viewer.globals().CraftsmensTerraceDB)
viewer=guild_client("Apprentice",before)
viewer.execute(item_api+'assert(directory().recipes[150].materials[2450]==1)')
producer.execute('fire(nil,"TRADE_SKILL_SHOW"); for i=1,9 do timer() end; step(.25); assert(#out==0)')
print("200-recipe atomic snapshot, live order priority, persistence and no duplicate scan traffic passed")

def stress(size=100, claims=20, missing=10):
    clients=[guild_client("User"+str(i),closed=i>claims) for i in range(size)]
    clients[0].execute("create(100)")
    pump(clients,50)
    for vm in clients:
        vm.execute('assert(#ledger().orders==1 and ledger().orders[1].qty==100)')
    for vm in clients[1:claims+1]:
        vm.execute('act(1,"Take Order",10)')
    # Ten listeners miss every claim, and must recover via the periodic check.
    pump(clients,48,lambda src,dst,msg: int(dst[4:])>=size-missing)
    for vm in clients[size-missing:]:
        vm.execute('assert(#ledger().orders==1)')
    pump(clients,630)
    expected=snapshot(clients[0].globals().ledger().journal)
    assert len(expected)==claims+1
    for vm in clients:
        assert snapshot(vm.globals().ledger().journal)==expected
        vm.execute('local total=0; for _,o in ipairs(ledger().orders) do assert(o.stage==2); total=total+o.qty end; assert(total==100 and #ledger().orders==10)')
    print(f"{size} clients, {claims} concurrent claims, {missing} disconnected listeners, 100 units and identical journals passed")

def audit():
    global code
    root='Player-123-Daelus.99900.1'
    base=old_order(2)
    edit=base.replace('777~1','777~2').replace('99900~0~CREATE~0','99920~0~EDIT~2').replace('P~~1~2','P~~1~3')
    z=f'Z~{root}~99910~99900~0~929~~Healing Potion~Daelus~0~2~0'
    def restored(bodies):
     guid='Player-123-Reader'
     return guild_client('Reader',{'guildBoards':{'Forever/Terrace/'+guid:dict(serial=1,journal=dict(enumerate(bodies)))}},elapsed=8*day)
    def big(n):
     return base.replace('~T~0~0',('~C~99900~1~'+'x'*120)*n+'~T~0~0')

    # Validate both restore orders, previous owner and third-party copies.
    for records in ([base,edit,z],[z,edit,base]):
        vm=restored(records)
        assert len(journal(vm))==2 and vm.globals().ledger().orders[1].qty==3
        assert z in vm.globals().ledger().held.values()
        again=guild_client("Reader",snapshot(vm.globals().CraftsmensTerraceDB),elapsed=9*day)
        assert journal(again)==journal(vm)
    for stamp in (99910,99920):
        vm=restored([base,edit,z.replace("99910",str(stamp))])
        assert len(journal(vm))==2
    for bad in [base.replace("99900~0~CREATE","9999999999~0~CREATE"),
                base.replace("P~~1~2","P~~1~10000"),base+"~V~10000000000~0",
                base.replace("~2~99900~","~2~9999999999~")]:
        vm=legacy_journal("Reader",[bad])
        assert not journal(vm) and vm.globals().ledger().invalid[1]==bad
    print("B6 conflicting backup, shuffled seal, time and amount bounds passed")

    chief=guild_client("Chief")
    chief.execute("create(1); settle()")
    for config,channel,expected in [("swap=true","Chief-Forever",0),("twins=true","Chief",0),
                                     ("twins=true","Chief-Other",0),("twins=true","Chief-Forever",1),
                                     ("","Chief",1)]:
        vm=guild_client("Reader")
        vm.execute(roster_ui+config+'; fire(nil,"GUILD_ROSTER_UPDATE")')
        for msg in chief.globals().out.values():
            vm.globals().fire(None,"CHAT_MSG_ADDON","CTerrace01",msg,"GUILD",channel)
        assert len(journal(vm))==expected,(config,channel)
    vm=guild_client("Reader")
    for msg in chief.globals().out.values(): deliver(vm.globals(),msg,"Chief")
    vm.execute('board:OnUpdate();assert(slots[1].tag.text:find("Unverified"))')
    print("B6 full, ambiguous, unavailable and contradictory roster identities passed")

    # Each body is legal B6, but takes >30 seconds at one fragment per tick.
    for interrupted in (False,True):
        sender=legacy_journal("Daelus",[big(310)])
        receiver=guild_client("Client")
        pump([sender,receiver],80)
        assert not journal(receiver)
        if interrupted:
            pump([sender,receiver],540,lambda *_: True)
            assert not journal(receiver)
            receiver.execute('cmd("sync")')
        pump([sender,receiver],900)
        assert journal(receiver)==journal(sender)
    print("B6 slow repair, interruption and eventual resync passed")

    # New orders arriving during a multi-page walk must not shift the cursor.
    sender=legacy_journal("Daelus",[old_order(1,i).replace("777~1~",f"777~{i}~") for i in range(1,55)])
    receiver=guild_client("Visitor")
    for _ in range(100):
        pump([sender,receiver],1)
        if journal(receiver): break
    assert 0<len(journal(receiver))<24
    sender.execute('create(3,"editing during sync")')
    pump([sender,receiver],550)
    assert journal(receiver)==journal(sender) and len(journal(sender))==55
    print("B6 multi-page sync during concurrent edit passed")

    # Force a real oversized EDIT using legal individual comments. The open form,
    # serial, ledger, visible quantity and original comments must survive failure.
    vm=legacy_journal("Daelus",[big(350)])
    before=snapshot(vm.globals().ledger())
    vm.execute("""
    act(1,"Edit")
    fields[2]:SetText("3")
    fields[3]:SetText(string.rep("ж",100))
    buttons.Save:OnClick()
    assert(fields[1].parent.parent:IsShown() and fields[2].text=="3")
    assert(slots[1].order.qty==2)
    """)
    assert snapshot(vm.globals().ledger())==before
    vm.execute('fields[3]:SetText("ok"); buttons.Save:OnClick(); assert(slots[1].order.qty==3)')
    assert len(journal(vm))==2
    print("Oversized edit remains a draft; shorter retry succeeds once")

    # Match the simulated picker (name + icon, no cached item ID).
    vm=legacy_journal("Daelus",[big(350).replace("929~~~","~~Interface%5CIcons%5CINV_Potion_51~")])
    before=snapshot(vm.globals().ledger())
    vm.execute("""
    create(1,string.rep("ж",100))
    assert(fields[1].parent.parent:IsShown() and fields[3].text==string.rep("ж",100))
    """)
    assert snapshot(vm.globals().ledger())==before
    vm.execute("""
    fields[3]:SetText("ok"); buttons["Create Order"]:OnClick()
    assert(not fields[1].parent.parent:IsShown() and slots[1].order.qty==3)
    """)
    assert len(journal(vm))==2

    # A valid prefix commits once; invalid rows and the suffix remain retryable.
    cart=guild_client("Shopper")
    cart.execute(basket_ui+"""
    buttons["+ New Order"]:OnClick(); basketForm(5,"first"); buttons["Add to Basket"]:OnClick()
    board.sideTabs.Basket:OnClick()
    for _,note in ipairs({"second","third"}) do
        buttons["+ Add Item"]:OnClick(); basketForm(5,note); buttons["Add Item"]:OnClick()
    end
    local rows=myBasket().rows
    rows[2].reward=10000000000
    buttons["Publish All"]:OnClick()
    assert(#rows==2 and rows[1].note=="second" and rows[2].note=="third")
    assert(ledger().orders[1].qty==5 and ledger().orders[1].reward==10000)
    rows[1].reward=10000
    buttons["Publish All"]:OnClick()
    assert(#rows==0 and ledger().orders[1].qty==15 and ledger().orders[1].reward==30000)
    """)
    assert len(journal(cart))==3
    print("Basket prefix and exact retry balance passed")

    for lang,unit,reset in (("enUS","days","Reset Filters"),("ukUA","днів","Скинути фільтри"),("ruRU","дней","Сбросить фильтры")):
        vm=guild_client("Reader",dict(language=lang))
        vm.globals().periodLabel="30 "+unit
        vm.globals().resetLabel=reset
        vm.execute("""
        board.sideTabs.History:OnClick()
        local periodButton=buttons[periodLabel]
        assert(periodButton)
        periodButton:OnClick(); assert(periodButton.text~=periodLabel)
        buttons[resetLabel]:OnClick(); assert(periodButton.text==periodLabel)
        """)
    print("History default and reset labels in three locales passed")

    def interruptions(participants):
        owner,worker,listener=participants
        owner.execute('buttons["+ New Order"]:OnClick(); fields[1]:SetText("Healing Potion"); fields[2]:SetText("7"); fields[6]:SetText("11"); buttons["Create Order"]:OnClick()')
        pump(participants,50)
        worker.execute('act(1,"Take Order",3)')
        def repeat(src,dst,msg):
            if dst=="Watcher": return True
            if dst!=src:
                deliver((worker if dst=="Worker" else owner).globals(),msg,src)
            return False
        pump(participants,40,repeat)
        worker.execute('act(7,"Mark as Ready",3)')
        pump([owner,worker],24)
        owner.execute('act(13,"Confirm Receipt",3)')
        pump([owner,worker],30)
        pump([worker,listener],520)
        for member in participants:
            assert journal(member)==journal(owner)
            member.execute("""
            local n,reward,open,done=0,0,0,0
            for _,o in ipairs(ledger().orders) do
                n=n+o.qty; reward=reward+(o.reward or 0)
                if o.stage==1 then open=open+o.qty end
                if o.stage==5 then done=done+o.qty end
            end
            assert(n==7 and open==4 and done==3 and reward==11)
            """)
    interruptions([guild_client(n) for n in ("Owner","Worker","Watcher")])
    print("Three clients: duplicate delivery, disconnected listener, offline owner, quantity and reward passed")

    # Exercise real UI with reduced budgets. No production limit is edited.
    def constrained(name):
        global code
        original=code
        try:
            code=original+"\nAuditNet=net; AuditBook=book"
            return guild_client(name)
        finally:
            code=original

    vm=constrained("Budget")
    vm.execute("""
    AuditNet.limits.events=0
    create(4,"retry me")
    assert(#ledger().orders==0 and ledger().serial==0 and fields[1].parent.parent:IsShown())
    assert(fields[3].text=="retry me")
    AuditNet.limits.events=1
    buttons["Create Order"]:OnClick()
    assert(#ledger().orders==1 and ledger().serial==1)
    create(5,"second")
    assert(ledger().orders[1].qty==4 and fields[1].parent.parent:IsShown())
    assert(#ledger().comments[ledger().orders[1].root]==1)
    AuditNet.limits.events=2
    buttons["Create Order"]:OnClick()
    assert(#ledger().orders==1 and ledger().orders[1].qty==9)
    """)
    sender=legacy_journal("Daelus",[edit])
    vm=constrained("Reader")
    vm.execute('AuditNet.limits.orphans=0')
    pump([sender,vm],96)
    assert not journal(vm)
    owner=legacy_journal("Owner",[base,edit])
    pump([owner,vm],640)
    assert journal(vm)==journal(owner) and vm.globals().ledger().orders[1].qty==3
    source=constrained("Maker")
    source.execute("""
    local dir=AuditBook.directory()
    local t={guid=UnitGUID(),name=player,at=stamp,label="Alchemy",source="all",rank=300,cap=300,recipes={}}
    for i=1,200 do t.recipes[i]={output=929,low=1,high=1,materials={}} end
    AuditBook.publish(dir,UnitGUID().."/Alchemy",t)
    """)
    vm=constrained("Listener")
    vm.execute("AuditNet.limits.recipes=199")
    pump([source,vm],180)
    vm.execute("assert(not next(AuditBook.directory())); AuditNet.limits.recipes=200")
    source.execute('cmd("sync")')
    pump([source,vm],180)
    vm.execute("local _,t=next(AuditBook.directory()); assert(t and t.recipes[200])")
    print("B6 journal refusal and merge retry, orphan recovery and profile budget passed")

    # A matching direct report must come from the customer's roster identity.
    owner=guild_client("Chief")
    owner.execute("create(2); settle()")
    observer=guild_client("Observer")
    observer.execute(roster_ui+'; fire(nil,"GUILD_ROSTER_UPDATE")')
    for msg in owner.globals().out.values():
        if ":V~" not in msg: deliver(observer.globals(),msg,"Chief")
    trust(observer,"Verified")
    observer.execute('step(95); swap=true; fire(nil,"GUILD_ROSTER_UPDATE")')
    owner.execute('step(95);out={};cmd("sync");settle()')
    for msg in owner.globals().out.values():
        if ":V~" in msg: deliver(observer.globals(),msg,"Chief")
    trust(observer,"Witnessed")
    print("Roster mismatch cannot renew a prior direct report")

    # Deferred repair paints must not close an unrelated New Order draft.
    reader=guild_client("Reading")
    reader.execute('buttons["+ New Order"]:OnClick(); fields[3]:SetText("keep")')
    pump([legacy_journal("Archive",[base,edit]),reader],96)
    reader.execute('assert(fields[1].parent.parent:IsShown() and fields[3].text=="keep" and slots[1].order.qty==3)')
    print("Repair refresh preserves unrelated drafts")

    # Optional local compatibility run against the audited release (not needed
    # in shallow CI checkouts). Invoke with python tests/board.py --mixed-b6.
    import sys
    if "--mixed-b6" in sys.argv:
        import subprocess
        fixed=code
        try:
            for version,ref in (("0.9.1","25215cddeb3e3d9d0a04a4245acf6b76f02ecd07"),
                                ("0.9.3","b6e4e8f814ae058809cb8a8b546ae62f573566f8")):
                original=subprocess.check_output(["git","show",ref+":Core.lua"]).decode("utf8")
                for i in range(3):
                    party=[]
                    for pos,n in enumerate(("Owner","Worker","Watcher")):
                        code=original if pos==i else fixed
                        party.append(guild_client(n))
                    interruptions(party)
                    print(version,"mixed client passed",i)
        finally:
            code=fixed

if __name__=="__main__":
    audit()
    import sys
    if "--scale" in sys.argv:
        volume(1000,10000)
        stress(250,50,25)
    else:
        volume()
        stress()
