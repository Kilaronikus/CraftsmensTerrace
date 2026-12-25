# Run from the project root with the same Lua 5.1 harness as board.py.
from statistics import median
from time import perf_counter
from board import guild_client

def measure(vm, source):
    run = vm.eval("function() " + source + " end")
    run()
    samples=[]
    for _ in range(5):
        vm.execute("collectgarbage('collect')")
        start=perf_counter()
        run()
        samples.append(1000*(perf_counter()-start))
    return round(median(samples), 2)

idle=guild_client("Idle",closed=True)
idle.execute("""
checks=0
function GetGuildInfo() checks=checks+1; return guild end
settle(); out={}; checks=0
for i=1,600 do step(.1) end
""")
print("Idle guild checks / 60 simulated seconds:",idle.globals().checks)
print("Idle 60000 ticks, ms:",measure(idle,"for i=1,60000 do step(.1) end"))

items={f"i{i}":dict(id=i,title=f"Test Potion {i}",orderable=True,icon=123) for i in range(1,780)}
names={i:f"Тестове Зілля {i}" for i in range(1,780)}
vm=guild_client("Search",dict(catalog=dict(enUS=items),uaCache=dict(key="enUS/test",items=names,spells={})),setup="""
C_AddOns={IsAddOnLoaded=function() return true end,GetAddOnMetadata=function() return "test" end}
""")
vm.execute("""
buttons["+ Замовлення"]:OnClick()
function typeQuery(q) fields[1]:SetText(q); fields[1]:OnTextChanged(true) end
""")
seq='for i=1,10 do for _,q in ipairs({"T","Test","Potion 7","З","ЗІЛЛЯ","Зілля 77"}) do typeQuery(q) end end'
print("779 items, 60 bilingual queries, ms:",measure(vm,seq))
vm.execute("collectgarbage('collect'); collectgarbage('stop'); startKB=collectgarbage('count'); "+seq)
print("Temporary Lua allocation, KiB:",round(vm.eval("collectgarbage('count')-startKB")))
vm.execute("collectgarbage('restart')")

# Profile isolated stages without adding production globals to the addon.
import board as harness
from board import old_order, legacy_journal

original=harness.code
try:
    harness.code=original+"\nTestBook=book; TestNet=net"
    rows=[]
    for i in range(1,2501):
        rows.extend([old_order(10,i).replace("777~1~",f"777~{i}~"),
            f"E~Player-123-Daelus-777~{3000+i}~Player-123-Daelus.99900.{i}~Daelus~99901~0~CANCEL~10~id%3A929%3AP~base~10"])
    hist=legacy_journal("Viewer",rows)
finally:
    harness.code=original
hist.execute("""
board.sideTabs.History:OnClick()
h=board.history
while h.loading do h:OnUpdate() end
sample={}
for i=1,2500 do sample[i]={root=tostring(i),finished=100000-i} end
function prepare()
    local dir=TestBook.directory()
    for i=1,250 do
        local t={at=i,recipes={}}
        for j=1,200 do t.recipes[j]={output=(i-1)*200+j,low=1,high=1,materials={[929]=1}} end
        dir[tostring(i)]=t
    end
    TestBook.change=TestBook.change+1
end
prepare()
""")
print("History 2500 root collection, ms:",measure(hist,"local roots=TestNet.historySource(ledger()); assert(#roots==2500)"))
print("History 2500 final sort, ms:",measure(hist,"local a={unpack(sample)}; table.sort(a,function(x,y) if x.finished==y.finished then return x.root<y.root end return x.finished>y.finished end)"))
print("History 2500 per search, ms:",measure(hist,'h.search:SetText("potion"); h.search:OnTextChanged()'))
hist.execute("collectgarbage('collect'); local before=collectgarbage('count'); assert(TestBook.recipePlan(1)); collectgarbage('collect'); indexKB=collectgarbage('count')-before")
print("Recipe index KiB:", round(hist.globals().indexKB))
print("20 recipe lookups across 50000 recipes, ms:",measure(hist,"for i=1,20 do assert(TestBook.recipePlan(i)) end"))
print("Cold recipe index plus 20 lookups, ms:",measure(hist,"TestBook.planIndex=nil; for i=1,20 do assert(TestBook.recipePlan(i)) end"))
hist.execute("""
local plan=TestBook.recipePlan(1)
plan.rows[1].mine=100
assert(TestBook.recipePlan(1).rows[1].mine==0)
local dir=TestBook.directory()
dir.new={at=999,recipes={[1]={output=1,low=2,high=2,materials={}}}}
TestBook.change=TestBook.change+1
assert(TestBook.recipePlan(1).low==2)
dir.alt={at=2000,recipes={[99001]={output=1,low=3,high=3,materials={}}}}
dir.alt2={at=2001,recipes={[99001]={output=1,low=4,high=4,materials={}}}}
TestBook.change=TestBook.change+1
assert(TestBook.recipePlan(1).low==2 and TestBook.recipePlan(1,nil,99001).low==4)
assert(TestBook.recipePlan(1,nil,99999).low==2)
guild="Other"; fire(nil,"PLAYER_GUILD_UPDATE")
assert(not TestBook.recipePlan(1))
""")
