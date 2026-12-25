-- ChristmasTurtles FOB 0.6. Wired bay operator and mining worker.
local cmd,arg,choice=...
local id=os.getComputerID()
assert(turtle,"Use on a turtle")
local path="/startup/ct_fob.lua"
local function install(role)
  assert(role=="worker" or role=="attendant","fob install worker|attendant")
  assert(fs.exists("/fob.lua"),"Save as /fob.lua")
  assert(not fs.exists("/startup") or fs.isDir("/startup"),"Existing startup file")
  local hook='if os.getComputerID()=='..id..' then shell.run("/fob.lua","'..role..'") end'
  if fs.exists(path) then
    local f=assert(fs.open(path,"r"))
    local old=f.readAll()
    f.close()
    assert(old==hook,"Different startup. Check "..path)
  else
    fs.makeDir("/startup")
    local f=assert(fs.open(path,"w"))
    f.write(hook)
    f.close()
  end
  if not os.getComputerLabel() then os.setComputerLabel((role=="worker" and "Scout-" or "FOB-A-")..id) end
  print("Installed",role,os.getComputerLabel())
end
if cmd=="install" then return install(arg) end

-- Attendant parks on the modem facing the empty block above the worker.
local t=turtle
local protocol="ChristmasTurtles.scout.1"
local bank="minecraft:chest_15"
local input="sophisticatedstorage:chest_0"
local function send(m) rednet.send(6,m,protocol) end
local function port(side)
  local m=peripheral.wrap(side)
  assert(m and m.getNameLocal and not m.isWireless(),"Need wired modem "..side)
  return assert(m.getNameLocal(),"Enable modem sharing")
end
-- A turtle may boot before its wired modem has attached to the network.
local function waitForPort(bay)
  local sides=bay and {"bottom"} or {"left","right","front","back"}
  local waiting=false
  while true do
    for _,side in ipairs(sides) do
      local ok,name=pcall(port,side)
      if ok and name and pcall(rednet.open,side) then
        if waiting then print("Reconnected",side,name) end
        return
      end
    end
    if not waiting then
      print("Waiting for shared modem "..(bay and "below" or "beside worker"))
      print("Ctrl+T for local shell")
      waiting=true
    end
    sleep(2)
  end
end
local function workerItem(v)
  return v and (v.name=="computercraft:turtle_normal" or v.name=="computercraft:turtle_advanced")
end
local function empty()
  for i=1,16 do assert(t.getItemCount(i)==0,"Empty slot "..i) end
end
local function fuel(n)
  local f=t.getFuelLevel()
  return f=="unlimited" or f>=n
end
local function under()
  local ok,b=t.inspectDown()
  assert(ok and workerItem(b),"No turtle below")
  local p=peripheral.wrap("bottom")
  assert(p and p.getID,"Cannot read turtle ID")
  return p.getID(),p
end
local function visit(fn)
  port("bottom")
  assert(fuel(2),"Attendant needs two moves")
  assert(t.forward())
  sleep(0.25)
  local ok,value=pcall(fn)
  local home,why=t.back()
  assert(home,"Step back onto modem manually: "..tostring(why))
  sleep(0.5)
  port("bottom")
  rednet.open("bottom")
  assert(ok,tostring(value))
  return value
end
local function verify(expected)
  for i=1,4 do
    if not t.detect() then
      local actual=visit(function()
        local ok,num=pcall(under)
        return ok and num or false
      end)
      if actual==expected then return actual end
    end
    assert(t.turnRight())
  end
  error("No clear step over #"..expected)
end
local function box(name)
  local p=peripheral.wrap(name)
  assert(p and p.list and p.pullItems,"Missing "..name)
  return p
end
local function remote(expected)
  local hub=peripheral.wrap("bottom")
  for _,name in ipairs(hub.getNamesRemote()) do
    if peripheral.hasType(name,"turtle") then
      local ok,num=pcall(hub.callRemote,name,"getID")
      if ok and num==expected then return name end
    end
  end
  error("Worker off wire")
end
local function ship(label)
  local me=port("bottom")
  local v=t.getItemDetail(1,true)
  assert(workerItem(v) and v.displayName==label,"Check recovered item in slot 1")
  assert(box(bank).pullItems(me,1,1)==1,"Clear kit chest, then retry shipping")
  assert(t.getItemCount(1)==0,"Check slot 1")
