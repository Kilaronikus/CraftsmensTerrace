"""0.9.4 functional checks through the game event and board UI harness."""
from random import Random
from board import guild_client, legacy_journal, old_order, pump, snapshot, journal, notice_ui, basket_ui, book_owner


def check(vm, expected="Integrity = OK"):
    vm.execute("""
    cmd("debug")
    for i=1,4000 do
        local stepCheck=rawget(diagnostics,"OnUpdate")
        if not stepCheck then break end
        stepCheck()
    end
    """)
    result=vm.globals().report
    assert expected in result,result
    return result


def recovery():
    vm=legacy_journal("Reader",[old_order(10),"broken"])
    g=vm.globals()
    assert "Quarantined = 1" in check(vm,"Integrity = REVIEW")
    saved=snapshot(g.CraftsmensTerraceDB)
    restored=guild_client("Reader",saved)
    assert journal(restored)==journal(vm)
    assert "Quarantined = 1" in check(restored,"Integrity = REVIEW")
    bad=dict(guildBoards={"Forever/Terrace/Player-123-Reader":dict(journal="saved garbage",serial="NaN")},
             catalog={"enUS":{"bad":True}}, notifications="broken")
    vm=guild_client("Reader",bad)
    assert "Quarantined = 4" in check(vm,"Integrity = REVIEW")
    vm.execute('cmd(""); create(3); assert(#ledger().orders==1)')
    again=guild_client("Reader",snapshot(vm.globals().CraftsmensTerraceDB))
    assert journal(again)==journal(vm) and "Quarantined = 4" in check(again,"Integrity = REVIEW")
    vm=legacy_journal("Reader",[old_order(7),old_order(9)])
    assert "Conflicts = 1" in check(vm,"Integrity = REVIEW")
    vm=legacy_journal("Reader",[old_order(7)])
    before=journal(vm)
    for field,value in [("qty",6),("reward",9),("stage",3)]:
        row=vm.globals().ledger().orders[1]
        original=row[field]
        row[field]=value
        assert "Balance mismatches = 1" in check(vm,"Integrity = REVIEW")
        assert row[field]==value and journal(vm)==before
        row[field]=original
        check(vm)
    vm.execute('local j=ledger().journal; local id=next(j); j[id]=j[id].."x"')
    assert "Journal errors = 0" not in check(vm,"Integrity = REVIEW")
    for count in (32,96,192):
        vm=legacy_journal("Reader",[old_order(10,i).replace("777~1~",f"777~{i}~") for i in range(1,count+1)])
        assert f"Active roots = {count}" in check(vm)
        vm.execute('cmd("debug"); assert(report:find("checking")); guild="Other"; fire(nil,"PLAYER_GUILD_UPDATE"); diagnostics:OnUpdate(); assert(report:find("interrupted"))')
    print("Diagnostics, interruption, corruption, recovery and repeat login passed")


def split():
    for change in ("cancel","edit","none"):
        owner,a,b,c=[guild_client(name) for name in ("Owner","Alice","Bob","Observer")]
        clients=[owner,a,b,c]
        owner.execute('buttons["+ New Order"]:OnClick(); fields[1]:SetText("Healing Potion"); fields[2]:SetText("7"); fields[6]:SetText("11"); buttons["Create Order"]:OnClick()')
        pump(clients,32)
        a.execute('act(1,"Take Order",5)')
        b.execute('act(1,"Take Order",5)')
        if change=="cancel":
            owner.execute('act(1,"Cancel Order"); buttons["Cancel Order"]:OnClick()')
        if change=="edit":
            owner.execute('act(1,"Edit"); fields[2]:SetText("9"); buttons.Save:OnClick()')
        pump([owner,a],32)
        pump([b,c],32)
        for worker in (a,b):
            worker.execute('if slots[7].visible then act(7,"Mark as Ready",slots[7].order.qty) end')
        pump([owner,a],24)
        pump([b,c],24)
        assert journal(a)!=journal(b)
        pump(clients,680)
        for vm in clients:
            assert journal(vm)==journal(owner)
            check(vm)
            if change=="cancel" and len(vm.globals().ledger().orders)==0: continue
            vm.globals().quantity=9 if change=="edit" else 7
            vm.execute("""
            local qty,paid=0,0
            for _,o in ipairs(ledger().orders) do
                qty=qty+o.qty
                paid=paid+(o.reward or 0)
            end
            assert(qty==quantity and paid==11,qty.."/"..paid)
            """)
        print("Disconnected groups reconciled:",change)


def losses(rate):
    rng=Random(904+rate)
    clients=[guild_client("Participant"+str(i)) for i in range(5)]
    owner=clients[0]
    owner.execute('create(10)')
    pump(clients,24)
    for v in clients[1:]: v.execute('act(1,"Take Order",3)')
    missed=total=0
    def drop(src,dst,msg):
        nonlocal missed,total
        if src==dst: return False
        total+=1
        if rng.randrange(100)<rate:
            missed+=1
            return True
        return False
    pump(clients,360,drop)
    pump(clients,1000)
    for vm in clients:
        assert journal(vm)==journal(owner) and len(journal(vm))==5
        vm.execute("local n=0; for _,o in ipairs(ledger().orders) do n=n+o.qty end; assert(n==10)")
        check(vm)
    print(f"Loss target {rate}% ({missed}/{total} deliveries dropped), converged after reconnect")


def batch():
    observer=guild_client("Alchemist",snapshot(book_owner.globals().CraftsmensTerraceDB))
    observer.execute(notice_ui+"""
    board.sideTabs.Settings:OnClick()
    chooseOption("My Professions",true)
    chooseOption("Alchemy",true)
    chooseOption("Achievement-style banner",true)
    chooseOption("Sound effect",true)
    cmd("")
    """)
    buyer=guild_client("Buyer")
    buyer.execute(basket_ui+"""
    board.sideTabs.Basket:OnClick()
    for i=1,6 do
        buttons["+ Add Item"]:OnClick()
        basketForm(i,"")
        buttons["Add Item"]:OnClick()
    end
    buttons["Publish All"]:OnClick()
    assert(#ledger().orders==6)
    """)
    pump([buyer,observer],64)
    observer.execute("""
    assert(#ledger().orders==6 and sounds==2,sounds)
    assert(countNotice("Buyer requested")==1 and countNotice("New orders from Buyer: 5")==1,table.concat(notices,"/"))
    """)
    print("Six basket rows produce one live alert and one summary")


def scan_budget():
    rows=[old_order(2000)]
    for i in range(2,202):
        rows.append(f"E~Player-123-Maker-888~{i}~Player-123-Daelus.99900.1~Maker~99901~0~TAKE~1~id%3A929%3AP~base~1")
    vm=legacy_journal("Reader",rows)
    vm.execute("""
    assert(#ledger().orders==201)
    local calls=0
    function debugprofilestop() calls=calls+1 return calls*.25 end
    buttons["Diagnostics"]:OnClick()
    assert(calls==5 and rawget(diagnostics,"OnUpdate"))
    diagnostics:OnHide()
    assert(not rawget(diagnostics,"OnUpdate"))
    """)
    result=check(vm)
    assert "Catalog = " in result
    vm.execute("debugprofilestop=nil")
    assert check(vm)==result
    print("Sliced diagnostics with and without profiler agree")


scan_budget()
batch()
recovery()
split()
for rate in (10,20,30): losses(rate)
