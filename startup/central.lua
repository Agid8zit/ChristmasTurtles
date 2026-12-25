-- ChristmasTurtles central startup
if os.getComputerID()~=0 then return end
assert(fs.exists("/orders.lua"),"Missing /orders.lua")
if shell.openTab and (...)~="run" then
  local tab=shell.openTab("/"..fs.combine("",shell.getRunningProgram()),"run")
  if tab and multishell then multishell.setTitle(tab,"central") end
  return
end
local function ready()
  local wired=false
  for _,side in ipairs(redstone.getSides()) do
    local p=peripheral.wrap(side)
    if p and p.isWireless and not p.isWireless() then wired=true; break end
  end
  if not wired then return false end
  return true
end
local function monitor()
  for _,n in ipairs(peripheral.getNames()) do
    if peripheral.hasType(n,"monitor") and peripheral.call(n,"isColor") then return true end
  end
end
print("Central waiting for wired modem")
while true do
  local ok,found=pcall(ready)
  if ok and found then break end
  sleep(2)
end
-- Wake only the three registered controllers once during this boot.
local wanted={[4]=true,[5]=true,[6]=true}
local function wake()
  for _,n in ipairs(peripheral.getNames()) do
    if peripheral.hasType(n,"computer") then
      local ok,id=pcall(peripheral.call,n,"getID")
      if ok and wanted[id] then
        local valid,on=pcall(peripheral.call,n,"isOn")
        if valid and (on or pcall(peripheral.call,n,"turnOn")) then wanted[id]=nil end
      end
    end
  end
end
parallel.waitForAny(function()
  print("Central waiting for advanced monitor")
  while true do
    local ok,found=pcall(monitor)
    if ok and found then break end
    sleep(2)
  end
  shell.run("/orders.lua")
end,function()
  for i=1,30 do
    pcall(wake)
    if not next(wanted) then break end
    sleep(2)
  end
  while true do sleep(3600) end
end)
