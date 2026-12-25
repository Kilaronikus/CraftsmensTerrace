"""Compare the real Diagnostics button and its OnUpdate callbacks in Lua 5.1."""
import sys
import subprocess
from statistics import median
from time import perf_counter
import board

if len(sys.argv)>1:
    board.code=subprocess.check_output(["git","show",sys.argv[1]+":Core.lua"]).decode("utf8")
def profile(name,rows,catalog=0):
    vm=board.legacy_journal("Reader",rows)
    g=vm.globals()
    assert len(g.ledger().orders)==(1001 if name=="split" else 1000)
    g.debugprofilestop=lambda: 1000*perf_counter()
    g.catalogSize=catalog
    vm.execute("""
    function diagnostics:Hide() if rawget(self,"OnHide") then self:OnHide() end end
    function idle() for i=1,60000 do step(.016) end end
    function open() buttons["Diagnostics"]:OnClick() end
    function logout() fire(nil,"PLAYER_LOGOUT") end
    function tick()
      local update=rawget(diagnostics,"OnUpdate")
      if update then update(); return true end
    end
    local c=CraftsmensTerraceDB.catalog.enUS
    for i=1,catalogSize do c["i"..(i+100000)]={orderable=true} end
    """)
    def timing(f):
        start=perf_counter()
        f()
        return 1000*(perf_counter()-start)
    def mem():
        g.collectgarbage("collect")
        return g.collectgarbage("count")
    before=mem()
    idle=median(timing(g.idle) for _ in range(3))
    print(name,"idle 60k frames ms",round(idle,2))
    for i in range(3):
        mem()
        samples=[timing(g.open)]
        while vm.eval('rawget(diagnostics,"OnUpdate")~=nil'):
            samples.append(timing(g.tick))
            assert len(samples)<20000
        assert "Integrity = OK" in g.report,g.report
        print("frames %d click %.3f p95 %.3f max %.3f last %.3f total %.1f ms" %
              (len(samples),samples[0],sorted(samples)[int(.95*len(samples))],max(samples),samples[-1],sum(samples)))
    print("logout ms %.3f, retained KiB %.1f"%(median(timing(g.logout) for _ in range(3)),mem()-before))
    g.open()
    vm.execute('diagnostics:Hide(); assert(not rawget(diagnostics,"OnUpdate"))')
    print("after close idle ms %.2f"%median(timing(g.idle) for _ in range(3)))
rows=[]
for i in range(1,11001):
    rows.append(board.old_order(10,i).replace("777~1~",f"777~{i}~"))
    if i<=10000:
        rows.append(f"E~Player-123-Daelus-777~{11000+i}~Player-123-Daelus.99900.{i}~Daelus~99901~0~CANCEL~10~id%3A929%3AP~base~10")
profile("large",rows,50000)
rows=[board.old_order(2000)]
for i in range(2,1002):
    rows.append(f"E~Player-123-Maker-888~{i}~Player-123-Daelus.99900.1~Maker~99901~0~TAKE~1~id%3A929%3AP~base~1")
profile("split",rows)
