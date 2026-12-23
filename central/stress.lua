-- ChristmasTurtles stress controller 0.2
-- Create Connected inverted clutches on a computer or named relay.
local args={...}
local output=redstone
local relayName
if args[1]=="relay" then
  table.remove(args,1)
  relayName=assert(table.remove(args,1),"stress relay <ID> <command>")
  if relayName:match("^%d+$") then relayName="redstone_relay_"..relayName end
  output=peripheral.wrap(relayName)
  assert(output and peripheral.hasType(relayName,"redstone_relay"),"Relay missing. Run stress scan")
  print("Relay: "..relayName)
end
local cmd,a,sa,b,sb,delay,gaugeName=table.unpack(args)
local sides={"left","right"}
local faces={left=true,right=true,front=true,back=true,top=true,bottom=true}
local single=(cmd=="run" or cmd=="check") and faces[a] and b and tonumber(b)
if single then
  sides={a}
  a,sa,b,sb,delay,gaugeName=sa,b,nil,nil,sb,delay
end
local function set(side,value)
  output.setOutput(side,value)
  if relayName then assert(output.getOutput(side)==value,"Relay did not switch "..side) end
end
local function off()
  local problem
  for _,side in ipairs(sides) do
    local ok,err=pcall(set,side,false)
    if not ok then problem=err end
  end
  if problem then error(problem,0) end
end
if cmd=="off" then
  if a then assert(faces[a],"Unknown face") sides={a} end
  off() print("Off: "..table.concat(sides,", ")) return
end
local function gauge(p)
  return p and p.getStress and p.getStressCapacity
end
local function findGauge()
  if gaugeName then
    local p=peripheral.wrap(gaugeName)
    assert(gauge(p),"Check gauge name")
    return p
  end
  local found
  for _,name in ipairs(peripheral.getNames()) do
    local p=peripheral.wrap(name)
    if gauge(p) then
      assert(not found,"Several gauges. Specify one by name.")
      found=p
    end
  end
  return assert(found,"No Stressometer. Check modem sharing.")
end
local function readGauge(p)
  local used,capacity=p.getStress(),p.getStressCapacity()
  assert(type(used)=="number" and type(capacity)=="number" and used>=0 and capacity>=0,
    "Invalid stress readings")
  return used,capacity
