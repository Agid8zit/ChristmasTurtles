-- ChristmasTurtles scout 0.12. Vertical shaft or level line.
-- The same program runs on the base computer and the mining turtle.
local cmd,arg,extra,offset=...
local protocol="ChristmasTurtles.scout.1"
local modem="computercraft:wired_modem_full"
local cable="computercraft:cable"
local chest="minecraft:chest"
local battery="create_connected:kinetic_battery"
local function isCell(id)
  return id==battery or id=="create_connected:charged_kinetic_battery"
end
local kitName="minecraft:chest_15"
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
-- Mining #6. Only the remote left bypass has known launch geometry.
local dirs={north={0,-1},east={1,0},south={0,1},west={-1,0}}
local function project(d,y)
  local f=dirs[d.face]
  local dx,dz=f[1],f[2]
  -- One forward, then one right. At depth the rig extends to the right
  -- of the original launch facing. Its chest is behind that launch vector.
  local x,z=d.x+dx-dz,d.z+dz+dx
  return {x=x,y=y,z=z,face=d.face,chunkX=math.floor(x/16),chunkZ=math.floor(z/16),
    attendantY=y+1,parkX=x-dz,parkZ=z+dx,chestX=x-dx,chestZ=z-dz}
end
local paths={"/ct-fobs-a","/ct-fobs-b"}
local function readRegistry()
  local best,found
  for _,path in ipairs(paths) do
    if fs.exists(path) then
      found=true
      local f=assert(fs.open(path,"r"))
      local data=textutils.unserialize(f.readAll())
      f.close()
      if type(data)=="table" and type(data.seq)=="number" and type(data.sites)=="table"
          and (not best or data.seq>best.seq) then best=data end
    end
  end
  assert(best or not found,"Check /ct-fobs-a and /ct-fobs-b")
  return best or {seq=0,sites={}}
end
local function writeRegistry(db)
  db.seq=db.seq+1
  local file=assert(fs.open(paths[1+db.seq%2],"w"))
  file.write(textutils.serialize(db))
  file.close()
end
local function siteName(i) return ("FOB-%02d"):format(i) end
local function coords(r) return r.x.." "..r.y.." "..r.z end
local function storeSite(db,row)
  local index=#db.sites+1
  for i,r in ipairs(db.sites) do
    if r.x==row.x and r.y==row.y and r.z==row.z then
      index=i
      row.measured=row.measured or r.measured
      if not row.ticket then
        row.chest=row.chest or r.chest
        row.attendant=row.attendant or r.attendant
      end
      break
    end
  end
  row.name=siteName(index)
  db.sites[index]=row
  db.last=index
  writeRegistry(db)
  print(row.name.." modem "..coords(row))
  return row
end
-- Reachability is sampled independently of the saved deployment record.
local function probe(r)
  local box,unit,alias="unknown","unknown",nil
  if r.chest then box=peripheral.isPresent(r.chest) and "seen" or "missing" end
  if r.attendant then
    unit="missing"
    for _,name in ipairs(peripheral.getNames()) do
      if peripheral.hasType(name,"turtle") then
        local ok,id=pcall(peripheral.call,name,"getID")
        if ok and id==r.attendant then
          alias=name
          local valid,on=pcall(peripheral.call,name,"isOn")
          unit=valid and (on and "on" or "off") or "seen"
          break
        end
      end
    end
  end
  return box,unit,alias
end
local function showSite(r)
  print(r.name.." / "..(r.measured and "Surveyed" or "Calculated"))
  print("Modem     "..coords(r))
  print("Attendant "..r.x.." "..r.attendantY.." "..r.z)
  print("Chest     "..r.chestX.." "..r.y.." "..r.chestZ)
  print("Scout bay "..r.parkX.." "..r.y.." "..r.parkZ)
  print("Chunk "..r.chunkX.." "..r.chunkZ)
  local x,z=r.chunkX*16,r.chunkZ*16
  print("X "..x.." to "..(x+15))
  print("Z "..z.." to "..(z+15))
  local box,unit,alias=probe(r)
  print((r.chest or "Chest").." "..box)
  print("Attendant #"..(r.attendant or "?").." "..unit.." "..(alias or ""))
end
local function integer(value)
  local n=tonumber(value)
  assert(n and n%1==0,"Use whole coordinates and IDs")
  return n
end
local function bindSite(row,box,id)
  if box and box~="-" then
    local num=box:match("^minecraft:chest_(%d+)$") or box:match("^(%d+)$")
    assert(num and tonumber(num)~=15,"Use the forward chest number")
    row.chest="minecraft:chest_"..num
  end
  if id and id~="-" then
    row.attendant=integer(id)
    assert(row.attendant>0 and row.attendant~=1 and row.attendant~=6,"Check attendant ID")
  end
end
local function registryCommand(action,a,b,c,face,box,id)
  assert(os.getComputerID()==6,"Run on Mining #6")
  local db=readRegistry()
  if action=="register" then
    local f=assert(dirs[face],"scout register <modem X Y Z> <launch facing> [chest] [attendant ID]")
    local origin={x=integer(a)-f[1]+f[2],z=integer(c)-f[2]-f[1],face=face}
    local row=project(origin,integer(b))
    row.measured=true
    bindSite(row,box,id)
    db.origin=db.origin or origin
    showSite(storeSite(db,row))
  elseif action=="origin" then
    assert(dirs[c],"scout origin <launch X> <launch Z> <facing>")
    db.origin={x=integer(a),z=integer(b),face=c}
    writeRegistry(db)
  elseif action=="bind" then
    local row=assert(db.sites[integer(a)],"Unknown FOB number")
    bindSite(row,b,c)
    writeRegistry(db)
    showSite(row)
  elseif a then showSite(assert(db.sites[integer(a)],"Unknown FOB number"))
  else
    if #db.sites==0 then print("No saved FOBs") end
    for _,r in ipairs(db.sites) do print(r.name.." "..coords(r).." #"..(r.attendant or "?")) end
  end
  if db.origin then print("Launch "..db.origin.x.." 77 "..db.origin.z.." "..db.origin.face) end
end
if cmd=="register" or cmd=="origin" or cmd=="bind" or cmd=="fobs" then
  return registryCommand(...)
end
-- Controller #6 keeps the last confirmed phase while Scout leaves the wire.
-- Rednet identifies a running Scout. A packed turtle cannot answer.
local function scoutLabel()
  if not os.getComputerLabel then return end
  local label=os.getComputerLabel()
  if not label or label=="" then
    label="Scout-"..os.getComputerID()
    os.setComputerLabel(label)
  end
  return label
