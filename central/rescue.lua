-- ChristmasTurtles: read-only FOB recovery survey.
local names=peripheral.getNames()
table.sort(names)
local lines={}
local function line(s) lines[#lines+1]=s end
local count,drives,seen=0,0,{}
local function inspect(name)
  if peripheral.hasType(name,"turtle") then
    local p=assert(peripheral.wrap(name))
    local id=p.getID()
    seen[id]=true
    count=count+1
    line(name.."  #"..id.." "..(p.isOn() and "ON" or "OFF"))
    local label=p.getLabel and p.getLabel()
    if label then line("  "..label) end
  elseif peripheral.hasType(name,"drive") then
    drives=drives+1
    line(name)
    if not disk.isPresent(name) then line("  Empty"); return end
    local path=disk.getMountPath(name)
    if not path then line("  No data mount"); return end
    line("  /"..path.."  disk ID "..tostring(disk.getID(name)))
    local flags={}
    for _,file in ipairs({"startup","startup.lua"}) do
      if fs.exists(fs.combine(path,file)) then flags[#flags+1]=file end
    end
    line("  "..(fs.isReadOnly(path) and "Read only" or "Writable").." / "..
      (#flags==0 and "no startup" or table.concat(flags,", ")))
  end
end
for _,name in ipairs(names) do
  local ok,err=pcall(inspect,name)
  if not ok then line(name.." "..tostring(err)) end
end
table.insert(lines,1,"Turtles "..count.." / Drives "..drives)
line(seen[1] and "Scout #1 visible" or "Scout #1 not visible")
textutils.pagedPrint(table.concat(lines,"\n"))
