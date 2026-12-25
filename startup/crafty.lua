-- ChristmasTurtles crafty startup
if not turtle or not turtle.craft then return end
assert(fs.exists("/crafty.lua"),"Missing /crafty.lua")
local function ready()
  local p=peripheral.wrap("back")
  return p and p.getNameLocal and not p.isWireless() and p.getNameLocal()
end
print("crafty: waiting for shared back modem")
while true do
  local ok,found=pcall(ready)
  if ok and found then break end
  sleep(2)
end
shell.run("/crafty.lua","worker","furnace")
