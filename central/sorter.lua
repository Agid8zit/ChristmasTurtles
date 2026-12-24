-- ChristmasTurtles sorter v3.5. Optional wired dock relay.
local version = "Sorter v3.5"
local cmd, name = ...
local args = {...}
local counter="sophisticatedstorage:chest_2"
local managed=cmd=="managed"
if managed then cmd="run" end
local config = "/sorter.cfg"
local cfg = {inputs={}, outputs={}, trigger="back"}
local sides = {}
for _, side in ipairs(redstone.getSides()) do sides[side] = true end

local function write(path, value)
  local f = assert(fs.open(path .. ".tmp", "w"))
  f.write(textutils.serialize(value))
  f.close()
  if fs.exists(path) then fs.delete(path) end
  fs.move(path .. ".tmp", path)
end

if fs.exists(config) then
  local f = assert(fs.open(config, "r"))
  cfg = textutils.unserialize(f.readAll())
  f.close()
  assert(type(cfg)=="table" and type(cfg.inputs)=="table"
    and type(cfg.outputs)=="table" and sides[cfg.trigger], "Invalid sorter.cfg")
elseif fs.exists(config .. ".tmp") then
  error("Check sorter.cfg.tmp before continuing")
end
cfg.taught = cfg.taught or {}
assert(type(cfg.taught)=="table", "Invalid sorter dictionary")

local function inventory(n)
  local p = peripheral.wrap(n)
  if p and p.size and p.list and p.getItemLimit then return p end
end

local function scan()
  local catalog = {}
  local names = peripheral.getNames()
  table.sort(names)
  for _, n in ipairs(names) do
    local ok, err = pcall(function()
      local p = inventory(n)
      if not p then return end
      local kind = peripheral.getType(n)
      local size = p.size()
      local limit = size > 0 and p.getItemLimit(1) or 0
      catalog[kind] = catalog[kind] or {}
      catalog[kind][n] = {slots=size, firstSlotLimit=limit}
      print(n .. " (" .. kind .. ")")
      print("  Slots: " .. size .. "  Slot 1 limit: " .. limit)
    end)
    if not ok then print(n, err) end
  end
  write("/sorter-catalog.txt", catalog)
  print("Inventory snapshot: /sorter-catalog.txt")
end

local function show()
  print("Trigger: " .. cfg.trigger)
  for _, n in ipairs(cfg.inputs) do print("IN  " .. n) end
  for _, out in ipairs(cfg.outputs) do
    print("OUT " .. out.name .. " " .. table.concat(out.rules, " "))
  end
end

local function check()
  local used, localOnly = {}, nil
  local function add(n)
    assert(n~=counter,"Pickup reserved. Use sorter remove "..counter)
    assert(not used[n], "Duplicate inventory: " .. n)
    used[n] = true
    local direct = sides[n] == true
    if localOnly == nil then localOnly = direct end
    assert(localOnly == direct, "Use only sides or only wired names")
  end
  for _, n in ipairs(cfg.inputs) do add(n) end
  for _, out in ipairs(cfg.outputs) do add(out.name) end
end