end
if cmd=="scan" then
  local names=peripheral.getNames()
  table.sort(names)
  local lines={}
  for _,name in ipairs(names) do
    local p=peripheral.wrap(name)
    if gauge(p) then
      local used,cap=readGauge(p)
      table.insert(lines,name.." "..used.."/"..cap.." SU")
    elseif p and p.setOutput and p.getOutput then
      table.insert(lines,name.." outputs L="..tostring(p.getOutput("left")).." R="..tostring(p.getOutput("right")))
    elseif p and p.list and p.size then
      table.insert(lines,name.." ("..p.size()..")")
      if name:find("millstone",1,true) then
        local v=p.list()[1]
        table.insert(lines,"  Input 1: "..(v and (v.count.." "..v.name) or "empty"))
      end
    end
  end
  textutils.pagedPrint(#lines>0 and table.concat(lines,"\n") or "No gauges or inventories")
  return
end
if cmd=="test" then
  assert(faces[a],"Specify a face, e.g. test left")
  assert(not output.getOutput(a),"Face already powered")
  gaugeName=sa
  local p=findGauge()
  local base,cap=readGauge(p)
  assert(cap>0 and base<cap,"Check generator and gauge")
  local ok,err=pcall(function()
    print("Testing "..a.." for 3 seconds")
    set(a,true)
    local peak=0
    for i=1,12 do
      sleep(0.25)
      local used,capacity=readGauge(p)
      assert(capacity>0 and used<=capacity,"Overload during test")
      peak=math.max(peak,used-base)
    end
    print("Peak increase: "..peak.." SU")
  end)
  set(a,false)
  if not ok then error(err,0) end
  return
end
if cmd=="meter" then
  gaugeName=a
  local p=findGauge()
  local last
  while true do
    local used,cap=readGauge(p)
    local line=("%g / %g SU, %g free"):format(used,cap,cap-used)
    if last~=line then print(line) last=line end
    sleep(0.5)
  end
end
if cmd~="run" and cmd~="check" then
  print("stress scan | meter [gauge] | off")
  print("stress relay <ID> test <face>")
  print("stress relay <ID> run <face> mill <SU>")
  print("stress check or stress run followed by")
  print("<left chest> <SU> <right chest> <SU>")
  print("[drain seconds] [gauge]")
  return
end
local function branch(side,name,su)
  assert(name and tonumber(su) and tonumber(su)>0,"Need chest and positive SU per branch")
  if name=="mill" then
    local match
    for _,n in ipairs(peripheral.getNames()) do
      if n:match("^create:millstone_%d+$") then
        assert(not match,"Several mills. Give full name.")
        match=n
      end
    end
    name=assert(match,"No wired millstone. Run stress scan")
  end
  if name:match("^%d+$") then name="minecraft:chest_"..name end
  local box=peripheral.wrap(name)
  assert(box and box.size and box.list,"Missing input "..name)
  local mill=name:match("^create:millstone_%d+$") or peripheral.getType and peripheral.getType(name)=="create:millstone"
  if mill then assert(box.size()==10,"Unexpected mill slots. Inspect before running.") end
  print(side.." <- "..name..(mill and " slot 1" or " all slots"))
  return {side=side,name=name,cost=tonumber(su),box=box,on=false,mill=mill}
end
local function control()
  local dry=cmd=="check"
  if not dry then off() end
  local lanes={branch(sides[1],a,sa)}
  if not single then
    lanes[2]=branch("right",b,sb)
    assert(lanes[1].name~=lanes[2].name,"Choose two different buffers")
  end
  local drain=tonumber(delay or "8")
  assert(drain and drain>=1 and drain<=600,"Drain time must be 1-600 seconds")
  local p=findGauge()
  if not dry then sleep(1) end
  local baseline=readGauge(p)
  local last
  while true do
    local now=os.clock()
    local used,cap=readGauge(p)
    assert(cap>0 and used<=cap,"No capacity or overload. Inspect shaft before restarting.")
    local change=false
    local committed=0
    for _,lane in ipairs(lanes) do
      local contents=lane.box.list()
      assert(type(contents)=="table","Cannot read "..lane.name)
      if lane.mill then lane.wants=contents[1]~=nil
      else lane.wants=next(contents)~=nil end
      if lane.on then
        if lane.wants then lane.untilTime=nil
        elseif not lane.untilTime then lane.untilTime=now+drain end
        if not lane.wants and now>=lane.untilTime then
          set(lane.side,false)
          lane.on=false
          change=true
          print(lane.side.." stopped")
        else
          committed=committed+lane.cost
        end
      end
    end
    -- Never assume a newly engaged clutch has registered at the gauge yet.
    -- Wait for the shaft to settle before each new admission.
    local budget=cap*0.90-math.max(used,baseline+committed)
    local result={}
    for i,lane in ipairs(lanes) do
      local state=lane.on and (lane.wants and "RUN" or "DRAIN") or "idle"
      if lane.wants and not lane.on then
        state="queued"
        if not change and lane.cost<=budget then
          if dry then
            state="first"
          else
            set(lane.side,true)
            lane.on=true
            lane.untilTime=nil
            state="RUN"
          end
          change=true
        end
        -- Reserve the next available capacity for the higher priority
        -- request unless it cannot fit even on an otherwise empty shaft.
        if lane.cost<=cap*0.90-baseline then change=true else state="too large" end
      end
      result[i]=lane.side.." "..state
    end
    local line=("%g/%g SU"):format(used,cap).."  "..table.concat(result,"  ")
    if line~=last then print(line) last=line end
    if dry then print("Read only. No signals changed.") return end
    sleep(change and 1 or 0.25)
  end
end
local ok,err=pcall(control)
if cmd=="run" then off() end
if not ok then error(err,0) end
