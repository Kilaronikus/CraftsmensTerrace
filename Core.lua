local addon = ...
local prefix, version = "CTerrace01", "0.2.2a"
local frame = CreateFrame("Frame")
local peers, recent = {}, {}
local db, registered, token, started, panel, box
local sent, received, replies = 0, 0, 0
local last = "idle"
local registration, verification, storage, persistence
local prefixResults = Enum and Enum.RegisterAddonMessagePrefixResult
local sendResults = Enum and Enum.SendAddonMessageResult
local defaultPrefix = { Success = 0, DuplicatePrefix = 1, InvalidPrefix = 2, MaxPrefixes = 3 }
local L = { title = "Craftsmen's Terrace", copy = "Ctrl+C to copy  |  Esc to close",
  hint = "/cterrace ping   /cterrace users   /cterrace test   /cterrace sync" }
local function say(s) print("|cffedbc66CT|r " .. s) end
local function describe(ok, value, codes)
    if not ok then return "API error" end
    if type(value) == "number" and codes then
        for name, code in pairs(codes) do
            if code == value then return value.." ("..name..")" end
        end
    end
    return tostring(value).." ("..type(value)..")"
end
local function registerPrefix()
    local chat = C_ChatInfo or {}
    local codes = prefixResults or defaultPrefix
    registered, registration, verification = false, "missing", "missing"
    if type(chat.RegisterAddonMessagePrefix) == "function" then
        local ok, r = pcall(chat.RegisterAddonMessagePrefix, prefix)
        registration = describe(ok, r, codes)
        registered = ok and (r == true or (type(r) == "number" and
            (r == codes.Success or r == codes.DuplicatePrefix)))
    end
    if type(chat.IsAddonMessagePrefixRegistered) == "function" then
        local ok, active = pcall(chat.IsAddonMessagePrefixRegistered, prefix)
        verification = describe(ok, active)
        if ok and type(active) == "boolean" then registered = active end
    end
    if registered then frame:RegisterEvent("CHAT_MSG_ADDON") end
end
local function send(msg)
    if not registered or not IsInGuild() then last = "Unavailable: check guild and prefix" return false end
    if type(C_ChatInfo.SendAddonMessage) ~= "function" then last = "SendAddonMessage missing" return false end
    sent = sent + 1
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, msg, "GUILD")
    last = "Send result = "..describe(ok, result, sendResults)
    return ok and (result == true or result == (sendResults and sendResults.Success or 0))
end
local function report()
    local v,b,d,i = GetBuildInfo()
    local rows = {L.title.." "..version, v.." / "..b.." / "..d.." / TOC "..i,
        "Locale = "..GetLocale().."   Guild = "..tostring(IsInGuild()),
        "Prefix registered = "..tostring(registered).."   Prefix = "..prefix,
        "RegisterAddonMessagePrefix = "..registration.."   Enum = "..type(prefixResults),
        "IsAddonMessagePrefixRegistered = "..verification,
        "SendAddonMessage = "..type(C_ChatInfo and C_ChatInfo.SendAddonMessage),
        "C_TradeSkillUI = "..type(C_TradeSkillUI).."   C_GuildInfo = "..type(C_GuildInfo),
        "Send attempts = "..sent.."   Received = "..received.."   Peers = "..replies,
        "SavedVariables = "..storage.."   Loads = "..db.loads,
        "Local test = "..tostring(db.test or "none").."   Persistence = "..persistence, last}
    db.report = table.concat(rows,"\n")
    return db.report
