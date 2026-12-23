-- Portable wired modem switch for Create 6.0.10 + Create Connected 1.3.4.
-- At start the turtle occupies the future gap, looking at the full modem.
local mode,duration,extra=...
local t=assert(turtle,"Run on a mining turtle")
local modem="computercraft:wired_modem_full"
local parts={"create:deployer","create_connected:kinetic_battery","minecraft:cobblestone"}
local right={north="east",east="south",south="west",west="north"}
local function check(id)
  local ok,b=t.inspect()
  assert(ok and b.name==id,"Expected "..id.." in front")
  return b.state
end
local function sharing()
  local on=check(modem).peripheral
  assert(type(on)=="boolean","Cannot read sharing state")
  return on
end
local function put(k)
  assert(not t.inspect(),"Placement space occupied")
  t.select(k)
  assert(t.place())
  sleep(0.25)
  return check(parts[k])
end
local function take(k)
  check(parts[k])
  t.select(k)
  assert(t.dig())
  local item=t.getItemDetail(k)
  assert(item and item.name==parts[k],"Check recovered part "..k)
end
local function turnR() assert(t.turnRight()) end
local function turnL() assert(t.turnLeft()) end
local function move()
  assert(not t.inspect(),"Travel space occupied")
  assert(t.forward())
end
local function run()
  assert(not extra and (mode=="on" or mode=="off" or
         (not duration and (mode=="fit" or mode=="status"))),
         "rig status | fit | on [seconds] | off [seconds]")
  local pulse=tonumber(duration or "1.2")
  assert(pulse and pulse>=0.1 and pulse<=2,"Use 0.1 to 2 seconds")
  local before=sharing()
  print("Sharing",before and "on" or "off")
  if mode=="status" or (mode~="fit" and before==(mode=="on")) then return end
  local fuel=t.getFuelLevel()
  assert(fuel=="unlimited" or fuel>=8,"Need 8 fuel")
  for _,side in ipairs(rs.getSides()) do
    assert(not rs.getOutput(side),"Turn off turtle output: "..side)
  end
  for k,id in ipairs(parts) do
    local item=t.getItemDetail(k)
    assert(item and item.name==id and item.count==1,"Slot "..k..": one "..id)
  end
  -- Positive X is right of the starting pose, positive Z is behind.
  turnR(); turnR()
  -- CC tries the far face before the floor. Give it a horizontal face.
  move()
  local occupied=t.inspect()
  if occupied then
    assert(t.back())
    turnR(); turnR()
    error("Clear the second space behind me for the backstop",0)
  end
  put(3)
  assert(t.back())
  local d=put(1) -- (0,1), front points back at the gap
  print("Deployer",d.facing,"axis first",d.axis_along_first)
  if not right[d.facing] then
    take(1); move(); take(3); assert(t.back()); turnR(); turnR()
    error("Deployer still vertical. No pulse sent.",0)
  end
  turnL(); move(); move(); turnR(); move(); turnR() -- (2,1), looking left
  local b=put(2) -- (1,1), active shaft should point at the Deployer
  print("Battery",b.facing,"level",b.level)
  local horizontal=(d.facing=="north" or d.facing=="south")
  local aligned=right[b.facing]==d.facing and d.axis_along_first==horizontal
  local reason
  if not aligned then reason="Check shaft and facing"
  elseif b.power~=0 then reason="Battery has outside redstone"
  elseif mode~="fit" then
    -- Allow for spin-up. Long pulses may click twice, so verify after recovery.
    print("Battery pulse",pulse,"seconds")
    local ok,err=pcall(function()
      rs.setOutput("front",true)
      sleep(pulse)
    end)
    rs.setOutput("front",false)
    if not ok then error(err,0) end
    sleep(0.4)
  end
  take(2)
  move(); take(1)
  move(); turnL(); take(3)
  turnR(); turnR(); move()
  local after=sharing()
  print("Back at gap. Sharing",after and "on" or "off")
  if reason then error(reason,0) end
  if mode=="fit" then
    assert(before==after,"Sharing changed during dry run")
    print("Fit OK. No pulse sent.")
  else
    assert(after==(mode=="on"),"No change. Check charge, target and timing")
    print("Verified")
  end
end
local slot=t.getSelectedSlot()
local ok,err=pcall(run)
t.select(slot)
if not ok then error(err,0) end
