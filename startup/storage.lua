-- ChristmasTurtles storage startup
if os.getComputerID()~=4 then return end
assert(fs.exists("/sorter.lua"),"Missing /sorter.lua")
if shell.openTab and (...)~="run" then
  local tab=shell.openTab("/"..fs.combine("",shell.getRunningProgram()),"run")
  if tab and multishell then multishell.setTitle(tab,"storage") end
  return
end
local relay=true
local relayName=nil -- Set to the storage relay name when several are wired.
local function ready()
  local wired=false
  for _,side in ipairs(redstone.getSides()) do
    local p=peripheral.wrap(side)
    if p and p.isWireless and not p.isWireless() then wired=true; break end
  end
  if not wired then return false end
  if not relay then return true end
  if relayName then return peripheral.getType(relayName)=="redstone_relay" end
  local count=0
  for _,n in ipairs(peripheral.getNames()) do
    if peripheral.getType(n)=="redstone_relay" then count=count+1 end
  end
  return count==1
end
print("storage: waiting for wired modem and storage relay")
while true do
  local ok,found=pcall(ready)
  if ok and found then break end
  sleep(2)
end
if not relay then shell.run("/sorter.lua","managed")
elseif relayName then shell.run("/sorter.lua","managed","relay",relayName)
else shell.run("/sorter.lua","managed","relay") end
