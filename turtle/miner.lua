-- ChristmasTurtles miner 1.13. Local coordinates: +X right, +Y up, +Z forward.
-- Start facing the dig with an inventory behind you. No GPS or modem needed.
local cmd, p1, p2, p3, p4, p5, extra = ...
local link=type(cmd)=="table" and cmd
if link then cmd=link.action end
local trail=link and link.path.."-trail" or "/ct-trail"
local function drive()
  local path
  peripheral.find("drive",function(_,d)
    local mount=d.getMountPath()
    if mount then
      assert(not path,"Use one mounted data disk")
      path=fs.combine(mount,"ct-map.txt")
    end
    return false
  end)
  return path
end
local function canvas(screen,level)
  if screen.setTextScale then screen.setTextScale(0.5) end
  local w,h=screen.getSize()
  assert(w>=13 and h>=6,"Use a larger monitor")
  local cells={}
  local last,oreCount,oreName
  local function mark(p)
    if not level or level==p.y then
      local key=p.x..","..p.z
      if p.kind=="*" then
        oreCount=(oreCount or 0)+1
        oreName=p.name
      end
      if not cells[key] or p.kind=="*" then cells[key]=p end
    end
    if p.kind~="*" then last=p end
  end
  local function draw()
    if not last then return end
    local function color(c)
      if screen.isColor() then screen.setTextColor(c) end
    end
    local function write(x,y,str,c)
      screen.setCursorPos(x,y)
      color(c)
      screen.write(str:sub(1,w-x+1))
    end
    screen.setBackgroundColor(colors.black)
    screen.clear()
    write(1,1,("Y%d %s  ores %d"):format(last.y,level and ("slice "..level) or "all",oreCount or 0),colors.cyan)
    local rows=h-3
    local left,right,top,bottom=last.a,last.a,last.b,last.b
    if last.north then left,right,top,bottom=0,15,0,15 end
    for _,p in pairs(cells) do
      left,right=math.min(left,p.x),math.max(right,p.x)
      top,bottom=math.min(top,p.z),math.max(bottom,p.z)
    end
    local scale=math.ceil(math.max((right-left+1)/w,(bottom-top+1)/rows))
    left=left-math.floor((w*scale-right+left-1)/2)
    top=top-math.floor((rows*scale-bottom+top-1)/2)
    local function dot(x,z,g,c)
      x,z=math.floor((x-left)/scale)+1,math.floor((z-top)/scale)+2
      if x>=1 and x<=w and z>=2 and z<=h-2 then write(x,z,g,c) end
    end
    for _,g in ipairs({".","*"}) do
      for _,p in pairs(cells) do
        if p.kind==g then dot(p.x,p.z,g,g=="*" and colors.yellow or colors.lightGray) end
      end
    end
    dot(last.a,last.b,"D",colors.lime)
    if not level or level==last.y then dot(last.x,last.z,"T",colors.red) end
    write(1,h-1,"T turtle D dock * ore . path",colors.white)
    write(1,h,(last.north and "N" or "F").." up x"..scale.." "..(oreName or ""),colors.yellow)
    color(colors.white)
  end
  return mark,draw
end

local function show(screen,level,header,data)
  local a,b,north,x,y,z=header:match("^CT17 (%-?%d+) (%-?%d+) (%d) (%-?%d+) (%-?%d+) (%-?%d+)")
  assert(a,"Not a miner map")
  local mark,draw=canvas(screen,level)
  for line in data:gmatch("[^\n]+") do
    local u,v,w,name=line:match("^(%-?%d+) (%-?%d+) (%-?%d+) (.*)$")
    if u then mark({x=tonumber(u),y=tonumber(v),z=tonumber(w),kind=name=="" and "." or "*",name=name}) end
  end
  mark({a=tonumber(a),b=tonumber(b),north=north=="1",x=tonumber(x),y=tonumber(y),z=tonumber(z),kind="."})
  draw()
end
if cmd=="watch" or cmd=="display" then
  local level=tonumber(p1)
  assert(not p1 or level,"Optional argument is Y")
  local last
  local cache="/ct-last-map.txt"
  local function poll()
    local path=drive()
    if not path or not fs.exists(path) then path=cache end
    if not fs.exists(path) then return false end
    assert(fs.getSize(path)<205000,"Map too large")
    local f=assert(fs.open(path,"r"))
    local header=f.readLine()
    if header and header~=last then
      local data=f.readAll() or ""
      f.close()
      assert(data:sub(-4)=="END\n","Incomplete map")
      show(peripheral.find("monitor") or term.current(),level,header,data)
      if path~=cache and fs.getFreeSpace("/")>#data+4096 then
        local copy=assert(fs.open(cache,"w"))
        copy.writeLine(header)
        copy.write(data)
        copy.close()
      end
      last=header
    else f.close() end
    return true
  end
  if cmd=="display" then assert(poll(),"Insert map disk"); return end
  print("Waiting for miner disk")
  while true do
    local ok,err=pcall(poll)
    if not ok then print(err) end
    sleep(3)
  end