end
local function survey(scouts)
  local names=peripheral.getNames()
  local wire,packed,labels={},{},{}
  for id,r in pairs(scouts) do
    if r.label then
      local ids=labels[r.label] or {}
      labels[r.label]=ids
      ids[#ids+1]=id
    end
  end
  for _,n in ipairs(names) do
    if peripheral.hasType(n,"turtle") then
      local ok,id=pcall(peripheral.call,n,"getID")
      if ok and scouts[id] then wire[id]=true end
    end
  end
  local function mark(id,n,slot,ambiguous)
    if scouts[id] then
      if ambiguous or packed[id] then packed[id]={status="Ambiguous"}
      else packed[id]={status="Stored",location=n.." slot "..slot} end
    end
  end
  local missing=false
  for id in pairs(scouts) do
    if not wire[id] then missing=true; break end
  end
  if missing then
    for _,n in ipairs(names) do
      if (n:find("chest") or n:find("barrel")) and peripheral.hasType(n,"inventory") then
        local ok,items=pcall(peripheral.call,n,"list")
        if ok and type(items)=="table" then
          for slot,v in pairs(items) do
            if worker(v.name) then
              local valid,item=pcall(peripheral.call,n,"getItemDetail",slot)
              if valid and item and worker(item.name) then
                local uid=tonumber(item.computerID or item.computerId)
                local ids=labels[item.displayName]
                if uid then mark(uid,n,slot,item.count~=1)
                elseif ids then
                  for _,k in ipairs(ids) do mark(k,n,slot,#ids>1 or item.count~=1) end
                end
              end
            end
          end
        end
      end
    end
  end
  return wire,packed
end
-- One worker in transit per controller. Persist each change before sending.
local function dispatch(db,clock,scouts,remember,refresh,getState)
  local bays,workers={},{}
  local pendingAuto
  local function recent(stamp) return stamp and clock()-stamp<11000 end
  local function report(text)
    print(text)
    rednet.send(0,{kind="fleet",detail=text},protocol)
  end
  local function stage(op,phase)
    op.phase=phase
    db.operation=op
    db.report=op.site.." #"..op.worker.." "..phase
    writeRegistry(db)
    report(db.report)
  end
  local function finish(op,text)
    db.operation=nil
    db.report=op.site.." #"..op.worker.." "..text
    writeRegistry(db)
    report(db.report)
  end
  local function available(r)
    local b=bays[r.attendant]
    return b and recent(b.time) and r.chest and peripheral.isPresent(r.chest)
  end
  local function nearest(x,y,z)
    assert(type(x)=="number" and type(y)=="number" and type(z)=="number" and
      x%1==0 and y%1==0 and z%1==0 and y>=-64 and y<=319,"Need whole XYZ")
    local best,dist
    for _,r in ipairs(db.sites) do
      if available(r) then
        local d=math.abs(x-r.parkX)+math.abs(z-r.parkZ)+math.abs(y-r.y)
        if not dist or d<dist then best,dist=r,d end
      end
    end
    assert(best,"No staffed FOB online")
    return best,dist
  end
  local function locate(m)
    if m.x then return nearest(m.x,m.y,m.z) end
    local r=assert(db.sites[m.index],"Unknown FOB")
    assert(available(r),"Start attendant on #"..(r.attendant or "?"))
    return r,0
  end
  local function route(op,r)
    local f=dirs[r.face]
    local x,z=op.x-r.parkX,op.z-r.parkZ
    local a,b=-f[1]*x-f[2]*z,-f[2]*x+f[1]*z
    op.rx,op.ry,op.rz=a,op.y-r.y,b
    op.face=({north="east",east="south",south="west",west="north"})[r.face]
    local function line(n,pos,neg) return string.rep(n<0 and neg or pos,math.abs(n)) end
    local lateral=a
    if b<0 and a>=0 and a<=1 then lateral=-2 end
    op.route=line(lateral,"1","3")..line(b,"0","2")..line(a-lateral,"1","3")..line(op.ry,"4","5")
    assert(#op.route<=192,"Access exceeds 192 steps")
    local u,v=0,0
    for i=1,#op.route do
      local d=op.route:sub(i,i)
      u=u+(d=="1" and 1 or d=="3" and -1 or 0)
      v=v+(d=="0" and 1 or d=="2" and -1 or 0)
      assert(not (u==0 and (v==-1 or v==-2) or u==1 and v==-1),"Route crosses FOB")
    end
  end
  local function bayOrder(op,action)
    stage(op,action)
    rednet.send(op.attendant,{kind="bayOrder",action=action,worker=op.worker,
      ticket=op.ticket,label=op.label},protocol)
  end
  local function startWorker(op)
    stage(op,op.job and "Starting" or "Unloading")
    op.kind="workOrder"
    rednet.send(op.worker,op,protocol)
  end
  local function begin(m)
    local state=getState()
    if m.action=="fleet" then return report(db.report or "No operation") end
    if m.action=="clear" then
      assert(db.operation and m.worker==db.operation.worker,"Check active worker ID")
      return finish(db.operation,"manually cleared")
    end
    local r,dist=locate(m)
    if m.action=="nearest" then
      return report(r.name.." bay "..r.parkX.." "..r.y.." "..r.parkZ.." / "..dist.." steps direct")
    end
    assert(not db.operation and not state.busy,"Controller busy")
    if pendingAuto and pendingAuto.worker==m.worker then pendingAuto=nil end
    local id=m.worker
    local unit=assert(scouts[id],"Register worker first")
    assert(unit.label and unit.label~="","Missing label")
    assert(id~=r.attendant,"Cannot deploy attendant")
    local op={ticket=clock(),attendant=r.attendant,site=r.name,worker=id,label=unit.label,
      x=m.x or r.parkX,y=m.x and m.y or r.y,z=m.z or r.parkZ}
    if m.action=="mine" then
      assert(dist<=192,"Choose closer FOB")
      local jobs={stairs=true,tunnel=true,room=true,layer=true,probe=true,corners=true,
        spokes=true,quarry=true,mine=true,resume=true,raise=true}
      assert(type(m.job)=="table" and jobs[m.job[1]],"Unknown mining operation")
      for i=2,#m.job do assert(tonumber(m.job[i]),"Use numeric arguments") end
      local arity={stairs={1,1},raise={0,1},tunnel={3,3},mine={3,3},layer={2,2},
        room={2,2},spokes={2,3},probe={2,2},corners={2,2},quarry={3,3},resume={0,0}}
      local bounds=arity[m.job[1]]
      assert(#m.job-1>=bounds[1] and #m.job-1<=bounds[2],"Check Miner arguments")
      op.job=m.job
      route(op,r)
    end
    if recent(workers[id]) and unit.site==r.name then
      return bayOrder(op,"verify")
    end
    assert(op.job,"Run fob worker in the named bay")
    assert(bays[r.attendant].calibrated,"Recover a worker here first to align attendant")
    refresh()
    local stored
    for _,row in ipairs(state.scouts) do
      if row.id==id and row.status=="Stored" and row.location:sub(1,#kitName+1)==kitName.." " then stored=true end
    end
    assert(stored,"Need worker in chest 15 or active in this bay")
    bayOrder(op,"deploy")
  end
  -- Only recover a confirmed empty worker. Never reissue its mining order.
  local afterRestart=db and db.operation and db.operation.ticket
  local readyAt={}
  local function rejoin()
    local op=db.operation
    if not op then return end
    local recovering=op.phase=="recover" and afterRestart==op.ticket
    if not recovering and op.phase~="Mining" and op.phase~="Starting" and op.phase~="Unloading" then return end
    local row=scouts[op.worker]
    local bay=bays[op.attendant]
    if not row or row.site~=op.site or row.label~=op.label or not bay or not recent(bay.time) then return end
    local proof=readyAt[op.worker]
    if not proof or proof.ticket~=op.ticket or not recent(proof.at) then return end
    for _,r in ipairs(db.sites) do
      if r.name==op.site and r.attendant==op.attendant and available(r) then
        -- A new pickup needs a fresh ID check and empty-inventory reply.
        afterRestart=nil
        readyAt[op.worker]=nil
        local nextTicket=math.max(clock(),op.ticket+1)
        bayOrder({ticket=nextTicket,site=op.site,attendant=op.attendant,
          worker=op.worker,label=op.label},"verify")
        return
      end
    end
  end
  local function handle(from,m)
    if from==0 and ({mine=true,recall=true,nearest=true,fleet=true,clear=true})[m.action] then
      local ok,err=pcall(begin,m)
      if not ok then report(tostring(err)) end
      return true
    end
    local op=db.operation
    if m.kind=="bay" then
      bays[from]={time=clock(),calibrated=m.calibrated}
      if op and op.phase=="recover" and from==op.attendant and
          m.shipped==op.ticket and m.worker==op.worker then
        workers[op.worker]=nil
        remember(op.worker,op.label,nil)
        finish(op,"Shipped to chest 15")
      end
    elseif m.kind=="worker" then
      workers[from]=clock()
      readyAt[from]=op and op.worker==from and op.ticket==m.ready and op.label==m.label
        and {ticket=m.ready,at=clock()} or nil
      local r=scouts[from]
      if not r then remember(from,m.label,nil) end
      if op and from==op.worker and m.label==op.label and op.phase=="Booting" then
        remember(from,m.label,op.site)
        startWorker(op)
      end
    elseif m.kind=="loot" and (scouts[from] or bays[from]) then
      rednet.send(4,{kind="fobLoot"},"ct.workshop.1")
    elseif op and op.ticket==m.ticket then
      if m.kind=="bayResult" and from==op.attendant then
        if not m.ok then finish(op,"Check attendant: "..tostring(m.detail))
        elseif op.phase=="verify" then startWorker(op)
        elseif op.phase=="deploy" then stage(op,"Booting")
        elseif op.phase=="recover" then
          workers[op.worker]=nil
          remember(op.worker,op.label,nil)
          finish(op,"Shipped to chest 15")
        end
      elseif m.kind=="working" and from==op.worker and op.phase=="Starting" then stage(op,"Mining")
      elseif m.kind=="workResult" and from==op.worker and
          (op.phase=="Mining" or op.phase=="Starting" or op.phase=="Unloading") then
        if not m.ok then finish(op,"Check worker: "..m.detail)
        else bayOrder(op,"recover") end
      else return false end
    else return false end
    return true
  end
  return handle,function()
    rejoin()
    if pendingAuto and clock()-pendingAuto.time>60000 then pendingAuto=nil end
    if pendingAuto and not db.operation and recent(workers[pendingAuto.worker]) then
      local r=db.sites[pendingAuto.index]
      if r and available(r) then
        local m=pendingAuto
        pendingAuto=nil
        local ok,err=pcall(begin,m)
        if not ok then report(tostring(err)) end
      end
    end
  end,function(worker) pendingAuto={action="recall",index=db.last,worker=worker,time=clock()} end
end
local function miningBridge(db)
  local clock=function() return os.epoch("utc") end
  local state={kind="mining",phase="Waiting for Scout"}
  local scouts=db and db.scouts or nil
  scouts=scouts or {[1]={}}
  if db then db.scouts=scouts end
  local heart,arrival={},{}
  local wire,packed,scanAt
  local function remember(id,label,site)
    local r=scouts[id]
    label=type(label)=="string" and label~="" and label or r and r.label
    if not r or r.label~=label or r.site~=site then
      scouts[id]={label=label,site=site}
      if db then writeRegistry(db) end
      scanAt=nil
    end
  end
  local function docked(id)
    return heart[id] and clock()-heart[id]<8500 and not (packed and packed[id])
  end
  local function refresh()
    if not scanAt or clock()-scanAt>=5000 then
      wire,packed=survey(scouts)
      scanAt=clock()
    end
    state.scouts={}
    for id,r in pairs(scouts) do
      local item=not wire[id] and packed[id]
      local status=item and item.status or db.operation and db.operation.worker==id and db.operation.phase or docked(id) and "Docked"
        or (wire[id] or arrival[id] and clock()-arrival[id]<8500) and (r.site or "On wire")
        or state.busy and state.scout==id and "On mission" or "Off wire"
      table.insert(state.scouts,{id=id,status=status,location=item and item.location or nil})
    end
    table.sort(state.scouts,function(a,b)return a.id<b.id end)
    state.online=docked(state.scout or 1) or false
  end

  local fleet,auto,schedule=dispatch(db,clock,scouts,remember,refresh,function()return state end)
  local function savedSite(r)
    state.site=r
    state.phase=r.name.." saved"
    state.chest=r.chest
    state.y=r.y
  end
  if db and db.last then savedSite(db.sites[db.last]) end
  local sampleAt
  local function publish()
    state.fleet=db and db.report
    if state.site and not state.busy and (not sampleAt or clock()-sampleAt>=5000) then
      local r=state.site
      local box,unit=probe(r)
      state.phase=r.name..(box=="seen" and unit=="on" and " online" or " saved")
      state.detail=coords(r).." / chest "..box.." / #"..(r.attendant or "?").." "..unit
      sampleAt=clock()
    end
    refresh()
    if state.phase=="Scout docked" and not state.online then state.phase="Waiting for Scout" end
    if state.ready and (not state.online or clock()>state.untilTime) then
      state.ready=nil
      state.phase="Check kit again"
    end
    rednet.send(0,state,protocol)
  end
  local function handle(from,m)
    if fleet(from,m) then auto();return end
    if from==0 then
      local id=m.scout or 1
      if m.action=="check" and not db.operation and not state.busy and type(m.ticket)=="number"
          and type(m.y)=="number" and m.y%1==0 and m.y>=-63 and m.y<=74
          and docked(id) then
        sampleAt=nil
        state={kind="mining",phase="Checking kit",scout=id,ticket=m.ticket,y=m.y}
        rednet.send(id,{action="check",ticket=m.ticket,y=m.y},protocol)
      elseif m.action=="launch" and not db.operation and state.ready and state.ticket==m.ticket
          and state.y==m.y and clock()<=state.untilTime and state.scout==id and docked(id) then
        state.ready=nil
        state.busy=true
        state.phase="Launch sent"
        state.detail="Waiting for #"..id
        rednet.send(id,{action="launch",ticket=m.ticket,y=m.y},protocol)
      end
      publish()
    elseif type(from)=="number" and from~=6 then
      if m.kind=="checkin" or (m.kind=="complete" and not state.ticket) then
        local r=db and db.sites[m.site]
        if m.site and not r then
          rednet.send(from,{kind="receipt",error="Unknown FOB number"},protocol)
          return
        end
        if not r and db and m.attendant then
          for _,v in ipairs(db.sites) do
            if v.attendant==m.attendant then r=v end
          end
        end
        heart[from],arrival[from],scanAt=nil,clock(),nil
        remember(from,m.label,r and r.name)
        rednet.send(from,{kind="receipt",site=r and r.name},protocol)
      elseif m.kind=="dock" then
        remember(from,m.label,nil)
        heart[from]=clock()
        arrival[from]=nil
        if not state.ticket and not state.site then state.phase="Scout docked" end
        if state.phase=="Checking kit" and clock()-state.ticket>12000 then
          state.phase="Retry kit check"
        end
      elseif from==state.scout and m.ticket and m.ticket==state.ticket then
        if m.kind=="checked" and state.phase=="Checking kit" then
          heart[from]=clock()
          state.ready=m.ok==true
          state.untilTime=clock()+60000
          state.phase=state.ready and "Kit ready" or "Kit blocked"
          state.detail=m.detail
          if state.ready and db and db.origin then
            state.detail="Modem "..coords(project(db.origin,state.y)).." / "..state.detail
          end
        elseif state.busy then
          if m.kind=="depart" then
            heart[from]=nil
            state.phase="Scout dispatched"
            state.detail="Off wire until FOB links"
          elseif m.kind=="stop" then
            state.phase="Check Scout"
            state.detail=m.detail
            state.busy=m.active
          elseif m.kind=="complete" and state.chest then
            if state.site then
              state.site.attendant=m.attendant
              schedule(from)
            end
            arrival[from],scanAt=clock(),nil
            remember(from,m.label,state.site and state.site.name)
            state.phase="FOB online"
            state.finished=true
            state.detail="Attendant #"..tostring(m.attendant).." on"
            if state.site then
              state.detail=state.site.name.." "..coords(state.site).." / "..state.detail
            end
            state.busy=false
          end
        end
      else return end
      publish()
    end
  end
  local function linked(name)
    if state.busy then
      state.chest=name
      if db and db.origin then
        local row=project(db.origin,state.y)
        row.ticket,row.chest=state.ticket,name
        state.site=storeSite(db,row)
      end
      state.phase="FOB linked"
      state.detail="Awaiting attendant"
      publish()
    end
  end
  return handle,linked,function(id) return not state.busy or state.scout==id end
end
-- Only wake IDs recorded at this controller, once per startup.
local function wakeCrew(db)
  if not db then return function()end end
  local wanted={}
  for _,r in ipairs(db.sites) do
    if r.attendant then wanted[r.attendant]=true end
  end
  if db.operation then wanted[db.operation.worker]=true end
  local start,prev
  return function()
    if not next(wanted) then return end
    local now=os.epoch("utc")
    start=start or now
    if now-start>60000 or prev and now-prev<3000 then return end
    prev=now
    for _,n in ipairs(peripheral.getNames()) do
      if peripheral.hasType(n,"turtle") then
        local ok,id=pcall(peripheral.call,n,"getID")
        if ok and wanted[id] then
          local valid,on=pcall(peripheral.call,n,"isOn")
          if valid and (on or pcall(peripheral.call,n,"turnOn")) then
            if not on then print("Waking #"..id) end
            wanted[id]=nil
          end
        end
      end
    end
  end
end
local function base()
  local kit=(arg=="15" or arg==kitName) and not extra
  if kit then arg,extra=kitName,kitName end
  local retry=arg=="retry"
  local named=arg and arg:match("^minecraft:chest_%d+$")
  if named then
    assert(extra and extra:match("^minecraft:chest_%d+$") and (kit or extra~=arg),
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
    if not kit then
      local item=singleStack(box.list())
      assert(item and worker(item.name),"Launch chest needs one stack of blank turtles")
    end
    for _,n in ipairs(names) do known[n]=true end
    print(kit and "FOB kit" or "Battery chest",extra)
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
  if kit and os.getComputerID and os.getComputerID()==6 then print("Central #0 > Mining #6 > Scouts") end
  local remote,src,armed=nil,nil,retry
  local db
  if kit and os.getComputerID()==6 then
    db=readRegistry()
    if db.operation then print("Saved operation",db.report) end
    if db.last then print("Saved",db.sites[db.last].name,coords(db.sites[db.last])) end
    if not db.origin then print("Set scout origin to save FOBs") end
  end
  local wake=wakeCrew(db)
  local handle,linked,allowed=miningBridge(db)
  local scout,confirmed
  while not remote do
    wake()
    local from,msg=rednet.receive(protocol,0.5)
    if kit and type(msg)=="table" and os.getComputerID()==6 then
      handle(from,msg)
    elseif msg=="ready?" and allowed(from) and not retry and (not scout or scout==from) then
      scout,armed=from,true
      rednet.send(from,named and {bank=extra,kit=kit} or "ready",protocol)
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
        if kit then print("Verified FOB",found,"Scout",scout); linked(found) end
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
    if not kit and armed and n and hub.isPresentRemote(home) then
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
local function liquid(b)
  return b.name=="minecraft:water" or b.name=="minecraft:lava" or b.name=="minecraft:bubble_column"
end
local function clear(down,shaftStep)
  -- Only count digging into our own descent column. A failed move may
  -- be retried after its destination has already been cleared.
  if shaftStep and job.nextFloor==nil then job.nextFloor=false end
  local inspect=down and t.inspectDown or t.inspect
  local dig=down and t.digDown or t.dig
  for _=1,64 do
    local ok,b=inspect()
    if not ok or (job.shaft and liquid(b)) then return end
    assert(terrain[b.name] and not (b.state and b.state.waterlogged),
      (down and "Below: " or "Ahead: ")..b.name.." protected. Clear manually, then scout resume")
    -- Leave the equipment, dirt marker and worker slot alone.
    local slot
    if job.shaft then
      local id=drops[b.name] or b.name
      local k=id=="minecraft:cobblestone" and 3 or id==marker and 8
      local v=k and t.getItemDetail(k)
      if v and v.name==id and v.count<64 then slot=k end
    end
    for k=9,(job.spare and 13 or 15) do
      local item=t.getItemDetail(k)
      if not item then slot=slot or k
      elseif item.name==(drops[b.name] or b.name) and item.count<64 then slot=k;break end
    end
    assert(slot,"Empty cargo slots 9-"..(job.spare and 13 or 15)..", then scout resume")
    t.select(slot)
    local dug,why=dig()
    assert(dug,why or "Dig failed")
    if shaftStep and not job.nextFloor then
      job.nextFloor=true
      save()
    end
    if not down then sleep(0.4) end
  end
  error("Unstable column. Check before scout resume")
end
local cobble="minecraft:cobblestone"
local function filler(name)
  return name==cobble or name=="minecraft:cobbled_deepslate"
end
local charcoal="minecraft:charcoal"
local function kitPort(side)
  local hub=assert(peripheral.wrap(side),"Missing modem")
  local me=assert(hub.getNameLocal(),"Enable launch modem sharing")
  assert(hub.isPresentRemote(kitName),"Connect "..kitName)
  return assert(peripheral.wrap(kitName)),me
end
local function attendantSlots(inv,stock)
  local all,marked={},{}
  for k,v in pairs(stock) do
    if worker(v.name) then
      for i=1,v.count do all[#all+1]=k end
      if inv.getItemDetail then
        local detail=inv.getItemDetail(k)
        local label=detail and detail.displayName or ""
        if label:match("^FOB%-A%-%d+$") and v.count==1 then marked[#marked+1]=k end
        if label:match("^Scout%-%d+$") and #all==1 then all[1]=false end
      end
    end
  end
  if #marked>0 then return marked end
  if #all==1 and not all[1] then return {} end
  return all
end
local function prepareKit(side,n,needed,preview)
  local inv,me=kitPort(side)
  local stock=inv.list()
  local ok,issues=true,{}
  local function problem(msg)
    issues[#issues+1]=msg
    print(msg)
    ok=false
  end
  local moves,missing={},{}
  local function need(slot,id,count,optional)
    local left=count
    for k,v in pairs(stock) do
      if v.count>0 and v.name==id and left>0 then
        local qty=math.min(left,v.count)
        moves[#moves+1]={from=k,to=slot,id=id,n=qty,hash=v.nbt}
        v.count=v.count-qty
        left=left-qty
      end
    end
    if left>0 and not optional then missing[id]=(missing[id] or 0)+left end
    return left
  end
  local function total(id)
    local count=0
    for _,v in pairs(stock) do if v.name==id then count=count+v.count end end
    return count
  end
  local attendants=#attendantSlots(inv,stock)
  if attendants~=1 then problem("Need one attendant, found "..attendants) end
  for i=1,16 do
    if t.getItemDetail(i) then problem("Empty Scout before loading");break end
  end
  need(1,"create:deployer",1)
  for _,slot in ipairs({2,15}) do
    if need(slot,"create_connected:charged_kinetic_battery",1,true)>0 then need(slot,battery,1) end
  end
  need(4,"minecraft:redstone_torch",1)
  need(6,modem,1)
  need(7,chest,1)
  local nextSlot=9
  local function pack(first,id,count)
    while count>0 do
      local slot=first or nextSlot
      if not first then nextSlot=nextSlot+1 end
      if slot>13 then problem("Kit exceeds cargo space");return end
      local qty=math.min(count,64)
      need(slot,id,qty)
      count=count-qty
      first=nil
    end
  end
  print("Wire",total(cable),"need",n)
  pack(5,cable,n)
  local deep="minecraft:cobbled_deepslate"
  local stone=math.min(n-1,math.max(1,total(cobble)))
  print("Cover + rig",total(cobble)+total(deep),"need",n-1)
  pack(3,cobble,stone)
  pack(nil,deep,n-1-stone)
  if nextSlot>13 then problem("Leave cargo space for digging") end
  -- Top off a partial cover stack without taking the last cargo slots.
  local allowance=16
  for _,id in ipairs({cobble,deep}) do
    local planned=id==cobble and stone or n-1-stone
    local spare=math.min(allowance,total(id),(-planned)%64)
    if spare>0 then
      local slot
      for _,m in ipairs(moves) do if m.id==id then slot=m.to end end
      if slot then need(slot,id,spare);allowance=allowance-spare end
    end
  end
  if allowance>0 and nextSlot<=11 then
    for _,id in ipairs({cobble,deep}) do
      local spare=math.min(total(id),allowance)
      if spare>0 then need(nextSlot,id,spare);allowance=allowance-spare;break end
    end
  end
  print("Extra seal blocks",16-allowance)
  local fuel=t.getFuelLevel()
  if fuel~="unlimited" and fuel<needed then
    local qty=math.ceil((needed-fuel)/80)
    print("Refuel",qty,"charcoal")
    need(8,charcoal,qty)
  end
  for id,count in pairs(missing) do
    problem("Short "..count.." "..(id==deep and "cobble or cobbled deepslate" or id))
  end
  if not ok then print("Blocked. Nothing moved.");return false,table.concat(issues," / ") end
  if preview then print("Kit ready. Nothing moved.");return true,n.." cable / "..(n-1).." stone / "..needed.." fuel" end
  for _,move in ipairs(moves) do
    local v=inv.list()[move.from]
    assert(v and v.name==move.id and v.nbt==move.hash and v.count>=move.n,"Kit changed")
    assert(inv.pushItems(me,move.from,move.n,move.to)==move.n,"Kit transfer blocked")
    local item=t.getItemDetail(move.to)
    assert(item and item.name==move.id,"Check loaded kit")
  end
  if t.getItemDetail(8) then
    t.select(8)
    assert(t.refuel() and t.getFuelLevel()>=needed,"Check Scout fuel")
  end
  return true
end
local function returnKit()
  local inv,me=kitPort("front")
  for i=1,15 do
    local v=t.getItemDetail(i)
    if v and (isCell(v.name) or v.name=="create:deployer" or v.name=="minecraft:redstone_torch"
      or v.name==cable or filler(v.name)) then
      assert(inv.pullItems(me,i,v.count)==v.count,"Clear kit chest, then scout finish")
    end
  end
  local held=t.getItemDetail(16)
  if not held then
    local candidates=attendantSlots(inv,inv.list())
    assert(#candidates==1,"Need one labelled FOB-A-<ID> attendant")
    local src=candidates[1]
    assert(inv.pushItems(me,src,1,16)==1,"Attendant transfer blocked")
    held=t.getItemDetail(16)
  end
  assert(held and worker(held.name) and held.count==1,"Check slot 16")
  print("Kit returned. Attendant aboard.")
end
local function supplies(kind)
  local count,slot=0,nil
  local function add(i,keep)
    local item=t.getItemDetail(i)
    if item and item.count>keep and ((kind==cable and item.name==cable) or
      (kind==cobble and filler(item.name))) then
      count=count+item.count-keep
      slot=slot or i
    end
  end
  for i=9,13 do add(i,0) end
  if kind==cable then add(5,0) else add(3,1) end
  return count,slot
end
-- Seal only exposed faces. Never use the rig's last cobble or future caps.
local function patch(face,reserve)
  local inspect=t["inspect"..face]
  local ok,b=inspect()
  if not ok or not liquid(b) then return end
  local count,slot=supplies(cobble)
  assert(slot and count>reserve,"Need extra cobble for "..b.name.." leak. Add in 9-13, scout resume")
  local id=t.getItemDetail(slot).name
  t.select(slot)
  for _=1,3 do
    t["place"..face]()
    local filled,block=inspect()
    if filled and filler(block.name) then
      print("Sealed",b.name)
      return id
    end
    if filled and not liquid(block) then break end
    sleep(0.1)
  end
  error("Could not seal "..b.name.." "..face..". Check before resume",0)
end
-- Displace liquid before placing a chest or modem. Remove only
-- our temporary plug, immediately before the equipment takes its place.
local function drySlot(face)
  local id=patch(face,0)
  if id then
    local ok,b=t["inspect"..face]()
    assert(ok and b.name==id and t["dig"..face](),"Check temporary fluid plug")
  end
end
local function cap()
  -- No column through a room or flooded opening. Older checkpoints
  -- lack this field, so keep their original cap for an unknown cell.
  if job.aboveFloor==false then return end
  local ok,b=t.inspectUp()
  if ok and not liquid(b) then
    assert(filler(b.name),"Blocked shaft cap: "..b.name)
    return
  end
  local _,slot=supplies(cobble)
  assert(slot,"Need cobble to close shaft")
  t.select(slot)
  assert(t.placeUp(),"Failed to close shaft")
  ok,b=t.inspectUp()
  assert(ok and filler(b.name),"Check shaft cover")
end
local function wire()
  local ok,b=t.inspect()
  if not (ok and b.name==cable) then
    local _,slot=supplies(cable)
    assert(slot,"Need more cable")
    clear(false)
    -- Use the cable itself on this face, including in water.
    t.select(slot)
    if not t.place() then
      local wet,fluid=t.inspect()
      assert(wet and liquid(fluid),"Cannot place vertical cable")
      drySlot("")
      t.select(slot)
      assert(t.place(),"Cannot place vertical cable after clearing fluid")
    end
    ok,b=t.inspect()
  end
  assert(ok and b.name==cable and b.state.cable==true and b.state.modem=="none",
    "Check vertical cable")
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
  if job.shaft then drySlot("Down") end
  job.placing=job.i;save()
  t.select(slot)
  assert(t.placeDown())
  assert(below(id),"Placement failed: "..id)
  local _,placed=t.inspectDown()
  assert(not (placed.state and placed.state.waterlogged),"Waterlogged "..id)
end
local function boot()
  local ok,b=t.inspect()
  assert(ok and worker(b.name),"Face the deployed turtle")
  for _=1,20 do
    local p=peripheral.wrap("front")
    if p and p.turnOn and p.getID then
      p.turnOn()
      sleep(0.5)
      if p.isOn() then
        local id=p.getID()
        print("Worker running. ID",id)
        if job and job.kit then job.attendant=id end
        return
      end
    end
    sleep(0.15)
  end
  error("Worker placed. Check power, then scout boot")
end
local function receive()
  if not job.remote then assert(below(chest),"Stand above the forward chest") end
  local present,b=t.inspect()
  if present and worker(b.name) then return boot() end
  assert(not present,"Clear worker position above modem")
  local inv=not job.remote and assert(peripheral.wrap("bottom"),"Chest unavailable")
  local function held()
    local item=t.getItemDetail(16)
    if item then assert(worker(item.name),"Empty slot 16 before receiving") end
    return item
  end
  if job.kit then assert(held(),"Missing attendant in slot 16") end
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
    if job.kit then
      returnKit()
      if not job.remote and job.base==6 then
        rednet.send(6,{kind="checkin",label=scoutLabel()},protocol)
      end
    else cells("front",job.bank,false) end
  end
end
-- Trace the rig footprint first so the seal pass skips every internal face.
-- Each turn and move remains a normal checkpoint, including lower inspections.
local function protectedRoom(path)
  local dx,dz={0,1,0,-1},{1,0,-1,0}
  local function key(x,z) return x..","..z end
  local function trace(visit)
    local x,z,d=0,0,1
    for op in path:gmatch(".") do
      if op=="R" then d=d%4+1
      elseif op=="L" then d=(d+2)%4+1
      elseif op=="F" then x,z=x+dx[d],z+dz[d] end
      visit(op,x,z,d)
    end
  end
  local inside,checked={},{}
  trace(function(_,x,z) inside[key(x,z)]=true end)
  local out=""
  trace(function(op,x,z,d)
    local pos=key(x,z)
    if (op=="X" or op=="H" or op=="M") and not checked[pos] then
      checked[pos]=true
      local walls=""
      for i=1,4 do
        if not inside[key(x+dx[d],z+dz[d])] then walls=walls.."V" end
        walls=walls.."R"
        d=d%4+1
      end
      if not walls:find("V") then walls="" end
      out=out.."T"..walls
      if op=="X" then
        out=out.."DJ"..walls.."U"
        return
      end
    end
    out=out..op
  end)
  return out
end
-- Each token is one checkpoint. F advances at scout height, X clears
-- the block underneath. The last loop opens the actual rig footprint.
local function plan(n)
  local line=("FC"):rep(n-1)
  local dock="FMRFHRRFR"
  local center="FXFXFXRRFR"
  local sides="FXFXLFXLFXRFX"
  local gap="RRFRFXDR"
  if job and job.shaft then
    -- P wires the wall below the launch modem. B closes the previous
    -- turtle cell. Leave the last two cells for the modem and worker.
    local launch=job.shaft.turn.."A"..job.shaft.approach.."A"
    if job.shaft.turn=="R" and job.shaft.approach=="LSRFR" then
      launch="SRFRA" -- modem already on right, omit two cancelling turns
    end
    local drop="DP"..("DBP"):rep(n-2).."DPURR"
    local room=dock:sub(2)..center..sides..gap
    if job.seal then
      drop=drop:gsub("P","RVRVRVRP",n-2)
      room=protectedRoom(room)
    end
    return launch..drop..room..(job.remote and "GUWD" or "GUFLFRRW")
  end
  return line..dock..center..sides..gap.."GUFLFRRW"
end
local motion={S=t.forward,F=t.forward,R=t.turnRight,L=t.turnLeft,U=t.up,D=t.down}
local function advance()
  if job.pending=="D" and job.shaft then
    -- B follows the descent. It covers the cell we just LEFT.
    job.aboveFloor=job.currentFloor
    job.currentFloor=job.nextFloor
    job.nextFloor=nil
  end
  job.i=job.i+1
  job.pending=nil
  job.placing=nil
  save()
end
local function execute()
  assert(job and not job.done,"No active build")
  local route=plan(job.n)
  -- Upgrade an earlier descent only before entering the rig footprint.
  if job.shaft and not job.seal and not job.pending and job.i<=route:find("M") then
    local _,wiredCount=route:sub(1,job.i-1):gsub("P","")
    local fuel=t.getFuelLevel()
    if fuel=="unlimited" or fuel>=job.n-wiredCount+68 then
      job.i=job.i+7*math.min(wiredCount,job.n-2)
      job.seal=true
      route=plan(job.n)
      save()
    end
  end
  while job.i<=#route do
    local op=route:sub(job.i,job.i)
    if job.pending then
      error(job.pending=="G" and "Restore gap pose, then scout finish" or
        "Uncertain "..job.pending..". See scout status; scout recover before|after")
    end
    if motion[op] or op=="G" then
      if op=="S" then assert(not t.inspect(),"Clear surface path, then scout resume") end
      if op=="F" then clear(false) end
      if op=="D" then
        if route:sub(job.i+1,job.i+1)=="B" and job.currentFloor~=false then
          assert(supplies(cobble)>0,"Need cover before descending")
        end
        clear(true,job.shaft and job.i<route:find("M"))
      end
      job.pending=op;save()
      if op=="G" then rig()
      else
        local ok,why=motion[op]()
        if not ok then
          job.pending=nil;save()
          error((why or "Move failed")..". Fix and scout resume")
        end
      end
    elseif op=="A" then
      local ok,b=t.inspect()
      assert(ok and b.name==modem and b.state.peripheral,"Face the active full launch modem")
    elseif op=="P" then
      wire()
      local _,depth=route:sub(1,job.i):gsub("P","")
      print("Cable Y",job.shaft.from-depth)
    elseif op=="V" or op=="T" or op=="J" then
      local _,caps=route:sub(job.i):gsub("B","")
      if caps>0 and job.currentFloor==false then caps=caps-1 end
      patch(op=="V" and "" or op=="T" and "Up" or "Down",caps)
    elseif op=="B" then cap()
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
  if job.kit and job.attendant then
    print("Attendant #"..job.attendant.." powered on")
    if job.remote then
      sleep(0.5)
      rednet.open("front")
      rednet.send(6,{kind="complete",label=scoutLabel(),ticket=job.remote,attendant=job.attendant},protocol)
      if fs.exists("/fob.lua") then shell.run("/fob.lua","worker") end
    end
  end
end
local function start(n,i,bank,baseID,spare,shaftData)
  job={seal=shaftData~=nil,remote=shaftData and shaftData.ticket,kit=bank==kitName and shaftData and shaftData.kit or nil,shaft=shaftData,bank=bank,base=baseID,spare=spare,seq=job and job.seq or 0,n=n,i=i}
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
    assert(type(msg)~="table" or not msg.kit,"Kit controller needs scout shaft")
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
local turns={front="",left="L",right="R",back="RR"}
-- Surface routes are relative to looking at the modem. S never digs.
local approaches={here="",left="LSRFR",right="RSLSL",past="LSRSSRSR",pastRight="RSLSSLSL"}
local function sideModem()
  local side
  for _,s in ipairs({"front","left","right","back"}) do
    if wired(s) then
      assert(not side,"Multiple wired modems beside Scout")
      side=s
    end
  end
  return side
end
local function shaft(target,from,preview,ticket)
  if ticket then offset="left" end
  local approach=assert(approaches[offset or "here"],"Use here, left, right, past or pastRight")
  local _,steps=approach:gsub("[SF]","")
  assert(from and target and from%1==0 and target%1==0 and from-target>=3,
    "Use scout shaft <modem Y> [start Y], at least 3 below")
  local n=from-target
  assert(n<=384,"Check Y coordinates")
  print("Shaft",offset or "here","surface moves",steps)
  print("Start Y",from,"Modem Y",target)
  print("Worker Y",target+1,"Depth",n)
  print("Cable",n,"Max caps",n-2,"+ 1 cobble")
  print("Fuel",n+68+steps,"including spare")
  local wires=supplies(cable)
  local covers=supplies(cobble)
  if cmd~="kit" then print("Loaded",wires,"wire",covers,"caps") end
  local side=sideModem()
  print("Launch modem",side or "missing")
  if offset=="left" and side then
    if side=="right" then print("Forward, right, dig forward,")
    else print("Face modem, left, forward,") end
    print(side=="right" and "right, down" or "right, dig forward, right, down")
  end
  if preview then
    if cmd=="kit" then prepareKit(assert(side,"Need side modem"),n,n+68+steps,true) end
    return
  end
  assert(not job or job.done,"Use scout resume or scout status")
  assert(shell.resolveProgram("rig"),"Install rig.lua first")
  assert(side,"Need one full wired modem beside Scout")
  assert(peripheral.call(side,"getNameLocal"),"Enable sharing on the launch modem")
  rednet.open(side)
  if ticket then rednet.send(6,"ready?",protocol) else rednet.broadcast("ready?",protocol) end
  local id,msg=rednet.receive(protocol,4)
  assert(type(msg)=="table" and type(msg.bank)=="string" and msg.bank:match("^minecraft:chest_%d+$"),
    "Run scout base 15 on the controller")
  if ticket then assert(id==6 and msg.kit and side=="right","Check Mining #6 and right modem") end
  if msg.kit then
    assert(msg.bank==kitName,"Unexpected kit chest")
    if not prepareKit(side,n,n+68+steps,false) then return end
  else
    local fuel=t.getFuelLevel()
    assert(fuel=="unlimited" or fuel>=n+68+steps,"Refuel before descending")
    requireItem(1,"create:deployer",1)
    requireItem(3,cobble,1)
    requireItem(4,"minecraft:redstone_torch",1)
    requireItem(5,cable,1)
    requireItem(6,modem,1)
    requireItem(7,chest,1)
    requireItem(8,marker,1)
    assert(wires>=n,"Add cable in slots 9-13")
    assert(covers>=n-2,"Add cobble or cobbled deepslate in 9-13")
    assert(not t.getItemDetail(14) and not t.getItemDetail(16),"Clear slots 14 and 16")
    cells(side,msg.bank,true)
  end
  print("Base",id,"Modem",side)
  if ticket then rednet.send(6,{kind="depart",ticket=ticket},protocol) end
  start(n,1,msg.bank,id,true,{ticket=ticket,kit=msg.kit,turn=turns[side],approach=approach,from=from,target=target})
end
local function serve()
  assert(not job or job.done,"Use scout status for active job")
  assert(sideModem()=="right","Face forward with the launch modem on the right")
  assert(shell.resolveProgram("rig"),"Install rig.lua first")
  rednet.open("right")
  print("Scout #"..os.getComputerID().." serving Mining #6")
  print("Y 77 / right modem / left shaft")
  local approved
  while true do
    rednet.send(6,{kind="dock",label=scoutLabel()},protocol)
    local from,m=rednet.receive(protocol,3)
    if from==6 and type(m)=="table" and type(m.ticket)=="number"
        and type(m.y)=="number" and m.y%1==0 and m.y>=-63 and m.y<=74 then
      if m.action=="check" then
        approved=nil
        local ok,ready,detail=pcall(function()
          assert(sideModem()=="right","Check right modem")
          return prepareKit("right",77-m.y,77-m.y+70,true)
        end)
        if ok and ready then approved={ticket=m.ticket,y=m.y,time=os.epoch("utc")} end
        rednet.send(6,{kind="checked",ticket=m.ticket,ok=approved~=nil,
          detail=ok and detail or tostring(ready)},protocol)
      elseif m.action=="launch" and approved and approved.ticket==m.ticket and approved.y==m.y
          and os.epoch("utc")-approved.time<=65000 then
        approved=nil
        local ok,err=pcall(shaft,m.y,77,false,m.ticket)
        if ok and job and job.remote==m.ticket and job.done then return end
        local active=job and not job.done or false
        local reason=ok and "Kit changed. Check again" or tostring(err)
        print(reason)
        rednet.send(6,{kind="stop",ticket=m.ticket,detail=reason,active=active},protocol)
        if active then return end
      end
    end
  end
end
if cmd=="checkin" then
  local site=arg and assert(tonumber(arg),"Use scout checkin [FOB number]")
  local found=false
  for _,side in ipairs({"front","back","left","right","top","bottom"}) do
    if wired(side) then rednet.open(side); found=true end
  end
  assert(found,"Need wired modem")
  local label=scoutLabel()
  for attempt=1,3 do
    rednet.send(6,{kind="checkin",label=label,site=site,attendant=job and job.done and job.attendant},protocol)
    local from,m=rednet.receive(protocol,3)
    if from==6 and type(m)=="table" and m.kind=="receipt" then
      assert(not m.error,m.error)
      print("Mining #6 received",label,m.site or "On wire")
      return
    end
  end
  error("No receipt. Check scout base 15 on #6")
end
if cmd=="serve" then return serve() end
if cmd=="shaft" or cmd=="plan" or cmd=="kit" then
  shaft(tonumber(arg),tonumber(extra or "77"),cmd~="shaft")
elseif (cmd=="load" or cmd=="return") and arg and arg:match("^minecraft:chest_%d+$") then
  assert(not job or job.done,"Finish the active build first")
  local side=wired("bottom") and "bottom" or assert(sideModem(),"Need launch modem")
  cells(side,arg,cmd=="load")
elseif cmd=="build" and not extra then build(tonumber(arg),0)
elseif cmd=="continue" then build(tonumber(arg),tonumber(extra))
elseif cmd=="resume" then execute()
elseif cmd=="status" then
  if not job or job.done then print("No active build");return end
  print("Distance",job.n,"Step",job.i,"of",#plan(job.n))
  if job.shaft then
    local prefix=plan(job.n):sub(1,job.i-1)
    local _,down=prefix:gsub("D","")
    local _,up=prefix:gsub("U","")
    print("Last Y",job.shaft.from-down+up,"Modem Y",job.shaft.target)
  elseif job.i<=job.n*2 then print("Cable row",math.floor(job.i/2)) end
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
  print("scout plan | kit | shaft <Y> [start Y] [side]")
  print("scout load | return <battery chest>") end