end
local function show()
    if not panel then
        panel = CreateFrame("Frame",nil,UIParent)
        panel:SetSize(620,410)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        local bg = panel:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.04,.05,.08,.98)
        local function label(y,s)
            local f = panel:CreateFontString(nil,"OVERLAY","GameFontNormal")
            f:SetPoint("TOP",0,y)
            f:SetText(s)
        end
        label(-16,L.copy)
        label(-380,L.hint)
        local close = CreateFrame("Button",nil,panel,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        close:SetScript("OnClick",function() panel:Hide() end)
        box = CreateFrame("EditBox",nil,panel)
        box:SetMultiLine(true)
        box:SetFontObject(ChatFontNormal)
        box:SetSize(576,320)
        box:SetPoint("TOPLEFT",22,-44)
        box:SetAutoFocus(false)
        box:SetScript("OnEscapePressed",function() panel:Hide() end)
    end
    panel:Show()
    box:SetText(report())
    box:SetFocus()
    box:HighlightText()
end
local function probe(mode)
    if started and GetTime()-started < 10 then say("Wait 10 seconds between probes.") return end
    peers, replies, started = {}, 0, GetTime()
    token = mode..math.random(100000,999999)
    if send("Q"..token) then
        say("Checking guild peers for 10 seconds...")
        local id = token
        C_Timer.After(10,function()
            if token == id then token = nil say("Other clients responding: "..replies) end
        end)
    else token = nil say(last) end
end
-- The preview stays in the existing TOC entry so a running client can /reload.
local board
local B = {
    columns = {"Open", "In Progress", "Ready"},
    preview = "Order Board  |  Local only",
    hint = "Click a card for details and actions. Orders stay on this character.",
    new = "+ New Order", kinds = {"Craft","Supply","Service"},
    actions = {"Take Order","Mark as Ready","Confirm Receipt"},
    secondary = {"Cancel Order","Release Order","Back to Work"},
    empty = "No orders", guild = "Guild", hide = "Hide Samples", display = "Show Samples",
    debug = "Diagnostics", customer = "Customer", crafter = "Crafter",
    duration = "Completed in", elapsed = "Time since posted", part = "Part of order",
}
local function now()
    return GetServerTime and GetServerTime() or time()
end
local function duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    local days = math.floor(seconds / 86400)
    return (days > 0 and days.."d " or "") ..
        string.format("%02d:%02d:%02d", math.floor(seconds/3600)%24, math.floor(seconds/60)%60, seconds%60)
end

-- The sample board is rebuilt on reload. Never insert its rows into localBoards.
local function samples(epoch)
    local rows = {}
    local function add(stage,id,item,icon,qty,customer,age,crafter,finished,guild)
        local span=finished or age
        local posted=epoch-age
        rows[#rows+1] = {stage=stage, id=id, root=id:match("^%d+"), item=item, sample=true, kind=1,
            accepted=stage>=2 and posted+math.floor(span/3) or nil,
            ready=stage>=3 and posted+math.floor(2*span/3) or nil,
            icon="Interface\\Icons\\"..icon, qty=qty, customer=customer, crafter=crafter,
            posted=epoch-age, finished=finished and epoch-age+finished, guild=guild}
    end
    add(1,"0127","Iron Bar","INV_Ingot_Iron",500,"Arthur",5055,nil,nil,true)
    add(1,"0128","Healing Potion","INV_Potion_51",30,"Arthur",900)
    add(1,"0129","Silk Cloth","INV_Fabric_Silk_01",120,"Uther",650)
    add(1,"0130","Linen Bag","INV_Misc_Bag_01",4,"Jaina",505)
    add(1,"0131","Mana Potion","INV_Potion_72",40,"Thrall",310)
    add(1,"0132","Healing Potion","INV_Potion_51",20,"Uther",176)
    add(1,"0133","Copper Bar","INV_Ingot_02",100,"Jaina",42)
    add(1,"0134","Heavy Leather","INV_Misc_LeatherScrap_07",60,"Arthur",26)
    add(2,"0127-1","Iron Bar","INV_Ingot_Iron",300,"Arthur",5055,"Thrall",nil,true)
    add(2,"0124","Greater Healing Potion","INV_Potion_52",50,"Uther",91234,"Jaina")
    add(2,"0126","Linen Bag","INV_Misc_Bag_01",6,"Thrall",7212,"Arthur")
    add(3,"0127-2","Iron Bar","INV_Ingot_Iron",200,"Arthur",5055,"Jaina",nil,true)
    add(3,"0125","Mana Potion","INV_Potion_72",10,"Jaina",8432,"Uther")
    return rows
end

local function fill(parent,r,g,b,a,inset,layer)
    local t = parent:CreateTexture(nil,layer or "BACKGROUND")
    inset = inset or 0
    t:SetPoint("TOPLEFT",inset,-inset)
    t:SetPoint("BOTTOMRIGHT",-inset,inset)
    t:SetColorTexture(r,g,b,a)
    return t
end
local function textAt(parent,font,x,y,width,align)
    local label = parent:CreateFontString(nil,"OVERLAY",font)
    label:SetPoint("TOPLEFT",x,-y)
    label:SetWidth(width)
    label:SetJustifyH(align or "LEFT")
    label:SetWordWrap(false)
    return label
end
local function button(parent,x,y,width,caption,click)
    local btn = CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    btn:SetPoint("TOPLEFT",x,-y)
    btn:SetSize(width,24)
    btn:SetText(caption)
    btn:SetScript("OnClick",click)
    return btn
end
local function strip(parent,x,y,width,height,r,g,b,layer)
    local t = parent:CreateTexture(nil,layer or "BORDER")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetSize(width,height)
    t:SetColorTexture(r,g,b,1)
    return t
end
local function inventorySlot(parent,x,y,size)
    local icon = parent:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",x,-y)
    icon:SetSize(size,size)
    icon:SetTexCoord(.06,.94,.06,.94)
    local rim = parent:CreateTexture(nil,"OVERLAY")
    rim:SetPoint("CENTER",icon,"CENTER")
    rim:SetSize(size*1.64,size*1.64)
    rim:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    return icon
end
-- Local sandbox: the same character can play both roles until guild sync arrives.
local function localOrders()
    local key = UnitGUID("player")
    if not key then return end
    db.localBoards = db.localBoards or {}
    db.localBoards[key] = db.localBoards[key] or {serial=0,orders={}}
    return db.localBoards[key]
end
-- Keep stage 5 for compatibility with previously archived records.
local function migrateBoards(boards)
    for _,data in pairs(boards or {}) do
        for _,o in ipairs(data.orders or {}) do
            if o.stage==4 then
                o.stage=5
                o.archived=o.archived or o.finished or now()
            elseif o.stage<=3 and o.since then
                if o.stage==1 then o.opened=o.since end
                o.since,o.spent=nil,nil
            end
        end
    end
end
local function phaseTime(o,i,stamp)
    local first,last
    if i==1 then
        first,last=o.opened or o.posted,o.accepted
    elseif i==2 then
        first,last=o.accepted,o.ready
    else
        first,last=o.ready,o.finished
    end
    return first and math.max(0,(last or stamp)-first) or 0
end
local function transition(o,primary)
    local stage = o.stage
    local stamp=now()
    if primary then
        if stage==1 then o.crafter,o.accepted = UnitName("player"),stamp
        elseif stage==2 then o.ready = stamp
        elseif stage==3 then
            o.stage,o.finished,o.archived=5,stamp,stamp
            return
        else return end
        o.stage = stage+1
    elseif stage==1 then
        o.stage,o.cancelled = 6,stamp
    elseif stage==2 then
        o.stage,o.crafter,o.accepted = 1,nil,nil
        o.opened,o.ready=stamp,nil
    elseif stage==3 then
        -- Keep the acceptance time: waiting in Ready counts when work resumes.
        o.stage,o.ready = 2,nil
    end
end

local function itemSearch(f,name,qty,note,data,examples)
    local menu=CreateFrame("Frame",nil,f)
    menu:SetPoint("TOPLEFT",name,"BOTTOMLEFT",-5,-1)
    menu:SetFrameLevel(f:GetFrameLevel()+8)
    menu:EnableMouse(true)
    fill(menu,.6,.43,.19,1)
    fill(menu,.075,.055,.035,1,1,"BORDER")
    local options,index,keys={}, {}, {}
    local function add(title,icon,id)
        if not title or title=="" or title:find("|",1,true) then return end
        local key=title:lower()
        if not index[key] then keys[#keys+1]=key end
        if not index[key] or id then index[key]={title=title,icon=icon,id=id} end
    end
    local function rebuild()
        menu:Hide()
        index,keys={},{}
        for _,o in ipairs(examples) do add(o.item,o.icon) end
        for _,o in ipairs(data.orders) do add(o.item,o.icon,o.itemID) end
        local bags=C_Container or {}
        local count=bags.GetContainerNumSlots or GetContainerNumSlots
        local link=bags.GetContainerItemLink or GetContainerItemLink
        local info=(C_Item and C_Item.GetItemInfo) or GetItemInfo
        if count and link and info then
            for bag=0,NUM_BAG_SLOTS or 4 do
                for slot=1,count(bag) or 0 do
                    local item=link(bag,slot)
                    if item then
                        local title,_,_,_,_,_,_,_,_,icon=info(item)
                        add(title or item:match("%[(.-)%]"),icon,tonumber(item:match("item:(%d+)")))
                    end
                end
            end
        end
        table.sort(keys)
    end
    local function choose(entry)
        name:SetText(entry.title)
        menu:Hide()
        qty:SetFocus()
        qty:HighlightText()
    end
    for i=1,6 do
        local b=CreateFrame("Button",nil,menu)
        b:SetPoint("TOPLEFT",2,-2-(i-1)*26)
        b:SetSize(306,26)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(22,22)
        b.icon:SetPoint("LEFT",3,0)
        b.label=textAt(b,"GameFontHighlight",32,6,269)
        fill(b,1,.72,.2,.27,0,"HIGHLIGHT")
        b:SetScript("OnClick",function(self) choose(self.entry) end)
        options[i]=b
    end
    local function suggest(self,user)
        local prefixText=self:GetText():lower():match("^%s*(.-)%s*$")
        if not user or prefixText=="" then menu:Hide() return end
        local n=0
        for _,key in ipairs(keys) do
            if key:sub(1,#prefixText)==prefixText then
                n=n+1
                local b=options[n]
                b.entry=index[key]
                b.icon:SetTexture(b.entry.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                b.label:SetText(b.entry.title)
                b:Show()
                if n==#options then break end
            end
        end
        for i=n+1,#options do options[i]:Hide() end
        if n==0 then menu:Hide() return end
        menu:SetSize(310,n*26+4)
        menu:Show()
    end
    name:SetScript("OnTextChanged",suggest)
    name:SetScript("OnEnterPressed",function()
        if menu:IsShown() then choose(options[1].entry) else qty:SetFocus() end
    end)
    name:SetScript("OnEscapePressed",function()
        if menu:IsShown() then menu:Hide() else name:ClearFocus() end
    end)
    name:SetScript("OnTabPressed",function() menu:Hide() qty:SetFocus() qty:HighlightText() end)
    qty:SetScript("OnEditFocusGained",function() menu:Hide() end)
    note:SetScript("OnEditFocusGained",function() menu:Hide() end)
    name:SetScript("OnReceiveDrag",function()
        local cursor,id,link=GetCursorInfo()
        if cursor~="item" then return end
        local info=(C_Item and C_Item.GetItemInfo) or GetItemInfo
        if not info then return end
        local title,_,_,_,_,_,_,_,_,icon=info(link or id)
        if title then
            add(title,icon,id)
            choose(index[title:lower()])
            ClearCursor()
        end
    end)
    menu:Hide()
    return rebuild,function(item) return index[item:lower()] end,menu
end

-- Only the moved part changes stage. The original retains its clocks and ID.
local function movePart(store,o,forward,amount)
    local list=store.orders
    if not amount or amount<1 or amount>o.qty or amount%1~=0 or
       (o.partial==false and amount~=o.qty) or not B.columns[o.stage] then return end
    local position,remaining
    for i,row in ipairs(list) do
        if row==o then position=i end
        if not forward and o.stage==2 and row.stage==1 and row.root==o.root
            and row.item==o.item and row.itemID==o.itemID and row.kind==o.kind
            and row.note==o.note and row.partial==o.partial and row.qty+amount<=9999 then
            remaining=row
        end
    end
    if not position then return end
    -- A release restores the open balance of this specific order only.
    if remaining then
        remaining.qty=remaining.qty+amount
        if amount==o.qty then table.remove(list,position) else o.qty=o.qty-amount end
        return remaining
    end
    local moved=o
    if amount<o.qty then
        moved={}
        for k,v in pairs(o) do moved[k]=v end
        store.partSerial=(store.partSerial or 0)+1
        moved.id=o.root.."-P"..store.partSerial
        moved.qty=amount
        o.qty=o.qty-amount
        table.insert(list,1,moved)
    end
    transition(moved,forward)
    return moved
end

local function quantityDialog(w,data,examples,refresh)
    local demo={orders=examples}
    local mask=CreateFrame("Frame",nil,w)
    mask:SetAllPoints(w)
    mask:SetFrameLevel(w:GetFrameLevel()+30)
    mask:EnableMouse(true)
    mask:EnableMouseWheel(true)
    fill(mask,0,0,0,.64,7)
    local f=CreateFrame("Frame",nil,mask)
    f:SetPoint("CENTER")
    f:SetSize(366,254)
    fill(f,.63,.47,.24,1)
    fill(f,.085,.062,.044,1,2,"BORDER")
    local heading=textAt(f,"GameFontNormalLarge",10,15,346,"CENTER")
    local icon=inventorySlot(f,24,50,36)
    local item=textAt(f,"GameFontNormal",74,50,270)
    local details=textAt(f,"GameFontHighlight",74,70,270)
    local message=textAt(f,"GameFontHighlightSmall",10,181,346,"CENTER")
    local input=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    input:SetSize(78,24)
    input:SetPoint("TOPLEFT",113,-106)
    input:SetAutoFocus(false)
    input:SetMaxLetters(8)
    input:SetJustifyH("CENTER")
    local slider=CreateFrame("Slider",nil,f)
    slider:SetSize(270,20)
    slider:SetPoint("TOP",0,-146)
    slider:SetOrientation("HORIZONTAL")
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    strip(slider,0,8,270,4,.49,.34,.14)
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:GetThumbTexture():SetSize(26,26)
    local order,forward,stage,limit,busy
    local function read()
        local s=input:GetText()
        if not s:match("^%d+$") then return end
        local n=tonumber(s)
        if n and n>=1 and n<=limit then return n end
    end
    local function sync(n,typing)
        if busy or not order then return end
        if not n then
            message:SetText("Enter a whole quantity from 1 to "..limit..".")
            return
        end
        busy=true
        n=math.max(1,math.min(limit,math.floor(n+.5)))
        if not typing then input:SetText(tostring(n)) end
        slider:SetValue(n)
        message:SetText("Remaining in "..B.columns[stage]..": "..(limit-n))
        busy=false
    end
    input:SetScript("OnTextChanged",function(_,user) if user then sync(read(),true) end end)
    slider:SetScript("OnValueChanged",function(_,n) sync(n) end)
    button(f,66,106,34,"-",function() sync((read() or 1)-1) end)
    button(f,199,106,34,"+",function() sync((read() or 0)+1) end)
    button(f,239,106,61,"Max",function() sync(limit) end)
    local function accept()
        if not order then return end
        local n=read()
        if not n then sync(nil) return end
        local moved
        if order.stage==stage and order.qty==limit then
            moved=movePart(order.sample and demo or data,order,forward,n)
        end
        mask:Hide()
        if not moved then say("Order changed. Select the card again.") end
        refresh(moved)
    end
    local function cancel() mask:Hide() end
    button(f,44,211,132,"Accept",accept)
    button(f,190,211,132,"Cancel",cancel)
    input:SetScript("OnEnterPressed",accept)
    input:SetScript("OnEscapePressed",cancel)
    mask:SetScript("OnHide",function() order=nil input:ClearFocus() end)
    mask:Hide()
    local function request(o,first)
        if o.qty==1 or o.partial==false or (o.stage==1 and not first) then
            refresh(movePart(o.sample and demo or data,o,first,o.qty))
            return
        end
        order,forward,stage,limit=o,first,o.stage,o.qty
        heading:SetText(first and B.actions[stage] or B.secondary[stage])
        item:SetText(o.item)
        icon:SetTexture(o.icon)
        details:SetText(o.customer.."   |   Available: "..limit)
        mask:Show()
        slider:SetMinMaxValues(1,limit)
        sync(limit)
        input:SetFocus()
        input:HighlightText()
    end
    return request,mask
end

local function orderDialog(w,data,refresh,examples,request)
    local mask = CreateFrame("Frame",nil,w)
    mask:SetAllPoints(w)
    mask:SetFrameLevel(w:GetFrameLevel()+15)
    mask:EnableMouse(true)
    mask:EnableMouseWheel(true)
    fill(mask,0,0,0,.64,7)
    local f = CreateFrame("Frame",nil,mask)
    f:SetSize(454,332)
    f:SetPoint("CENTER")
    fill(f,.63,.47,.24,1)
    fill(f,.085,.062,.044,1,2,"BORDER")
    local heading = textAt(f,"GameFontNormalLarge",20,16,414,"CENTER")
    local info = textAt(f,"GameFontHighlightSmall",20,46,414,"CENTER")
    local warning = textAt(f,"GameFontNormal",16,253,422,"CENTER")
    local values = {}
    local function field(label,y,limit)
        textAt(f,"GameFontNormal",20,y+4,92):SetText(label)
        local e = CreateFrame("EditBox",nil,f,"InputBoxTemplate")
        e:SetPoint("TOPLEFT",124,-y)
        e:SetSize(301,24)
        e:SetAutoFocus(false)
        e:SetMaxLetters(limit)
        e:SetScript("OnEscapePressed",function() mask:Hide() end)
        values[e]=textAt(f,"GameFontHighlight",124,y+4,305)
        return e
    end
    local name = field("Order",82,80)
    local qty = field("Quantity",122,8)
    local note = field("Comment",162,120)
    local rebuild,lookup,menu=itemSearch(f,name,qty,note,data,examples)
    local kind, current, editing, confirming
    local partial=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
    partial:SetPoint("TOPLEFT",17,-226)
    partial:SetSize(25,25)
    textAt(partial,"GameFontNormal",28,6,300):SetText("Allow partial fulfillment")
    local timing={}
    for i=1,3 do timing[i]=textAt(f,"GameFontHighlightSmall",8+146*(i-1),234,145,"CENTER") end
    local function updateTiming(stamp)
        if current then
            local o=current
            info:SetText(o.customer..(o.crafter and " > "..o.crafter or "")..
                "   |   Total "..duration((o.finished or stamp)-o.posted))
        end
        for i,label in ipairs(timing) do
            if current and not editing and i<=current.stage then
                local color=i==current.stage and "|cffffcc44" or "|cffdddddd"
                label:SetText(color..B.columns[i].." "..duration(phaseTime(current,i,stamp)).."|r")
            else label:SetText("") end
        end
    end
    textAt(f,"GameFontNormal",20,206,90):SetText("Type")
    local types = {}
    local function selectKind(n)
        kind=n
        for i,b in ipairs(types) do
            b:SetText(i==n and ("[ "..B.kinds[i].." ]") or B.kinds[i])
        end
    end
    for i,title in ipairs(B.kinds) do
        types[i]=button(f,119+(i-1)*104,202,100,title,function() selectKind(i) end)
    end
    local primary,secondary,edit,duplicate
    local function open(o,mode)
        current,editing,confirming = o,mode~=nil,false
        menu:Hide()
        mask:Show()
        warning:SetText("")
        local creating = not o or mode=="copy"
        if creating then current=nil end
        if not editing and not o.sample then duplicate:Show() else duplicate:Hide() end
        updateTiming(now())
        heading:SetText(creating and "New Order" or ((o.sample and "Sample " or "").."#"..o.id.."   "..B.columns[o.stage]))
        if creating then info:SetText("Local order for "..UnitName("player")) end
        name:SetText(o and o.item or "")
        qty:SetText(o and tostring(o.qty) or "1")
        note:SetText(o and o.note or "")
        for e,label in pairs(values) do
            e:SetCursorPosition(0)
            if editing then
                label:Hide()
                e:Show()
            else
                e:Hide()
                label:SetText(e:GetText())
                label:Show()
            end
        end
        selectKind(o and o.kind or 1)
        for _,b in ipairs(types) do b:SetEnabled(editing) end
        if editing then
            partial:Show()
            partial:SetChecked(not o or o.partial~=false)
            rebuild()
            primary:SetText(creating and "Create Order" or "Save")
            secondary:Hide()
            edit:Hide()
            name:SetFocus()
        else
            partial:Hide()
            primary:SetText(B.actions[o.stage])
            secondary:SetText(B.secondary[o.stage])
            if o.sample and o.stage==1 then secondary:Hide() else secondary:Show() end
            if o.stage==3 then warning:SetText("Confirming receipt archives this order.") end
            if not o.sample and o.stage==1 then edit:Show() else edit:Hide() end
        end
    end
    local function apply(first)
        local o=current
        if editing then
            local item = name:GetText():match("^%s*(.-)%s*$")
            local amount = tonumber(qty:GetText())
            if item=="" or item:find("[|%c]") or note:GetText():find("[|%c]") then
                warning:SetText("Enter a name and use plain text only.")
                return
            end
            if not qty:GetText():match("^%d+$") or not amount or amount<1 or amount>9999 then
                warning:SetText("Enter a whole quantity from 1 to 9999.")
                return
            end
            if not o then
                data.serial=data.serial+1
                local id=string.format("L%04d",data.serial)
                o={id=id,root=id,customer=UnitName("player"),posted=now(),stage=1}
                table.insert(data.orders,1,o)
            end
            o.item,o.qty,o.kind,o.note=item,amount,kind,note:GetText()
            o.partial=not not partial:GetChecked()
            local match=lookup(item)
            o.itemID=match and match.id
            o.icon=match and match.icon or "Interface\\Icons\\INV_Misc_Note_01"
        else
            if not first and o.stage==1 and not confirming then
                confirming=true
                warning:SetText("Click Cancel Order again to confirm.")
                return
            end
            mask:Hide()
            request(o,first)
            return
        end
        mask:Hide()
        refresh(o)
    end
    primary=button(f,12,288,135,"",function() apply(true) end)
    secondary=button(f,149,288,135,"",function() apply(false) end)
    edit=button(f,286,288,68,"Edit",function() open(current,"edit") end)
    duplicate=button(f,347,12,96,"Duplicate",function() open(current,"copy") end)
    button(f,356,288,86,"Close",function() mask:Hide() end)
    qty:SetScript("OnTabPressed",function() note:SetFocus() end)
    note:SetScript("OnTabPressed",function() name:SetFocus() end)
    mask:SetScript("OnHide",function()
        name:ClearFocus()
        qty:ClearFocus()
        note:ClearFocus()
    end)
    mask:Hide()
    return open,mask,updateTiming
end
local function createBoard()
    local data = localOrders()
    if not data then say("Character not ready. Try again in a moment.") return end
    local open,mask,updateTiming,request,quantityMask
    local prefs = type(db.preview)=="table" and db.preview or {}
    db.preview = prefs
    if prefs.localMode==nil then prefs.hidden,prefs.localMode=true,true end
    local rows = samples(now())
    local w = CreateFrame("Frame","CraftsmensTerraceBoard",UIParent,
        BackdropTemplateMixin and "BackdropTemplate" or nil)
    local width=28+#B.columns*273
    w:SetSize(width,554)
    local function fit()
        w:SetScale(math.min(1,(UIParent:GetWidth()-24)/width,(UIParent:GetHeight()-24)/554))
    end
    fit()
    w:SetPoint("CENTER",UIParent,"CENTER",tonumber(prefs.x) or 0,tonumber(prefs.y) or 0)
    w:SetFrameStrata("DIALOG")
    w:EnableMouse(true)
    w:SetMovable(true)
    w:SetClampedToScreen(true)
    fill(w,.085,.062,.044,1,6)
    if w.SetBackdrop then
        w:SetBackdrop({edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border",edgeSize=28})
        w:SetBackdropBorderColor(1,.82,.53,1)
    end
    strip(w,17,51,width-34,1,.54,.37,.15)
    strip(w,17,499,width-34,1,.54,.37,.15)
    table.insert(UISpecialFrames,"CraftsmensTerraceBoard")
    local title = CreateFrame("Frame",nil,w)
    title:SetPoint("TOPLEFT",14,-12)
    title:SetSize(width-65,40)
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart",function() w:StartMoving() end)
    title:SetScript("OnDragStop",function()
        w:StopMovingOrSizing()
        local x,y = w:GetCenter()
        local px,py = UIParent:GetCenter()
        prefs.x,prefs.y = x-px/w:GetScale(),y-py/w:GetScale()
    end)
    local portrait=title:CreateTexture(nil,"ARTWORK")
    portrait:SetSize(40,40)
    portrait:SetPoint("TOPLEFT",7,2)
    if SetPortraitToTexture then
        SetPortraitToTexture(portrait,"Interface\\Icons\\Trade_BlackSmithing")
    else portrait:SetTexture("Interface\\Icons\\Trade_BlackSmithing") end
    local ring=title:CreateTexture(nil,"OVERLAY")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetSize(72,72)
    ring:SetPoint("TOPLEFT",portrait,"TOPLEFT",-6,6)
    textAt(title,"GameFontNormalLarge",60,10,320):SetText(L.title)
    textAt(title,"GameFontHighlight",width/2-120,12,240,"CENTER"):SetText(B.preview)
    textAt(title,"GameFontNormalSmall",width-180,13,111,"RIGHT"):SetText(version)
    local close = CreateFrame("Button",nil,w,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-9,-9)
    close:SetScript("OnClick",function() w:Hide() end)

    local columns, cards, visible = {}, {}, 6
    local colors = {"ffd35c","71bcff","cba0ff"}
    local function highlight(root)
        for _,c in ipairs(cards) do
            if root and c.order and c.order.root==root then c.glow:Show() else c.glow:Hide() end
        end
    end
    local dragging,refresh,hover
    local function paintTooltip(card,stamp)
        if dragging then return end
        local o = card.order
        if not o then return end
        GameTooltip:SetText(o.item.."  ×"..o.qty)
        GameTooltip:AddLine("#"..o.id.."  ·  "..B.columns[o.stage],1,1,1)
        GameTooltip:AddLine(o.sample and "Sample • resets on reload" or B.kinds[o.kind])
        if o.note and o.note~="" then GameTooltip:AddLine(o.note,1,.9,.65,true) end
        if o.root~=o.id then GameTooltip:AddLine(B.part.." #"..o.root) end
        GameTooltip:AddDoubleLine(B.customer,o.customer)
        if o.crafter then GameTooltip:AddDoubleLine(B.crafter,o.crafter) end
        GameTooltip:AddDoubleLine(o.finished and B.duration or B.elapsed,duration((o.finished or stamp)-o.posted))
        if o.kind then
            for i=1,o.stage do
                GameTooltip:AddDoubleLine(B.columns[i],duration(phaseTime(o,i,stamp)))
            end
        end
        GameTooltip:Show()
    end
    local function enter(card)
        if dragging or not card.order then return end
        hover=card
        highlight(card.order.root)
        GameTooltip:SetOwner(card,"ANCHOR_RIGHT")
        paintTooltip(card,now())
    end
    local function leave()
        hover=nil
        GameTooltip:Hide()
        highlight(nil)
    end
    local lastTick
    local function tick(stamp)
        stamp=stamp or now()
        lastTick=stamp
        if mask and mask:IsShown() then updateTiming(stamp) end
        if hover and GameTooltip:IsOwned(hover) then paintTooltip(hover,stamp) end
        for _,c in ipairs(cards) do
            local o = c.order
            if o then
                c.clock:SetText(duration((o.finished or stamp)-o.posted))
                c.phase:SetText(duration(phaseTime(o,o.stage,stamp)))
                c.tag:SetText(B.columns[o.stage])
            end
        end
    end
    local function render(col)
        local n = #col.items
        col.offset = math.max(0,math.min(col.offset,n-visible))
        col.header:SetText("|cff"..colors[col.index]..B.columns[col.index].."|r  ("..n..")")
        col.range:SetText(n>visible and (col.offset+1).."–"..(col.offset+visible).." / "..n or "")
        col.empty:SetText(n==0 and B.empty or "")
        for j,c in ipairs(col.slots) do
            local o = col.items[col.offset+j]
            c.order = o
            if o then
                if o.guild then c.edge:SetColorTexture(1,.73,.18,1)
                else c.edge:SetColorTexture(.39,.34,.26,1) end
                c.icon:SetTexture(o.icon)
                c.name:SetText((o.sample and "|cffaaaaaa[Demo]|r " or "")..o.item)
                c.qty:SetText(tostring(o.qty))
                c.people:SetText(o.customer..(o.crafter and "  |cffffc444>|r  "..o.crafter or ""))
                c:Show()
            else c:Hide() end
        end
        tick()
    end
    local ghost=CreateFrame("Frame",nil,w)
    ghost:SetFrameLevel(w:GetFrameLevel()+10)
    ghost:SetSize(214,40)
    fill(ghost,.83,.6,.22,1)
    fill(ghost,.055,.045,.035,.97,2,"BORDER")
    local ghostText=textAt(ghost,"GameFontNormal",8,13,198,"CENTER")
    ghost:Hide()
    local function allowed(o,i)
        return math.abs(o.stage-i)==1
    end
    local function follow()
        local x,y=GetCursorPosition()
        local scale=ghost:GetEffectiveScale()
        ghost:ClearAllPoints()
        ghost:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x/scale+10,y/scale+10)
    end
    ghost:SetScript("OnUpdate",follow)
    local function startDrag(card)
        local o=card.order
        if not o or not o.kind then return end
        leave()
        dragging=o
        card.moved=true
        ghostText:SetText(o.item.." ×"..o.qty)
        follow()
        ghost:Show()
        for _,col in ipairs(columns) do
            if allowed(o,col.index) then col.target:Show() end
        end
    end
    local function stopDrag(cancel)
        local o=dragging
        dragging=nil
        ghost:Hide()
        local destination
        for i,col in ipairs(columns) do
            col.target:Hide()
            if o and not cancel and allowed(o,i) and col.frame:IsMouseOver() then destination=i end
        end
        if not destination then return end
        request(o,destination>o.stage)
    end
    local function makeColumn(i)
        local p = CreateFrame("Frame",nil,w)
        p:SetPoint("TOPLEFT",18+(i-1)*273,-55)
        p:SetSize(265,438)
        fill(p,.32,.24,.14,1)
        fill(p,.044,.038,.032,1,1,"BORDER")
        strip(p,2,2,261,32,.15,.111,.073,"ARTWORK")
        strip(p,2,34,261,1,.54,.37,.15,"ARTWORK")
        local col = {index=i,offset=0,items={},slots={},frame=p}
        col.target=fill(p,1,.78,.14,.3,1,"OVERLAY")
        col.target:Hide()
        columns[i] = col
        col.header = textAt(p,"GameFontNormalLarge",10,11,173)
        col.range = textAt(p,"GameFontHighlightSmall",182,15,74,"RIGHT")
        col.empty = textAt(p,"GameFontDisable",0,77,265,"CENTER")
        local function scroll(_,delta)
            if dragging or #col.items<=visible then return end
            leave()
            col.offset = col.offset-delta
            render(col)
            for _,c in ipairs(col.slots) do
                if c.order and c:IsMouseOver() then enter(c) break end
            end
        end
        p:EnableMouseWheel(true)
        p:SetScript("OnMouseWheel",scroll)
        for j=1,visible do
            local c = CreateFrame("Frame",nil,p)
            c:SetPoint("TOPLEFT",5,-41-(j-1)*66)
            c:SetSize(255,60)
            c.edge = fill(c,.3,.28,.25,1)
            strip(c,2,2,50,56,.112,.086,.063)
            strip(c,52,2,201,56,.095,.083,.07)
            strip(c,52,2,201,18,.17,.13,.085,"ARTWORK")
            strip(c,52,20,201,1,.31,.23,.13,"ARTWORK")
            c.icon = inventorySlot(c,9,12,36)
            c.glow = fill(c,1,.84,.37,.14,2,"ARTWORK")
            c.glow:SetDrawLayer("ARTWORK",2)
            c.glow:Hide()
            c.name = textAt(c,"GameFontNormal",58,4,190)
            c.qty = textAt(c,"NumberFontNormal",3,34,44,"RIGHT")
            c.people = textAt(c,"GameFontHighlightSmall",58,23,190)
            c.tag = textAt(c,"GameFontNormalSmall",58,44,87)
            c.clock = textAt(c,"GameFontHighlightSmall",147,33,101,"RIGHT")
            c.phase = textAt(c,"GameFontNormalSmall",147,45,101,"RIGHT")
            c:EnableMouse(true)
            c:EnableMouseWheel(true)
            c:SetScript("OnMouseWheel",scroll)
            c:SetScript("OnEnter",enter)
            c:SetScript("OnLeave",leave)
            c:RegisterForDrag("LeftButton")
            c:SetScript("OnMouseDown",function(card) card.moved=false end)
            c:SetScript("OnDragStart",startDrag)
            c:SetScript("OnDragStop",function() stopDrag(false) end)
            c:SetScript("OnMouseUp",function(card,key)
                if card.moved or dragging then return end
                if not card.order or (key~="RightButton" and key~="LeftButton") then return end
                leave()
                open(card.order)
            end)
            col.slots[j],cards[#cards+1] = c,c
        end
    end
    for i=1,#B.columns do makeColumn(i) end
    local hint = textAt(w,"GameFontHighlightSmall",290,515,width-580,"CENTER")
    local mine=CreateFrame("CheckButton",nil,w,"UICheckButtonTemplate")
    mine:SetSize(26,26)
    mine:SetPoint("TOPLEFT",166,-507)
    mine:SetChecked(data.mine or false)
    textAt(w,"GameFontNormal",193,514,108):SetText("My Orders")
    mine:SetScript("OnClick",function(self) data.mine=self:GetChecked() refresh() end)
    local toggle
    refresh=function(changed)
        for _,col in ipairs(columns) do col.items,col.offset = {},0 end
        for _,o in ipairs(data.orders) do
            local col=columns[o.stage]
            if col and (not data.mine or o.customer==UnitName("player") or o.crafter==UnitName("player")) then
                table.insert(col.items,o)
                if changed==o then col.offset=math.max(0,#col.items-visible) end
            end
        end
        if not prefs.hidden and not data.mine then
            for _,o in ipairs(rows) do
                local col=columns[o.stage]
                if col then
                    table.insert(col.items,o)
                    if changed==o then col.offset=math.max(0,#col.items-visible) end
                end
            end
        end
        for _,col in ipairs(columns) do render(col) end
        toggle:SetText(prefs.hidden and B.display or B.hide)
        hint:SetText((prefs.hidden or data.mine) and "White = total time. Gold = stage time." or "[Demo] cards reset on reload.")
    end
    request,quantityMask=quantityDialog(w,data,rows,refresh)
    open,mask,updateTiming=orderDialog(w,data,refresh,rows,request)
    button(w,23,508,132,B.new,function() open(nil,"new") end)
    toggle = button(w,width-278,508,130,B.hide,function()
        prefs.hidden = not prefs.hidden
        if not prefs.hidden then data.mine=false mine:SetChecked(false) end
        refresh()
    end)
    button(w,width-141,508,118,B.debug,function() w:Hide() show() end)
    w:SetScript("OnUpdate",function()
        local stamp=now()
        if lastTick~=stamp then tick(stamp) end
    end)
    w:SetScript("OnShow",function() fit() tick() end)
    w:SetScript("OnHide",function()
        stopDrag(true)
        quantityMask:Hide()
        mask:Hide()
        for _,c in ipairs(cards) do
            if GameTooltip:IsOwned(c) then leave() break end
        end
    end)
    refresh()
    return w
end
local function command(cmd)
    cmd = cmd:lower():match("^%s*(.-)%s*$")
    if cmd == "ping" then probe("P")
    elseif cmd == "sync" then probe("S")
    elseif cmd == "users" then
        say("Responding clients: "..replies)
        for name in pairs(peers) do say(name) end
    elseif cmd == "test" then
        db.test = "OPEN x1 #"..time().."-"..db.loads
        persistence = "pending"
        say(db.test.." created locally. Use /reload, then /cterrace to verify.")
    elseif cmd == "clearlogs" then
        sent,received,replies,peers,last = 0,0,0,{},"idle"
        db.report = nil
    elseif cmd == "debug" then
        if board then board:Hide() end
        show()
    elseif cmd == "" then
        if panel then panel:Hide() end
        if not board then board = createBoard()
        elseif board:IsShown() then board:Hide()
        else board:Show() end
    else say("/cterrace  |  /cterrace debug  |  "..L.hint) end
end
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(_,event,first,msg,channel,sender)
    if event == "ADDON_LOADED" then
        if first ~= addon or db then return end
        storage = "loaded"
        if type(CraftsmensTerraceDB) ~= "table" then
            storage = CraftsmensTerraceDB == nil and "new" or "invalid, reset"
            CraftsmensTerraceDB = {}
        end
        db = CraftsmensTerraceDB
        migrateBoards(db.localBoards)
        db.loads = (tonumber(db.loads) or 0)+1
        persistence = type(db.test) == "string" and "restored" or "untested"
        SLASH_CRAFTSMENSTERRACE1 = "/cterrace"
        SLASH_CRAFTSMENSTERRACE2 = "/craftsmen"
        SlashCmdList.CRAFTSMENSTERRACE = command
        registerPrefix()
        frame:RegisterEvent("PLAYER_LOGOUT")
    elseif event == "PLAYER_LOGOUT" then report()
    elseif first == prefix and channel == "GUILD" and sender and type(msg)=="string" then
        local kind,id = msg:match("^([QR])([PS]%d%d%d%d%d%d)$")
        if not kind or id == token and kind == "Q" then return end
        received = received+1
        if kind == "Q" and GetTime()-(recent[sender] or -20)>=10 then
            recent[sender] = GetTime()
            send("R"..id)
        elseif kind == "R" and id == token and not peers[sender] then
            peers[sender], replies = true, replies+1
        end
    end
end)
