-- ChristmasTurtles stress controller 0.1
-- Dedicated computer. Left and right feed Create Connected inverted clutches.
local cmd,a,sa,b,sb,delay,gaugeName=...
local sides={"left","right"}
local function off()
  for _,side in ipairs(sides) do redstone.setOutput(side,false) end
end
if cmd=="off" then off() print("Both branches off") return end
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
    elseif p and p.list and p.size then
      table.insert(lines,name.." ("..p.size()..")")
    end
  end
  textutils.pagedPrint(#lines>0 and table.concat(lines,"\n") or "No gauges or inventories")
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
  print("stress check or stress run followed by")
  print("<left chest> <SU> <right chest> <SU>")
  print("[drain seconds] [gauge]")
  return
end
local function branch(side,name,su)
  assert(name and tonumber(su) and tonumber(su)>0,"Need chest and positive SU per branch")
  if name:match("^%d+$") then name="minecraft:chest_"..name end
  local box=peripheral.wrap(name)
  assert(box and box.size and box.list,"Missing input "..name)
  return {side=side,name=name,cost=tonumber(su),box=box,on=false}
end
local function control()
  local dry=cmd=="check"
  if not dry then off() end
  local lanes={branch("left",a,sa),branch("right",b,sb)}
  assert(lanes[1].name~=lanes[2].name,"Choose two different buffers")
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
      lane.wants=next(contents)~=nil
      if lane.on then
        if lane.wants then lane.untilTime=nil
        elseif not lane.untilTime then lane.untilTime=now+drain end
        if not lane.wants and now>=lane.untilTime then
          redstone.setOutput(lane.side,false)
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
            redstone.setOutput(lane.side,true)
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