end
local function recover(expected,label)
  empty()
  local name=remote(expected)
  assert(peripheral.call(name,"getLabel")==label and label and #label>0,"Label mismatch")
  -- Mining #6 requests recovery only after the worker checks all 16 slots.
  -- Some shared turtles expose only the computer methods over the wire.
  local unit=assert(peripheral.wrap(name),"Worker disconnected")
  if unit.list then assert(not next(unit.list()),"Worker must unload first") end
  local storage=box(bank)
  local slots=storage.list()
  local room=false
  for i=1,storage.size() do if not slots[i] then room=true end end
  assert(room,"Free a slot in kit chest")
  verify(expected)
  t.select(1)
  visit(function()
    local actual,p=under()
    assert(actual==expected and p.getLabel()==label,"Wrong bay turtle")
    if p.list then assert(not next(p.list()),"Worker no longer empty") end
    assert(t.digDown())
    assert(workerItem(t.getItemDetail(1)),"Check recovered drop")
  end)
  ship(label)
end

local function deploy(m)
  empty()
  assert(fuel(2),"Fuel attendant")
  local me=port("bottom")
  local inv=box(bank)
  local slot
  for k,v in pairs(inv.list()) do
    if workerItem(v) and inv.getItemDetail(k).displayName==m.label then
      assert(not slot and v.count==1,"Duplicate label")
      slot=k
    end
  end
  assert(slot,"Worker missing")
  t.select(1)
  assert(inv.pushItems(me,slot,1,1)==1,"Transfer blocked")
  local item=t.getItemDetail(1,true)
  assert(workerItem(item) and item.displayName==m.label,"Verify slot 1")
  visit(function()
    assert(not t.detectDown(),"Bay occupied")
    assert(t.placeDown())
    sleep(0.5)
    local actual,p=under()
    assert(actual==m.worker,"Unexpected ID. Check bay")
    p.turnOn()
  end)
end
local function runBay()
  local last,action=0,nil
  local shipped,worker
  if fs.exists("/ct-bay") then
    local f=assert(fs.open("/ct-bay","r"))
    local old,ticket,num=f.readAll():match("^(%d+) (%d+) (%d+)$")
    f.close()
    if tonumber(old)==id then shipped,worker=tonumber(ticket),tonumber(num) end
  end
  while true do
    waitForPort(true)
    empty()
    send({kind="bay",calibrated=fs.exists("/ct-bay"),shipped=shipped,worker=worker})
    local from,m=rednet.receive(protocol,3)
    if from==6 and type(m)=="table" and m.kind=="bayOrder" and (m.ticket>last or (m.ticket==last and (action=='deploy' or action=='verify') and m.action=='recover')) then
      last,action=m.ticket,m.action
      local ok,err=pcall(function()
        if m.action=="verify" then
          verify(m.worker)
        elseif m.action=="recover" then
          recover(m.worker,m.label)
          local f=assert(fs.open("/ct-bay","w"))
          f.write(("%d %.0f %d"):format(id,last,m.worker)); f.close()
          shipped,worker=last,m.worker
        elseif m.action=="deploy" then
          assert(fs.exists("/ct-bay"),"Test bay first")
          deploy(m)
        else error("Unknown operation") end
      end)
      print(m.action,ok,err or "")
      send({kind="bayResult",ticket=last,ok=ok,detail=tostring(err or m.action)})
      if not ok then
        if not pcall(port,"bottom") or not pcall(empty) then
          print("Check bay position and slots. Restart fob attendant")
          return
        end
        print("Listening for a new order")
      end
    end
  end
end

local function orient()
  for i=1,4 do
    local ok,b=t.inspect()
    if ok and b.name=="computercraft:wired_modem_full" then
      t.turnRight(); t.turnRight()
      sleep(0.4)
      port("back")
      rednet.open("back")
      return
    end
    assert(t.turnRight())
  end
  error("Need the shared FOB modem beside me")
end
local function transfer()
  local me=port("back")
  local loot,kit=box(input),box(bank)
  local held=0
  local moved=0
  for i=1,16 do
    local v=t.getItemDetail(i)
    if v then
      assert(not workerItem(v),"Remove turtle cargo first")
      local stone=v.name=="minecraft:cobblestone" or v.name=="minecraft:cobbled_deepslate"
      local supply=(stone and held<3) or v.name=="minecraft:charcoal" or v.name=="minecraft:coal"
      if supply and stone then held=held+1 end
      local n=(supply and kit or loot).pullItems(me,i,v.count)
      if not supply then moved=moved+n end
      if n<v.count then
        if moved>0 then send({kind="loot"}) end
        error("Clear "..(supply and bank or input))
      end
    end
  end
  if moved>0 then send({kind="loot"}) end
  t.select(1)
end
local function provision(n)
  local me,kit=port("back"),box(bank)
  local function take(k,v,count,slot)
    assert(kit.pushItems(me,k,count,slot)==count,"Kit changed")
    assert(t.getItemDetail(slot).name==v.name,"Wrong supply")
  end
  local need=math.min(t.getFuelLimit()=="unlimited" and 20000 or t.getFuelLimit(),2*n+256)
  assert(need>=2*n+32,"Access route too long")
  for k,v in pairs(kit.list()) do
    if not fuel(need) and (v.name=="minecraft:charcoal" or v.name=="minecraft:coal") then
      take(k,v,math.min(v.count,math.ceil((need-t.getFuelLevel())/80)),16)
      t.select(16);assert(t.refuel())
    end
  end
  assert(fuel(need),"Restock fuel in chest 15")
  for k,v in pairs(kit.list()) do
    if v.name=="minecraft:cobblestone" or v.name=="minecraft:cobbled_deepslate" then
      for i=1,3 do
        local item=t.getItemDetail(i)
        if (not item or item.name==v.name) and t.getItemSpace(i)>0 then
          local qty=math.min(t.getItemSpace(i),v.count)
          take(k,v,qty,i)
          v.count=v.count-qty
          if v.count==0 then break end
        end
      end
    end
  end
  assert(t.getItemCount(1)>0,"Supply cobble in chest 15")
  for k,v in pairs(kit.list()) do
    if v.name=="minecraft:charcoal" or v.name=="minecraft:coal" then
      take(k,v,math.min(32,v.count),4)
      break
    end
  end
  t.select(1)
end
local function checkpoint(base)
  local latest
  for _,ext in ipairs({"-a","-b"}) do
    local path=base..ext
    if fs.exists(path) then
      local f=assert(fs.open(path,"r"))
      local v=textutils.unserialize(f.readAll())
      f.close()
      assert(type(v)=="table" and type(v.seq)=="number","Check "..path)
      if not latest or latest.seq<v.seq then latest=v end
    end
  end
  return latest
end
local function atOrigin(s,unloading)
  return s and (s.mode=="park" or s.mode=="start" or (unloading and s.mode=="unload"))
    and not s.pending
    and not s.vein and not s.recess and not s.light and s.a==0 and s.i==0
    and s.x==0 and s.y==0 and s.z==0 and s.face==0
end
-- Explicit recovery after a worker has been brought back to its own bay.
-- Preserve the last completed column and its route, replaying just the
-- unfinished column from the floor. Never infer physical position at boot.
local function redock(base,s)
  assert(s.room and s.room.radius and s.room.ring,"Expected a quarry save")
  assert(s.mode=="mine" or s.mode=="out" or s.mode=="return","Check fob status first")
  assert(not s.pending and not s.vein and not s.recess and not s.light,"Inspect unfinished action")
  assert(type(s.room.home)=="string" and not s.room.home:find("[^0-3]")
    and s.len==#s.room.moves and s.d>=0 and s.d<=s.len,"Invalid quarry route")
  local current=base..(s.seq%2==0 and "-a" or "-b")
  local other=base..(s.seq%2==0 and "-b" or "-a")
  assert(fs.exists(current),"Unexpected save sequence")
  local backup=base.."-before-redock-"..s.seq
  assert(not fs.exists(backup),"Backup already exists. Check "..backup)
  if not pcall(port,"back") then orient() end
  port("back")
  fs.copy(current,backup)
  s.x,s.y,s.z,s.face=0,0,0,0
  s.a,s.i,s.goal=0,0,0
  s.lastTrip,s.trips,s.pack=nil,0,nil
  s.mode,s.reason,s.seq="park","Redocked",s.seq+1
  local data=textutils.serialize(s)
  local f=assert(fs.open(other,"w"))
  f.write(data)
  f.close()
  local saved=checkpoint(base)
  assert(saved.seq==s.seq and atOrigin(saved) and saved.room.home==s.room.home
    and saved.room.ring==s.room.ring and saved.d==s.d,"Check redock save")
  print("Parked. Ring",saved.room.ring,"of",saved.room.radius*16)
  print("Columns kept",saved.room.cleared)
end
local function localJob()
  assert(arg and arg:match("^%d+$"),"fob "..cmd.." <site number> [save number]")
  local prefix=("/ct-work-FOB-%02d-"):format(tonumber(arg))
  local paths,seen={},{}
  for _,name in ipairs(fs.list("/")) do
    local base=("/"..name):match("^(.*)%-[ab]$")
    if base and base:sub(1,#prefix)==prefix and not seen[base] then
      paths[#paths+1]=base
      seen[base]=true
    end
  end
  table.sort(paths)
  assert(#paths>0,"No FOB save here for site "..arg)
  local index=choice and tonumber(choice) or nil
  if #paths==1 and not choice then index=1 end
  if not index or not paths[index] then
    for i,base in ipairs(paths) do
      print(i,base:sub(#prefix+1),checkpoint(base).mode)
    end
    print("Choose: fob status "..arg.." <number>")
    return
  end
  local base=paths[index]
  local s=assert(checkpoint(base))
  print("FOB "..arg.." "..base:sub(#prefix+1))
  if cmd=="redock" then return redock(base,s) end
  local miner=assert(loadfile("/miner.lua",nil,_ENV))
  local link={path=base,route="",action=cmd}
  if cmd=="status" then
    miner(link)
    if atOrigin(s) then print("Parked. Resume or cancel here.")
    elseif atOrigin(s,true) then
      print("Unload pending. Check chests.")
      print("Resume only in original FOB bay.")
    elseif s.mode~="done" and s.mode~="cancelled" then print("Inspect position. No dock cancel.") end
    return
  end
  assert(atOrigin(s),"Only cancel parked jobs. Check fob status "..arg)
  port("back")
  miner(link)
  assert(checkpoint(base).mode=="cancelled","Check miner version")
end
if cmd=="status" or cmd=="cancel" or cmd=="redock" then return localJob() end
local function work(m)
  local route=m.route
  local dx,dy,dz={[0]=0,1,0,-1,0,0},{[0]=0,0,0,0,1,-1},{[0]=1,0,-1,0,0,0}
  local x,y,z=-m.rx,-m.ry,-m.rz
  local function key(a,b,c) return a..","..b..","..c end
  local open={[key(x,y,z)]=true}
  local function offset(d) return x+dx[d],y+dy[d],z+dz[d] end
  for i=1,#route do
    x,y,z=offset(tonumber(route:sub(i,i)))
    open[key(x,y,z)]=true
  end
  assert(x==0 and y==0 and z==0,"Bad route")
  local function protect(a,c)
    a,c=a+m.rx,c+m.rz
    return (a==0 and c==-1) or (a==1 and c==-1) or (a==0 and c==-2)
  end
  local function passage(a,b,c)
    return open[key(a,b,c)] or protect(a,c) or (a==-m.rx and c==-m.rz and b==1-m.ry)
  end
  local face=0
  local function aim(d)
    if d<4 then
      while face~=d do assert(t.turnRight());face=(face+1)%4 end
    end
    return d==4 and "Up" or d==5 and "Down" or ""
  end
  local function travel(home)
    t.select(1)
    if not home then x,y,z=-m.rx,-m.ry,-m.rz end
    for i=1,#route do
      local index=home and #route-i+1 or i
      local d=tonumber(route:sub(index,index))
      if home then d=({[0]=2,3,0,1,5,4})[d] end
      local tail=aim(d)
      local move=d==4 and t.up or d==5 and t.down or t.forward
      local moved=false
      for retry=1,64 do
        local ok,b=t["inspect"..tail]()
        if not ok or b.name=="minecraft:water" or b.name=="minecraft:lava" then
          if move() then moved=true; break end
        else
          local falling=b.name:find("sand$") or b.name=="minecraft:gravel"
          assert((not home or falling) and not b.name:match("^computercraft:") and not b.name:find("chest")
            and not b.name:find("barrel") and not b.name:find("spawner") and not b.name:find("furnace")
            and not b.name:match("^create:") and not b.name:match("^ae2:") and not peripheral.isPresent(d==4 and "top" or d==5 and "bottom" or "front"),"Access blocked by "..b.name)
          assert(t.getItemCount(16)==0,"Access inventory full")
          assert(t["dig"..tail]())
          if falling then sleep(0.4) end
        end
        sleep(0.1)
      end
      assert(moved,"Access blocked")
      x,y,z=offset(d)
      if not home then
        for side=0,5 do
          if not passage(offset(side)) then
            local suffix=aim(side)
            local ok,b=t["inspect"..suffix]()
            if ok and (b.name=="minecraft:water" or b.name=="minecraft:lava") then
              local placed=false
              for k=1,16 do
                local item=t.getItemDetail(k)
                if item and (item.name=="minecraft:cobblestone" or item.name=="minecraft:cobbled_deepslate") then
                  t.select(k)
                  if t["place"..suffix]() then placed=true;break end
                end
              end
              assert(placed,"Cannot seal access leak")
            end
          end
        end
      end
    end
    aim(0)
    t.select(1)
    if home then sleep(0.5);port("back");rednet.open("back") end
  end
  local link={x=m.x,y=m.y,z=m.z,face=m.face,action=m.job[1],route=route,
    path="/ct-work-"..m.site.."-"..key(m.x,m.y,m.z).."-"..m.face,
    open=passage,protect=protect,travel=travel,docked=function()return port("back") end,
    provision=function()provision(#route) end,unload=function()transfer() end}
  if link.action=="resume" then
    local s=assert(checkpoint(link.path),"No save at this origin. Check fob status")
    -- The worker has already faced out and transferred its remaining cargo.
    -- A remote XYZ unload would repeat the return journey from the bay.
    if s.mode=="unload" and #route>0 then error("XYZ unload needs inspection") end
    assert(atOrigin(s,#route==0),"Cannot resume "..tostring(s.mode)..". Check fob status")
    port("back")
    empty()
  end
  local miner=assert(loadfile("/miner.lua",nil,_ENV))
  local done,why=miner(link,table.unpack(m.job,2))
  assert(done,why or "Check Miner version or status")
end

local receipt="/ct-fob-worker"
local function workerState()
  if not fs.exists(receipt) then return 0,"idle" end
  local f=assert(fs.open(receipt,"r"))
  local line=f.readAll()
  f.close()
  local ticket,status=line:match("^(%d+) (%a+)$")
  assert(ticket and (status=="running" or status=="ready" or status=="idle"),"Check "..receipt)
  return tonumber(ticket),status
end
local function saveWorker(ticket,status)
  local f=assert(fs.open(receipt,"w"))
  f.write(("%.0f %s"):format(ticket,status))
  f.close()
end
local function runWorker()
  local label=assert(os.getComputerLabel(),"Run fob install worker")
  local last,status=workerState()
  assert(status~="running","Interrupted work. Check position and cargo before fob reviewed")
  print("Worker #"..id,label)
  while true do
    waitForPort(false)
    local ready=status=="ready" and pcall(empty) and last or nil
    send({kind="worker",label=label,ready=ready})
    local from,m=rednet.receive(protocol,3)
    if from==6 and type(m)=="table" and m.kind=="workOrder" and type(m.ticket)=="number"
        and m.ticket>last and m.label==label then
      last=m.ticket
      saveWorker(last,"running")
      local ok,err=pcall(function()
        orient()
        transfer()
        if m.job then
          send({kind="working",ticket=last})
          work(m)
          transfer()
        end
        empty()
      end)
      if ok then
        status="ready"
        saveWorker(last,status)
      end
      print(ok and "Ready for recovery" or tostring(err))
      send({kind="workResult",ticket=last,ok=ok,detail=tostring(err or "ready")})
      if not ok then
        print("Check position and cargo before fob reviewed")
        return
      end
      -- Stay available if the attendant could not pick us up.
    end
  end
end
if cmd=="reviewed" then
  local last,status=workerState()
  assert(status=="running","No interrupted ticket")
  waitForPort(false)
  saveWorker(last,"idle")
  print("Previous ticket stopped. Use fob worker")
  return
end
if cmd=="test" then
  local n=verify(assert(tonumber(arg),"fob test <worker ID>"))
  print("Verified bay above #"..n..". No digging.")
elseif cmd=="ship" then
  ship(assert(arg,"fob ship <label>"))
elseif cmd=="attendant" then runBay()
elseif cmd=="worker" then runWorker()
else print("fob install worker|attendant / test ID / worker / attendant") end
