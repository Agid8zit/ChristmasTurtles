-- ChristmasTurtles sorter v2. Run "sorter setup" for the four-chest preset.
local cmd, name = ...
local args = {...}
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
local validCategory = {}
for _, group in ipairs(categories) do validCategory[group.rule] = true end

local function classify(item)
  for _, group in ipairs(categories) do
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
        assert(validCategory[r] or r=="*" or r:match("^#?[%w_.-]+:[%w_./-]+$")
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
  local category = classify(item)
  for _, out in ipairs(cfg.outputs) do
    local score = 0
    for _, r in ipairs(out.rules) do
      if r == item.name then score = 5
      elseif r:sub(1,1)=="#" and (item.tags or {})[r:sub(2)] then
        score = math.max(score, 4)
      elseif r == namespace then score = math.max(score, 3)
      elseif r == category then score = math.max(score, 2)
      elseif r == "*" then score = math.max(score, 1) end
    end
    if score > best then best, result = score, {} end
    if score > 0 and score == best then table.insert(result, out.name) end
  end
  return result
end

local function pass(preview)
  local moved, remaining, errors = 0, 0, 0
  local report = {}
  for _, n in ipairs(cfg.inputs) do
    local ok, err = pcall(function()
      local src = assert(inventory(n), "Input disconnected")
      local slots = {}
      for slot in pairs(src.list()) do table.insert(slots, slot) end
      table.sort(slots)
      for _, slot in ipairs(slots) do
        local item = src.getItemDetail(slot)
        if item then
          local targets = destinations(item)
          local left = item.count
          if preview then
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
    elseif errors==0 then print("Inputs empty") end
  else print("Moved", moved, "Left", remaining, "Errors", errors) end
end

local function setup()
  local saved = cfg
  cfg = {inputs={}, outputs={}, trigger=saved.trigger}
  local reserved = {}
  for i,rule in ipairs({"@rocks","@minerals","@organic","*"}) do
    local target = "minecraft:chest_" .. (i-1)
    assert(inventory(target), "Missing " .. target .. ". Check sorter scan")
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

if cmd=="scan" then scan()
elseif cmd=="setup" then setup()
elseif cmd=="show" then show()
elseif cmd=="input" or cmd=="output" or cmd=="remove" or cmd=="trigger" then configure()
elseif cmd=="preview" or cmd=="once" or cmd=="run" then
  check()
  assert(#cfg.inputs>0 and #cfg.outputs>0, "Configure inputs and outputs first")
  if cmd~="run" then pass(cmd=="preview") return end
  print("Waiting for rising signal on " .. cfg.trigger)
  local pending = false
  parallel.waitForAny(function()
    local high = redstone.getInput(cfg.trigger)
    while true do
      os.pullEvent("redstone")
      local now = redstone.getInput(cfg.trigger)
      if now and not high and not pending then
        pending = true
        os.queueEvent("sorter_request")
      end
      high = now
    end
  end, function()
    while true do
      if not pending then os.pullEvent("sorter_request") end
      if pending then
        pending = false
        pass(false)
      end
    end
  end)
else
  print("Sorter v2: sorter setup [wired input]")
  print("sorter scan | show | preview | once | run")
  print("sorter input <name>")
  print("sorter output <name> <rules...>")
  print("sorter remove <name>")
  print("sorter trigger <side> (default back)")
  print("Rules: minecraft:stone #c:ores create:* *")
  print("Groups: @rocks @minerals @organic")
end
