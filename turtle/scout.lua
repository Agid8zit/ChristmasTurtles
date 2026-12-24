-- ChristmasTurtles scout 0.3. Use a level test line.
-- The same program runs on the base computer and the mining turtle.
local cmd,arg,extra=...
local protocol="ChristmasTurtles.scout.1"
local modem="computercraft:wired_modem_full"
local cable="computercraft:cable"
local chest="minecraft:chest"
local battery="create_connected:kinetic_battery"
local function isCell(id)
  return id==battery or id=="create_connected:charged_kinetic_battery"
end
local marker="minecraft:dirt"
local function worker(id)
  return id=="computercraft:turtle_normal" or id=="computercraft:turtle_advanced"
end
local function singleStack(items)
  local k,item=next(items)
  if k and not next(items,k) then return item,k end
end
local function wired(side)
  return peripheral.getType(side)=="modem" and not peripheral.call(side,"isWireless")
end
local function base()
  local retry=arg=="retry"
  local named=arg and arg:match("^minecraft:chest_%d+$")
  if named then
    assert(extra and extra:match("^minecraft:chest_%d+$") and extra~=arg,
      "scout base <launch chest> <battery chest>")
  end
  assert(named or (retry and (not extra or extra=="lamp")) or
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
  local known={}
  if named then
    assert(hub.isPresentRemote(arg) and hub.isPresentRemote(extra),"Check both chest names")
    home,box=arg,assert(peripheral.wrap(arg))
    local item=singleStack(box.list())
    assert(item and worker(item.name),"Launch chest needs one stack of blank turtles")
    for _,n in ipairs(names) do known[n]=true end
    print("Battery chest",extra)
  else
    for _,n in ipairs(names) do
      local inv=peripheral.wrap(n)
      local item=singleStack(inv.list())
      if item and worker(item.name) then
        assert(not home,"Ambiguous launch chest")
        home,box=n,inv
      end
    end
    assert(home,"Share a chest with one stack of turtles")
    assert(#names==(retry and 2 or 1),"Use named chests on shared networks")
  end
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
  local scout,confirmed
  while not remote do
    local from,msg=rednet.receive(protocol,0.5)
    if msg=="ready?" and not retry and (not scout or scout==from) then
      scout,armed=from,true
      rednet.send(from,named and {bank=extra} or "ready",protocol)
    elseif named and scout and from==scout and msg=="verified" then
      local found
      for _,candidate in ipairs(chests()) do
        if not known[candidate] then
          if found then found=false; break end
          found=candidate
        end
      end
      local dest=found and peripheral.wrap(found)
      if dest and not next(dest.list()) and (not confirmed or confirmed==found) then
        confirmed=found
        rednet.send(from,"ack",protocol)
      else
        print("Need exactly one new empty chest")
        rednet.send(from,"check chest",protocol)
      end
    end
    names=chests()
    local n
    if named then
      if confirmed and hub.isPresentRemote(confirmed) then n=confirmed end
    else
      assert(#names<=2,"More than two chests. Stopping")
      if #names==2 then n=names[1]==home and names[2] or names[1] end
    end
    if armed and n and hub.isPresentRemote(home) then
      local inv=peripheral.wrap(n)
      if inv then
        local item,k=singleStack(inv.list())
        if item and item.name==marker and item.count==1 then
          local stock,slot=singleStack(box.list())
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
local files={"/ct-scout-a","/ct-scout-b"}
local job
for _,name in ipairs(files) do
  if fs.exists(name) then
    local f=assert(fs.open(name,"r"))
    local v=textutils.unserialize(f.readAll())
    f.close()
    assert(v and v.seq,"Invalid scout checkpoint: "..name)
    if not job or v.seq>job.seq then job=v end
  end
end
local function save()
  job.seq=job.seq+1
  local f=assert(fs.open(files[1+job.seq%2],"w"))
  f.write(textutils.serialize(job)); f.close()
end
-- One dedicated chest. Top row is player-cleared stock, second row is returns.
local function cells(side,bank,load)
  local hub=assert(peripheral.wrap(side),"Missing wired modem")
  local me=assert(hub.getNameLocal(),"Enable modem sharing")
  assert(hub.isPresentRemote(bank),"Battery chest offline")
  local inv=assert(peripheral.wrap(bank),"Check battery chest name")
  assert(inv.size()>=18,"Need two battery rows")
  local function checkSlot(slot)
    local v=t.getItemDetail(slot)
    assert(not v or (isCell(v.name) and v.count==1),"Need one battery or air in slot "..slot)
    return v
  end
  for _,slot in ipairs({2,14,15}) do checkSlot(slot) end
  if load then
    assert(not checkSlot(14),"Return used battery first")
    for _,slot in ipairs({2,15}) do
      if not checkSlot(slot) then
        local stock=inv.list()
        for i=1,9 do
          if stock[i] and isCell(stock[i].name) then
            assert(inv.pushItems(me,i,1,slot)==1 and checkSlot(slot),"Check battery transfer")
            break
          end
        end
      end
      assert(checkSlot(slot),"Refill battery chest top row")
    end
    print("Primary and spare loaded")
  else
    for _,slot in ipairs({14,2,15}) do
      if checkSlot(slot) then
        local first=slot==15 and 1 or 10
        local stock=inv.list()
        for i=first,first+8 do
          if not stock[i] then
            assert(inv.pullItems(me,slot,1,i)==1 and not checkSlot(slot),"Check battery return")
            break
          end
        end
        assert(not checkSlot(slot),"Battery row full. Clear space.")
      end
    end
    print("Batteries returned")
  end
end
local function requireItem(slot,id,n)
  local item=t.getItemDetail(slot)
  assert(item and item.name==id and item.count>=n,"Slot "..slot..": need at least "..n.." "..id)
end
local function below(id)
  local ok,b=t.inspectDown()
  return ok and b.name==id
end
local terrain={}
local drops={["minecraft:stone"]="minecraft:cobblestone",
  ["minecraft:coal_ore"]="minecraft:coal",["minecraft:deepslate_coal_ore"]="minecraft:coal",
  ["minecraft:deepslate"]="minecraft:cobbled_deepslate",
  ["minecraft:grass_block"]=marker,["minecraft:podzol"]=marker,
  ["minecraft:mycelium"]=marker}
for name in ([[
stone granite diorite andesite deepslate tuff calcite dirt coarse_dirt grass_block
coal_ore deepslate_coal_ore
rooted_dirt podzol mycelium mud clay sand red_sand gravel sandstone red_sandstone
snow snow_block short_grass tall_grass fern large_fern dead_bush netherrack
]]):gmatch("%S+") do terrain["minecraft:"..name]=true end
local function clear(down)
  local inspect=down and t.inspectDown or t.inspect
  local dig=down and t.digDown or t.dig
  for _=1,64 do
    local ok,b=inspect()
    if not ok then return end
    assert(terrain[b.name] and not (b.state and b.state.waterlogged),
      (down and "Below: " or "Ahead: ")..b.name.." protected. Clear manually, then scout resume")
    -- Leave the equipment, dirt marker and worker slot alone.
    local slot
    for k=9,(job.spare and 13 or 15) do
      local item=t.getItemDetail(k)
      if not item then slot=slot or k
      elseif item.name==(drops[b.name] or b.name) and item.count<60 then slot=k;break end
    end
    assert(slot,"Empty cargo slots 9-"..(job.spare and 13 or 15)..", then scout resume")
    t.select(slot)
    local dug,why=dig()
    assert(dug,why or "Dig failed")
    if not down then sleep(0.4) end
  end
  error("Unstable column. Check before scout resume")
end
local function put(slot,id)
  local ok,b=t.inspectDown()
  if ok and b.name==id then
    if id==cable then
      assert(b.state.cable==true and b.state.modem=="none" and not b.state.waterlogged,"Existing modem or nonstandard cable")
    elseif job.placing~=job.i then
      error("Existing "..id.." at site. Check location")
    end
    return
  end
  requireItem(slot,id,1)
  clear(true)
  job.placing=job.i;save()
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
  local present,b=t.inspect()
  if present and worker(b.name) then return boot() end
  assert(not present,"Clear worker position above modem")
  local inv=assert(peripheral.wrap("bottom"),"Chest unavailable")
  local function held()
    local item=t.getItemDetail(16)
    if item then assert(worker(item.name),"Empty slot 16 before receiving") end
    return item
  end
  if not held() then
    local items=inv.list()
    if not next(items) and not job.sent then
      requireItem(8,marker,1)
      t.select(8)
      assert(t.dropDown(1),"Could not deposit dirt")
      print("Dirt deposited")
    end
    job.sent=true;save()
    print("Waiting for worker")
    for _=1,120 do
      local item=singleStack(inv.list())
      if item and worker(item.name) then
        t.select(16)
        assert(t.suckDown(1),"Pickup failed")
        break
      end
      sleep(0.5)
    end
  end
  assert(held(),"Check base, then scout resume")
  assert(not t.inspect(),"Worker space occupied")
  t.select(16)
  assert(t.place())
  boot()
end
local function rig()
  local ok,b=t.inspect()
  assert(ok and b.name==modem,"Face forward modem from far side")
  if not b.state.peripheral then
    local spare=t.getItemDetail(15)
    local retry=job.spare and spare and isCell(spare.name) and not t.getItemDetail(14)
    local success
    if retry then success=shell.run("rig","on","auto","spare")
    else success=shell.run("rig","on","auto") end
    assert(success,"Check rig and restore gap pose")
  end
  ok,b=t.inspect()
  assert(ok and b.name==modem and b.state.peripheral==true,"Forward modem inactive")
  if job.bank then
    sleep(0.5)
    assert(wired("front") and peripheral.call("front","getNameLocal"),"Sharing unavailable")
    rednet.open("front")
    rednet.send(job.base,"verified",protocol)
    local id,msg=rednet.receive(protocol,4)
    assert(id==job.base and msg=="ack","Check line and new empty chest, then scout finish")
    cells("front",job.bank,false)
  end
end
-- Each token is one checkpoint. F advances at scout height, X clears
-- the block underneath. The last loop opens the actual rig footprint.
local function plan(n)
  local line=("FC"):rep(n-1)
  local dock="FMRFHRRFR"
  local center="FXFXFXRRFR"
  local sides="FXFXLFXLFXRFX"
  local gap="RRFRFXDR"
  return line..dock..center..sides..gap.."GUFLFRRW"
end
local motion={F=t.forward,R=t.turnRight,L=t.turnLeft,U=t.up,D=t.down}
local function advance()
  job.i=job.i+1
  job.pending=nil
  job.placing=nil
  save()
end
local function execute()
  assert(job and not job.done,"No active build")
  local route=plan(job.n)
  while job.i<=#route do
    local op=route:sub(job.i,job.i)
    if job.pending then
      error(job.pending=="G" and "Restore gap pose, then scout finish" or
        "Uncertain "..job.pending..". See scout status; scout recover before|after")
    end
    if motion[op] or op=="G" then
      if op=="F" then clear(false) end
      if op=="D" then clear(true) end
      job.pending=op;save()
      if op=="G" then rig()
      else
        local ok,why=motion[op]()
        if not ok then
          job.pending=nil;save()
          error((why or "Move failed")..". Fix and scout resume")
        end
      end
    elseif op=="X" then clear(true)
    elseif op=="C" then
      put(5,cable)
      print("Cable",job.i/2)
    elseif op=="M" then put(6,modem)
    elseif op=="H" then put(7,chest)
    elseif op=="W" then sleep(0.4);receive()
    else error("Unknown step") end
    advance()
  end
  job.done=true;save()
  print("Outpost complete")
end
local function start(n,i,bank,baseID,spare)
  job={bank=bank,base=baseID,spare=spare,seq=job and job.seq or 0,n=n,i=i}
  save()
  execute()
end
local function build(n,row)
  assert(not job or job.done,"Use scout resume or scout status")
  assert(n and n%1==0 and n>=2 and n<=65,"scout build <distance 2-65>")
  assert(row and row%1==0 and row>=0 and row<=n,"Invalid cable row")
  assert(shell.resolveProgram("rig"),"Install rig.lua first")
  local fuel=t.getFuelLevel()
  assert(fuel=="unlimited" or fuel>=n+34-row,"Need "..(n+34-row).." fuel")
  requireItem(1,"create:deployer",1)
  local bank,baseID
  requireItem(3,"minecraft:cobblestone",1)
  requireItem(4,"minecraft:redstone_torch",1)
  requireItem(6,modem,1)
  requireItem(7,chest,1)
  requireItem(8,marker,1)
  assert(not t.getItemDetail(16),"Leave slot 16 empty for worker")
  if row==0 then
    assert(below(modem) and wired("bottom"),"Start on top of the base modem")
    rednet.open("bottom")
    rednet.broadcast("ready?",protocol)
    local id,msg=rednet.receive(protocol,4)
    if type(msg)=="table" and type(msg.bank)=="string" and msg.bank:match("^minecraft:chest_%d+$") then
      bank,baseID=msg.bank,id
      cells("bottom",bank,true)
    else assert(msg=="ready","Start scout base on the wired computer") end
    print("Base ready",id)
  end
  local primary=t.getItemDetail(2)
  assert(primary and isCell(primary.name),"Slot 2: need kinetic battery")
  local spare=t.getItemDetail(15)
  spare=spare and isCell(spare.name) and not t.getItemDetail(14)
  if spare then
    assert(fuel=="unlimited" or fuel>=n+50-row,"Need "..(n+50-row).." fuel with spare")
  end
  -- Row is the current distance from base. An old scout stopped before
  -- placing the cable/modem under its current square.
  start(n,row==0 and 1 or row*2,bank,baseID,spare)
end
if (cmd=="load" or cmd=="return") and arg and arg:match("^minecraft:chest_%d+$") then
  assert(not job or job.done,"Finish the active build first")
  cells("bottom",arg,cmd=="load")
elseif cmd=="build" and not extra then build(tonumber(arg),0)
elseif cmd=="continue" then build(tonumber(arg),tonumber(extra))
elseif cmd=="resume" then execute()
elseif cmd=="status" then
  if not job or job.done then print("No active build");return end
  print("Distance",job.n,"Step",job.i,"of",#plan(job.n))
  if job.i<=job.n*2 then print("Cable row",math.floor(job.i/2)) end
  print("Next",plan(job.n):sub(job.i,job.i),"Pending",job.pending or "none")
elseif cmd=="recover" then
  assert(job and motion[job.pending] and (arg=="before" or arg=="after"),
    "Check actual pose first. scout recover before|after")
  job.pending=nil
  if arg=="after" then advance() else save() end
  print("Position recorded. Use scout resume")
elseif cmd=="reset" then
  assert(arg=="confirm","Discard build progress with scout reset confirm")
  job={seq=job and job.seq or 0,done=true};save()
elseif cmd=="finish" or cmd=="receive" then
  local n=job and job.n or 2
  local i=assert(plan(n):find(cmd=="finish" and "G" or "W"))
  assert(not job or job.done or job.i==i,"Use scout resume")
  if job and not job.done then job.pending=nil;save();execute()
  else start(n,i) end
elseif cmd=="boot" then
  boot()
  if job and not job.done and job.i==#plan(job.n) then job.done=true;save() end
else print("scout build N | continue N row | resume | status")
  print("scout load | return <battery chest>") end
