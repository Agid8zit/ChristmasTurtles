-- ChristmasTurtles FOB installer. Run locally on one idle computer at a time.
local role=...
local id=os.getComputerID()
local root="https://raw.githubusercontent.com/Agid8zit/ChristmasTurtles/main/"
local jobs={}
local function add(src,version)
  jobs[#jobs+1]={src=src,path="/"..src:match("[^/]+$"),version=version}
end
if turtle then
  assert(role=="attendant" or role=="worker","Specify attendant or worker")
  add("turtle/fob.lua","FOB 0.1")
  if role=="worker" then
    add("turtle/scout.lua","scout 0.11")
    add("turtle/miner.lua","miner 1.13")
  end
elseif id==0 then add("central/orders.lua","workshop 1.7")
elseif id==4 then add("central/sorter.lua","sorter v3.5")
elseif id==6 then add("turtle/scout.lua","scout 0.11")
else error("Use on Central, Storage, Mining or a turtle") end
local stamp=tostring(os.epoch("utc"))
local total=0
for _,j in ipairs(jobs) do
  print("Checking "..j.path)
  local h,err=http.get(root..j.src)
  assert(h,err or "Download failed")
  j.data=h.readAll()
  h.close()
  assert(j.data:sub(1,120):find(j.version,1,true),"Unexpected version. Retry when GitHub cache refreshes.")
  assert(load(j.data,"@"..j.path,"t",_ENV))
  total=total+#j.data+512
end
local free=fs.getFreeSpace("/")
assert(free=="unlimited" or free>total+4096,"Free disk space before updating")
for _,j in ipairs(jobs) do
  j.tmp=j.path..".new-"..stamp
  local f=assert(fs.open(j.tmp,"w"))
  f.write(j.data)
  f.close()
  f=assert(fs.open(j.tmp,"r"))
  local saved=f.readAll()
  f.close()
  assert(saved==j.data,"Write failed. Check "..j.tmp)
end
for _,j in ipairs(jobs) do
  if fs.exists(j.path) then fs.move(j.path,j.path..".bak-"..stamp) end
  fs.move(j.tmp,j.path)
end
if turtle then
  assert(shell.run("/fob.lua","install",role))
  print(role=="worker" and "Run fob worker at the FOB" or "Run fob test <worker ID>, then fob attendant")
else
  print(({[0]="Run bg orders",[4]="Restart sorter managed with your usual relay settings",[6]="Run scout base 15"})[id])
end
