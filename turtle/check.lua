-- Read-only equipment, fuel and inventory check.
if not turtle then error("Run check on the turtle.", 0) end
print("Turtle ID: " .. os.getComputerID())
print("Fuel: " .. turtle.getFuelLevel() .. "/" .. turtle.getFuelLimit())
local function equipment(side, getter)
  if not getter then print(side .. ": unknown") return end
  local item = getter()
  print(side .. ": " .. (item and item.name or "empty"))
end
equipment("Left", turtle.getEquippedLeft)
equipment("Right", turtle.getEquippedRight)
local free = 0
for slot = 1, 16 do
  if turtle.getItemCount(slot) == 0 then free = free + 1 end
end
print("Free slots: " .. free .. "/16")
