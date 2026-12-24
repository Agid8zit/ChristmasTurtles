-- Portable wired modem switch for Create 6.0.10 + Create Connected 1.3.4.
-- At start the turtle occupies the future gap, looking at the full modem.
local mode,duration,extra=...
local t=assert(turtle,"Run on a mining turtle")
local modem="computercraft:wired_modem_full"
local parts={"create:deployer","create_connected:kinetic_battery","minecraft:cobblestone"}
local function matches(k,id)
  return id==parts[k] or (k==2 and id=="create_connected:charged_kinetic_battery")
end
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
  assert(item and matches(k,item.name),"Check recovered part "..k)
end
local function turnR() assert(t.turnRight()) end
local function turnL() assert(t.turnLeft()) end
local function move()
  assert(not t.inspect(),"Travel space occupied")
  assert(t.forward())
end
-- From the right side of the full modem, face the battery across one
-- empty block. The modem is now on the turtle's right, clear of the hand.
local function sense()
  assert(peripheral.getType("right")=="modem" and
    not peripheral.call("right","isWireless"),"No wired modem on right")
  return peripheral.call("right","getNameLocal")~=nil
end
local function switched(before,source)
  sleep(0.25)
  assert(sense()==before,"Sharing changed or sensor unavailable")
  print("Sensor OK",before and "on" or "off")
  if mode=="fit" then return end
  local torch=source=="minecraft:redstone_torch"
  local relay=source=="minecraft:cobblestone"
  local placed,above,advanced,matched=false,false,false,false
  local function descend()
    if advanced then assert(t.back()); advanced=false end
    if above then assert(t.down()); above=false end
  end
  local function drive()
    assert(not t.inspect(),"Power space occupied")
    t.select(4)
    if torch then
      -- Place from above so the torch stands on the floor instead of
      -- attaching to the battery, which it would then fail to power.
      assert(t.up()); above=true
      move(); advanced=true
      assert(not t.inspectDown(),"Torch space occupied")
      assert(t.placeDown(),"Torch needs a solid floor")
    else
      assert(t.place())
    end
    placed=true
    descend()
    check(source)
    if relay then rs.setOutput("front",true) end
    for i=1,60 do
      if sense()~=before then matched=true; break end
      sleep(0.05)
    end
  end
  local ok,why=pcall(drive)
  if relay then rs.setOutput("front",false) end
  descend()
  if placed then
    check(source)
    t.select(4)
    assert(t.dig(),"Remove power source manually")
  end
  if not ok then error(why,0) end
  print(matched and "Sharing changed" or "No change in 3s")
  sleep(0.25)
end
local function run()
  local auto=duration=="auto"
  assert((not extra or (extra=="spare" and mode=="on" and auto)) and (mode=="on" or mode=="off" or
         (mode=="fit" and (auto or not duration)) or (mode=="status" and not duration)),
         "rig status | fit [auto] | on/off [auto|seconds]")
  local pulse=auto and 0 or tonumber(duration or "1.2")
  assert(auto or (pulse and pulse>=0.1 and pulse<=2),"Use 0.1 to 2 seconds")
  local before=sharing()
  print("Sharing",before and "on" or "off")
  if mode=="status" or (mode~="fit" and before==(mode=="on")) then return end
  local source
  if auto then
    local item=t.getItemDetail(4)
    source=item and item.name
    assert(source=="minecraft:redstone_torch" or source=="minecraft:redstone_block"
      or source=="minecraft:cobblestone","Slot 4: redstone torch, redstone block or cobble")
  end
  local fuel=t.getFuelLevel()
  local needed=auto and (source=="minecraft:redstone_torch" and 16 or 12) or 8
  assert(fuel=="unlimited" or fuel>=needed,"Need "..needed.." fuel")
  for _,side in ipairs(rs.getSides()) do
    assert(not rs.getOutput(side),"Turn off turtle output: "..side)
  end
  for k,id in ipairs(parts) do
    local item=t.getItemDetail(k)
    assert(item and matches(k,item.name) and item.count>=1,"Slot "..k..": need "..id)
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
  elseif auto then
    turnR(); move(); turnL(); move(); turnR(); move()
    turnR(); turnR() -- (1,-1), looking toward the battery
    local ok,why=pcall(switched,before,source)
    if not ok then reason=tostring(why) end
    move() -- (1,0), looking at the battery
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
  if auto then print("Recovered level",check(parts[2]).level) end
  take(2)
  move()
  if auto and aligned and b.power==0 then turnR() end
  take(1)
  move(); turnL(); take(3)
  turnR(); turnR(); move()
  local after=sharing()
  print("Back at gap. Sharing",after and "on" or "off")
  if reason then error(reason,0) end
  if mode=="fit" then
    assert(before==after,"Sharing changed during dry run")
    print("Fit OK. No pulse sent.")
  else
    if extra=="spare" and not after then
      -- Only retry a completed pulse after cleanup and a verified gap pose.
      local spare=t.getItemDetail(15)
      assert(spare and matches(2,spare.name) and spare.count==1 and not t.getItemDetail(14)
        and t.getItemDetail(2).count==1,"Check spare and slots 2,14,15")
      t.select(2)
      assert(t.transferTo(14,1),"Cannot park primary")
      t.select(15)
      assert(t.transferTo(2,1),"Cannot load spare")
      extra=nil
      print("Still off. Trying spare once.")
      return run()
    end
    assert(after==(mode=="on"),"No change. Check charge, target and timing")
    print("Verified")
  end
end
local slot=t.getSelectedSlot()
local ok,err=pcall(run)
t.select(slot)
if not ok then error(err,0) end
