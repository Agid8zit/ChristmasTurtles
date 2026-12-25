-- ChristmasTurtles mining startup
if os.getComputerID()~=6 then return end
assert(fs.exists("/scout.lua"),"Missing /scout.lua")
if shell.openTab and (...)~="run" then
  local tab=shell.openTab("/"..fs.combine("",shell.getRunningProgram()),"run")
  if tab and multishell then multishell.setTitle(tab,"mining") end
  return
end
local function ready()
  local wired=false
  for _,side in ipairs(redstone.getSides()) do
    local p=peripheral.wrap(side)
    if p and p.isWireless and not p.isWireless() then wired=true; break end
  end
  if not wired then return false end
  return peripheral.isPresent("minecraft:chest_15")
end
print("mining: waiting for wired modem and kit chest 15")
while true do
  local ok,found=pcall(ready)
  if ok and found then break end
  sleep(2)
end
shell.run("/scout.lua","base","15")
