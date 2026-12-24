# Build the small eligibility map embedded in orders.lua for this exact book.
# A different snapshot keeps browsing available but disables inferred grids.
import csv
import zlib
from pathlib import Path
import json

root=Path(__file__).resolve().parents[1]
folder=root.parent/"Crafty Loaded"
rows={r["id"]:r for r in map(json.loads,(folder/"loaded.jsonl").read_text(encoding="utf8").splitlines())}
with (folder/"possible-conflicts.csv").open(encoding="utf-8-sig") as f:
    overlap={r[k] for r in csv.DictReader(f) for k in ("recipe_a","recipe_b")}
book=(root/"central/workshop.ct").read_bytes().replace(b"\r\n",b"\n")
lines=iter(book.decode("ascii").splitlines())
_,total,num,count,sets=next(lines).split()
items=[""]
for _ in range(int(count)):
    n,tail=next(lines).split()
    items.append(items[-1][:int(n)]+tail)
choices=[[]]+[[s] for s in items[1:]]
for _ in range(int(sets)):
    choices.append([items[int(i)] for i in next(lines).split()])
bits=[]
for line in lines:
    if line.startswith("@"):
        ns=line[1:]
        continue
    idx,n,shape,alias,path,*slots=line.split()
    out=items[int(idx)]
    rid=out if path=="=" else ns+":"+path
    r=rows.pop(rid)
    assert r["result"]==out and r["count"]==int(n)
    assert r["ingredients"]==[choices[int(s)] for s in slots]
    allowed=(rid not in overlap and not r["special"] and
             r["class"] in ("net.minecraft.world.item.crafting.ShapedRecipe","net.minecraft.world.item.crafting.ShapelessRecipe")
             and 0<int(n)<=64 and out!="minecraft:air" and not out.endswith(("_stairs","_slab"))
             and 0<len(slots)<=9 and any(r["ingredients"])
             and (shape=="s" and all(r["ingredients"]) or shape in {f"{a}x{b}" for a in (1,2,3) for b in (1,2,3) if a*b==len(slots)})
             and all(v not in ("minecraft:air","minecraft:barrier") for slot in r["ingredients"] for v in slot))
    bits.append(int(allowed))
assert not rows
packed="".join(format(sum(b<<j for j,b in enumerate(bits[i:i+4])),"x") for i in range(0,len(bits),4))
print("local bookCheck,gridMask="+str(zlib.adler32(book))+',"'+packed+'"')
