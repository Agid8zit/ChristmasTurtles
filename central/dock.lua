-- Read-only check for an adjacent computer or turtle.
print("Base ID: " .. os.getComputerID())
local found = false
for _, side in ipairs(redstone.getSides()) do
  local device = peripheral.wrap(side)
  if device and device.getID and device.isOn then
    found = true
    print(side .. ": " .. peripheral.getType(side))
    print("ID: " .. tostring(device.getID()) ..
      (device.isOn() and " (on)" or " (off)"))
    if device.getLabel then print(device.getLabel() or "Unlabelled") end
  end
end
if not found then print("No adjacent computer or turtle found.") end
