-- Crafty 0.9 | ChristmasTurtles
local counter="sophisticatedstorage:chest_2"
local function program(reporter,...)
local print=reporter or print
local cmd,key,n,amount,destination,spec = ...
local t = turtle
local heated=cmd=="furnace"
local dock=cmd=="dock" or heated
local furnace,modem,me,boxes
local function furnaceStatus(name)
  local size=modem.callRemote(name,"size")
  print(name.." slots: "..size)
  local contents=modem.callRemote(name,"list")
  for i=1,size do
    local v=contents[i]
    print(i,v and (v.count.." "..v.name) or "empty")
  end
end
local pickup=reporter~=nil or destination==counter
local output=not pickup and destination or "sophisticatedstorage:chest_0"
local final=pickup and counter or output
if dock then
  cmd,key,n=key,n,amount
  modem=peripheral.wrap("back")
  if not modem or not modem.getNameLocal then
    print("Need wired modem on back.") return
  end
  me=modem.getNameLocal()
  if not me then print("Enable sharing on back modem.") return end
  boxes={}
  local machines,seen,other={},{},{}
  local found,desk=false,false
  for _,name in ipairs(modem.getNamesRemote()) do
    if name:match("^minecraft:furnace_%d+$") then
      if not seen[name] then machines[#machines+1]=name end
      seen[name]=true
    elseif name:find("furnace",1,true) then
      other[#other+1]=name
    end
    if name:match("^minecraft:chest_%d+$") or
       name:match("^sophisticatedstorage:chest_%d+$") then
      if name==counter then desk=true else boxes[#boxes+1]=name end
      if name==output then found=true end
    end
  end
  table.sort(boxes)
  table.sort(machines)
  print("Back "..me.." / "..#boxes.." chests")
  if heated or cmd=="furnace" then
    local file="/crafty-furnace.txt"
    if cmd=="use" then
      if key=="auto" then
        if fs.exists(file) then fs.delete(file) end
        print("Automatic selection restored.")
        return
      end
      local chosen=key
      if key and key:match("^%d+$") then chosen="minecraft:furnace_"..key end
      if not seen[chosen] then
        print("No match. Run crafty furnace scan")
        print("Then crafty furnace use <ID>")
        return
      end
      if modem.callRemote(chosen,"size")~=3 then print("Need a 3-slot furnace view.") return end
      local f=assert(fs.open(file,"w"))
      f.write(chosen)
      f.close()
      print("Saved "..chosen)
      return
    end
    local saved
    if fs.exists(file) then
      local f=assert(fs.open(file,"r"))
      saved=f.readAll()
      f.close()
    end
    print("Furnaces on back: "..#machines)
    if saved then
      if seen[saved] then furnace=saved else print("Offline: "..saved) end
    elseif #machines==1 then furnace=machines[1] end
    if furnace then
      print("Selected "..furnace)
    elseif #machines>0 then
      for _,v in ipairs(machines) do print(v) end
      print("Choose: crafty furnace use <ID>")
    else
      print("Check furnace modem and cable.")
    end
    for _,v in ipairs(other) do print("Unsupported: "..v) end
  end
  if not cmd or cmd=="scan" or cmd=="furnace" then
    if not heated and cmd~="furnace" then
      for _,name in ipairs(boxes) do print(name) end
    end
    for _,name in ipairs(machines) do
      local ok,err=pcall(furnaceStatus,name)
      if not ok then print(name,tostring(err)) end
    end
    if #machines==0 then print("No wired minecraft:furnace found.") end
    if cmd=="furnace" then return end
  end
  print((found and "Output " or "Missing ")..output)
  if cmd=="scan" then print(desk and "Pickup chest_2 online" or "No pickup chest_2") end
  if pickup and not desk then print("Missing "..counter) return end
  if not found or not cmd or cmd=="scan" then return end
end
local cc = "computercraft:"
local items = {
  Y="wooden trapdoor", y="wood planks (one type)",
  S="minecraft:stone", R="minecraft:redstone", G="minecraft:glass_pane",
  M=cc.."wired_modem", P="create:precision_mechanism",
  B="create:brass_casing", I="create:iron_sheet",
  A="create:andesite_alloy", D="minecraft:andesite",
  N="minecraft:iron_nugget", Z="create:zinc_nugget",
  H="create:shaft", C="create:cogwheel", W="wood planks (one type)",
  K="create:andesite_casing", F="minecraft:iron_ingot",
  X="minecraft:iron_block", L="minecraft:dried_kelp",
  w="create:water_wheel", p="create:propeller", q="create:whisk",
  b="create:brass_sheet", h="create:brass_hand", e="create:electron_tube",
  g="create:golden_sheet", s="minecraft:stick", c="create:copper_sheet",
  u="minecraft:copper_ingot", f="create:fluid_pipe",
  z="create:zinc_ingot", Q="create:polished_rose_quartz",
  V="minecraft:glass", T="minecraft:dried_kelp_block", O="minecraft:cobblestone"
}
local recipes = {
  -- Clutter No More: data/clutternomore/recipe_fixes/minecraft/barrel.json
  barrel = {"WYWW WWWW", "minecraft:barrel", 1},
  trapdoor = {"yyyyyy   ", items.Y, 2},
  sticks = {"W  W     ", "minecraft:stick", 4},
  panes = {"VVVVVV   ", "minecraft:glass_pane", 16},
  kelp = {"T        ", "minecraft:dried_kelp", 9, unpackFrom=items.T},
  furnace = {"OOOO OOOO", "minecraft:furnace", 1},
  cable = {" S SRS S ", cc.."cable", 6},
  modem = {"SSSSRSSSS", items.M, 1},
  full = {"M        ", cc.."wired_modem_full", 1},
  drive = {"SSSSRSSRS", cc.."disk_drive", 1},
  computer = {"SSSSRSSGS", cc.."computer_normal", 1},
  relay = {"SRSRMRSRS", cc.."redstone_relay", 1},
  battery = {" P  B IRI", "create_connected:kinetic_battery", 8},
  nuggets = {"F        ", "minecraft:iron_nugget", 9},
  zincnuggets = {"z        ", "create:zinc_nugget", 9},
  tube = {"Q  I     ", "create:electron_tube", 1},
  ironblock = {"FFFFFFFFF", "minecraft:iron_block", 1},
  alloy = {"ND DN    ", "create:andesite_alloy", 1},
  zincalloy = {"ZD DZ    ", "create:andesite_alloy", 1},
  shaft = {"A  A     ", "create:shaft", 8},
  cog = {"HW       ", "create:cogwheel", 1},
  largecog = {"HWW      ", "create:large_cogwheel", 1},
  wheel = {"WWWWHWWWW", "create:water_wheel", 1},
  largewheel = {"WWWWwWWWW", "create:large_water_wheel", 1},
  crank = {"WWW  A   ", "create:hand_crank", 1},
  gearbox = {" C CKC C ", "create:gearbox", 1},
  vertical = {"C C K C C", "create:vertical_gearbox", 1},
  press = {"H  K  X  ", "create:mechanical_press", 1},
  depot = {"AK       ", "create:depot", 1},
  basin = {"A AAAA   ", "create:basin", 1},
  whisk = {" A IAIIII", "create:whisk", 1},
  mixer = {"C  K  q  ", "create:mechanical_mixer", 1},
  millstone = {"C  K  S  ", "create:millstone", 1},
  belt = {"LLLLLL   ", "create:belt_connector", 1},
  chute = {"I  F  I  ", "create:chute", 4},
  funnel = {"A  L     ", "create:andesite_funnel", 2},
  propeller = {" I IAI I ", "create:propeller", 1},
  fan = {"H  K  p  ", "create:encased_fan", 1},
  drill = {" A AFA K ", "create:mechanical_drill", 1},
  saw = {" I IFI K ", "create:mechanical_saw", 1},
  hand = {" A bbb b ", "create:brass_hand", 1},
  deployer = {"e  K  h  ", "create:deployer", 1},
  clutch = {"KHR      ", "create:clutch", 1},
  gearshift = {"KCR      ", "create:gearshift", 1},
  pipe = {"cuc      ", "create:fluid_pipe", 4},
  pump = {"Cf       ", "create:mechanical_pump", 1},
  wrench = {"gg gC  s ", "create:wrench", 1}
}
local grid = {1,2,3,5,6,7,9,10,11}
local smelts={}
if heated or cmd=="catalog" then
  items.a="minecraft:sand"
  items.k="minecraft:kelp"
  recipes.glass={"a        ",items.V,1,smelt=true}
  recipes.stone={"O        ",items.S,1,smelt=true}
  recipes.drykelp={"k        ",items.L,1,smelt=true}
  recipes.charcoal={"         ","minecraft:charcoal",1,smelt=true}
  for name,recipe in pairs(recipes) do
    if recipe.smelt then smelts[recipe[2]]=name end
  end
end
if cmd=="catalog" then
  local list={}
  for name,r in pairs(recipes) do
    list[name]={per=r[3],heat=r.smelt or nil}
  end
  return list
end
local buffers = {16,15,14,13,12,8,4}
-- Alternate building recipes must be selected by a player.
local function stockOnly(id)
  return id:match("_slab$") or id:match("_stairs$")
end
-- One preferred recipe per output. Keep zinc an explicit alternative.
local producers={}
for name,entry in pairs(recipes) do
  if name~="zincalloy" and not entry.smelt and not stockOnly(entry[2]) then
    assert(not producers[entry[2]],"Choose a preferred recipe for "..entry[2])
    producers[entry[2]]=name
  end
end
local processing={
  [items.K]="Use alloy on a stripped log",
  [items.B]="Use brass ingot on a stripped log",
  [items.I]="Press iron ingots",
  [items.c]="Press copper ingots",
  [items.b]="Press brass ingots",
  [items.g]="Press gold ingots",
  [items.P]="Sequenced assembly",
  [items.Q]="Polish rose quartz with sandpaper",
  [items.V]="Smelt sand into clear glass",
  [items.L]="Cook kelp in a furnace or smoker",
}
local raw={}
for symbol in ("SDRFuzWOTak"):gmatch(".") do
  if items[symbol] then raw[items[symbol]]=true end
end
local function reason(id)
  if stockOnly(id) then return "Supply ready-made pieces" end
  if processing[id] then return processing[id] end
  if raw[id] then return "Supply" end
  return "No pattern"
end
local function layout(recipe,wood)
  local gridCells,counts,order={},{},{}
  for i,slot in ipairs(grid) do
    local symbol=recipe[1]:sub(i,i)
    if symbol~=" " then
      local id=assert(items[symbol],"Unknown recipe symbol "..symbol)
      if id==items.W and wood then id=wood end
      if not counts[id] then order[#order+1]=id end
      counts[id]=(counts[id] or 0)+1
      gridCells[#gridCells+1]={slot=slot,id=id}
    end
  end
  return gridCells,counts,order
end
if cmd=="list" then
  local names={}
  for name in pairs(recipes) do names[#names+1]=name end
  table.sort(names)
  print(table.concat(names," "))
  return
end
if cmd=="gaps" then
  local missing={}
  for name,entry in pairs(recipes) do
    local _,counts=layout(entry)
    for id in pairs(counts) do
      if not producers[id] and reason(id)=="No pattern" then
        missing[id]=missing[id] or {}
        table.insert(missing[id],name)
      end
    end
  end
  if not next(missing) then
    print("No unknown crafting patterns.")
    print("Some inputs still need processing.")
    return
  end
  print("Missing patterns and consumers")
  for id,names in pairs(missing) do
    table.sort(names)
    print(id.." -> "..table.concat(names,", "))
  end
  return
end
if key=="casing" then
  print("Strip a placed log with an axe.")
  print("Use andesite alloy on it, then")
  print("mine the casing into the input.")
  return
end
-- A book job adds one temporary root recipe. All prerequisites still
-- use local producers. Slot digits do not overlap their ingredient symbols.
if spec then
  assert(reporter and dock and spec.out==key and type(spec.cells)=="table" and #spec.cells==9,
    "Invalid book recipe")
  local pattern=""
  for i=1,9 do
    local index=spec.cells[i]
    if index==0 then pattern=pattern.." "
    else
      items[tostring(i)]=assert(spec.options[index][1],"Missing choice")
      pattern=pattern..i
    end
  end
  key="grid"
  recipes.grid={pattern,spec.out,spec.per}
end
if key then key=producers[key] or producers["create:"..key] or producers["minecraft:"..key] or key end
local r = recipes[key]
if key and (key=="slab" or key=="slabs" or key=="stairs" or stockOnly(key) or (r and stockOnly(r[2]))) then
  print("Stock only. Supply ready-made slabs or stairs.")
  return
end
if not r or (cmd~="make" and cmd~="plan") then
  if key then print("Unknown recipe: "..key) end
  print("crafty list | gaps")
  print("crafty worker [furnace|reviewed]")
  print("crafty plan <recipe> [batches]")
  print("crafty make <recipe> [batches]")
  print("crafty dock scan | plan | make")
  print("crafty furnace scan | use | plan | make")
  return
end
local batches = tonumber(n or (key=="charcoal" and "8" or "1"))
if not batches or batches<1 or batches>999 or batches%1~=0 then
  print("Use 1-999 whole batches.")
  return
end
-- The barrel may use a different wood from its trapdoor. Reserve the
-- body planks before deciding which matching planks can make a pair.
local function chooseTimber(stock)
  local best,most=nil,-1
  local woods={}
  for species in ("oak spruce birch jungle acacia dark_oak mangrove cherry crimson warped bamboo"):gmatch("%S+") do
    local base="minecraft:"..species
    woods[#woods+1]=base
    local planks=stock[base.."_planks"] or 0
    if planks>most then best,most=base,planks end
  end
  local chosen=best
  if key=="barrel" then
    local shortage,stocked=math.huge,-1
    for _,base in ipairs(woods) do
      local existing=math.min(batches,stock[base.."_trapdoor"] or 0)
      local required=6*math.ceil((batches-existing)/2)
      local left=(stock[base.."_planks"] or 0)-(base==best and 7*batches or 0)
      local missing=math.max(0,required-math.max(0,left))
      if missing<shortage or (missing==shortage and
        (existing>stocked or (existing==stocked and base==best))) then
        chosen,shortage,stocked=base,missing,existing
      end
    end
  end
  producers[items.Y]=nil
  items.Y=chosen.."_trapdoor"
  items.y=chosen.."_planks"
  recipes.trapdoor[2]=items.Y
  producers[items.Y]="trapdoor"
  return best.."_planks"
end
local cells,need=layout(r)
print(batches*r[3].." x "..r[2])
if not dock then
  for id,count in pairs(need) do
    print("Need "..count*batches.." "..id)
  end
end
if cmd=="plan" and not dock then return end
if not t or (cmd=="make" and not t.craft) then
  print("Equip a crafting table first.")
  return
end

local function inventory(side)
  return peripheral.hasType(side,"inventory")
end
local function empty()
  for i=1,16 do if t.getItemCount(i)>0 then return false end end
  return true
end
local function send(slot,side,drop)
  if t.getItemCount(slot)==0 then return true end
  if not inventory(side) then return false end
  t.select(slot)
  drop()
  return t.getItemCount(slot)==0
end
local function abort(reason)
  print(reason)
  if dock then
    if not empty() then print("Recover ingredients from turtle.") end
    return false
  end
  for i=1,16 do
    if not send(i,"front",t.drop) then break end
  end
  if not empty() then print("Recover ingredients from turtle.") end
  return false
end
local sources={}
local function scan(filter)
  local totals={}
  sources={}
  for _,name in ipairs(boxes) do
    local contents=modem.callRemote(name,"list")
    for slot,v in pairs(contents) do
      if (not spec or not v.nbt) and (not filter or filter[v.name]) then
        totals[v.name]=(totals[v.name] or 0)+v.count
        if filter then
          local list=sources[v.name] or {}
          list[#list+1]={box=name,slot=slot,left=v.count}
          sources[v.name]=list
        end
      end
    end
  end
  return totals
end

-- Simulate the whole order against a private stock ledger. Only the root
-- is a production order. Its prerequisites may be satisfied from stock.
local fuels={"minecraft:coal","minecraft:charcoal"}
local logs={}
for species in ("oak spruce birch jungle acacia dark_oak mangrove cherry"):gmatch("%S+") do
  logs[#logs+1]="minecraft:"..species.."_log"
end
local function buildPlan(name,count,stock)
  local steps,short,paths,used,extra,active={},{},{},{},{},{}
  if spec then
    local free,order={},{}
    for id,n in pairs(stock) do free[id]=n end
    for i,index in ipairs(spec.cells) do
      if index>0 then order[#order+1]=i end
    end
    -- Reserve fixed slots first. Prefer full stacks, then known producers.
    table.sort(order,function(a,b)
      local x,y=#spec.options[spec.cells[a]],#spec.options[spec.cells[b]]
      return x<y or x==y and a<b
    end)
    for _,i in ipairs(order) do
      local best,score
      for _,id in ipairs(spec.options[spec.cells[i]]) do
        local available=free[id] or 0
        local rank=available>=count and 3 or (producers[id] or smelts[id]) and 2 or 1
        local value=rank*1000000+math.min(999999,available)
        if not score or value>score then best,score=id,value end
      end
      items[tostring(i)]=best
      free[best]=math.max(0,(free[best] or 0)-count)
    end
  end
  local wood
  for id,qty in pairs(stock) do
    if id:match("_planks$") and (not wood or qty>stock[wood]) then wood=id end
  end
  if name=="barrel" or name=="trapdoor" then wood=chooseTimber(stock) end
  -- Keep produced charcoal separate from fuel already in storage. Plan
  -- ignition explicitly, never by recursively requesting its own fuel.
  local produced=0
  local function reserve(id,n)
    stock[id]=stock[id]-n
    used[id]=(used[id] or 0)+n
    return id
  end
  local function takeLogs(n)
    local best
    for _,id in ipairs(logs) do
      local qty=stock[id] or 0
      if qty>=n and (not best or qty<stock[best]) then best=id end
    end
    if best then return reserve(best,n) end
    local largest=0
    for _,id in ipairs(logs) do
      if (stock[id] or 0)>largest then best,largest=id,stock[id] end
    end
    if best then reserve(best,largest) end
    local label=best or "plain logs"
    short[label]=(short[label] or 0)+n-largest
    paths[label]=paths[label] or {}
    table.insert(paths[label],"charcoal needs "..n.." matching log(s)")
    return label
  end
  local function cookLogs(n,fuel)
    local input=takeLogs(n)
    steps[#steps+1]={name="charcoal",input=input,count=n,fuel={fuel}}
    produced=produced+n
  end
  local function takeFuel()
    for _,id in ipairs(fuels) do
      if (stock[id] or 0)>0 then return reserve(id,1) end
    end
    if produced==0 then cookLogs(1,takeLogs(1)) end
    produced=produced-1
    return fuels[2]
  end
  local function expand(job,n,path)
    if job=="charcoal" then
      while produced<n do
        local fuel=takeFuel()
        cookLogs(math.min(8,n-produced),fuel)
      end
      return
    end
    local entry=recipes[job]
    active[job]=true
    local _,counts,order=layout(entry,wood)
    for _,id in ipairs(order) do
      local required=counts[id]*n
      local take=math.min(required,stock[id] or 0)
      stock[id]=(stock[id] or 0)-take
      local recycled=math.min(extra[id] or 0,take)
      extra[id]=(extra[id] or 0)-recycled
      if take>recycled then used[id]=(used[id] or 0)+take-recycled end
      local missing=required-take
      if missing>0 then
        local child=producers[id]
        if child then
          if active[child] then error("Recipe loop: "..path.." -> "..child,0) end
          local per=recipes[child][3]
          local runs=math.ceil(missing/per)
          -- Unpack available blocks first. Report any remaining shortage
          -- in individual items so processing instructions stay accurate.
          local block=recipes[child].unpackFrom
          if block then runs=math.min(runs,stock[block] or 0) end
          if runs>0 then
            expand(child,runs,path.." -> "..child)
            stock[id]=math.max(0,runs*per-missing)
            extra[id]=stock[id]
            missing=missing-runs*per
          end
        end
        if missing>0 and smelts[id] and not stockOnly(id) then
          local process=smelts[id]
          if active[process] then error("Smelting loop at "..path,0) end
          expand(process,missing,path.." -> "..process)
          missing=0
        end
        if missing>0 then
          short[id]=(short[id] or 0)+missing
          paths[id]=paths[id] or {}
          table.insert(paths[id],path.." needs "..missing)
        end
      end
    end
    active[job]=nil
    local step={name=job,count=n,wood=wood}
    if entry.smelt then
      local required=math.ceil(n/8)
      step.fuel={}
      while produced+(stock[fuels[1]] or 0)+(stock[fuels[2]] or 0)<required do
        cookLogs(8,takeFuel())
      end
      for i=1,required do step.fuel[i]=takeFuel() end
    end
    steps[#steps+1]=step
  end
  expand(name,count,name)
  local lines={}
  local function line(str) lines[#lines+1]=str end
  for id,n in pairs(used) do line("Use "..n.." "..id) end
  for _,step in ipairs(steps) do
    line(step.name.." x"..step.count.." -> "..step.count*recipes[step.name][3])
    if step.input then line("  Fuel: "..step.fuel[1]) end
  end
  if name~="charcoal" and produced>0 then line("Spare "..produced.." charcoal") end
  for id,n in pairs(extra) do if n>0 then line("Spare "..n.." "..id) end end
  for id,n in pairs(short) do
    line("Short "..n.." "..id)
    local hint=reason(id)
    if id==wood or id==items.y then hint="Supply matching planks" end
    if id=="plain logs" or id:match("_log$") then hint="Supply logs or coal or charcoal" end
    line("  "..hint)
    for _,path in ipairs(paths[id]) do line("  "..path) end
  end
  local report=table.concat(lines,"\n")
  if cmd=="plan" and not reporter and textutils and textutils.pagedPrint then textutils.pagedPrint(report)
  else print(report) end
  if next(short) then print("Blocked. Nothing moved.") return end
  for _,step in ipairs(steps) do
    if step.fuel then
      if not furnace then
        print("Plan only. No furnace selected.")
        return
      end
      if modem.callRemote(furnace,"size")~=3 then
        print("Need a 3-slot furnace view.") return
      end
      if next(modem.callRemote(furnace,"list")) then
        print("Furnace occupied. Nothing moved.") return
      end
      break
    end
  end
  return steps
end

local function check(count)
  if not empty() then print("Empty turtle first.") return false end
  local totals={}
  if dock then
    totals=scan(need)
  else
    if not inventory("front") or not inventory("bottom") then
      print("Need input in front, output below.")
      return false
    end
    for _,v in pairs(peripheral.call("front","list")) do
      totals[v.name]=(totals[v.name] or 0)+v.count
    end
    if key=="barrel" or key=="trapdoor" then
      local wood=chooseTimber(totals)
      cells,need=layout(r,wood)
    end
  end
  local wood=need[items.W]
  if wood then
    local best
    for id,qty in pairs(totals) do
      if id:match("_planks$") and (not best or qty>totals[best]) then best=id end
    end
    if not best or totals[best]<wood*count then
      print("Need "..wood*count.." matching planks.")
      return false
    end
    need[items.W]=nil
    need[best]=wood
    for _,cell in ipairs(cells) do if cell.id==items.W then cell.id=best end end
  end
  local ready=true
  for id,num in pairs(need) do
    local missing=num*count-(totals[id] or 0)
    if missing>0 then print("Short "..missing.." "..id) ready=false end
  end
  return ready
end

local function loadDock(count,layout)
  for _,cell in ipairs(layout) do
    local remaining=count
    for _,src in ipairs(sources[cell.id]) do
      if remaining==0 then break end
      if src.left>0 then
        local qty=math.min(remaining,src.left)
        local current=modem.callRemote(src.box,"getItemDetail",src.slot)
        if not current or current.name~=cell.id or current.count<qty or (spec and current.nbt) then
          return abort("Stock changed. Check "..src.box)
        end
        local moved=modem.callRemote(src.box,"pushItems",me,src.slot,qty,cell.slot)
        local got=t.getItemDetail(cell.slot)
        if moved~=qty or not got or got.name~=cell.id or got.count~=count-remaining+qty then
          return abort("Transfer stopped at "..src.box)
        end
        src.left=src.left-qty
        remaining=remaining-qty
      end
    end
    if remaining>0 then return abort("Incomplete grid.") end
  end
  return true
end

local function loadBench(count)
  local remaining=#cells*count
  -- Pull into empty slots outside the grid. Keep surplus until the
  -- grid is complete so the same stack cannot be pulled repeatedly.
  while remaining>0 do
    local free
    for _,s in ipairs(buffers) do
      if t.getItemCount(s)==0 then free=s break end
    end
    if not free then return abort("Move extra stacks out of input.") end
    t.select(free)
    if not inventory("front") or not t.suck(64) then
      return abort("Input unavailable.")
    end
    local stack=t.getItemDetail(free)
    if not stack then return abort("Unexpected input slot.") end
    for _,c in ipairs(cells) do
      local qty=math.min(count-t.getItemCount(c.slot),t.getItemCount(free))
      if qty>0 and c.id==stack.name then
        local before=t.getItemCount(c.slot)
        t.transferTo(c.slot,qty)
        remaining=remaining-(t.getItemCount(c.slot)-before)
      end
    end
  end
  for _,s in ipairs(buffers) do
    if not send(s,"front",t.drop) then return abort("Input blocked.") end
  end
  if not inventory("bottom") then return abort("Output missing.") end
  return true
end
local function craft(count,recipe,layout,to)
  local loadGrid=dock and loadDock or loadBench
  if not loadGrid(count,layout) then return false end
  t.select(16)
  if not t.craft(0) then return abort("Recipe rejected by server.") end
  local expected={}
  for _,cell in ipairs(layout) do expected[cell.slot]=cell.id end
  for slot=1,16 do
    local actual=t.getItemDetail(slot)
    if (actual and actual.name)~=expected[slot] or (actual and actual.count~=count) then
      print("Slot "..slot.." expected "..(expected[slot] or "empty"))
      print("Found "..(actual and actual.name or "empty"))
      return abort("Grid changed. Craft cancelled.")
    end
  end
  if not t.craft(count) then return abort("Craft failed.") end
  -- Never return a finished item to the ingredient chest.
  local out=t.getItemDetail(16)
  if not out or out.name~=recipe[2] or out.count~=count*recipe[3] then
    print("Expected "..recipe[2])
    print("Slot 16: "..(out and (out.count.." "..out.name) or "empty"))
    print("Stopped. Check turtle.")
    return false
  end
  if dock then
    modem.callRemote(to,"pullItems",me,16,out.count)
  else
    send(16,"bottom",t.dropDown)
  end
  if not empty() then
    print("Check turtle and output chest.")
    print("Count crafted items before retry.")
    return false
  end
  return true
end

local function smelt(step,recipe)
  local input=step.input or items[recipe[1]:sub(1,1)]
  local function status() return modem.callRemote(furnace,"list") end
  local function insert(id,n,slot)
    for _,src in ipairs(sources[id]) do
      if src.left>0 then
        local qty=math.min(n,src.left)
        local v=modem.callRemote(src.box,"getItemDetail",src.slot)
        assert(v and v.name==id and v.count>=qty,"Source changed. Check furnace.")
        local moved=modem.callRemote(src.box,"pushItems",furnace,src.slot,qty,slot)
        assert(moved==qty,"Furnace rejected slot "..slot..". Inspect furnace.")
        src.left=src.left-qty
        n=n-qty
        if n==0 then return end
      end
    end
    error("Incomplete transfer. Inspect furnace.",0)
  end
  local function collect(slot,n,to)
    local moved=modem.callRemote(furnace,"pushItems",to or output,slot,n)
    assert(moved==n,"Transfer blocked. Inspect furnace and output.")
  end
  local done=0
  for _,fuel in ipairs(step.fuel) do
    local qty=math.min(8,step.count-done)
    local stock=scan({[input]=true,[fuel]=true})
    assert((stock[input] or 0)>=qty+(input==fuel and 1 or 0) and stock[fuel],"Furnace supplies changed.")
    assert(not next(status()),"Furnace occupied.")
    print("Smelting "..qty.." "..recipe[2])
    insert(input,qty,1)
    local v=status()[1]
    assert(v and v.name==input and v.count==qty,"Inspect furnace input.")
    insert(fuel,1,2)
    local last,stalled=0,0
    while true do
      sleep(1)
      local slots=status()
      local a,b,c=slots[1],slots[2],slots[3]
      local produced=c and c.count or 0
      assert((not a or a.name==input) and (not b or b.name==fuel and b.count==1)
        and (not c or c.name==recipe[2]) and (a and a.count or 0)+produced==qty,
        "Furnace contents changed. Inspect furnace.")
      if produced==qty then
        local deliver=math.min(step.deliver or 0,qty)
        if qty>deliver then collect(3,qty-deliver) end
        if deliver>0 then
          collect(3,deliver,final)
          step.deliver=step.deliver-deliver
        end
        if b then collect(2,1) end
        break
      end
      stalled=produced>last and 0 or stalled+1
      last=produced
      assert(stalled<45,"Furnace stalled. Check fuel and slots.")
    end
    done=done+qty
    print(step.name.." delivered "..done.."/"..step.count)
  end
end

local function run()
  local steps={{name=key,count=batches}}
  if dock then
    if cmd=="make" and not empty() then print("Empty turtle first.") return end
    steps=buildPlan(key,batches,scan())
    if not steps then return end
    if cmd=="plan" then print("Stock ready. Nothing moved.") return true end
  end
  -- Allocate final smelts from the end. Earlier charcoal is ignition
  -- fuel for later batches, so it must remain in the working inventory.
  if pickup and r.smelt then
    local remaining=batches
    for i=#steps,1,-1 do
      local step=steps[i]
      if step.name==key then
        step.deliver=math.min(step.count,remaining)
        remaining=remaining-step.deliver
      end
    end
    assert(remaining==0,"Final delivery mismatch")
  end
  -- Recheck every step, but never expand the order again during execution.
  for _,step in ipairs(steps) do
    local recipe=recipes[step.name]
    if recipe.smelt then
      smelt(step,recipe)
    else
      cells,need=layout(recipe,step.wood)
      local done=0
      while done<step.count do
        local count=spec and step.name==key and 1 or math.min(step.count-done,math.floor(64/recipe[3]))
        if not check(step.count-done) then return end
        if not craft(count,recipe,cells,step.name==key and final or output) then
          print("Stopped at "..step.name..". Check stock before retry.")
          return
        end
        done=done+count
        print(step.name.." delivered "..done*recipe[3].."/"..step.count*recipe[3])
      end
    end
  end
  return true
end
local selected=t.getSelectedSlot()
local ok,err=pcall(run)
t.select(selected)
if not ok then
  print(tostring(err))
  print("Inspect turtle and output before retry.")
end
return ok and err==true
end

-- Worker mode is opt-in. The controller can select only local recipes.
local function worker(mode)
  local protocol="ct.workshop.1"
  local path="/ct-craft-ticket"
  local function save(ticket)
    local f=assert(fs.open(path..".tmp","w"))
    f.write(textutils.serialize(ticket))
    f.close()
    if fs.exists(path) then fs.delete(path) end
    fs.move(path..".tmp",path)
  end
  local last={id=0}
  assert(not fs.exists(path..".tmp"),"Check interrupted write: "..path..".tmp")
  if fs.exists(path) then
    local f=assert(fs.open(path,"r"))
    last=assert(textutils.unserialize(f.readAll()),"Invalid ticket")
    f.close()
  end
  if mode=="reviewed" then
    assert(last.running,"No interrupted job")
    save({id=last.id,ok=false,detail="Interrupted. Reviewed at turtle. Check quantities."})
    print("Marked interrupted job stopped. Restart crafty worker.")
    return
  end
  assert(not mode or mode=="furnace","crafty worker [furnace|reviewed]")
  assert(not last.running,"Inspect interrupted order, turtle, chests and furnace. Then crafty worker reviewed")
  assert(turtle and turtle.craft,"Equip crafting table")
  local recipes=program(nil,"catalog")
  if not mode then
    for name,r in pairs(recipes) do if r.heat then recipes[name]=nil end end
  end
  local function ready()
    local m=peripheral.wrap("back")
    if not m or not m.getNameLocal or not m.getNameLocal() then return "Share back modem" end
    for i=1,16 do if turtle.getItemCount(i)>0 then return "Empty turtle" end end
    local work,desk=false,false
    for _,box in ipairs(m.getNamesRemote()) do
      if box=="sophisticatedstorage:chest_0" then work=true end
      if box==counter then desk=true end
    end
    if not work then return "No chest_0" end
    if not desk then return "No pickup chest_2" end
    return "Ready"
  end
  assert(peripheral.getType("back")=="modem" and not peripheral.call("back","isWireless"),"Attach wired modem behind turtle")
  rednet.open("back")
  local function hello()
    local ok,label=pcall(ready)
    rednet.send(5,{kind="worker",state=ok and label or "Check dock",last=last,
      recipes=recipes,grid=true,heat=mode=="furnace"},protocol)
  end
  print("Crafty #"..os.getComputerID().." serving #5")
  while true do
    hello()
    local from,m=rednet.receive(protocol,4)
    if from==5 and type(m)=="table" and m.kind=="do" and type(m.id)=="number"
        and m.id>last.id and (recipes[m.key] or type(m.spec)=="table") and (m.action=="plan" or m.action=="make")
        and type(m.n)=="number" and m.n>=1 and m.n<=999 and m.n%1==0 then
      last={id=m.id,running=true}
      save(last)
      local lines={}
      local function report(...)
        local a={...}
        for i=1,#a do a[i]=tostring(a[i]) end
        local str=table.concat(a," ")
        lines[#lines+1]=str
        print(str)
      end
      print("Order "..m.key.." x"..m.n)
      local ok,result=pcall(function()
        local check=ready()
        if check~="Ready" then report(check) return false end
        return program(report,mode and "furnace" or "dock",m.action,m.key,tostring(m.n),nil,m.spec)
      end)
      if not ok then report(result) end
      local detail=table.concat(lines,"\n")
      local short=detail:match("Short [^\n]+")
      last={id=m.id,ok=ok and result==true,detail=detail:sub(-1800),
        summary=short or lines[#lines] or "Check worker"}
      save(last)
    end
  end
end
local cmd,mode=...
if cmd=="worker" then return worker(mode) end
if cmd=="version" then print("Crafty 0.9") return end
return program(nil,...)
