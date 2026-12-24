-- ChristmasTurtles attendant 0.1. Local commissioning only.
local cmd=... or "status"
local id=os.getComputerID()
assert(turtle,"Run on the FOB attendant")
assert(id~=1,"Scout #1 is not the attendant")
local path="/startup/ct_attendant.lua"
local program="/attendant.lua"
local hook='if os.getComputerID()=='..id..' then shell.run("/attendant.lua","boot") end\n'
local function owned()
  if not fs.exists(path) then return false end
  local f=assert(fs.open(path,"r"))
  local match=f.readAll()==hook
  f.close()
  assert(match,"Startup file differs. Left untouched.")
  return true
end
if cmd=="install" then
  assert(fs.exists(program),"Install /attendant.lua first")
  assert(not fs.exists("/startup") or fs.isDir("/startup"),"Existing /startup file. Left untouched.")
  if not owned() then
    fs.makeDir("/startup")
    local f=assert(fs.open(path,"w"))
    f.write(hook)
    f.close()
    assert(owned())
  end
  print("Startup installed for #"..id)
  print("Run reboot to test")
elseif cmd=="remove" then
  if owned() then fs.delete(path) end
  print("Attendant startup disabled")
  return
elseif cmd~="boot" and cmd~="status" then
  print("attendant install | status | remove")
  return
end

local function report()
  local occupied=0
  for i=1,16 do if turtle.getItemCount(i)>0 then occupied=occupied+1 end end
  print("Fuel "..turtle.getFuelLevel().." / slots "..occupied)
  local p=peripheral.wrap("bottom")
  if not p or not p.getNameLocal or p.isWireless() then
    print("Need wired modem below")
  else
    local name=p.getNameLocal()
    print(name and ("Shared as "..name) or "Enable modem sharing")
    print(p.isPresentRemote("minecraft:chest_15") and "Kit chest online" or "No kit chest")
    local found=false
    for _,n in ipairs(p.getNamesRemote()) do
      if peripheral.hasType(n,"turtle") then
        local ok,other=pcall(p.callRemote,n,"getID")
        if ok and other==1 then found=true end
      end
    end
    print(found and "Scout #1 on wire" or "Scout #1 off wire")
  end
  local front=peripheral.wrap("front")
  if front and front.getID then print("Front ID #"..front.getID())
  else print("No computer in front") end
end
print("Attendant #"..id..(cmd=="boot" and " STARTUP OK" or " diagnostic"))
local ok,err=pcall(report)
if not ok then print("Dock check: "..tostring(err)) end
print("Idle. No movement or digging.")
