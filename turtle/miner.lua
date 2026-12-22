-- ChristmasTurtles miner 1.3. Local coordinates: +X right, +Y up, +Z forward.
-- Start facing the dig with an inventory behind you. No GPS or modem needed.
local cmd, p1, p2, p3 = ...
local t = assert(turtle, "Run on a mining turtle")
local files = {"/ct-miner-a", "/ct-miner-b"}
local reserve = 16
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
local function save()
  s.seq=s.seq+1
  local f=assert(fs.open(files[1+s.seq%2],"w"))
  f.write(textutils.serialize(s))
  f.close()
end
local function stop(msg) error(msg,0) end
local function cost() return s.a+s.i end
local function status()
  if not s then print("No job") return end
  print(s.mode,s.kind,s.w.."x"..s.h.."x"..s.len)
  print("Slices complete",s.d,"Moves",s.steps)
  print("Position R/up/fwd",s.x,s.y,s.z,"Facing",s.face)
  print("Fuel",t.getFuelLevel(),"Home moves",cost())
  if s.deposited then print("Deposited this job",s.deposited) end
  if s.reason then print(s.reason) end
  if s.pending then
    print("Uncertain action: "..s.pending.action)
    print("Before shown above. After:",s.pending.x,s.pending.y,s.pending.z,s.pending.face)
  end
end
if cmd=="version" then print("Miner 1.3") return end
if cmd=="status" then status() return end
local function number(value,limit)
  local n=tonumber(value)
  assert(n and n%1==0 and n>=1 and n<=limit,"Expected whole number 1-"..limit)
  return n
end
local function idle()
  return not s or (not s.pending and (s.mode=="done" or s.mode=="cancelled"))
end
if cmd=="route" then
  if p1 then
    assert(idle(),"Finish or cancel the active job at the dock first")
    assert(not p2,"Usage: miner route [steps|clear]")
    local depth=p1=="clear" and 0 or number(p1,384)
    s=s or {seq=0,mode="cancelled",kind="route",w=0,h=0,len=0,x=0,y=0,z=0,
            face=0,steps=0,d=0,a=0,i=0,goal=0}
    s.routeDepth,s.routeDock=depth,nil
    save()
  end
  if not s or s.routeDepth==0 then
    print("No stairs saved. Use miner route <steps>")
  else
    print("From dock: forward and down",s.routeDepth,"times")
    print("Stair round trip:",4*s.routeDepth,"fuel")
    print("Use miner test before mining")
  end
  return
end
if cmd=="reset" and p1=="dock" then
  assert(s,"No saved job")
  print("Only if physically at the original dock,")
  print("facing the original dig direction.")
  print("Discard current job? Type RESET")
  if read()~="RESET" then return end
  s={seq=s.seq,mode="cancelled",kind="reset",w=0,h=0,len=0,x=0,y=0,z=0,
     face=0,steps=0,d=0,a=0,i=0,goal=0,routeDepth=s.routeDepth,routeDock=s.routeDock}
  save()
  print("Job cleared. Start again from dock.")
  return
end
if not ({stairs=true,tunnel=true,mine=true,test=true,resume=true,home=true,cancel=true})[cmd] then
  print("miner stairs <steps>")
  print("miner route [steps|clear] | miner test")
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
  assert(s and cost()==0 and s.face==0,"Cancel only at dock facing forward")
  s.mode="cancelled"; s.reason=nil; save()
  print("Cancelled at dock")
  return
end
if cmd=="stairs" or cmd=="tunnel" or cmd=="mine" or cmd=="test" then
  assert(idle(),"Existing job: miner status")
  local depth=s and s.routeDepth or 0
  local below=cmd=="mine" or cmd=="test"
  assert(not below or depth>0,"No saved stairs. Run miner route <steps>")
  local stairs=cmd=="stairs"
  local w=(stairs or cmd=="test") and 1 or number(p1,128)
  local h=stairs and 3 or cmd=="test" and 1 or number(p2,128)
  local len=cmd=="test" and 0 or number(stairs and p1 or p3,stairs and 384 or 10000)
  assert(w*h<=1024,"Maximum 1024 blocks per slice")
  s={seq=s and s.seq or 0,kind=cmd,w=w,h=h,len=len,mode="start",
     routeDepth=depth,routeDock=s and s.routeDock,dock=below and s.routeDock or nil,
     x=0,y=0,z=0,face=0,steps=0,d=0,a=0,i=0,goal=0}
  save()
else
  assert(s and s.mode~="cancelled" and s.mode~="done","No unfinished job")
