"""Compile the loaded NJaM crafting snapshot for the Central monitor (stdlib)."""
from pathlib import Path
from collections import defaultdict
from itertools import permutations
import json
import re
import sys

repo = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1]) if len(sys.argv)>1 else repo.parent/"Crafty Loaded"/"loaded.jsonl"
dest = Path(sys.argv[2]) if len(sys.argv)>2 else repo/"central"/"workshop.ct"
rows = [json.loads(line) for line in source.read_text(encoding="utf8").splitlines()]
assert len({r["id"] for r in rows}) == len(rows)

# Only connect a recipe to Orders if Crafty's own fixed grid matches
# the dumped item choices, quantity and dimensions. Stock-dependent wood
# variants are handled by the local planner, never forced from a menu.
lua = (repo/"turtle"/"crafty.lua").read_text()
items = {}
for sym,cc,item in re.findall(r'(\w)=(cc\.\.)?"([^"]+)"',lua.split("local items = {")[1].split("}")[0]):
    items[sym] = ("computercraft:" if cc else "") + item
patterns = defaultdict(list)
for name,grid,out,count in re.findall(r'  (\w+) = \{"([^"]+)", ([^,]+), (\d+)',lua):
    output = items[out[-1]] if out.startswith("items.") else out.replace('cc..','computercraft:').replace('"','')
    patterns[output,int(count)].append((name,grid))

def fits(sym,slot):
    if sym == " ": return not slot
    if sym=="W": return "minecraft:oak_planks" in slot and "minecraft:spruce_planks" in slot
    if sym=="Y": return "minecraft:oak_trapdoor" in slot and "minecraft:spruce_trapdoor" in slot
    return items[sym] in slot

def craft_key(row):
    if row["special"]: return "-"
    slots = row["ingredients"]
    for key,grid in patterns[row["result"],row["count"]]:
        if row["class"]=="net.minecraft.world.item.crafting.ShapedRecipe":
            w,h=row["width"],row["height"]
            if len(slots)!=w*h: continue
            layout = [slots[y*w+x] if y<h and x<w else [] for y in range(3) for x in range(3)]
            if all(fits(s,v) for s,v in zip(grid,layout)): return key
        elif row["class"]=="net.minecraft.world.item.crafting.ShapelessRecipe":
            symbols=grid.replace(" ","")
            if len(symbols)==len(slots) and any(all(fits(s,v) for s,v in zip(order,slots)) for order in permutations(symbols)):
                return key
    return "-"

# One small dictionary for outputs and ingredients. Prefix-compress sorted
# IDs and intern alternative sets. Index zero denotes an empty grid slot.
ids = sorted({r["result"] for r in rows} | {v for r in rows for slot in r["ingredients"] for v in slot})
lookup = {s:i for i,s in enumerate(ids,1)}
choices = {}
def slot(values):
    if not values: return 0
    if len(values)==1: return lookup[values[0]]
    key=tuple(lookup[v] for v in values)
    return choices.setdefault(key,len(ids)+len(choices)+1)

mods=defaultdict(list)
for row in rows:
    mods[row["id"].split(":")[0]].append(row)
names=["minecraft"]+sorted(set(mods)-{"minecraft"})
lines=[]
linked=set()
for name in names:
    lines.append("@"+name)
    for r in sorted(mods[name],key=lambda x:(x["result"],x["id"])):
        key=craft_key(r)
        if key!="-": linked.add(key)
        shape="s" if r["class"].endswith(".ShapelessRecipe") else "?"
        if r.get("width") and r.get("height"): shape=str(r["width"])+"x"+str(r["height"])
        if r["special"]: shape="!"+shape
        path=r["id"].split(":",1)[1] if r["result"]!=r["id"] else "="
        lines.append(" ".join(map(str,[lookup[r["result"]],r["count"],shape,key,path,*map(slot,r["ingredients"])])))
header=[f"CTB1 {len(rows)} {len(names)} {len(ids)} {len(choices)}"]
prev=""
for item in ids:
    n=0
    while n<min(len(item),len(prev)) and item[n]==prev[n]: n+=1
    header.append(f"{n} {item[n:]}")
    prev=item
for group in choices:
    header.append(" ".join(map(str,group)))
data="\n".join(header+lines)+"\n"
assert data.isascii() and len(data)<850000
dest.write_bytes(data.encode("ascii"))
print(len(rows),"recipes,",len(names),"namespaces,",len(data),"bytes,",len(linked),"Crafty actions")
print("Unlinked:", sorted({k for recipes in patterns.values() for k,_ in recipes}-linked))
