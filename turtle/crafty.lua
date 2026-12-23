-- Crafty 0.1 | ChristmasTurtles
local cmd,key,n = ...
local t = turtle
local cc = "computercraft:"
local items = {
  S="minecraft:stone", R="minecraft:redstone", G="minecraft:glass_pane",
  M=cc.."wired_modem", P="create:precision_mechanism",
  B="create:brass_casing", I="create:iron_sheet"
}
local recipes = {
  cable = {" S SRS S ", cc.."cable", 6},
  modem = {"SSSSRSSSS", items.M, 1},
  full = {"M        ", cc.."wired_modem_full", 1},
  drive = {"SSSSRSSRS", cc.."disk_drive", 1},
  computer = {"SSSSRSSGS", cc.."computer_normal", 1},
  relay = {"SRSRMRSRS", cc.."redstone_relay", 1},
  battery = {" P  B IRI", "create_connected:kinetic_battery", 8}
}
local grid = {1,2,3,5,6,7,9,10,11}
local buffers = {16,15,14,13,12,8,4}
if cmd=="list" then
  for name,r in pairs(recipes) do print(name.." -> "..r[3].." "..r[2]) end
  return
end
local r = recipes[key]
if not r or (cmd~="make" and cmd~="plan") then
  print("crafty list")
  print("crafty plan <recipe> [batches]")
  print("crafty make <recipe> [batches]")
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
if cmd=="plan" then return end
if not t or not t.craft then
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
  for i=1,16 do
    if not send(i,"front",t.drop) then break end
  end
  if not empty() then print("Recover ingredients from turtle.") end
  return false
end
local function check(count)
  if not empty() then print("Empty turtle first.") return false end
  if not inventory("front") or not inventory("bottom") then
    print("Need input in front, output below.")
    return false
  end
  local totals={}
  for _,v in pairs(peripheral.call("front","list")) do
    totals[v.name]=(totals[v.name] or 0)+v.count
  end
  local ready=true
  for id,num in pairs(need) do
    local missing=num*count-(totals[id] or 0)
    if missing>0 then print("Short "..missing.." "..id) ready=false end
  end
  return ready
end

local function craft(count)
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
  t.select(16)
  if not t.craft(0) then return abort("Recipe rejected by server.") end
  if not t.craft(count) then return abort("Craft failed.") end
  -- Never return a finished item to the ingredient chest.
  local out=t.getItemDetail(16)
  if not out or out.name~=product or out.count~=count*yield then
    print("Unexpected result. Check turtle.")
    return false
  end
  if not send(16,"bottom",t.dropDown) or not empty() then
    print("Check turtle and output chest.")
    print("Count crafted items before retry.")
    return false
  end
  return true
end

local selected=t.getSelectedSlot()
local done=0
while done<batches do
  local count=math.min(batches-done,math.floor(64/yield))
  if not check(batches-done) or not craft(count) then break end
  done=done+count
  print("Delivered "..done*yield.."/"..batches*yield)
end
t.select(selected)