-- Test tag families as well as individual tags. Some packs provide only
-- specific tags such as c:ores/zinc. Explicit rules override categories.
local categories = {
  {rule="@minerals",
   tags="c:ores c:raw_materials c:ingots c:nuggets c:gems c:dusts c:plates minecraft:coals create:crushed_raw_materials",
   items="minecraft:coal minecraft:charcoal minecraft:flint minecraft:amethyst_shard minecraft:ancient_debris minecraft:netherite_scrap thaumaturge:amber thaumaturge:raw_cinnabar"},
  {rule="@organic",
   tags="minecraft:logs minecraft:planks minecraft:saplings minecraft:leaves minecraft:flowers minecraft:small_flowers minecraft:tall_flowers minecraft:wooden_slabs minecraft:wooden_stairs minecraft:wooden_fences c:seeds c:crops c:foods c:flowers c:stripped_logs c:stripped_woods",
   items="minecraft:stick minecraft:bamboo minecraft:sugar_cane minecraft:cactus minecraft:vine minecraft:kelp minecraft:moss_block minecraft:red_mushroom minecraft:brown_mushroom"},
  {rule="@rocks",
   tags="c:stones c:cobblestones c:gravels c:sands c:sandstone c:netherracks c:end_stones c:obsidians minecraft:stone_crafting_materials minecraft:stone_tool_materials minecraft:dirt minecraft:sand minecraft:terracotta minecraft:base_stone_overworld minecraft:base_stone_nether",
   items="minecraft:stone minecraft:cobblestone minecraft:cobbled_deepslate minecraft:deepslate minecraft:tuff minecraft:calcite minecraft:andesite minecraft:granite minecraft:diorite minecraft:dirt minecraft:gravel minecraft:sand minecraft:red_sand minecraft:clay minecraft:clay_ball minecraft:netherrack minecraft:basalt minecraft:blackstone minecraft:end_stone minecraft:dripstone_block minecraft:pointed_dripstone minecraft:obsidian create:asurine create:crimsite create:ochrum create:veridium create:limestone create:scoria create:scorchia"}
}
-- Narrow groups are opt-in. Existing broad routes still work when a
-- specific output has not been assigned.
local groups = {
  {rule="@mobdrops", tags="", items="minecraft:rotten_flesh minecraft:bone minecraft:string minecraft:spider_eye minecraft:gunpowder minecraft:ender_pearl minecraft:slime_ball minecraft:blaze_rod minecraft:phantom_membrane"},
  {rule="@wood", tags="minecraft:logs minecraft:planks c:stripped_logs c:stripped_woods", items="minecraft:stick"},
  {rule="@agriculture", tags="minecraft:saplings minecraft:leaves minecraft:flowers c:seeds c:crops", items="minecraft:bamboo minecraft:sugar_cane minecraft:cactus"},
  {rule="@food", tags="c:foods", items="minecraft:bread minecraft:apple minecraft:cooked_beef"},
  {rule="@utilities", tags="c:chests c:barrels", items="minecraft:bowl minecraft:chest minecraft:torch minecraft:soul_torch minecraft:bucket minecraft:barrel"},
  {rule="@construction", tags="c:glass_blocks c:glass_panes minecraft:stairs minecraft:slabs minecraft:walls", items="minecraft:glass minecraft:glass_pane minecraft:bricks"},
  {rule="@ores", tags="c:ores c:raw_materials create:crushed_raw_materials", items="minecraft:ancient_debris"},
  {rule="@metals", tags="c:ingots c:nuggets c:plates", items=""},
  {rule="@soil", tags="c:gravels c:sands minecraft:dirt minecraft:sand", items="minecraft:dirt minecraft:gravel minecraft:clay minecraft:clay_ball"},
  {rule="@geology", tags="c:stones c:cobblestones minecraft:base_stone_overworld minecraft:base_stone_nether", items="minecraft:stone minecraft:deepslate minecraft:cobblestone minecraft:cobbled_deepslate"}
}

