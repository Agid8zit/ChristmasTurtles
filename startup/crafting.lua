-- ChristmasTurtles crafting startup
if os.getComputerID()~=5 then return end
assert(fs.exists("/orders.lua"),"Missing /orders.lua")
if shell.openTab and (...)~="run" then
  local tab=shell.openTab("/"..fs.combine("",shell.getRunningProgram()),"run")
  if tab and multishell then multishell.setTitle(tab,"crafting") end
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
print("crafting: waiting for wired modem")
while true do
  local ok,found=pcall(ready)
  if ok and found then break end
  sleep(2)
end
shell.run("/orders.lua")