end
local t = assert(turtle, "Run on a mining turtle")
local files = {"/ct-miner-a", "/ct-miner-b"}
if link then files={link.path.."-a",link.path.."-b"} end
local reserve = 16+(link and #link.route or 0)
local stairHeight = 4
local fuel = {["minecraft:coal"]=true, ["minecraft:charcoal"]=true,
              ["minecraft:coal_block"]=true}
local filler = {["minecraft:cobblestone"]=true, ["minecraft:cobbled_deepslate"]=true}
local s
for _,path in ipairs(files) do
  if fs.exists(path) then
    local f = assert(fs.open(path,"r"))
    local v = textutils.unserialize(f.readAll())
    f.close()
    assert(type(v)=="table" and type(v.seq)=="number", "Invalid checkpoint: "..path)
    if not s or v.seq>s.seq then s=v end
  end
end

-- Import the last completed staircase from pre-1.3 checkpoints.
if s and s.routeDepth==nil then
  s.routeDepth=0
  if s.kind=="stairs" and s.mode=="done" and s.d==s.len then
    s.routeDepth,s.routeDock=s.len,s.dock
  end
end
-- Older builds only recorded their most recent horizontal job.
if s and not s.cuts and s.d>0 and (s.kind=="mine" or s.kind=="tunnel") then
  local d=s.kind=="mine" and s.routeDepth or 0
  s.cuts={[d..":"..s.w..":"..s.h]={depth=d,w=s.w,h=s.h,len=s.d}}
end
if link and not s then
  s={seq=0,mode="cancelled",kind="route",w=0,h=0,len=0,x=0,y=0,z=0,face=0,
    steps=0,d=0,a=0,i=0,goal=0,routeDepth=0,dockY=link.y,
    chunk={x=link.x,z=link.z,face=link.face,old=0}}
end
local dockY=s and s.dockY or 77
local function save()
  s.dockY=dockY
  s.seq=s.seq+1
  local f=assert(fs.open(files[1+s.seq%2],"w"))
  f.write(textutils.serialize(s))
  f.close()
end
local function stop(msg) error(msg,0) end
local function cost() return s.a+s.i+(s.vein and #s.vein.stack or 0) end
local function status()
  if not s then print("No job") return end
  if s.room then
    local r=s.room
    print(s.mode,r.radius and "quarry Y" or r.corners and "corners Y" or r.probe and "probe Y" or r.legs and "spokes Y" or r.full and "layer Y" or "room Y",dockY-s.target,"height",s.h)
    if r.radius then print("Ring",r.ring,"/",16*r.radius) end
    if r.legs then
      local reached=0
      for i,leg in ipairs(r.legs) do
        if leg.complete and not leg.limit then reached=reached+1 end
        print(leg.name,leg.reached.."/"..(leg.range or r.range),leg.limit and "limit X Z "..leg.limit or leg.complete and "done" or i==r.leg and "current" or "")
      end
      if r.corners then print("Corners reached",reached,"/ 4") end
      if r.last then print("Last confirmed X Y Z",r.last) end
    end
    print("Columns",s.room.cleared,"/",s.room.total,"Moves",s.steps)
  else
    print(s.mode,s.kind,s.w.."x"..s.h.."x"..s.len)
    print("Slices complete",s.d,"Moves",s.steps)
  end
  print("Position R/up/fwd",s.x,s.y,s.z,"Facing",s.face)
  print("Estimated Y",dockY+s.y,"Built steps",s.routeDepth)
  if s.other then print("Branch",s.left and "left" or "right","Other steps",s.other.built) end
  if s.target then print("Selected Y",dockY-s.target) end
  if s.nextTunnel then
    local job=s.nextTunnel
    print("Then mine",job.w.."x"..job.h.."x"..job.len)
  end
  print("Fuel",t.getFuelLevel(),"Home moves",cost())
  if s.deposited then print("Deposited this job",s.deposited) end
  if s.reason then print(s.reason) end
  if s.pending then
    print("Uncertain action: "..s.pending.action)
    print("Before shown above. After:",s.pending.x,s.pending.y,s.pending.z,s.pending.face)
  end
end
if cmd=="version" then print("Miner 1.13") return end
local function signalDock()
  local flag="/ct-sort-signal"
  if cmd=="signal" then
    if p1=="on" then
      local f=assert(fs.open(flag,"w"))
      f.write("bottom")
      f.close()
    elseif p1=="off" then
      if fs.exists(flag) then fs.delete(flag) end
    elseif p1 and p1~="test" then error("miner signal [on|off|test]") end
    if p1~="test" then
      print("Sort pulse",fs.exists(flag) and "bottom" or "off")
      return
    end
  elseif not fs.exists(flag) then return end
  assert(not redstone.getOutput("bottom"),"Bottom output already on")
  redstone.setOutput("bottom",true)
  local ok,err=pcall(sleep,1)
  redstone.setOutput("bottom",false)
  if not ok then error(err,0) end
  print("Sort pulse sent")
end
if cmd=="signal" then signalDock() return end
if cmd=="status" then status() return end
local function number(value,limit)
  local n=tonumber(value)
  assert(n and n%1==0 and n>=1 and n<=limit,"Expected whole number 1-"..limit)
  return n
end
local function idle()
  return not s or (not s.pending and (s.mode=="done" or s.mode=="cancelled"))
end
local function routeState()
  assert(idle(),"Finish or cancel the active job at the dock first")
  s=s or {seq=0,mode="cancelled",kind="route",w=0,h=0,len=0,x=0,y=0,z=0,
          face=0,steps=0,d=0,a=0,i=0,goal=0,routeDepth=0}
end
local function level(value)
  local y=tonumber(value)
  assert(y and y%1==0 and y>=-64 and y<=319,"Expected Overworld Y (-64 to 319)")
  return y
end
local F,R,B,L,U,D=0,1,2,3,4,5
local opposite={[F]=B,[R]=L,[B]=F,[L]=R,[U]=D,[D]=U}
local dx={[F]=0,1,0,-1,0,0}
local dy={[F]=0,0,0,0,1,-1}
local dz={[F]=1,0,-1,0,0,0}
local compass={north=0,east=1,south=2,west=3}
local names={[0]="north","east","south","west"}
local function world(c,x,z)
  local h=compass[c.face]
  return c.x+x*dz[h]+z*dx[h],c.z+x*dx[h]-z*dz[h]
end
-- Deterministic positions indexed by total descent, shared by all trips.
local path={[0]={x=0,z=0,dir=F}}
local function layout(c)
  local x,z,dir,spin=0,0,F,1
  for k=1,384 do
    if c then
      local function fits(d)
        local a,b=world(c,x+dx[d],z+dz[d])
        local u,v=a-c.x+c.x%16,b-c.z+c.z%16
        return u>=1 and u<=14 and v>=1 and v<=14
      end
      if not fits(dir) then
        assert(k>1,"Need one forward step inside wall margin")
        if not fits((dir+spin)%4) then spin=-spin end
        dir=(dir+spin)%4
        assert(fits(dir),"No valid turn")
      end
    end
    x,z=x+dx[dir],z+dz[dir]
    path[k]={x=x,z=z,dir=dir}
  end
end
if link then
  if not pcall(layout,s.chunk) then
    assert(cmd=="tunnel" or (cmd=="resume" and s.kind=="tunnel"),"Need room for a forward stair inside chunk. Choose an interior XYZ")
    layout(nil)
  end
else layout(s and s.chunk) end
local original,companion,fork=path
local function branches()
  assert(s and s.chunk,"Requires chunk stairs")
  fork=1
  while original[fork+1].dir==F do fork=fork+1 end
  assert(original[fork+1].dir==R,"Original stairs already turn left")
  companion={}
  for k=0,fork do companion[k]=original[k] end
  -- The outer loop spans 13 moves per side. After the first left
  -- turn, move in two blocks to keep a wall between the two loops.
  local right=0
  while original[fork+right+1].dir==R do right=right+1 end
  local lo,hi=right-11,right-2
  assert(lo<0 and hi>=0,"Dock too close to side for inner staircase")
  local x,z,dir=0,fork,L
  for k=fork+1,384 do
    if (dir==L and x==lo) or (dir==B and z==fork-11)
       or (dir==R and x==hi) or (dir==F and z==fork-2) then
      dir=(dir+3)%4
    end
    x,z=x+dx[dir],z+dz[dir]
    companion[k]={x=x,z=z,dir=dir}
  end
end
if s and s.other then
  branches()
  if s.left then path=companion end
end
if cmd=="branch" then
  assert(s and s.chunk,"Requires chunk stairs")
  if p1 and p1~="show" then
    assert(p1=="left" or p1=="right","miner branch left|right|show")
    routeState()
    if not s.other then
      branches()
      assert(s.routeDepth>=fork,"Finish the shared steps first")
      s.other={built=fork}
    end
    local left=p1=="left"
    if left~=(s.left==true) then
      s.routeDepth,s.other.built=s.other.built,s.routeDepth
      s.target,s.other.target=s.other.target,s.target
      s.left=left
    end
    save()
  end
  print("Selected",s.left and "left" or "right","Steps",s.routeDepth)
  if s.other then print("Other steps",s.other.built,"Shared",fork) end
  return
end
local function point(x,y,z,name)
  local c=s.chunk
  local a,b=0,0
  if c then
    a,b=c.x%16,c.z%16
    x,z=world(c,x,z)
    x,z=x-c.x+a,z-c.z+b
  else z=-z end
  return {x=x,y=dockY+y,z=z,a=a,b=b,north=c~=nil,kind=name and "*" or ".",
          name=name}
end
local function snapshot()
  local p=point(s.x,s.y,s.z)
  local header=("CT17 %d %d %d %d %d %d %d %d"):format(p.a,p.b,p.north and 1 or 0,p.x,p.y,p.z,os.getComputerID(),s.seq)
  local f=fs.open(trail,"r")
  local data=""
  if f then data=f.readAll() or ""; f.close() end
  return header,data
end
local function export()
  local path=assert(drive(),"Insert floppy in attached drive")
  local header,data=snapshot()
  local temp=path..".tmp"
  if fs.exists(temp) then fs.delete(temp) end
  assert(fs.getFreeSpace(fs.getDir(path))>#header+#data+1024,"Not enough floppy space")
  local f=assert(fs.open(temp,"w"))
  f.writeLine(header)
  f.write(data)
  f.writeLine("END")
  f.close()
  if fs.exists(path) then fs.delete(path) end
  fs.move(temp,path)
  print("Map written",path)
end
local function atDock()
  if not peripheral then return end
  if link then return end
  if s.auto then
    local ok,msg=pcall(export)
    if not ok then print("Map retained locally",msg) end
  end
  local monitor=peripheral.find("monitor")
  if monitor then show(monitor,nil,snapshot()) end
end
local full,seen=false,nil
local function logPoint(x,y,z,name)
  local p=point(x,y,z,name)
  local line=("%d %d %d %s"):format(p.x,p.y,p.z,name or "")
  if not seen then
    seen={}
    local f=fs.open(trail,"r")
    if f then
      while true do
        local l=f.readLine()
        if not l then break end
        seen[l]=true
      end
      f.close()
    end
  end
  if seen[line] then return end
  if fs.getFreeSpace("/")<65536 or (fs.exists(trail) and fs.getSize(trail)>196608) then
    full=true
    print("Trail full. Export and use miner map clear")
    return
  end
  local f=assert(fs.open(trail,"a"))
  f.writeLine(line)
  f.close()
  seen[line]=true
end
local function record(...)
  if not full and fs.getFreeSpace then
    local ok,why=pcall(logPoint,...)
    if not ok then full=true; print("Trail error",why) end
  end
end
if cmd=="map" then
  assert(s,"No trail yet")
  if p1=="clear" then
    assert(idle(),"Finish job first")
    if fs.exists(trail) then fs.delete(trail) end
    save()
    print("Trail cleared")
  else show(peripheral.find("monitor") or term.current(),p1 and level(p1),snapshot()) end
  return
end
if cmd=="export" then
  assert(s,"No trail yet")
  if not p1 then export()
  else
    assert(p1=="on" or p1=="off","miner export [on|off]")
    s.auto=p1=="on"
    save()
    print("Dock export",p1)
  end
  return
end
if cmd=="ore" then
  if p1 and p1~="status" then
    routeState()
    local o=s.ore or {rules={},limit=64}
    if p1=="on" or p1=="off" then
      assert(p1=="off" or s.chunk,"Configure chunk stairs first")
      o.on=p1=="on"
    elseif p1=="limit" then o.limit=number(p2,64)
    elseif p1=="allow" or p1=="ignore" or p1=="default" then
      assert(p2 and p2:match("^[%w_.%-]+:[%w_./%-]+$"),"Use namespace:block")
      o.rules[p2]=p1~="default" and p1 or nil
    else stop("miner ore on|off|limit N|allow|ignore|default ID") end
    s.ore=o
    save()
  end
  local o=s and s.ore or {}
  print("Veins",o.on and "on" or "off","Limit",o.limit or 64)
  for id,v in pairs(o.rules or {}) do print(v,id) end
  print("Extra ore blocks",o.mined or 0)
  return
end

if cmd=="chunk" then
  if not p1 or p1=="plan" then
    local c=s and s.chunk
    if not c then print("Straight. Use miner chunk X Y Z west") return end
    print("Dock",c.x,dockY,c.z,c.face)
    print("Chunk",math.floor(c.x/16),math.floor(c.z/16))
    local n=s.routeDepth
    if p1=="plan" then
      if p2=="match" then
        assert(s.other,"Select a branch first")
        n=s.other.built
      else n=number(p2,dockY+64) end
    end
    if s.other then print("Branch",s.left and "left" or "right") end
    for k=1,n do
      local q=path[k]
      if k==1 or q.dir~=path[k-1].dir then
        print("Step",k,names[(compass[c.face]+q.dir)%4])
      end
    end
    local a,b=world(c,path[n].x,path[n].z)
    print("Landing",a,dockY-n,b)
    return
  end
  local c
  if p1~="off" then
    local x,z=tonumber(p1),tonumber(p3)
    assert(x and z and x%1==0 and z%1==0 and compass[p4] and not extra,
      "miner chunk X Y Z facing [old straight steps]")
    dockY=level(p2)
    c={x=x,z=z,face=p4,old=p5 and number(p5,384) or 0}
    layout(c)
  end
  print("At dock, chest behind. Discard")
  print("job, saved stairs and tunnel map?")
  print("Type NEW to start over")
  if read()~="NEW" then return end
  local seq=s and s.seq or 0
  s=nil
  routeState()
  s.seq,s.chunk=seq,c
  if fs.exists(trail) then fs.delete(trail) end
  save()
  print(c and "Chunk stairs enabled" or "Straight stairs enabled")
  return
end
local function describe(target)
  print("Dock Y",dockY,"Built steps",s.routeDepth)
  if target>0 then
    print("Target Y",dockY-target,"Depth",target)
    print("New steps",math.max(0,target-s.routeDepth))
    print("Stair travel only:",4*target,"fuel")
    if s.chunk then
      local q=path[target]
      local x,z=world(s.chunk,q.x,q.z)
      print("Landing X Z",x,z)
      print("Tunnel heads",names[(compass[s.chunk.face]+q.dir)%4])
      print("Tunnels can leave chunk")
    end
  end
end
if cmd=="dock" then
  routeState()
  dockY=level(p1)
  s.target=nil
  save()
  print("Dock Y set to",dockY)
  return
end
local selected
if cmd=="route" then
  local interactive=not p1
  if interactive or p1=="show" then
    if s then describe(s.target or s.routeDepth) else print("Dock Y",dockY,"No stairs saved") end
    if not interactive or not idle() then return end
    print("Y coordinate or depth? [y/d, Enter exits]")
    p1=read():lower()
    if p1=="" then return end
    assert(p1=="y" or p1=="d" or p1=="depth","Choose y or d")
    print(p1=="y" and "Target Y (e.g. -10)" or "Steps below dock (e.g. 87)")
    p2=read()
  end
  routeState()
  if p1=="y" or p1=="depth" or p1=="d" then
    selected=p1=="y" and (dockY-level(p2)) or number(p2,384)
    assert(selected>=1 and dockY-selected>=-64,"Choose a level below the dock, at least Y=-64")
    describe(selected)
    if interactive then
      print("Tunnel width right (Enter saves level only)")
      p3=read()
      if p3=="" then p3=nil
      else
        print("Height up"); p4=read()
        print("Length forward"); p5=read()
        print("Dig "..p3.."x"..p4.."x"..p5.." at Y="..(dockY-selected).."? [y/N]")
        if read():lower()~="y" then print("Cancelled"); return end
      end
    end
    if not p3 then
      s.target=selected
      save()
      print("Saved. Use miner mine <width> <height> <length>")
      return
    end
    assert(p4 and p5 and not extra,"miner route y|depth <value> <width> <height> <length>")
    cmd,p1,p2,p3="mine",p3,p4,p5
  else
    assert(not p2,"Use miner route y|depth <number>")
    assert(not s.chunk or p1=="clear","Chunk steps are tracked automatically")
    s.routeDepth=p1=="clear" and 0 or number(p1,384)
    s.target,s.routeDock=nil,nil
    if p1=="clear" then
      if s.other then
        for key,cut in pairs(s.cuts or {}) do
          if (cut.left==true)==(s.left==true) and cut.depth>fork then s.cuts[key]=nil end
        end
      else s.cuts={} end
    end
    save()
    describe(s.routeDepth)
    return
  end
end
if cmd=="reset" and p1=="dock" then
  assert(s,"No saved job")
  print("Only if physically at the original dock,")
  print("facing the original dig direction.")
  print("Discard current job? Type RESET")
  if read()~="RESET" then return end
  s={seq=s.seq,mode="cancelled",kind="reset",w=0,h=0,len=0,x=0,y=0,z=0,
     face=0,steps=0,d=0,a=0,i=0,goal=0,routeDepth=s.routeDepth,routeDock=s.routeDock,
     target=s.target,cuts=s.cuts,chunk=s.chunk,ore=s.ore,auto=s.auto,left=s.left,other=s.other,rooms=s.rooms,rays=s.rays,quarries=s.quarries}
  save()
  print("Job cleared. Start again from dock.")
  return
end
local layer=cmd=="layer"
local corners=cmd=="corners"
local quarry=cmd=="quarry"
local probe=cmd=="probe" or corners
local spokes=cmd=="spokes" or probe
if cmd=="range" then
  local sim=number(p1,32)
  local roam=tonumber(p2 or "0")
  assert(roam and roam>=0 and roam%1==0 and not p3,"miner range <simulation> [roam chunks]")
  local radius=sim-roam-1
  print("Assumed server simulation",sim)
  print("Roam",roam,"plus 1 chunk margin")
  if radius<1 then print("No spare chunks. Stay near dock.") return end
  print("Suggested radius",radius)
  print("Blocks past dock chunk",radius*16-1)
  print("miner probe <Y> "..radius.." plan")
  print("Estimate only. Server controls loading.")
  return
end
if layer or spokes or quarry then cmd="room" end
if not ({room=true,stairs=true,raise=true,tunnel=true,mine=true,test=true,resume=true,home=true,cancel=true})[cmd] then
  print("miner chunk X Y Z facing | chunk plan N")
  print("miner ore on|off|status|limit N")
  print("miner map [Y] | export [on|off]")
  print("miner watch [Y] | display [Y]")
  print("miner room <Y> <height> [plan]")
  print("miner layer <Y> <height> [plan] 16x16")
  print("miner range <simulation> [roam chunks]")
  print("miner probe <Y> <radius> [plan]")
  print("miner corners <Y> <radius> [plan]")
  print("miner quarry <Y> <radius> <height> [plan]")
  print("miner spokes <Y> <radius> [height] [plan]")
  print("miner stairs <steps>")
  print("miner branch left|right | stairs match")
  print("miner raise [steps] - raise old ceilings")
  print("miner dock <Y> | miner route | miner test")
  print("miner route y|depth <value> [W H L]")
  print("miner route <built steps>|show|clear")
  print("miner mine <width> <height> <length> (below)")
  print("miner tunnel <width> <height> <length>")
  print("miner status | resume | home | cancel")
  print("Dock chest behind. Width grows right.")
  return
end
if s and s.pending then
  status()
  stop("Return manually, face dig, then miner reset dock")
end
if cmd=="cancel" then
  assert(s and not s.vein and cost()==0 and s.face==0,"Cancel only at dock facing forward")
  s.mode="cancelled"; s.reason=nil; save()
  print("Cancelled at dock")
  return
end
-- Grid coordinates are local to the dock's chunk, numbered north to south.
local function cell(c,x,z)
  local a,b=world(c,x,z)
  a,b=a-c.x+c.x%16,b-c.z+c.z%16
  if a>=0 and a<16 and b>=0 and b<16 then return b*16+a+1 end
end
local function neighbor(c,id,dir)
  local h=(compass[c.face]+dir)%4
  -- An east/west move off an edge must never wrap to the next row.
  local x=(id-1)%16+dx[h]
  local z=math.floor((id-1)/16)-dz[h]
  if x>=0 and x<16 and z>=0 and z<16 then return z*16+x+1 end
end
-- Search only through already visited columns. Digging never takes a
-- shortcut through an unvisited or protected column on a resupply trip.
local function walk(c,start,open,goal,order)
  local queue,prev,via={start},{[start]=0},{}
  local i=1
  while queue[i] do
    local at=queue[i]
    if goal(at) then
      local moves=""
      while at~=start do
        moves=via[at]..moves
        at=prev[at]
      end
      return moves
    end
    for _,dir in ipairs(order) do
      local nxt=neighbor(c,at,dir)
      if nxt and not prev[nxt] and (open(nxt) or goal(nxt)) then
        prev[nxt],via[nxt]=at,dir
        queue[#queue+1]=nxt
      end
    end
    i=i+1
  end
end
local function markCell(mask,id,ch)
  return mask:sub(1,id-1)..ch..mask:sub(id+1)
end
local function safeColumns(d,h,full)
  local c=s.chunk
  local free={}
  local margin=full and 0 or 1
  for v=margin,15-margin do for u=margin,15-margin do free[v*16+u+1]=true end end
  local function protect(x,z)
    local id=cell(c,x,z)
    if id then free[id]=nil end
  end
  -- Step k spans relative Y -k..3-k, with support at -k-1 and cap at 4-k.
  -- Reserve future extensions too so a deeper stair can still be added.
  if not companion then
    local ok=pcall(branches)
    if not ok then companion=nil end
  end
  for k=math.max(1,d-h),math.min(384,d+4) do
    protect(original[k].x,original[k].z)
    if companion then protect(companion[k].x,companion[k].z) end
    if k<=c.old then protect(0,k) end
  end
  if d<=h+1 then
    protect(0,0)
    protect(0,-1)
  end
  if link then
    for z=-16,16 do for x=-16,16 do
      if link.protect(x,z) then protect(x,z) end
    end end
  end
  local start=assert(cell(c,path[d].x,path[d].z))
  return free,start
end
-- Coordinates measured from the NW corner of the dock chunk.
local function grid(c,x,z)
  local u,v=world(c,x,z)
  return u-c.x+c.x%16,v-c.z+c.z%16
end
local function line(c,card,n)
  return string.rep(tostring((card-compass[c.face])%4),n)
end
local function ringRoute(c,k)
  -- From the preceding NW corner, finish at the new NW corner.
  local span=15+2*k
  return line(c,0,1)..line(c,1,span-1)..line(c,2,span)..line(c,3,span)..line(c,0,span)
end
local function ringHome(r,u,v,dir)
  local k,c=r.ring,s.chunk
  local lo,hi=1-k,14+k
  local a,b=math.max(lo,math.min(hi,u)),math.max(lo,math.min(hi,v))
  -- Only use the completed inner square. Its NW corner has a known
  -- stair-safe approach. The last one or two moves reach this column.
  local east,south=line(c,1,a-lo),line(c,2,b-lo)
  local shortcut=r.anchor..line(c,3,k-1)..line(c,0,k-1)
  shortcut=shortcut..((b==lo or a==hi) and east..south or south..east)
  -- At a corner use its already mined neighbour, never the next side.
  if v~=b and u~=a then
    if u>hi and v<lo or u<lo and v>hi then
      shortcut=shortcut..line(c,v<lo and 0 or 2,1)..line(c,u<lo and 3 or 1,1)
    else
      shortcut=shortcut..line(c,u<lo and 3 or 1,1)..line(c,v<lo and 0 or 2,1)
    end
  elseif u~=a then shortcut=shortcut..line(c,u<lo and 3 or 1,1)
  else shortcut=shortcut..line(c,v<lo and 0 or 2,1) end
  local direct=r.home..dir
  return #shortcut<#direct and shortcut or direct
end
local function roomPlan(d,h,full)
  local c=s.chunk
  local free,start=safeColumns(d,h,full)
  local seen,mask={},string.rep(".",256)
  local at,across,moves,count=start,R,"",0
  seen[start]=true
  local function visited(id) return seen[id] end
  local function fresh(id) return free[id] end
  while true do
    -- Sweep along one row, reverse on the next, then reconnect around gaps.
    local step=walk(c,at,visited,fresh,{across,F,B,opposite[across]})
    if not step then break end
    for i=1,#step do
      local dir=tonumber(step:sub(i,i))
      at=neighbor(c,at,dir)
      if free[at] then
        if dir==F or dir==B then across=opposite[across] else across=dir end
        free[at]=nil
        seen[at]=true
        mask=markCell(mask,at,"+")
        count=count+1
        moves=moves..dir
      else moves=moves..(dir+4) end
    end
  end
  assert(count>0,"No safe exit. Try the other branch or another Y")
  if not quarry then
    print(s.left and "Left" or "Right",full and "layer Y" or "room Y",dockY-d,"to",dockY-d+h-1)
    print("Columns",count,"Volume",count*h)
  end
  if full and not quarry then
    local skipped=0
    for _ in pairs(free) do skipped=skipped+1 end
    print("16x16 reserved",256-count-skipped,"unreachable",skipped)
    print("Outer faces left unsealed")
  elseif not full then print("14x14 inside walls, stairs reserved") end
  return {full=full,start=start,moves=moves,mask=mask,done=string.rep(".",256),home="",total=count,cleared=0}
end
local function wideCheck(d,h)
  local c=s.chunk
  local last=math.min(c.old,d+4)
  assert(last<d-h or last==0 or cell(c,0,last),
    "Old straight stair crosses this cut. Choose a deeper Y")
end
local function quarryPlan(d,h,radius)
  wideCheck(d,h)
  local c=s.chunk
  local r=roomPlan(d,h,true)
  local function open(id) return r.mask:sub(id,id)=="+" end
  for i=0,15 do
    assert(open(i+1) and open(241+i) and open(16*i+1) and open(16*i+16),
      "Dock perimeter blocked. Try a deeper Y or other branch")
  end
  local function toCorner(id) return id==1 end
  r.anchor=assert(walk(c,r.start,open,toCorner,{F,R,B,L}))
  local at=r.start
  for i=1,#r.moves do at=neighbor(c,at,tonumber(r.moves:sub(i,i))%4) end
  local exit=assert(walk(c,at,function(id) return open(id) or id==r.start end,toCorner,{F,R,B,L}))
  r.moves=r.moves..exit:gsub("%d",function(n) return tostring(tonumber(n)+4) end)
  r.radius,r.ring,r.full=radius,0,nil
  local width=16+32*radius
  r.total=r.total+width*width-256
  print("Quarry",width.."x"..width,"height",h)
  print(s.left and "Left" or "Right","Y",dockY-d,"to",dockY-d+h-1)
  print("Dock columns skipped",width*width-r.total)
  print("Columns",r.total,"Volume",r.total*h)
  local x,z=c.x-c.x%16-radius*16,c.z-c.z%16-radius*16
  print("X",x,"to",x+width-1)
  print("Z",z,"to",z+width-1)
  print("Mining moves at least",r.total*(2*h-1))
  print("Test corners first. Keep loaded.")
  return r
end
local function advanceRing()
  local r=s.room
  if not r.radius or s.d<#r.moves or r.ring==16*r.radius then return end
  local u,v=grid(s.chunk,s.x,s.z)
  assert(u==-r.ring and v==u,"Ring start mismatch")
  r.ring=r.ring+1
  r.moves=ringRoute(s.chunk,r.ring)
  s.d,s.len,s.lastTrip=0,#r.moves,nil
  print("Quarry ring",r.ring,"/",16*r.radius)
end
local function spokePlan(d,h,radius)
  local c=s.chunk
  local free,start=safeColumns(d,h,true)
  local mask=string.rep(".",256)
  if corners then wideCheck(d,h) end
  local r={corners=corners,legs={},leg=1,probe=probe,start=start,range=radius*16-1,
    done=mask,home="",cleared=0,total=0}
  local fuel=0
  print(corners and "Corners 1x1" or probe and "Probe 1x1" or "Spokes 1x"..h,"Y",dockY-d,"radius",radius)
  for cardinal=0,3 do
    local dir=(cardinal-compass[c.face])%4
    local approach
    -- Aim through the dock's X or Z, falling back to a nearby exit
    -- when a protected staircase crosses the intended portal.
    local center=cardinal%2==0 and c.x%16 or c.z%16
    for i=0,30 do
      local offset=center+(i%2==0 and i/2 or -(i+1)/2)
      if offset>=1 and offset<=14 then
        local goal=({offset+1,16*offset+16,241+offset,16*offset+1})[cardinal+1]
        -- The old straight descent can extend beyond the west/equivalent
        -- edge. Avoid its entire axis if the cut overlaps that descent.
        local legacy=dir==F and offset==center and d-h<=c.old and c.old>0
        if free[goal] and not legacy then
          approach=walk(c,start,function(n) return free[n] end,
            function(n) return n==goal end,{dir,(dir+1)%4,(dir+3)%4,opposite[dir]})
          if approach then break end
        end
      end
    end
    assert(approach,"No safe exit "..names[cardinal]..". Try other branch or Y")
    local x,z=path[d].x,path[d].z
    for i=1,#approach do
      local move=tonumber(approach:sub(i,i))
      x,z=x+dx[move],z+dz[move]
      local id=assert(cell(c,x,z))
      if mask:sub(id,id)~="+" then
        mask=markCell(mask,id,"+")
        r.total=r.total+1
      end
    end
    local leg={name=names[cardinal],x=x,z=z,dir=dir,entry=#approach,
      moves=approach..string.rep(tostring(dir),r.range),reached=0}
    r.legs[#r.legs+1]=leg
    r.total=r.total+r.range
    local a,b=world(c,x+r.range*dx[dir],z+r.range*dz[dir])
    if corners then
      -- Reuse the cardinal probe, then follow the inside of the far wall.
      local u,v=grid(c,x,z)
      local side=(dir+1)%4
      local extra=r.range+({15-u,15-v,u,v})[cardinal+1]
      leg.turn={dir=side,x=x+r.range*dx[dir],z=z+r.range*dz[dir]}
      leg.range=r.range+extra
      leg.name=({"NE","SE","SW","NW"})[cardinal+1]
      leg.moves=leg.moves..string.rep(tostring(side),extra)
      r.total=r.total+extra
      a,b=world(c,leg.turn.x+extra*dx[side],leg.turn.z+extra*dz[side])
    end
    print(leg.name,"end X Z",a,b,"length",#leg.moves)
    fuel=fuel+2*h*#leg.moves
  end
  r.mask,r.moves=mask,r.legs[1].moves
  print("Fuel before resupply trips",fuel+4*d*(probe and 4 or 1))
  print(probe and "Dock after each direction" or "Between legs: stair landing")
  print("Range estimate only. Keep loaded.")
  return r
end
local function onRay(leg,x,z,len)
  local dir=leg.dir
  local n=(x-leg.x)*dx[dir]+(z-leg.z)*dz[dir]
  return n>=1 and n<=len and x==leg.x+n*dx[dir] and z==leg.z+n*dz[dir]
end
local function finishColumn()
  local r=s.room
  local id=cell(s.chunk,s.x,s.z)
  if r.radius and r.ring>0 then
    local u,v=grid(s.chunk,s.x,s.z)
    assert(math.max(-u,-v,u-15,v-15)==r.ring,"Ring mismatch")
    r.home=ringHome(r,u,v,r.moves:sub(s.d,s.d))
    r.cleared=r.cleared+1
    s.quarries=s.quarries or {}
    local key=s.target..":"..s.h
    local old=s.quarries[key]
    if not old or old.k<r.ring or (old.k==r.ring and old.n<s.d) then
      s.quarries[key]={d=s.target,h=s.h,k=r.ring,n=s.d}
    end
    return
  end
  if r.legs then
    local leg=r.legs[r.leg]
    r.home=leg.moves:sub(1,s.d)
    if s.d>leg.entry then
      leg.reached=s.d-leg.entry
      local ray=leg.reached>r.range and leg.turn or leg
      local reached=ray==leg and leg.reached or leg.reached-r.range
      assert(not id and onRay(ray,s.x,s.z,reached),"Spoke path mismatch")
      r.cleared=r.cleared+1
      s.rays=s.rays or {}
      local key=table.concat({s.target,s.h,ray.dir,ray.x,ray.z},":")
      local old=s.rays[key]
      if not old or old.len<reached then
        s.rays[key]={x=ray.x,z=ray.z,dir=ray.dir,len=reached,d=s.target,h=s.h}
      end
      if leg.reached%16==1 or leg.reached==(leg.range or r.range) then
        local a,b=world(s.chunk,s.x,s.z)
        print(leg.name,"chunk",math.floor(a/16),math.floor(b/16),"X Z",a,b)
      end
      return
    end
  end
  assert(id,"Outside dock chunk")
  if id~=r.start and r.done:sub(id,id)~="+" then
    assert(r.mask:sub(id,id)=="+","Room path mismatch")
    r.cleared=r.cleared+1
    r.done=markCell(r.done,id,"+")
    s.rooms=s.rooms or {}
    local key=tostring(s.target)
    local mask=s.rooms[key] or string.rep(".",256)
    s.rooms[key]=markCell(mask,id,string.char(math.max(mask:byte(id),64+s.h)))
  end
  if r.legs then return end
  r.home=assert(walk(s.chunk,r.start,
    function(n) return r.done:sub(n,n)=="+" end,
    function(n) return n==id end,{F,R,B,L}))
end
local room
if cmd=="room" then
  routeState()
  assert(s.chunk,"Requires chunk stairs")
  local radius
  if quarry then
    assert(p3 and not p5 and not extra and (not p4 or p4=="plan"),"miner quarry <Y> <radius> <height> [plan]")
    radius=number(p2,32)
    p2,p3,p4=p3,p4,nil
  elseif spokes then
    radius=number(p2,32)
    if probe then
      assert((not p3 or p3=="plan") and not p4,"miner probe|corners <Y> <chunk radius> [plan]")
      p2=1
    else
      assert(not p5 and (not p4 or p4=="plan") and not (p3=="plan" and p4),
        "miner spokes <Y> <chunk radius> [height] [plan]")
      p2,p3,p4=(p3 and p3~="plan" and p3 or 2),p3=="plan" and p3 or p4,nil
    end
  end
  assert((not p3 or p3=="plan") and not p4,"miner room|layer <Y> <height> [plan]")
  selected=dockY-level(p1)
  local height=number(p2,16)
  assert(selected>=height or (link and selected==0),"Keep the room below dock Y")
  assert(selected<=s.routeDepth,"Build stairs to depth "..selected.." first")
  room=quarry and quarryPlan(selected,height,radius) or spokes and spokePlan(selected,height,radius) or roomPlan(selected,height,layer)
  if p3=="plan" then return end
  p1,p2,p3=1,height,#room.moves
end
if cmd=="room" or cmd=="stairs" or cmd=="raise" or cmd=="tunnel" or cmd=="mine" or cmd=="test" then
  assert(idle(),"Existing job: miner status")
  local built=s and s.routeDepth or 0
  local depth=selected or (s and s.target) or built
  local below=cmd=="room" or cmd=="mine" or cmd=="test"
  assert(not below or depth>0 or (link and room),"No saved stairs. Run miner route <steps>")
  assert(cmd~="test" or depth<=built,"Selected level not built. Use miner mine or choose a shallower level.")
  local raising=cmd=="raise"
  if raising then
    assert(built>0 and not p2,"Usage: miner raise [steps], on saved stairs")
    p1=number(p1 or built,built)
    cmd="stairs"
  end
  local stairs=cmd=="stairs"
  if stairs and p1=="match" then
    assert(s and s.other,"Select a branch first")
    p1=s.other.built
  end
  local w=(stairs or cmd=="test") and 1 or number(p1,128)
  local h=stairs and stairHeight or cmd=="test" and 1 or number(p2,128)
  local len=cmd=="test" and 0 or number(stairs and p1 or p3,stairs and 384 or 10000)
  assert(w*h<=1024,"Maximum 1024 blocks per slice")
  local nextTunnel
  if cmd=="mine" and depth>built then
    nextTunnel={w=w,h=h,len=len}
    cmd,w,h,len="stairs",1,stairHeight,depth
  end
  if cmd=="stairs" then
    assert(dockY-len>=-64,"Stairs would go below Y=-64")
    if not raising then depth=len end
  end
  s={seq=s and s.seq or 0,kind=cmd,w=w,h=h,len=len,mode="start",
     ore=s and s.ore,auto=s and s.auto,chunk=s and s.chunk,routeDepth=built,routeDock=s and s.routeDock,dock=(below or stairs) and s and s.routeDock or nil,
     target=(depth>0 or (link and room)) and depth or nil,nextTunnel=nextTunnel,cuts=s and s.cuts,
     left=s and s.left,other=s and s.other,room=room,rooms=s and s.rooms,rays=s and s.rays,quarries=s and s.quarries,
     raising=raising,x=0,y=0,z=0,face=0,steps=0,
     d=cmd=="stairs" and not raising and math.min(built,len) or 0,a=0,i=0,goal=0}
  save()
else
  assert(s and s.mode~="cancelled" and s.mode~="done","No unfinished job")
end
local stairs,stride,depth,route,heading
-- Count both moves of every stair on every trip, including unload/resume.
local function frontier() return 2*depth+(s.room and #s.room.home or s.d*stride) end
-- a = moves along the completed central lane; i = moves within this slice.
-- Each slice ends at its lower left. Compress the return path at that point.
local function add(dir,n) for _=1,n do route[#route+1]=dir end end
local function plan()
  stairs=s.kind=="stairs"
  stride=stairs and 2 or 1
  depth=(s.room or s.kind=="mine" or s.kind=="test") and (s.target or s.routeDepth) or 0
  heading=path[depth].dir
  route={heading}
  if s.room then
    local code=tonumber(s.room.moves:sub(s.d+1,s.d+1))
    if not code then return end
    route[1]=code%4
    -- Codes 4..7 cross a previously cleared column at floor level.
    if code<4 then add(U,s.h-1); add(D,s.h-1) end
  elseif stairs then
    -- Preserve the exact route for resumed three-high jobs.
    if s.raising then add(U,s.h-2)
    else add(D,1); add(U,s.h-1) end
    add(D,s.h-1)
  else
    for x=0,s.w-1 do
      if x>0 then add((heading+R)%4,1) end
      add(x%2==0 and U or D,s.h-1)
    end
    if s.w%2==1 then add(D,s.h-1) end
    add((heading+L)%4,s.w-1)
  end
end
plan()
local function along(x,z,d,routePath)
  local q=(routePath or path)[d]
  x,z=x-q.x,z-q.z
  return x*dz[q.dir]-z*dx[q.dir],x*dx[q.dir]+z*dz[q.dir]
end
local function stairCell(x,y,z,n,h,routePath)
  local steps=routePath or path
  for k=math.max(1,-y),math.min(n,h-1-y) do
    if x==steps[k].x and z==steps[k].z then return true end
  end
  return false
end
local function inside(x,y,z)
  if x==0 and y==0 and z==0 then return true end
  if stairs then return stairCell(x,y,z,s.len,s.h) end
  if stairCell(x,y,z,depth,2) then return true end
  if s.room then
    local id=cell(s.chunk,x,z)
    if not id and s.room.radius and y>=-depth and y<s.h-depth then
      local u,v=grid(s.chunk,x,z)
      return math.max(-u,-v,u-15,v-15)<=16*s.room.radius
    end
    if not id and s.room.legs and y>=-depth and y<s.h-depth then
      for _,leg in ipairs(s.room.legs) do
        if onRay(leg,x,z,s.room.range) or (leg.turn and onRay(leg.turn,x,z,leg.range-s.room.range)) then return true end
      end
    end
    return id and s.room.mask:sub(id,id)=="+" and y>=-depth and y<s.h-depth
  end
  local r,f=along(x,z,depth)
  return f>=1 and f<=s.len and r>=0 and r<s.w and y>=-depth and y<s.h-depth
end

-- Journal every turn and translation. A crash between the two writes
-- makes the position ambiguous, so never automatically replay that move.
local function act(action,x,y,z,face,a,i,branch)
  s.pending={action=action,x=x,y=y,z=z,face=face}
  save()
  local ok,err=t[action]()
  if ok then
    s.x,s.y,s.z,s.face=x,y,z,face
    if s.room and s.room.legs then
      local wx,wz=world(s.chunk,x,z)
      s.room.last=wx.." "..(dockY+y).." "..wz
    end
    if branch then
      local stack=s.vein.stack
      if branch==-1 then table.remove(stack) else stack[#stack+1]=branch end
    end
    if a then s.a,s.i,s.steps=a,i,s.steps+1 end
  end
  s.pending=nil
  save()
  if ok and a then record(x,y,z) end
  return ok,err
end
local function turn(dir)
  while dir<4 and s.face~=dir do
    local delta=(dir-s.face)%4==3 and -1 or 1
    local ok,why=act(delta==1 and "turnRight" or "turnLeft",
                     s.x,s.y,s.z,(s.face+delta)%4)
    if not ok then stop(why or "Turn failed") end
  end
end
local function ensureFuel(need)
  local level=t.getFuelLevel()
  if level=="unlimited" or level>=need then return true end
  if need>t.getFuelLimit() then return false end
  for slot=1,16 do
    local item=t.getItemDetail(slot)
    if item and fuel[item.name] then
      t.select(slot)
      while level<need and t.getItemCount(slot)>0 and t.refuel(0) do
        if not t.refuel(1) then break end
        local nextLevel=t.getFuelLevel()
        if nextLevel<=level then break end
        level=nextLevel
      end
      if level>=need then return true end
    end
  end
  return false
end
local function space()
  local free=0
  for k=1,16 do
    if t.getItemCount(k)==0 then free=free+1 end
    if free>=2 then return true end
  end
  return false
end
local function storage()
  if link then return link.docked() end
  turn(B)
  local ok,b=t.inspect()
  local name=ok and b.name or ""
  if not (name=="minecraft:chest" or name=="minecraft:trapped_chest"
      or name=="minecraft:barrel" or name:match("^sophisticatedstorage:.*chest$")
      or name:match("^sophisticatedstorage:.*barrel$")) then return nil end
  if s.dock and name~=s.dock then return nil end
  s.dock=name
  return true
end
local function itemKey(item)
  return item.name.."/"..(item.nbt or "")
end
local function manifest()
  local counts={}
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item then
      local key=itemKey(item)
      counts[key]=(counts[key] or 0)+item.count
    end
  end
  return counts
end
local function unload()
  assert(s.x==0 and s.y==0 and s.z==0 and cost()==0,"Dock position mismatch")
  if link then
    turn(F)
    link.travel(true)
    link.unload()
    return
  end
  if not storage() then turn(F); stop("Missing or changed chest behind dock") end
  local blocked,deposited=0,0
  -- Reserve the three fullest filler stacks across both stone types.
  local stacks,reserved={},{}
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item and filler[item.name] then
      stacks[#stacks+1]={slot=k,count=item.count}
    end
  end
  table.sort(stacks,function(a,b)
    if a.count==b.count then return a.slot<b.slot end
    return a.count>b.count
  end)
  for i=1,math.min(3,#stacks) do reserved[stacks[i].slot]=true end
  -- Rebuild the allowance on every retry, even after a partial transfer.
  local allowance={}
  for key,count in pairs(s.pack or {}) do allowance[key]=count end
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item then
      local key=itemKey(item)
      local keep=math.min(allowance[key] or 0,item.count)
      allowance[key]=(allowance[key] or 0)-keep
      if filler[item.name] then
        keep=reserved[k] and item.count or 0
      elseif not s.pack and fuel[item.name] then
        keep=item.count -- In-flight v1 job without departure counts.
      end
      local surplus=item.count-keep
      if surplus>0 then
        if not storage() then turn(F); stop("Chest removed") end
        t.select(k)
        t.drop(surplus)
        local moved=item.count-t.getItemCount(k)
        deposited=deposited+moved
        if moved<surplus then
          blocked=blocked+surplus-moved
          print("Blocked",item.name,surplus-moved)
        end
      end
    end
  end
  s.deposited=(s.deposited or 0)+deposited
  print("Deposited",deposited,"Blocked",blocked)
  t.select(1)
  turn(F)
  if deposited>0 or blocked>0 then signalDock() end
  if blocked>0 then stop("Chest full or filtered. Clear it, then miner resume") end
end
local function fluid(b)
  return b.name=="minecraft:water" or b.name=="minecraft:lava"
    or b.name=="minecraft:bubble_column"
end
local function falling(b)
  return b.name=="minecraft:gravel" or b.name=="minecraft:sand"
    or b.name=="minecraft:red_sand" or b.name:match("_concrete_powder$")
    or (b.tags and b.tags["minecraft:sand"])
end
local lights={
  ["minecraft:torch"]="minecraft:torch",["minecraft:wall_torch"]="minecraft:torch",
  ["minecraft:soul_torch"]="minecraft:soul_torch",["minecraft:soul_wall_torch"]="minecraft:soul_torch"
}
local function protected(b)
  local id=b.name
  return id:match("torch$") or id=="minecraft:bedrock" or id:match("^computercraft:")
    or id:match("^sophisticatedstorage:") or id:match("^ae2:")
    or id:match("chest$") or id:match("barrel$") or id:match("shulker_box$")
    or id:match("furnace$") or id=="minecraft:spawner" or id=="minecraft:hopper"
    or id=="create:item_vault"
end
local suffix={[U]="Up",[D]="Down"}
local function inspect(dir)
  turn(dir)
  return t["inspect"..(suffix[dir] or "")]()
end
local function passage(x,y,z,ignorePlan)
  if link and link.open(x,y,z) then return true end
  if (not ignorePlan and inside(x,y,z)) or stairCell(x,y,z,s.routeDepth,stairHeight) then return true end
  if s.other and stairCell(x,y,z,s.other.built,stairHeight,s.left and original or companion) then return true end
  if s.chunk then
    -- Keep the former straight exit open at the first bend.
    if x==0 and z>0 and z<=s.chunk.old and y>=-z and y<stairHeight-z then return true end
    if stairs and stairCell(x,y,z,s.d+2,stairHeight) then return true end
  end
  if s.rooms and s.chunk then
    local id=cell(s.chunk,x,z)
    if id then
      for drop,mask in pairs(s.rooms) do
        local dy=y+tonumber(drop)
        if dy>=0 and dy<mask:byte(id)-64 then return true end
      end
    end
  end
  if s.quarries and s.chunk then
    local u,v=grid(s.chunk,x,z)
    local k=math.max(-u,-v,u-15,v-15)
    if k>0 then
      local span=15+2*k
      local a,b=u+k,v+k
      local n=b==0 and a>0 and a or a==span and span+b
        or b==span and 3*span-a or 4*span-b
      for _,q in pairs(s.quarries) do
        if y>=-q.d and y<q.h-q.d and (k<q.k or k==q.k and n<=q.n) then return true end
      end
    end
  end
  for _,ray in pairs(s.rays or {}) do
    if y>=-ray.d and y<ray.h-ray.d and onRay(ray,x,z,ray.len) then return true end
  end
  for _,cut in pairs(s.cuts or {}) do
    local r,f=along(x,z,cut.depth,cut.left and companion or original)
    if f>0 and f<=cut.len and r>=0 and r<cut.w
        and y>=-cut.depth and y<cut.h-cut.depth then return true end
  end
  return false
end
local function ore(b)
  if protected(b) or fluid(b) or falling(b) or filler[b.name] then return false end
  local rule=s.ore and s.ore.rules[b.name]
  if rule then return rule=="allow" end
  local id=b.name:match(":(.+)$") or ""
  if id:match("_ore$") or id:match("^ore_") or id:match("^deepslate_ore_")
      or id=="ancient_debris" then return true end
  for tag,enabled in pairs(b.tags or {}) do
    if enabled and (tag:match("^c:ores/?$") or tag:match("^c:ores/")
       or tag:match("^forge:ores/?$") or tag:match("^forge:ores/")) then return true end
  end
  return false
end
local function allowed(x,y,z)
  if passage(x,y,z) or y+dockY< -64 or y+dockY>319 then return false end
  -- Ore trips and torch recesses must leave both stair floors intact.
  local k=-y-1
  if k>0 then
    local other=s.left and original or companion
    if k<=s.routeDepth and path[k].x==x and path[k].z==z then return false end
    if s.other and k<=s.other.built and other[k].x==x and other[k].z==z then return false end
  end
  if x==0 and z==-1 and y==0 then return false end
  local c=s.chunk
  local a,b=world(c,x,z)
  return math.floor(a/16)==math.floor(c.x/16) and math.floor(b/16)==math.floor(c.z/16)
end
local function veinMove(dir,back)
  local x,y,z=s.x+dx[dir],s.y+dy[dir],s.z+dz[dir]
  local tail=suffix[dir] or ""
  local action=dir==U and "up" or dir==D and "down" or "forward"
  for n=1,64 do
    local ok,b=inspect(dir)
    if ok and not fluid(b) then
      if not back or not falling(b) or not t["dig"..tail]() then return false end
      sleep(0.45)
    elseif ok and not back then return false
    elseif act(action,x,y,z,s.face,s.a,s.i,back and -1 or dir) then return true
    elseif n>=5 then return false
    else sleep(0.35) end
  end
  return false
end
local function retreat()
  local v=s.vein
  local dir=opposite[v.stack[#v.stack]]
  if not ensureFuel(cost()) or not veinMove(dir,true) then
    stop("Vein return blocked. Clear route or add fuel, then miner resume")
  end
end
local function finishVein()
  local v=s.vein
  while #v.stack>0 do retreat() end
  assert(s.x==v.x and s.y==v.y and s.z==v.z,"Vein exit mismatch")
  turn(v.face)
  s.vein=nil
  save()
end
local function explore(dir,block)
  if cmd=="home" then return end
  local o=s.ore
  if not o or not o.on or not ore(block) or not space() then return end
  local supply=false
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item and filler[item.name] then supply=true; break end
  end
  if not supply then return end
  local v={stack={},x=s.x,y=s.y,z=s.z,face=s.face}
  local count=0
  -- A frame holds the next face to try. Only the physical path is needed
  -- on disk, as recovery always unwinds the branch before mining again.
  local frames={dir}
  while #frames>0 and count<o.limit and space() do
    local n=#frames
    local d=frames[n]
    if d>5 then
      if n>1 then retreat() end
      frames[n]=nil
    else
      frames[n]=n==1 and 6 or d+1
      local x,y,z=s.x+dx[d],s.y+dy[d],s.z+dz[d]
      if math.abs(v.x-x)+math.abs(v.y-y)+math.abs(v.z-z)<=12 and allowed(x,y,z) then
        local ok,b=inspect(d)
        if ok and b.name==block.name and ore(b) then
          if not ensureFuel(cost()+reserve+2) then break end
          if not s.vein then s.vein=v; save() end
          if t["dig"..(suffix[d] or "")]() then
            count=count+1
            o.mined=(o.mined or 0)+1
            record(x,y,z,b.name)
            if veinMove(d,false) then frames[n+1]=0 end
          end
        end
      end
    end
  end
  if s.vein then finishVein() end
  if count>0 then print("Vein",block.name,count) end
end
local function patch(dir)
  local x,y,z=s.x+dx[dir],s.y+dy[dir],s.z+dz[dir]
  if s.room and s.room.full and not cell(s.chunk,x,z) then return true end
  -- A future column can contain liquid. Temporarily plug exposed
  -- fluid on the way up, then mine that plug when its column is due.
  -- Never plug the stair lane, recorded cuts or a cleared column.
  local ahead=s.room and s.room.radius and dir<4 and s.i<=s.h and inside(x,y,z)
  if passage(x,y,z,ahead) then return true end
  local ok,b=inspect(dir)
  if ahead and (not ok or not fluid(b)) then return true end
  if not s.room and ok and s.ore and s.ore.on and ore(b) then
    explore(dir,b)
    ok,b=inspect(dir)
  end
  -- Gravel resting on the turtle can fall into the new passage when it
  -- leaves. Clear only falling blocks above the roof, never solid rock.
  if dir==U then
    local cleared=0
    while ok and falling(b) do
      if cleared>=64 then return false,"Unstable roof: check above" end
      if not space() then return false,"unload" end
      local dug,err=t.digUp()
      if not dug then return false,err or "Unstable roof" end
      cleared=cleared+1
      sleep(0.5)
      ok,b=inspect(U)
    end
  end
  if ok and not fluid(b) then return true end
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item and filler[item.name] then
      t.select(k)
      for _=1,3 do
        t["place"..(suffix[dir] or "")]()
        local filled,block=inspect(dir)
        if filled and not fluid(block) then return true end
        sleep(0.2)
      end
      return false,"Cannot seal opening"
    end
  end
  return false,"Add cobblestone or cobbled deepslate"
end
local function seal()
  if s.room then
    if tonumber(s.room.moves:sub(s.d+1,s.d+1))>=4 then return true end
    for _,dir in ipairs({D,U,F,R,B,L}) do
      if dir<4 or (dir==D and s.y==-depth) or (dir==U and s.y==s.h-1-depth) then
        local ok,why=patch(dir)
        if not ok then return false,why end
      end
    end
    return true
  end
  local bottom=stairs and -(s.d+1) or -depth
  if s.raising and s.y~=bottom+s.h-1 then return true end
  local forward=stairs and path[s.d+1].dir or heading
  local r=stairs and 0 or along(s.x,s.z,depth)
  local left,right=(forward+L)%4,(forward+R)%4
  local dirs={D,U,left,right}
  if stairs and s.chunk and path[s.d+2] and path[s.d+2].dir~=forward then
    dirs[5]=forward -- outer corner wall
  end
  for _,dir in ipairs(dirs) do
    if (dir==D and s.y==bottom) or (dir==U and s.y==bottom+s.h-1)
        or (dir==left and r==0) or (dir==right and r==s.w-1) or dir==forward then
      local ok,why=patch(dir)
      if not ok then return false,why end
    end
  end
  return true
end
-- Only cut one ordinary wall block. Never excavate through the recess.
local wall={}
for _,id in ipairs({"stone","deepslate","tuff","andesite","diorite","granite",
    "dirt","calcite","sandstone","netherrack","blackstone","basalt",
    "cobblestone","cobbled_deepslate"}) do wall["minecraft:"..id]=true end
local function supply(name)
  for k=1,16 do
    local item=t.getItemDetail(k)
    if item and (item.name==name or (not name and filler[item.name])) then return k end
  end
end
local function closeRecess()
  local dir=s.recess
  local ok,b=inspect(dir)
  if not ok or fluid(b) then
    for _=1,3 do
      local slot=supply()
      if not slot then break end
      t.select(slot)
      t.place()
      ok,b=inspect(dir)
      if ok and not fluid(b) then break end
      sleep(0.2)
    end
    if not ok or fluid(b) then
      stop("Open torch recess! Seal it or add cobble, then miner resume")
    end
  end
  local placed=s.light and lights[b.name]==s.light.name
  if placed then s.light=nil end
  s.recess=nil
  save()
  return placed
end
local function inset(dir,name)
  if s.room or s.light.tried[dir] then return false end
  local x,z=s.x+dx[dir],s.z+dz[dir]
  if passage(x,s.y,z) or (x==0 and z==-1 and s.y==0) then return false end
  if s.chunk and not allowed(x,s.y,z) then return false end
  if not supply(name) or not supply() or not space() then return false end
  local ok,b=inspect(dir)
  if not ok or not wall[b.name] or (b.state and b.state.waterlogged) then return false end
  s.light.tried[dir]=true
  s.recess=dir
  save()
  if t.dig() then
    -- Check promptly for water, then allow time for slower lava ticks.
    for _=1,10 do
      sleep(0.2)
      ok,b=inspect(dir)
      if ok then break end
    end
    if not ok then
      local slot=supply(name)
      if slot then
        t.select(slot)
        t.place()
        sleep(0.4)
      end
    end
  end
  return closeRecess()
end
local function relocate()
  local light=s.light
  if not light or light.x~=s.x or light.y~=s.y or light.z~=s.z then return end
  local face=s.face
  local placed=inset((light.dir+R)%4,light.name) or inset((light.dir+L)%4,light.name)
  turn(face)
  print(placed and "Torch inset" or "No safe recess. Carrying torch")
  s.light=nil
  save()
end
local function step(dir,a,i,returning)
  local x,y,z=s.x+dx[dir],s.y+dy[dir],s.z+dz[dir]
  assert(inside(x,y,z),"Outside planned excavation")
  if link and link.protect(x,z) and (x~=0 or z~=0) then return false,"Protected FOB" end
  if not ensureFuel(returning and cost()+(link and #link.route or 0) or 1+a+i+reserve) then
    return false,"Low fuel: add coal or charcoal"
  end
  local tail=suffix[dir] or ""
  local action=dir==U and "up" or dir==D and "down" or "forward"
  local travel=stairs and s.routeDepth or depth
  local onStairs=travel>0 and math.max(a,s.a)<=2*travel and i==0 and s.i==0
  local failures=0
  for _=1,64 do
    local occupied,b=inspect(dir)
    if occupied and lights[b.name] and s.kind~="test" then
      if not space() then return false,returning and "Make room for torch" or "unload" end
      local forward=heading
      if stairs or a<=2*depth and i==0 then
        local k=i>0 and s.d+1 or math.ceil(a/2)
        forward=path[k].dir
      end
      local dug,err=t["dig"..tail]()
      if not dug then return false,err or "Cannot collect torch" end
      s.light={x=x,y=y,z=z,name=lights[b.name],dir=forward,tried={}}
      save()
    elseif occupied and (onStairs or (s.raising and y<s.h-1-(s.d+1))) then
      return false,"Stair route blocked by "..b.name
    elseif occupied and not fluid(b) then
      if protected(b) or (returning and not falling(b)) then
        return false,"Blocked by "..b.name
      end
      if not returning and not space() then return false,"unload" end
      local ok,err=t["dig"..tail]()
      if not ok then return false,err or "Dig failed" end
      if ore(b) then record(x,y,z,b.name) end
      if falling(b) then sleep(0.45) end
    else
      local ok,err=act(action,x,y,z,s.face,a,i)
      if ok then relocate(); return true end
      failures=failures+1
      if failures>=6 then return false,err or "Movement blocked" end
      sleep(0.4)
    end
  end
  return false,"Falling column retry limit"
end
local function lane(n)
  if s.room and n>2*depth then
    local i=n-2*depth
    return assert(tonumber(s.room.home:sub(i,i)))
  end
  if not stairs and n>2*depth then return heading end
  return n%2==0 and D or path[(n+1)/2].dir
end
local function slice(i)
  if stairs and i==1 then return path[s.d+1].dir end
  return route[i]
end
local function recall(reason)
  if link and (reason=="Add cobblestone or cobbled deepslate" or reason=="Low fuel: add coal or charcoal") then
    reason="unload"
  end
  if s.mode=="mine" then s.goal=s.i end
  if reason=="unload" then
    local here=s.d..":"..s.goal
    s.trips=(s.lastTrip==here and s.trips or 0)+1
    s.lastTrip=here
    if s.trips>=3 then
      reason="No progress after 3 unloads. Check gravel and inventory"
      s.trips=0
    end
  end
  s.mode="return"
  s.reason=reason
  save()
  print("Returning",cost(),reason)
end
local function must(ok,err)
  if not ok then status(); stop(err..". Fix obstruction/supplies, then miner resume") end
end
local function nextLeg(atSurface)
  local r=s.room
  if not r or not r.legs or (s.reason~="Complete" and s.reason~="Range limit") then return false end
  local leg=r.legs[r.leg]
  if not atSurface and (r.probe or r.leg==#r.legs) then return false end
  assert((leg.limit and r.probe) or (s.d==s.len and leg.reached==(leg.range or r.range)),"Incomplete spoke")
  leg.complete=true
  print(leg.name,"returned",atSurface and "to dock" or "to landing")
  if r.leg==#r.legs then return false end
  r.leg=r.leg+1
  leg=r.legs[r.leg]
  r.moves,r.home=leg.moves,""
  s.len,s.d,s.goal,s.i=#r.moves,0,0,0
  s.reason,s.lastTrip,s.trips=nil,nil,0
  s.mode=atSurface and "start" or "mine"
  plan()
  save()
  print("Next direction",leg.name)
  if atSurface then sleep(4) end
  return true
end
if s.recess then closeRecess() end
relocate()
if s.vein then
  finishVein()
  if cmd=="home" then must(seal()) end
end
if cmd=="home" and s.mode~="unload" then recall("Manual recall") end
while true do
  if s.mode=="start" or s.mode=="park" then
    local ok=storage()
    turn(F)
    if not ok then stop("Place input chest behind turtle, then miner resume") end
    if link then link.provision() end
    if depth>0 or stairs then s.routeDock=s.dock end
    if s.kind~="test" and not space() then stop("Leave at least two empty slots") end
    s.pack=manifest()
    local nextMove=s.kind=="test" and 0 or 1
    if not ensureFuel(2*(frontier()+s.goal+nextMove)+reserve) then
      stop("Need more fuel or a shorter route. Add coal, then miner resume")
    end
    if link then link.travel(false) end
    s.mode="out"; s.reason=nil; save()
  elseif s.mode=="out" then
    local ok,err
    if s.a<frontier() then ok,err=step(lane(s.a+1),s.a+1,0,false)
    elseif s.i<s.goal then ok,err=step(slice(s.i+1),s.a,s.i+1,false)
    else s.mode="mine"; save(); ok=true end
    if not ok then recall(err) end
  elseif s.mode=="mine" then
    local ok,why=true,nil
    if s.i>0 then ok,why=seal() end
    if s.d>=s.len and s.nextTunnel then
      -- The stair slice finishes on the landing. Keep the physical path
      -- and cargo manifest while switching to horizontal excavation.
      assert(s.x==path[s.len].x and s.y==-s.len and s.z==path[s.len].z and s.a==2*s.len,"Landing mismatch")
      local job=s.nextTunnel
      s.kind,s.w,s.h,s.len="mine",job.w,job.h,job.len
      s.d,s.i,s.goal,s.nextTunnel,s.lastTrip=0,0,0,nil,nil
      plan()
      save()
      print("Starting tunnel at Y",dockY-depth)
    elseif s.d>=s.len then recall("Complete")
    elseif not ok then recall(why)
    elseif s.i==#route then
      s.d=s.d+1
      if s.room then
        finishColumn()
        advanceRing()
        plan()
      elseif stairs then
        s.routeDepth=math.max(s.routeDepth,s.d)
        s.routeDock=s.dock
      else
        s.cuts=s.cuts or {}
        local key=(s.left and depth>0 and "left:" or "")..depth..":"..s.w..":"..s.h
        local old=s.cuts[key]
        if not old or old.len<s.d then
          s.cuts[key]={depth=depth,w=s.w,h=s.h,len=s.d,left=s.left}
        end
      end
      s.a=frontier()
      s.i,s.goal=0,0
      save()
      print("Slice",s.d,"/",s.len,"Home",cost(),"Fuel",t.getFuelLevel())
    elseif not space() then recall("unload")
    else
      ok,why=step(slice(s.i+1),s.a,s.i+1,false)
      if not ok and s.room and s.room.probe and why=="Cannot leave loaded world" then
        local leg=s.room.legs[s.room.leg]
        local wx,wz=world(s.chunk,s.x,s.z)
        leg.limit=wx.." "..wz
        print(leg.name,"last reachable X Z",leg.limit)
        why="Range limit"
      end
      if not ok then recall(why) end
    end
  elseif s.mode=="return" then
    if s.i>0 then must(step(opposite[slice(s.i)],s.a,s.i-1,true))
    elseif s.a==2*depth and nextLeg(false) then
      -- Excavation turns at the landing. Probes continue up to the dock.
    elseif s.a>0 then must(step(opposite[lane(s.a)],s.a-1,0,true))
    else s.mode="unload"; save() end
  elseif s.mode=="unload" then
    if s.kind=="test" then
      local ok=storage()
      turn(F)
      if not ok then stop("Check dock chest, then miner resume") end
      s.mode="done"; save()
      pcall(atDock)
      if s.reason=="Complete" then print("Route OK. Back at dock.")
      else print("Route test failed:",s.reason) end
      return
    end
    unload()
    pcall(atDock)
    if nextLeg(true) then
      -- Begin the next probe with a fresh inventory manifest.
    elseif (s.d==s.len and not s.nextTunnel and s.reason=="Complete")
        or (s.room and s.room.probe and s.reason=="Range limit") then
      s.mode="done"; save(); status(); return true
    else
      s.mode="park"; save()
      if s.reason~="unload" then status(); print("At dock. Use miner resume"); return false,s.reason end
    end
  else stop("Invalid job state") end
end
