-- ChristmasTurtles scout 0.1. Use an isolated, level test line.
-- The same program runs on the base computer and the mining turtle.
local cmd,arg,extra=...
local protocol="ChristmasTurtles.scout.1"
local modem="computercraft:wired_modem_full"
local cable="computercraft:cable"
local chest="minecraft:chest"
local marker="minecraft:dirt"
local function worker(id)
  return id=="computercraft:turtle_normal" or id=="computercraft:turtle_advanced"
end
local function only(items)
  local k,item=next(items)
  if k and not next(items,k) and item.count==1 then return item,k end
end
local function wired(side)
  return peripheral.getType(side)=="modem" and not peripheral.call(side,"isWireless")
end
local function base()
  local retry=arg=="retry"
  assert((retry and (not extra or extra=="lamp")) or
         (not extra and (not arg or arg=="lamp")),"scout base [retry] [lamp]")
  local side
  for _,s in ipairs(rs.getSides()) do
    if wired(s) then
      assert(not side,"Use one wired modem")
      side=s
    end
  end
  assert(side,"Attach base computer to full modem")
  local hub=peripheral.wrap(side)
  local function chests()
    local names={}
    for _,n in ipairs(hub.getNamesRemote()) do
      if n:match("^minecraft:chest_%d+$") then names[#names+1]=n end
    end
    return names
  end
  local names=chests()
  local home,box
  for _,n in ipairs(names) do
    local inv=peripheral.wrap(n)
    local item=only(inv.list())
    if item and worker(item.name) then
      assert(not home,"Ambiguous launch chest")
      home,box=n,inv
    end
  end
  assert(home,"Share one chest holding only one turtle")
  assert(#names==(retry and 2 or 1),"Use isolated line. For 2 chests use scout base retry")
  local lamp
  if arg=="lamp" or extra=="lamp" then
    for _,n in ipairs(hub.getNamesRemote()) do
      if peripheral.hasType(n,"redstone_relay") then
        assert(not lamp,"Use one relay")
        lamp=peripheral.wrap(n)
      end
    end
    assert(lamp,"Share the redstone relay first")
    lamp.setOutput("top",false)
  end
  rednet.open(side)
  print("Home",home)
  print("Ready for scout")
  local remote,src,armed=nil,nil,retry
  while not remote do
    local from,msg=rednet.receive(protocol,0.5)
    if msg=="ready?" and not retry then
      armed=true
      rednet.send(from,"ready",protocol)
    end
    names=chests()
    assert(#names<=2,"More than two chests. Stopping")
    if armed and #names==2 and hub.isPresentRemote(home) then
      local n=names[1]==home and names[2] or names[1]
      local inv=peripheral.wrap(n)
      if inv then
        local item,k=only(inv.list())
        if item and item.name==marker then
          local stock,slot=only(box.list())
          assert(stock and worker(stock.name),"Launch chest changed")
          print("Forward",n)
          assert(box.pullItems(n,k,1)==1,"Dirt transfer failed")
          print("Dirt received")
          assert(not next(inv.list()),"Forward chest changed")
          local payload=box.list()[slot]
          assert(payload and payload.name==stock.name,"Check launch chest")
          assert(box.pushItems(n,slot,1)==1,"Worker transfer failed")
          remote,src=n,inv
        end
      end
    end
  end
  print("Worker sent")
  while next(src.list()) do sleep(0.5) end
  if lamp then lamp.setOutput("top",true) end
  print("Worker collected. Hauling to base")
  print("Ctrl+T stops hauling")
  while true do
    local moved=0
    for slot,item in pairs(src.list()) do
      if not worker(item.name) then moved=moved+box.pullItems(remote,slot,item.count) end
    end
    if moved>0 then print("Received",moved) end
    sleep(2)
  end
end
if cmd=="base" then base(); return end
local t=assert(turtle,"Use scout base on the computer")
local function right() assert(t.turnRight()) end
local function left() assert(t.turnLeft()) end
local function around() right(); right() end
local function forward()
  assert(not t.inspect(),"Path obstructed. Nothing excavated")
  assert(t.forward())
end
local function requireItem(slot,id,n)
  local item=t.getItemDetail(slot)
  assert(item and item.name==id and item.count==n,"Slot "..slot..": "..n.." "..id)
end
local function below(id)
  local ok,b=t.inspectDown()
  return ok and b.name==id
end
local function put(slot,id)
  assert(not t.inspectDown(),"Need air underneath")
  t.select(slot)
  assert(t.placeDown())
  assert(below(id),"Placement failed: "..id)
end
local function boot()
  local ok,b=t.inspect()
  assert(ok and worker(b.name),"Face the deployed turtle")
  for _=1,20 do
    local p=peripheral.wrap("front")
    if p and p.turnOn and p.getID then
      p.turnOn()
      sleep(0.5)
      if p.isOn() then print("Worker running. ID",p.getID()); return end
    end
    sleep(0.15)
  end
  error("Worker placed. Check power, then scout boot")
end
local function receive()
  assert(below(chest),"Stand above the forward chest")
  assert(not t.inspect(),"Clear worker position above modem")
  t.select(8)
  local held=t.getItemDetail(8)
  if held and held.name==marker then
    requireItem(8,marker,1)
    local inv=assert(peripheral.wrap("bottom"),"Chest unavailable")
    assert(not next(inv.list()),"Use an empty forward chest")
    assert(t.dropDown(1),"Could not deposit dirt")
    print("Dirt deposited")
    held=nil
  end
  if not held then
    local inv=assert(peripheral.wrap("bottom"),"Chest unavailable")
    print("Waiting for worker")
    for _=1,120 do
      local item=only(inv.list())
      if item and worker(item.name) then
        assert(t.suckDown(1),"Pickup failed")
        break
      end
      sleep(0.5)
    end
  end
  held=t.getItemDetail(8)
  assert(held and worker(held.name),"Check base, then scout receive")
  assert(not t.inspect(),"Worker space occupied")
  assert(t.place())
  boot()
end
local function finish()
  local ok,b=t.inspect()
  assert(ok and b.name==modem,"Face forward modem from far side")
  if not b.state.peripheral then
    assert(shell.run("rig","on","auto"),"Check rig and restore gap pose")
  end
  ok,b=t.inspect()
  assert(ok and b.name==modem and b.state.peripheral,"Forward modem inactive")
  assert(t.up())
  forward()
  left(); forward(); around()
  sleep(0.4)
  receive()
end
local function build(n)
  assert(n and n%1==0 and n>=2 and n<=65,"scout build <distance 2-65>")
  assert(shell.resolveProgram("rig"),"Install rig.lua first")
  assert(below(modem) and wired("bottom"),"Start on top of the base modem")
  local fuel=t.getFuelLevel()
  assert(fuel=="unlimited" or fuel>=n+24,"Need "..(n+24).." fuel")
  requireItem(1,"create:deployer",1)
  requireItem(2,"create_connected:kinetic_battery",1)
  requireItem(3,"minecraft:cobblestone",1)
  requireItem(4,"minecraft:redstone_torch",1)
  requireItem(5,cable,n-1)
  requireItem(6,modem,1)
  requireItem(7,chest,1)
  requireItem(8,marker,1)
  rednet.open("bottom")
  rednet.broadcast("ready?",protocol)
  local id,msg=rednet.receive(protocol,4)
  assert(msg=="ready","Start scout base on the wired computer")
  print("Base ready",id)
  for i=1,n-1 do
    forward(); put(5,cable)
    print("Cable",i)
  end
  forward(); put(6,modem)
  right(); forward(); put(7,chest)
  around(); forward(); right(); forward()
  assert(not t.inspectDown(),"Need air for rig gap")
  assert(t.down()); around()
  finish()
end
if cmd=="build" and not extra then build(tonumber(arg))
elseif cmd=="finish" and not arg then finish()
elseif cmd=="receive" and not arg then receive()
elseif cmd=="boot" and not arg then boot()
else print("scout build N | finish | receive | boot") end