local function classify(item, definitions)
  for _, group in ipairs(definitions) do
    for id in group.items:gmatch("%S+") do
      if item.name == id then return group.rule end
    end
    for root in group.tags:gmatch("%S+") do
      for tag, enabled in pairs(item.tags or {}) do
        if enabled and (tag == root or tag:sub(1,#root+1) == root.."/") then
          return group.rule
        end
      end
    end
  end
end

local function groupName(s)
  return s and s:match("^@[a-z][a-z0-9_%-]*$")
end

local function dictionary()
  if cmd=="taught" then
    local lines={}
    for id, group in pairs(cfg.taught) do
      lines[#lines+1]=id.." -> "..group
    end
    table.sort(lines)
    textutils.pagedPrint(#lines>0 and table.concat(lines,"\n") or "No taught items")
    return
  end
  assert(name and name:match("^[a-z0-9_.-]+:[a-z0-9_./-]+$"), "Expected mod:item_id")
  if cmd=="forget" then
    assert(not args[3] and cfg.taught[name], "Usage: sorter forget <taught item>")
    cfg.taught[name]=nil
    print(name.." -> automatic")
  else
    local group=args[3]
    assert(groupName(group) and not args[4], "Usage: sorter teach mod:item @group")
    cfg.taught[name]=group
    print(name.." -> "..group)
    local assigned, wildcard=false,false
    for _, out in ipairs(cfg.outputs) do
      for _, rule in ipairs(out.rules) do
        if rule==group then assigned=true end
        if rule=="*" then wildcard=true end
      end
    end
    if not assigned then
      print("No output for "..group)
      print(wildcard and "Using * until assigned." or "Items will stay in place.")
    end
  end
  write(config,cfg)
end

local function configure()
  assert(name, "Supply a side or peripheral name")
  if cmd == "trigger" then
    assert(sides[name], "Expected a redstone side")
    cfg.trigger = name
  else
    local function remove(list)
      for i = #list, 1, -1 do
        local entry = list[i]
        if entry == name or (type(entry)=="table" and entry.name==name) then
          table.remove(list, i)
        end
      end
    end
    if cmd ~= "remove" then
      local p = assert(inventory(name), "No inventory here. Try sorter scan")
      if cmd == "input" then
        assert(p.pushItems and p.getItemDetail, "Input cannot transfer items")
      end
    end
    if cmd == "input" then
      table.insert(cfg.inputs, name)
    elseif cmd == "output" then
      assert(args[3], "Supply at least one item, tag or namespace")
      local rules = {}
      for i=3,#args do
        local r = args[i]
        assert(groupName(r) or r=="*" or r:match("^#?[%w_.-]+:[%w_./-]+$")
          or r:match("^[%w_.-]+:%*$"), "Invalid rule: " .. r)
        table.insert(rules, r)
      end
      remove(cfg.outputs)
      table.insert(cfg.outputs, {name=name, rules=rules})
    else
      remove(cfg.inputs)
      remove(cfg.outputs)
    end
  end
  check()
  write(config, cfg)
  show()
end

-- Equal matches are overflow partners. A full specific route must never
-- leak items into a less specific category.
local function destinations(item)
  local best, result = 0, {}
  local namespace = item.name:match("^[^:]+:") .. "*"
  local taught = cfg.taught[item.name]
  local category = classify(item,categories)
  local narrow = classify(item,groups)
  for _, out in ipairs(cfg.outputs) do
    local score = 0
    for _, r in ipairs(out.rules) do
      if taught then
        if r==taught then score=7
        elseif r=="*" then score=math.max(score,1) end
      elseif r == item.name then score = 6
      elseif r:sub(1,1)=="#" and (item.tags or {})[r:sub(2)] then
        score = math.max(score, 5)
      elseif r == namespace then score = math.max(score, 4)
      elseif r == narrow then score = math.max(score, 3)
      elseif r == category then score = math.max(score, 2)
      elseif r == "*" then score = math.max(score, 1) end
    end
    if score > best then best, result = score, {} end
    if score > 0 and score == best then table.insert(result, out.name) end
  end
  return result
end

local function pass(preview, reorg, manual, filter)
  local moved, remaining, errors = 0, 0, 0
  local planned, unmatched = 0, 0
  local report = {}
  local sources = manual and {manual} or cfg.inputs
  if reorg then
    sources = {}
    for _, out in ipairs(cfg.outputs) do
      local p = inventory(out.name)
      assert(p and p.pushItems and p.getItemDetail, "Check output: "..out.name)
      sources[#sources+1] = out.name
    end
  end
  for _, n in ipairs(sources) do
    local ok, err = pcall(function()
      local src = assert(inventory(n), "Source disconnected")
      local slots = {}
      for slot in pairs(src.list()) do table.insert(slots, slot) end
      table.sort(slots)
      for _, slot in ipairs(slots) do
        local item = src.getItemDetail(slot)
        if item and (not filter or item.name==filter) then
          local targets = destinations(item)
          local left = item.count
          local correct = false
          for _, target in ipairs(targets) do
            if target==n then correct=true end
          end
          if reorg and correct then
            -- Leave every valid overflow partner alone.
          elseif reorg and #targets==0 then
            unmatched = unmatched + left
          elseif preview then
            planned = planned + left
            report[#report+1] = n .. "[" .. slot .. "] " .. item.name .. " x" .. left
            report[#report+1] = " -> " .. (#targets>0 and table.concat(targets, ", ") or "unmatched")
          else
            for _, target in ipairs(targets) do
              if left <= 0 then break end
              local current = src.getItemDetail(slot)
              if not current or current.name ~= item.name or current.nbt ~= item.nbt then break end
              local success, count = pcall(src.pushItems, target, slot, math.min(left,current.count))
              if success then
                left, moved = left - count, moved + count
              else
                errors = errors + 1
                print(target, count)
              end
            end
            remaining = remaining + left
            if left > 0 then print(item.name, left, #targets==0 and "unmatched" or "blocked") end
          end
        end
      end
    end)
    if not ok then errors = errors + 1 print(n, err) end
  end
  if preview then
    if #report>0 then textutils.pagedPrint(table.concat(report,"\n"))
    elseif errors==0 and not reorg then print("Inputs empty") end
    if reorg then print("Proposed",planned,"Errors",errors) end
  else print("Moved", moved, "Left", remaining, "Errors", errors) end
  if reorg and unmatched>0 then print("Unmatched left in place:",unmatched) end
  if reorg and not preview and remaining>0 then
    print("Check space and filters, then preview again.")
  end
  return moved, remaining, errors
end

-- Central's collection chest is never an automatic source or destination.
local function counterRequest(m)
  local desk=assert(inventory(counter),"Missing "..counter)
  if m.action=="deposit" then
    local moved,left,errors=pass(false,false,counter,m.item)
    return {text="Stored "..moved.." | left "..left.." | errors "..errors}
  end
  local totals,locations,variants={}, {}, {}
  local function inspectBox(name)
    local box=assert(inventory(name),"Missing "..name)
    for slot,v in pairs(box.list()) do
      if m.action~="get" or v.name==m.item then
        totals[v.name]=(totals[v.name] or 0)+v.count
        if m.action=="get" then
          locations[#locations+1]={box=box,slot=slot,nbt=v.nbt}
          variants[v.nbt or ""]=true
        end
      end
    end
  end
  if m.action=="pickup" then inspectBox(counter)
  else
    for _,out in ipairs(cfg.outputs) do inspectBox(out.name) end
    for _,name in ipairs(cfg.inputs) do inspectBox(name) end
  end
  if m.action~="get" then return {items=totals,text=m.action=="pickup" and "Pickup chest" or "Stored items"} end
  local count=totals[m.item] or 0
  if count<m.n then return {text="Only "..count.." available. Moved 0"} end
  local first=next(variants)
  if next(variants,first) then return {text="Mixed variants. Moved 0"} end
  local moved=0
  for _,loc in ipairs(locations) do
    local ok,n=pcall(function()
      local current=loc.box.getItemDetail(loc.slot)
      if not current or current.name~=m.item or current.nbt~=loc.nbt then return 0 end
      return loc.box.pushItems(counter,loc.slot,math.min(m.n-moved,current.count))
    end)
    if not ok then return {text="Confirmed "..moved..". Inspect pickup"} end
    moved=moved+n
    if moved==m.n then break end
  end
  return {text="Delivered "..moved.."/"..m.n..(moved<m.n and " | check space" or "")}
end

local function reorganize()
  assert(not args[3] and (not name or name=="preview" or name=="apply"),
    "Usage: sorter reorg [preview|apply]")
  check()
  assert(#cfg.outputs>0, "Configure outputs first")
  if name~="apply" then
    print("Storage preview. No items moved.")
    local _,_,errors = pass(true,true)
    if errors==0 then print("To move: sorter reorg apply") end
    return
  end
  -- A later transfer may free a slot that was full earlier. Bounded
  -- retries only while making progress, without staging in the input.
  local total=0
  for i=1,#cfg.outputs do
    local moved,left,errors = pass(false,true)
    total=total+moved
    if errors>0 or left==0 or moved==0 then break end
  end
  print("Reorg moved in total:",total)
end

local function setup()
  print(version)
  local saved = cfg
  cfg = {inputs={}, outputs={}, trigger=saved.trigger, taught=saved.taught}
  local reserved = {}
  local prefix = "minecraft:chest_"
  local ids = {"0","1","2","3"}
  if args[3] then
    assert(#args==6, "setup <input> <rocks> <minerals> <organic> <misc>")
    for i=1,4 do
      assert(args[i+2]:match("^%d+$"), "Use four chest numbers, e.g. 4 1 2 3")
      ids[i]=args[i+2]
    end
  elseif not inventory(prefix.."0") and inventory(prefix.."4") then
    ids[1]="4"
  end
  for i,rule in ipairs({"@rocks","@minerals","@organic","*"}) do
    local target = prefix .. ids[i]
    assert(not reserved[target], "Duplicate output: "..target)
    if not inventory(target) then
      error("Missing output: "..target.."\nRule: "..rule.."\nCheck wiring and run sorter scan.",0)
    end
    reserved[target] = true
    cfg.outputs[i] = {name=target, rules={rule}}
  end
  local source = name
  if not source then
    local left = inventory("left")
    local candidates = {}
    for _, n in ipairs(peripheral.getNames()) do
      if not sides[n] and not reserved[n] and inventory(n)
        and (not left or peripheral.getType(n)==peripheral.getType("left")) then
        candidates[#candidates+1] = n
      end
    end
    if #candidates==1 then source=candidates[1]
    else
      print("Wire the input chest to the same network.")
      print("Use sorter setup <wired input name>")
      for _, n in ipairs(candidates) do print(n) end
      if left then
        print("Left preview only. No config changes.")
        cfg.inputs={"left"}
        pass(true)
      end
      return
    end
  end
  assert(not sides[source], "Use the input chest's wired name")
  local p = assert(inventory(source), "Unknown input. Try sorter scan")
  assert(p.pushItems and p.getItemDetail, "Input cannot transfer items")
  cfg.inputs={source}
  check()
  show()
  print("Verify input modem name and outputs.")
  print("Replace routes with this preset? (y/N)")
  if read():lower()~="y" then print("Cancelled") return end
  if fs.exists(config) then write("/sorter-before-setup.cfg",saved) end
  write(config,cfg)
  print("Saved. Run sorter preview before sorter once.")
end

local function dock()
  for _,n in ipairs(peripheral.getNames()) do
    local kind=peripheral.getType(n)
    if kind=="drive" then
      local drive=peripheral.wrap(n)
      print(n,"drive",drive.getMountPath() or "no data disk")
    elseif kind=="redstone_relay" then
      print(n,"relay top",tostring(peripheral.call(n,"getInput","top")))
    elseif kind=="printer" or kind=="modem" or kind=="turtle" then
      print(n,kind)
    end
  end
  for _,n in ipairs(cfg.inputs) do print("IN",n,inventory(n) and "OK" or "missing") end
end

if cmd=="version" then print(version)
elseif cmd=="dock" then dock()
elseif cmd=="scan" then scan()
elseif cmd=="setup" then setup()
elseif cmd=="show" then show()
elseif cmd=="teach" or cmd=="forget" or cmd=="taught" then dictionary()
elseif cmd=="reorg" then reorganize()
elseif cmd=="input" or cmd=="output" or cmd=="remove" or cmd=="trigger" then configure()
elseif cmd=="preview" or cmd=="once" or cmd=="run" then
  check()
  assert(#cfg.inputs>0 and #cfg.outputs>0, "Configure inputs and outputs first")
  if cmd~="run" then pass(cmd=="preview") return end
  local relay
  if name then
    assert(name=="relay","sorter run [relay [name]]")
    relay=args[3]
    if not relay then
      for _,n in ipairs(peripheral.getNames()) do
        if peripheral.getType(n)=="redstone_relay" then
          assert(not relay,"Multiple relays. Use sorter run relay <name>")
          relay=n
        end
      end
    end
    assert(relay and peripheral.getType(relay)=="redstone_relay","Relay missing. Try sorter dock")
    print("Listening on "..relay.." top")
  end
  print("Waiting for rising signal on " .. cfg.trigger)
  local gate={id=0}
  local gatePath="/ct-sort-gate"
  local pending = false
  local function request()
    if pending then return end
    pending=true
    if gate.held then gate.pending=true; write(gatePath,gate) end
    os.queueEvent("sorter_request")
  end
  -- A managed sorter acknowledges a hold only between passes. Persist
  -- the fence across reboots, and reject delayed requests for old jobs.
  local busy=false
  if managed then
    assert(os.getComputerID()==4,"Run managed sorter on Storage #4")
    assert(not fs.exists(gatePath..".tmp"),"Check interrupted storage gate write")
    if fs.exists(gatePath) then
      local f=assert(fs.open(gatePath,"r"))
      gate=assert(textutils.unserialize(f.readAll()))
      f.close()
    end
    local wired=false
    for _,side in ipairs(redstone.getSides()) do
      if peripheral.getType(side)=="modem" and not peripheral.call(side,"isWireless") then
        rednet.open(side)
        wired=true
      end
    end
    assert(wired,"Attach a wired modem")
    print("Storage #4 coordinated by #5",gate.held and "held" or "ready")
    if gate.pending and not gate.held then request() end
  end
  local lastPath="/ct-counter-last"
  local last={request=0}
  if managed then
    assert(not fs.exists(lastPath..".tmp"),"Check "..lastPath..".tmp")
    if fs.exists(lastPath) then
      local f=assert(fs.open(lastPath,"r"))
      last=assert(textutils.unserialize(f.readAll()))
      f.close()
    end
  end
  local function serve(m)
    if type(m.request)~="number" then return end
    local change=m.action=="get" or m.action=="deposit"
    if not change and m.action~="stock" and m.action~="pickup" then return end
    if m.item~=nil and (type(m.item)~="string" or not m.item:match("^[%w_.-]+:[%w_./-]+$")) then
      return {text="Use an exact mod:item ID"}
    end
    if m.action=="get" and (not m.item or type(m.n)~="number" or m.n%1~=0 or m.n<1 or m.n>99999) then
      return {text="Expected item and count 1-99999"}
    end
    if change and m.request==last.request then return last end
    if change and (m.request<last.request or math.abs(os.epoch("utc")-m.request)>30000) then
      return {text="Expired request. Check pickup"}
    end
    if busy or gate.held then return {text="Busy. Try after sorting/crafting"} end
    busy=true
    if change then
      last={request=m.request,text="Interrupted. Inspect pickup"}
      write(lastPath,last)
    end
    local ok,result=pcall(counterRequest,m)
    if not ok then result={text=tostring(result):gsub("^.-:%d+: ","")} end
    if change then
      last.text=result.text
      write(lastPath,last)
      print(m.action,last.text)
    end
    busy=false
    if pending then os.queueEvent("sorter_request") end
    return result
  end
  local function coordinate()
    if not managed then while true do os.pullEvent("sorter_unused") end end
    local protocol="ct.workshop.1"
    while true do
      local from,m=rednet.receive(protocol)
      if from==6 and type(m)=="table" and m.kind=="fobLoot" then
        request()
      elseif from==0 and type(m)=="table" and m.kind=="counter" then
        local response=serve(m)
        if response then
          response.kind,response.request="counterResult",m.request
          rednet.send(0,response,protocol)
        end
      elseif from==5 and type(m)=="table" and type(m.id)=="number" then
        if m.kind=="hold" and not busy and not gate.held and m.id>gate.id then
          gate={id=m.id,held=true,pending=pending}
          write(gatePath,gate)
          print("Craft hold",m.id)
        elseif m.kind=="release" and gate.held and m.id==gate.id then
          gate={id=m.id,pending=pending or gate.pending}
          write(gatePath,gate)
          print("Craft released")
          if gate.pending then pending=true; os.queueEvent("sorter_request") end
        end
        rednet.send(5,{kind="storage",id=gate.id,held=gate.held or false,busy=busy},protocol)
      end
    end
  end
  local function watchRelay()
    if not relay then while true do os.pullEvent("sorter_unused") end end
    local high=false
    local online=true
    while true do
      local ok,now=pcall(peripheral.call,relay,"getInput","top")
      if ok then
        if not online then print("Relay restored") end
        if now and not high then print("Dock pulse") request() end
        high=now
      elseif online then
        print("Relay offline. Check cable.")
        high=false
      end
      online=ok
      sleep(ok and 0.2 or 1)
    end
  end
  parallel.waitForAny(function()
    local high = redstone.getInput(cfg.trigger)
    while true do
      os.pullEvent("redstone")
      local now = redstone.getInput(cfg.trigger)
      if now and not high then request() end
      high = now
    end
  end, function()
    while true do
      if not pending or gate.held or busy then os.pullEvent("sorter_request") end
      if pending and not gate.held and not busy then
        pending = false
        busy=true
        pass(false)
        busy=false
        if gate.pending then gate.pending=nil; write(gatePath,gate) end
      end
    end
  end,watchRelay,coordinate)
else
  print(version..": sorter setup [wired input]")
  print("Optional chest IDs: rocks minerals organic misc")
  print("sorter teach mod:item @group")
  print("sorter forget mod:item | sorter taught")
  print("sorter reorg [preview|apply]")
  print("sorter scan | show | preview | once | run")
  print("sorter managed relay [name] for #4")
  print("sorter dock | run relay [name]")
  print("sorter input <name>")
  print("sorter output <name> <rules...>")
  print("sorter remove <name>")
  print("sorter trigger <side> (default back)")
  print("Rules: minecraft:stone #c:ores create:* *")
  print("Groups: @rocks @minerals @organic")
  print("@mobdrops @wood @agriculture @food")
  print("@utilities @construction @ores @metals")
  print("@soil @geology or your own @group")
end
