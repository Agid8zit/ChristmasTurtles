-- Crafty 0.3.1 | ChristmasTurtles
local cmd,key,n,amount,destination = ...
local t = turtle
local dock=cmd=="dock"
local modem,me,boxes
local output=destination or "sophisticatedstorage:chest_0"
if dock then
  cmd,key,n=key,n,amount
  modem=peripheral.wrap("back")
  if not modem or not modem.getNameLocal then
    print("Need wired modem on back.") return
  end
  me=modem.getNameLocal()
  if not me then print("Enable sharing on back modem.") return end
  boxes={}
  local found=false
  for _,name in ipairs(modem.getNamesRemote()) do
    if name:match("^minecraft:chest_%d+$") or
       name:match("^sophisticatedstorage:chest_%d+$") then
      boxes[#boxes+1]=name
      if name==output then found=true end
    end
  end
  table.sort(boxes)
  print("Back "..me.." / "..#boxes.." chests")
  if not cmd or cmd=="scan" then
    for _,name in ipairs(boxes) do print(name) end
  end
  print((found and "Output " or "Missing ")..output)
  if not found or not cmd or cmd=="scan" then return end
end
local cc = "computercraft:"
local items = {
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
  u="minecraft:copper_ingot", f="create:fluid_pipe"
}
local recipes = {
  cable = {" S SRS S ", cc.."cable", 6},
  modem = {"SSSSRSSSS", items.M, 1},
  full = {"M        ", cc.."wired_modem_full", 1},
  drive = {"SSSSRSSRS", cc.."disk_drive", 1},
  computer = {"SSSSRSSGS", cc.."computer_normal", 1},
  relay = {"SRSRMRSRS", cc.."redstone_relay", 1},
  battery = {" P  B IRI", "create_connected:kinetic_battery", 8},
  nuggets = {"F        ", "minecraft:iron_nugget", 9},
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
local buffers = {16,15,14,13,12,8,4}
if cmd=="list" then
  local names={}
  for name in pairs(recipes) do names[#names+1]=name end
  table.sort(names)
  print(table.concat(names," "))
  return
end
if key=="casing" then
  print("Strip a placed log with an axe.")
  print("Use andesite alloy on it, then")
  print("mine the casing into the input.")
  return
end
for name,entry in pairs(recipes) do
  if entry[2]=="create:"..(key or "") and name~="zincalloy" then key=name break end
end
local r = recipes[key]
if not r or (cmd~="make" and cmd~="plan") then
  print("crafty list")
  print("crafty plan <recipe> [batches]")
  print("crafty make <recipe> [batches]")
  print("crafty dock scan | plan | make")
  return
end
local batches = tonumber(n or "1")
if not batches or batches<1 or batches>999 or batches%1~=0 then
  print("Use 1-999 whole batches.")
  return
end
local pattern,product,yield = r[1],r[2],r[3]
local need,cells = {},{}
for i,slot in ipairs(grid) do
  local id = items[pattern:sub(i,i)]
  if id then
    need[id]=(need[id] or 0)+1
    cells[#cells+1]={slot=slot,id=id}
  end
end
print(batches*yield.." x "..product)
for id,count in pairs(need) do print("Need "..count*batches.." "..id) end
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
local function check(count,allowConversion)
  if cmd=="make" and not empty() then print("Empty turtle first.") return false end
  local totals={}
  sources={}
  if dock then
    for _,name in ipairs(boxes) do
      local contents=modem.callRemote(name,"list")
      for slot,v in pairs(contents) do
        if need[v.name] or (allowConversion and v.name==items.F)
            or (need[items.W] and v.name:match("_planks$")) then
          totals[v.name]=(totals[v.name] or 0)+v.count
          local list=sources[v.name] or {}
          list[#list+1]={box=name,slot=slot,left=v.count}
          sources[v.name]=list
        end
      end
    end
  else
    if not inventory("front") or not inventory("bottom") then
      print("Need input in front, output below.")
      return false
    end
    for _,v in pairs(peripheral.call("front","list")) do
      totals[v.name]=(totals[v.name] or 0)+v.count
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
  local ingots=0
  if allowConversion then
    local required=need[items.N]*count
    local loose=totals[items.N] or 0
    local per=recipes.nuggets[3]
    if loose<required then
      ingots=math.ceil((required-loose)/per)
      local available=totals[items.F] or 0
      print("Loose nuggets: "..loose.."/"..required)
      print("Convert "..ingots.." iron ingot(s) to "..ingots*per.." nuggets")
      print("Spare nuggets: "..(loose+ingots*per-required))
      if available<ingots then
        print("Short "..(ingots-available).." minecraft:iron_ingot")
        ready=false
      end
      totals[items.N]=loose+ingots*per
    end
  end
  for id,num in pairs(need) do
    local missing=num*count-(totals[id] or 0)
    if missing>0 then print("Short "..missing.." "..id) ready=false end
  end
  return ready,ingots
end

local function loadDock(count,layout)
  for _,cell in ipairs(layout) do
    local remaining=count
    for _,src in ipairs(sources[cell.id]) do
      if remaining==0 then break end
      if src.left>0 then
        local qty=math.min(remaining,src.left)
        local current=modem.callRemote(src.box,"getItemDetail",src.slot)
        if not current or current.name~=cell.id or current.count<qty then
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
local function craft(count,recipe,layout)
  local loadGrid=dock and loadDock or loadBench
  if not loadGrid(count,layout) then return false end
  t.select(16)
  if not t.craft(0) then return abort("Recipe rejected by server.") end
  if not t.craft(count) then return abort("Craft failed.") end
  -- Never return a finished item to the ingredient chest.
  local out=t.getItemDetail(16)
  if not out or out.name~=recipe[2] or out.count~=count*recipe[3] then
    print("Unexpected result. Check turtle.")
    return false
  end
  if dock then
    modem.callRemote(output,"pullItems",me,16,out.count)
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

local function run()
  local ready,ingots=check(batches,dock and key=="alloy")
  if not ready then return end
  if cmd=="plan" then
    print("Stock ready. Nothing moved.")
    return
  end
  -- Bound conversions by the original shortage, even if another worker
  -- removes the nuggets between depositing and rescanning the network.
  local rescan=ingots>0
  while ingots>0 do
    local count=math.min(ingots,math.floor(64/recipes.nuggets[3]))
    if not craft(count,recipes.nuggets,{{id=items.F,slot=1}}) then return end
    ingots=ingots-count
  end
  local done=0
  while done<batches do
    local count=math.min(batches-done,math.floor(64/yield))
    if (rescan or done>0) and not check(batches-done) then break end
    if not craft(count,r,cells) then break end
    done=done+count
    print("Delivered "..done*yield.."/"..batches*yield)
  end
end
local selected=t.getSelectedSlot()
local ok,err=pcall(run)
t.select(selected)
if not ok then
  print(tostring(err))
  print("Inspect turtle and output before retry.")
end