end
local stairs=s.kind=="stairs"
local stride=stairs and 2 or 1
local depth=(s.kind=="mine" or s.kind=="test") and s.routeDepth or 0
-- Count both moves of every stair on every trip, including unload/resume.
local function frontier() return 2*depth+s.d*stride end
-- a = moves along the completed central lane; i = moves within this slice.
-- Each slice ends at its lower left. Compress the return path at that point.
local F,R,B,L,U,D=0,1,2,3,4,5
local opposite={[F]=B,[R]=L,[B]=F,[L]=R,[U]=D,[D]=U}
local dx={[F]=0,1,0,-1,0,0}
local dy={[F]=0,0,0,0,1,-1}
local dz={[F]=1,0,-1,0,0,0}
local route={F}
local function add(dir,n) for _=1,n do route[#route+1]=dir end end
if stairs then
  add(D,1); add(U,2); add(D,2)
else
  for x=0,s.w-1 do
    if x>0 then add(R,1) end
    add(x%2==0 and U or D,s.h-1)
  end
  if s.w%2==1 then add(D,s.h-1) end
  add(L,s.w-1)
end
local function inside(x,y,z)
  if z==0 then return x==0 and y==0 end
  if z>0 and z<=depth then return x==0 and (y==-z or y==1-z) end
  local base=stairs and -z or -depth
  return z>depth and z<=depth+s.len and x>=0 and x<s.w and y>=base and y<base+s.h
end

-- Journal every turn and translation. A crash between the two writes
-- makes the position ambiguous, so never automatically replay that move.
local function act(action,x,y,z,face,a,i)
  s.pending={action=action,x=x,y=y,z=z,face=face}
  save()
  local ok,err=t[action]()
  if ok then
    s.x,s.y,s.z,s.face=x,y,z,face
    if a then s.a,s.i,s.steps=a,i,s.steps+1 end
  end
  s.pending=nil
  save()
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
local function protected(b)
  local id=b.name
  return id=="minecraft:bedrock" or id:match("^computercraft:")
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
local function patch(dir)
  local x,y,z=s.x+dx[dir],s.y+dy[dir],s.z+dz[dir]
  assert(not inside(x,y,z),"Refusing to seal passage")
  -- A straight tunnel may share its first few floor cells with the stairs.
  if s.kind=="tunnel" and x==0 and z<=s.routeDepth and y>=-z and y<=2-z then
    return true
  end
  local ok,b=inspect(dir)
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
  local bottom=stairs and -s.z or -depth
  for _,dir in ipairs({D,U,L,R}) do
    if (dir==D and s.y==bottom) or (dir==U and s.y==bottom+s.h-1)
        or (dir==L and s.x==0) or (dir==R and s.x==s.w-1) then
      local ok,why=patch(dir)
      if not ok then return false,why end
    end
  end
  return true
end
local function step(dir,a,i,returning)
  local x,y,z=s.x+dx[dir],s.y+dy[dir],s.z+dz[dir]
  assert(inside(x,y,z),"Outside planned excavation")
  if not ensureFuel(returning and cost() or 1+a+i+reserve) then
    return false,"Low fuel: add coal or charcoal"
  end
  local tail=suffix[dir] or ""
  local action=dir==U and "up" or dir==D and "down" or "forward"
  local onStairs=depth>0 and math.max(a,s.a)<=2*depth and i==0 and s.i==0
  local failures=0
  for _=1,64 do
    local occupied,b=inspect(dir)
    if occupied and onStairs then
      return false,"Stair route blocked by "..b.name
    end
    if occupied and not fluid(b) then
      if protected(b) or (returning and not falling(b)) then
        return false,"Blocked by "..b.name
      end
      if not returning and not space() then return false,"unload" end
      local ok,err=t["dig"..tail]()
      if not ok then return false,err or "Dig failed" end
      if falling(b) then sleep(0.45) end
    else
      local ok,err=act(action,x,y,z,s.face,a,i)
      if ok then return true end
      failures=failures+1
      if failures>=6 then return false,err or "Movement blocked" end
      sleep(0.4)
    end
  end
  return false,"Falling column retry limit"
end
local function lane(n)
  return (stairs or n<=2*depth) and n%2==0 and D or F
end
local function recall(reason)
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
if cmd=="home" and s.mode~="unload" then recall("Manual recall") end
while true do
  if s.mode=="start" or s.mode=="park" then
    local ok=storage()
    turn(F)
    if not ok then stop("Place input chest behind turtle, then miner resume") end
    if depth>0 then s.routeDock=s.dock end
    if s.kind~="test" and not space() then stop("Leave at least two empty slots") end
    s.pack=manifest()
    local nextMove=s.kind=="test" and 0 or 1
    if not ensureFuel(2*(frontier()+s.goal+nextMove)+reserve) then
      stop("Need more fuel or a shorter route. Add coal, then miner resume")
    end
    s.mode="out"; s.reason=nil; save()
  elseif s.mode=="out" then
    local ok,err
    if s.a<frontier() then ok,err=step(lane(s.a+1),s.a+1,0,false)
    elseif s.i<s.goal then ok,err=step(route[s.i+1],s.a,s.i+1,false)
    else s.mode="mine"; save(); ok=true end
    if not ok then recall(err) end
  elseif s.mode=="mine" then
    local ok,why=true,nil
    if s.i>0 then ok,why=seal() end
    if s.d>=s.len then recall("Complete")
    elseif not ok then recall(why)
    elseif s.i==#route then
      s.d=s.d+1
      s.a=frontier()
      s.i,s.goal=0,0
      save()
      print("Slice",s.d,"/",s.len,"Home",cost(),"Fuel",t.getFuelLevel())
    elseif not space() then recall("unload")
    else
      ok,why=step(route[s.i+1],s.a,s.i+1,false)
      if not ok then recall(why) end
    end
  elseif s.mode=="return" then
    if s.i>0 then must(step(opposite[route[s.i]],s.a,s.i-1,true))
    elseif s.a>0 then must(step(opposite[lane(s.a)],s.a-1,0,true))
    else s.mode="unload"; save() end
  elseif s.mode=="unload" then
    if s.kind=="test" then
      local ok=storage()
      turn(F)
      if not ok then stop("Check dock chest, then miner resume") end
      s.mode="done"; save()
      if s.reason=="Complete" then print("Route OK. Back at dock.")
      else print("Route test failed:",s.reason) end
      return
    end
    unload()
    if s.d==s.len then
      if stairs then s.routeDepth,s.routeDock=s.len,s.dock end
      s.mode="done"; save(); status(); return
    end
    s.mode="park"; save()
    if s.reason~="unload" then status(); print("At dock. Use miner resume"); return end
  else stop("Invalid job state") end
end
