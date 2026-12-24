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
