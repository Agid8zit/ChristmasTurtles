-- ChristmasTurtles workshop 1.7 | Central #0 and Crafting #5
local role=os.getComputerID()
local protocol="ct.workshop.1"
local cmd,key,qty,target,extra=...
local function now() return os.epoch("utc") end
local function send(id,m) rednet.send(id,m,protocol) end
local function connect()
  local open=false
  for _,side in ipairs(redstone.getSides()) do
    if peripheral.getType(side)=="modem" and not peripheral.call(side,"isWireless") then
      rednet.open(side)
      open=true
    end
  end
  assert(open,"Connect a wired modem")
end
local function valid(n,max)
  return type(n)=="number" and n>=1 and n<=max and n%1==0
end
local function describe(j)
  return "#"..j.id.." "..j.action.." "..j.key.." x"..j.n.." @"..(j.worker or j.target or "auto")
end
local function supports(w,m)
  if m.spec then return w.grid==true end
  return w.recipes[m.key]~=nil
end
local function validSpec(m)
  local s=m.spec
  if type(s)~="table" or type(m.key)~="string" or s.out~=m.key
    or not s.out:match("^[%w_.-]+:[%w_./-]+$") or not valid(s.per,64)
    or type(s.cells)~="table" or #s.cells~=9 or type(s.options)~="table"
    or not valid(#s.options,9) then return false end
  for _,list in ipairs(s.options) do
    if type(list)~="table" or not valid(#list,512) then return false end
    for _,v in ipairs(list) do
      if type(v)~="string" or #v>150 or not v:match("^[%w_.-]+:[%w_./-]+$") then return false end
    end
  end
  for _,i in ipairs(s.cells) do if i~=0 and not valid(i,#s.options) then return false end end
  return true
end
local function controller()
  local path="/ct-orders"
  assert(not fs.exists(path..".tmp"),"Inspect interrupted write: "..path..".tmp")
  local state={queue={},history={},serial=0,request=0}
  if fs.exists(path) then
    local f=assert(fs.open(path,"r"))
    state=assert(textutils.unserialize(f.readAll()),"Check "..path)
    f.close()
  end
  local function save()
    local f=assert(fs.open(path..".tmp","w"))
    f.write(textutils.serialize(state))
    f.close()
    if fs.exists(path) then fs.delete(path) end
    fs.move(path..".tmp",path)
  end
  local workers={}
  local storage,seen="Offline",0
  local function roster()
    local list={}
    for id,w in pairs(workers) do
      if now()-w.at<13000 or (state.active and state.active.worker==id) then
        local label=now()-w.at<13000 and w.state or "No update"
        if state.active and state.active.worker==id and label~="No update" then label=state.active.phase end
        list[#list+1]={id=id,state=label,heat=w.heat,grid=w.grid}
      end
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    return list
  end
  local function available()
    local menu={}
    for _,entry in ipairs(roster()) do
      for name,r in pairs(workers[entry.id].recipes) do
        if type(name)=="string" and name:match("^%w+$") and type(r)=="table" and valid(r.per,64)
            and (not r.heat or entry.heat) then
          if not menu[name] or type(r.out)=="string" then
            menu[name]={per=r.per,heat=r.heat,out=type(r.out)=="string" and r.out or nil,
              info=type(r.info)=="string" and r.info or nil}
          end
        end
      end
    end
    return menu
  end
  local function snapshot(full)
    local recent={}
    for i,h in ipairs(state.history) do
      recent[i]={}
      for k,v in pairs(h) do if k~="detail" or full then recent[i][k]=v end end
    end
    local function brief(job)
      if not job then return end
      local t={}
      for k,v in pairs(job) do if k~="spec" then t[k]=v end end
      return t
    end
    local waiting={}
    for i,q in ipairs(state.queue) do waiting[i]=brief(q) end
    local m={kind="view",workers=roster(),recipes=available(),active=brief(state.active),
      queue=waiting,history=recent,storage=now()-seen<9000 and storage or "Offline"}
    send(0,m)
  end
  local function order(m)
    if not valid(m.request,1e15) then return end
    local reply="Old request. Check queue."
    if m.request==state.request then reply=state.reply
    elseif m.request>state.request then
      if m.kind=="cancel" then
        reply="Only queued orders can be cancelled"
        for i,j in ipairs(state.queue) do
          if j.id==m.id then table.remove(state.queue,i); reply="Cancelled #"..j.id; break end
        end
      elseif (m.spec and not validSpec(m)) or (not m.spec and not available()[m.key]) or not (m.action=="plan" or m.action=="make")
        or not valid(m.n,999) or (m.target~=nil and not valid(m.target,2147483647)) then
        reply="Unknown order. Check worker and recipe."
      elseif #state.queue>=20 then reply="Queue full"
      else
        local eligible=false
        for id,w in pairs(workers) do
          if now()-w.at<13000 and (not m.target or m.target==id) and supports(w,m) then eligible=true end
        end
        if not eligible then reply="No matching turtle"
        else
          state.serial=state.serial+1
          local j={id=state.serial,key=m.key,n=m.n,target=m.target,action=m.action,spec=m.spec}
          state.queue[#state.queue+1]=j
          reply="Queued "..describe(j)
        end
      end
      state.request,state.reply=m.request,reply
      save()
      print(reply)
    end
    send(0,{kind="ack",request=m.request,text=reply})
    snapshot()
  end
  local function tick()
    local j=state.active
    if not j and now()-seen<9000 and storage=="Ready" then
      local list=roster()
      for i,q in ipairs(state.queue) do
        local pick
        for _,w in ipairs(list) do
          if w.state=="Ready" and (not q.target or q.target==w.id) and supports(workers[w.id],q) then
            pick=pick or w.id
            if w.id>(state.previous or -1) then pick=w.id; break end
          end
        end
        if pick then
          j=table.remove(state.queue,i)
          -- A targeted job can wait while later jobs run. Use dispatch
          -- order for replay protection, keeping the visible order ID stable.
          state.ticket=math.max(state.ticket or 0,state.serial)+1
          j.ticket=state.ticket
          j.worker,j.phase=pick,"Holding"
          state.active=j
          save()
          print(describe(j))
          break
        end
      end
    end
    if j and j.phase=="Holding" then send(4,{kind="hold",id=j.ticket or j.id})
    elseif j and j.phase=="Releasing" then send(4,{kind="release",id=j.ticket or j.id})
    else send(4,{kind="poll",id=0}) end
    snapshot()
  end
  local function receive(id,m)
    if type(m)~="table" then return end
    local j=state.active
    if id==0 then
      if m.kind=="view?" then snapshot(m.full==true)
      elseif m.kind=="submit" or m.kind=="cancel" then order(m) end
    elseif id==4 and m.kind=="storage" then
      seen=now()
      storage=m.held and "Held" or m.busy and "Sorting" or "Ready"
      if j and m.id==(j.ticket or j.id) then
        if j.phase=="Holding" and m.held then
          j.phase="Assigned"
          save()
          send(j.worker,{kind="do",id=j.ticket or j.id,key=j.key,n=j.n,action=j.action,spec=j.spec})
        elseif j.phase=="Releasing" and not m.held then
          state.previous=j.worker
          state.active=nil
          save()
          snapshot()
        end
      end
    elseif id~=4 and id~=5 and m.kind=="worker" and type(m.recipes)=="table" and type(m.last)=="table" then
      workers[id]={at=now(),state=m.state,heat=m.heat,recipes=m.recipes,grid=m.grid}
      if j and j.worker==id and j.phase=="Assigned" then
        if m.last.id==(j.ticket or j.id) and type(m.last.ok)=="boolean" then
          j.phase="Releasing"
          local h={id=j.id,key=j.key,n=j.n,action=j.action,worker=id,ok=m.last.ok,
                   detail=tostring(m.last.detail),summary=tostring(m.last.summary)}
          table.insert(state.history,1,h)
          state.history[7]=nil
          save()
          print(describe(j),h.ok and "OK" or "Stopped",h.summary)
          send(4,{kind="release",id=j.ticket or j.id})
          snapshot()
        elseif type(m.last.id)=="number" and m.last.id<(j.ticket or j.id) then
          -- Only retry the same ID on the original turtle, never reassign.
          send(id,{kind="do",id=j.ticket or j.id,key=j.key,n=j.n,action=j.action,spec=j.spec})
        end
      end
    end
  end
  print("Crafting #5 | waiting for #4 and workers")
  local timer=os.startTimer(0)
  while true do
    local e,a,b,c=os.pullEvent()
    if e=="timer" and a==timer then tick(); timer=os.startTimer(2)
    elseif e=="rednet_message" and c==protocol then receive(a,b) end
  end
end
local function request(action,name,n,worker)
  return {kind="submit",action=action,key=name,n=n,target=worker,request=now()}
end
local function counterSend(action,item,n)
  local token=now()
  send(4,{kind="counter",request=token,action=action,item=item,n=n})
  return token
end
local function counterConsole()
  local reading=cmd=="stock" or cmd=="pickup"
  if cmd=="get" then
    assert(key and valid(tonumber(qty),99999) and not target,"orders get <mod:item> <count>")
  else
    assert(not qty,"orders stock [filter] | pickup [filter] | deposit [mod:item]")
  end
  local token=counterSend(cmd,not reading and key or nil,tonumber(qty))
  local deadline=now()+20000
  repeat
    local from,r=rednet.receive(protocol,1)
    if from==4 and type(r)=="table" and r.kind=="counterResult" and r.request==token then
      print(r.text)
      if r.items then
        local lines={}
        for id,n in pairs(r.items) do
          if not key or id:find(key:lower(),1,true) then lines[#lines+1]=id.." x"..n end
        end
        table.sort(lines)
        textutils.pagedPrint(#lines>0 and table.concat(lines,"\n") or "No items")
      end
      return
    end
  until now()>=deadline
  print("No reply from Storage #4. Check pickup before retry.")
end
local function console()
  if cmd=="stock" or cmd=="pickup" or cmd=="get" or cmd=="deposit" then return counterConsole() end
  if cmd=="status" or cmd=="list" or cmd=="report" then
    send(5,{kind="view?",full=cmd=="report"})
    local untilAt=now()+5000
    repeat
      local id,v=rednet.receive(protocol,1)
      if id==5 and type(v)=="table" and v.kind=="view" and (cmd~="report" or not v.history[1] or v.history[1].detail) then
        if cmd=="report" then
          for _,j in ipairs(v.history) do
            if not key or j.id==tonumber(key) then
              print(describe(j))
              textutils.pagedPrint(j.detail)
              return
            end
          end
          print("No matching report")
        elseif cmd=="list" then
          local names={}
          for name,r in pairs(v.recipes) do names[#names+1]=name.." x"..r.per end
          table.sort(names)
          textutils.pagedPrint(table.concat(names,"\n"))
        else
          print("Storage",v.storage)
          for _,w in ipairs(v.workers) do print("Turtle",w.id,w.state,w.heat and "furnace" or "dock") end
          print(v.active and describe(v.active).." "..v.active.phase or "Idle")
          for _,j in ipairs(v.queue) do print("Waiting",describe(j)) end
          for _,j in ipairs(v.history) do print(describe(j),j.ok and "OK" or "Stopped",j.summary) end
        end
        return
      end
    until now()>=untilAt
    error("No reply from #5",0)
  end
  local m
  if cmd=="cancel" and valid(tonumber(key),1e9) and not qty then
    m={kind="cancel",id=tonumber(key),request=now()}
  else
    assert((cmd=="plan" or cmd=="make") and key and valid(tonumber(qty or "1"),999)
      and (not target or valid(tonumber(target),2147483647)) and not extra,
      "orders plan|make <recipe> [batches] [worker ID]")
    m=request(cmd,key,tonumber(qty or "1"),tonumber(target))
  end
  send(5,m)
  local untilAt=now()+5000
  repeat
    local from,r=rednet.receive(protocol,1)
    if from==5 and type(r)=="table" and r.kind=="ack" and r.request==m.request then
      print(r.text)
      return
    end
  until now()>=untilAt
  print("No confirmation. Check orders status before retry.")
end
-- The book is data only. The controller still accepts only worker keys.
local function normal(text)
  return text:lower():gsub("[^a-z0-9]","")
end
-- Generated by tools/grid_mask.py for the loaded catalog.
local bookCheck,gridMask=4187285118,"efffffffffffffffffffffffffffffffffffff7000fffeffffffdffffdffffff7ffffffffffffff7ddc3affffff7fffffffffffffffbeffffffff7ffffdffffffffffffffff7ffffdfffffeffffeffffffefffffffffbffffffffffefffffb85eff7fffffffbffffffffffffffbfffffffffffffffffffffffffffdffffffbfff7ffffffff7ffffffbffffffffc3c6cffffffffff3f0b1fffffffffffffff76822341fff7ffffffffffffff7cffffffefcfdfffffffffffffffbfff69fdfffffffffdfffffffffffffbff9efffbbe7feefecfd57ffff77feefddfff77ffddbfffbfffff2effdfff6fffffff7efffffffffffffffffffffffffffffffffdffffffffffaffffffcfffffff9fffff7efffffffffffffffffcff9ff9ff3fffffffffffffffffffffffffffffffffff3ffffffffffffff12cfffffff7dfffffffffffff1fdfffff7efffffffffffcfffffffffffffffffff75555555d6000074183000000f9fff1feddfffffefeffbfffffbffffdfffdfffffdfdffffdfdfdf7fffffffbfffbffffeffeffffffffffffefff7ffbff8fff8dffffffffffffffffffffffff74a8ffffff3ff7f9bfefdffffffffffffffffffffffff30ffffffffffdffffffffffffffffffffffffffffffffffffffffffffeff5ffffffffffff7fffffffffffffffffffffffffffffbffffffffffffffe2e3cffffff9ffffffffffffffffffffffffffffff74effffffffe373ff7ff2f7ffdf3bffffbf7fffffffffffffffffffffffeff7fffff7efcfffffffffffffffffffff7fffffdfffffffffffbffffffffffffffffff74444ecfffffffffffff1bef36dff857fffeef85ff857f1beffff5f36d75d7caf36ddbd7fff85fffff85ff7fffefffffffffffffbfbffbffffffffffffffffffffbfffdfffffffffffeffdfffff7ffffffffffffffbfffffffff721006fbffffdfffffefffffcfb7aedffffffffffffffffffffffffffffffffff9fffaffffef7ffff3fbbeffffffffcf00b5efffffff20202020202020202020202020202020ffffffffffffffff7ffffffffffffffffffffffffffffffff7ffffff38fff7efffe9ffffffefffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffffffffffffffffffffffffffffffffffffffffffffffffeffff777f7ffdffffffeffffffffcffffffffffffffffffffffffbfbffffffffff00008ffffefbffffffffffffffffffeffffffffffffffffff3fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffdffffffffffffffffffffffffffffffffffffff710008527bb4bffffdfffff7f88ffffffff55949b57004fff004e18ff0c70e008f100000000000000000c0cf0004cfffffffffffff10a5cbf0ebf9fed7fff7830c7ffffeb7fdbffeb7fdbfed7f00810fd30eb7ff700000000008fe30ebf9ff000ff7fdbfedf4cf85e3ffffffff3fff4f10008fdf917aaaaaaaaeff70f00000fffffffffffffffffffffffffffffffffffff7fffbffffffffffffffffffffffff7efffffffffffffffffffbffffffefffffffcfffffffdbffffffffffffbfdd77f3ffffb7fdddff7ffffbfffffffffffffffffffffde4000000000000000000400000000000000000000003"
local function matchesBook(data)
  local a,b=1,0
  for i=1,#data do
    a=(a+data:byte(i))%65521
    b=(b+a)%65521
  end
  return b*65536+a==bookCheck
end
local function loadBook()
  local f=assert(fs.open("/workshop.ct","r"),"Missing /workshop.ct")
  local data=f.readAll()
  f.close()
  local verified=matchesBook(data)
  local nextLine=data:gmatch("[^\r\n]+")
  local total,num,dict,sets=nextLine():match("^CTB1 (%d+) (%d+) (%d+) (%d+)$")
  assert(total,"Wrong catalog format")
  local items,groups,mods,all={},{},{},{}
  local prev=""
  for i=1,tonumber(dict) do
    local n,tail=nextLine():match("^(%d+) (.+)$")
    prev=prev:sub(1,tonumber(n))..tail
    items[i]=prev
  end
  for i=1,tonumber(sets) do
    groups[#items+i]=nextLine()
  end
  local mod
  for line in nextLine do
    if line:sub(1,1)=="@" then
      local ns=line:sub(2)
      local label=#mods==0 and "Vanilla" or ns
      mod={ns=ns,label=label,index=#mods,rows={},search=normal(label..ns).." "..#mods}
      mods[#mods+1]=mod
    else
      local i,n,shape,alias,id,slots=line:match("^(%d+) (%d+) (%S+) (%S+) (%S+) ?(.*)$")
      local out=assert(items[tonumber(i)])
      local rid=id=="=" and out or mod.ns..":"..id
      local label=(out=="minecraft:air" and rid or out):match(":(.+)$")
      local digit=math.floor(#all/4)+1
      local flag=tonumber(gridMask:sub(digit,digit),16) or 0
      local enabled=verified and math.floor(flag/2^(#all%4))%2==1
      local r={enabled=enabled,id=rid,out=out,n=tonumber(n),shape=shape,alias=alias,slots=slots,
        label=label:gsub("_"," "),search=normal(out).." "..normal(rid).." "..normal(alias)}
      mod.rows[#mod.rows+1]=r
      all[#all+1]=r
    end
  end
  assert(#all==tonumber(total) and #mods==tonumber(num) and mods[1].ns=="minecraft","Incomplete catalog")
  return {items=items,groups=groups,mods=mods,all=all}
end

local function keyboard(section,bottom,h,search,change,done)
  local c=colors
  for i,letters in ipairs({"1234567890","qwertyuiop","asdfghjkl","zxcvbnm"}) do
    for j=1,#letters do
      local ch=letters:sub(j,j)
      section(bottom+i,j,#letters," "..ch,j%2==0 and c.gray or c.blue,function() change(search..ch) end)
    end
  end
  section(h,1,3," Space",c.blue,function() change(search.." ") end)
  section(h,2,3," Del",c.gray,function() change(search:sub(1,-2)) end)
  section(h,3,3," Done",c.green,done)
end

local function storePanel()
  local c=colors
  local mode,items,page,search="stock",{},1,""
  local chosen,amount,editing,confirm,pending
  local notice="Tap Refresh"
  local function query(action,id,n)
    if pending then return end
    confirm,editing=nil,false
    pending=counterSend(action,id,n)
    notice="Waiting for #4..."
  end
  local function change(s)
    search=s:lower():sub(1,48)
    chosen,confirm,page=nil,nil,1
  end
  local function open(which)
    if pending then return end
    if which~=mode then change("") end
    items,mode={},which
    chosen=nil
    query(mode)
  end
  local function receive(r)
    if not pending or r.kind~="counterResult" or r.request~=pending then return false end
    pending=nil
    items=r.items or {}
    notice=r.text
    chosen,confirm=nil,nil
    return true
  end
  local function input(e,a)
    if not editing or pending then return false end
    if e=="char" or e=="paste" then change(search..a:gsub("[%c]",""))
    elseif e=="key" and a==keys.backspace then change(search:sub(1,-2))
    elseif e=="key" and (a==keys.enter or a==keys.escape) then editing=false
    else return false end
    return true
  end
  local function paint(w,h,bar,row)
    local function section(y,i,total,label,bg,fn)
      local start=math.floor((i-1)*w/total)
      bar(start+1,y,math.floor(i*w/total)-start,label,bg,c.white,fn)
    end
    local pickup=mode=="pickup"
    section(3,1,3," Stock",pickup and c.gray or c.cyan,function() open("stock") end)
    section(3,2,3," Pickup",pickup and c.cyan or c.gray,function() open("pickup") end)
    section(3,3,3," Refresh",c.blue,function() open(mode) end)
    row(h,notice,c.gray)
    if pending then return end
    if chosen then
      local all=chosen=="*"
      row(5,all and "ALL items in chest_2" or " "..items[chosen].." available",nil,c.yellow)
      if not all then
        for i=1,#chosen,w do row(6+math.floor((i-1)/w),chosen:sub(i,i+w-1)) end
      end
      if pickup then
        row(h-5,all and "Sort entire pickup chest?" or "Sort all of this item?",nil,c.orange)
      else
        row(h-6," Fetch "..amount.." items",nil,c.lime)
        for i,d in ipairs({-64,-10,-1,1,10,64}) do
          section(h-5,i,6,string.format("%+d",d),i%2==1 and c.blue or c.gray,function()
            amount=math.max(1,math.min(99999,items[chosen],amount+d)); confirm=nil
          end)
        end
        for i,n in ipairs({1,16,32,64}) do
          section(h-4,i,4," "..n,c.purple,function() amount=math.min(n,items[chosen]); confirm=nil end)
        end
      end
      section(h-2,1,2," < Back",c.blue,function() chosen,confirm=nil,nil end)
      section(h-2,2,2,confirm and " CONFIRM" or pickup and " Deposit" or " Retrieve",confirm and c.red or c.green,function()
        if confirm and confirm>now() then
          if pickup then query("deposit",not all and chosen or nil)
          else query("get",chosen,amount) end
        else confirm=now()+7000 end
      end)
      return
    end
    bar(1,4,w-7," "..(search=="" and "Search items" or search:sub(-(w-10)))..(editing and "_" or ""),
      editing and c.cyan or c.gray,nil,function() editing=not editing end)
    bar(w-6,4,7," Clear",c.red,nil,function() change("") end)
    local names={}
    local q=normal(search)
    for id in pairs(items) do if normal(id):find(q,1,true) then names[#names+1]=id end end
    table.sort(names)
    local bottom=h-1-(editing and 5 or 0)
    local size=bottom-6
    local pages=math.max(1,math.ceil(#names/size))
    page=math.min(page,pages)
    if not next(items) and not editing then row(6," Tap Refresh to scan",nil,c.yellow) end
    if pickup and next(items) then
      bar(1,5,w," Deposit ALL in chest_2 >",c.orange,nil,function() chosen="*"; editing=false end)
    else row(5," "..#names.." types | tap an item",nil,c.lightBlue) end
    for i=1,size do
      local id=names[(page-1)*size+i]
      if not id then break end
      local tag=" x"..items[id]
      local name=id:gsub("^minecraft:",""):gsub("_"," ")
      bar(1,i+5,w,name:sub(1,w-#tag)..tag,i%2==0 and c.gray or c.black,nil,
        function() chosen=id; amount=1; editing=false end)
    end
    section(bottom,1,3," < Prev",c.blue,function() page=math.max(1,page-1) end)
    section(bottom,2,3," "..page.."/"..pages,c.gray)
    section(bottom,3,3," Next >",c.blue,function() page=math.min(pages,page+1) end)
    if editing then keyboard(section,bottom,h-1,search,change,function() editing=false end) end
  end
  local function timer()
    if pending and now()-pending>20000 then
      pending,chosen,items=nil,nil,{}
      notice="No reply. Check pickup first"
      return true
    end
    if confirm and now()>confirm then confirm=nil; return true end
  end
  return {open=open,paint=paint,input=input,receive=receive,timer=timer}
end

local function browser()
  local book,problem,mod,recipe,slot
  local search,editing,page,detailPage="",false,1,1
  local results,filter
  local function open()
    if book then return true end
    local ok,value=pcall(loadBook)
    if ok then book=value else problem=tostring(value) end
    return ok
  end
  local function change(text)
    search=text:lower():sub(1,50)
    results=nil
    page=1
  end
  local function choose(m)
    mod=m
    recipe,slot=nil,nil
    editing=false
    change("")
  end
  local function find(text)
    if not open() then return end
    if not mod then choose("all") end
    recipe,slot=nil,nil
    editing=false
    change(text)
  end
  local function input(event,a)
    if not editing then return false end
    if event=="char" or event=="paste" then change(search..a:gsub("[%c]",""))
    elseif event=="key" and a==keys.backspace then change(search:sub(1,-2))
    elseif event=="key" and (a==keys.enter or a==keys.escape) then editing=false
    elseif event=="key" and a==keys.delete then change("")
    else return false end
    return true
  end
  local c=colors
  local function specFor(r)
    local spec={out=r.out,per=r.n,cells={0,0,0,0,0,0,0,0,0},options={}}
    local seen={}
    local width=tonumber(r.shape:sub(1,1)) or 3
    local n=0
    for value in r.slots:gmatch("%d+") do
      local id=tonumber(value)
      local pos=math.floor(n/width)*3+n%width+1
      if id>0 then
        if not seen[id] then
          local list={}
          if book.groups[id] then
            for k in book.groups[id]:gmatch("%d+") do list[#list+1]=book.items[tonumber(k)] end
          else list[1]=book.items[id] end
          spec.options[#spec.options+1]=list
          seen[id]=#spec.options
        end
        spec.cells[pos]=seen[id]
      end
      n=n+1
    end
    return spec
  end
  -- Overlay current worker capabilities without changing snapshot row numbers.
  local signature,extra,linked
  local function refresh(menu)
    if not linked then
      linked={}
      for _,r in ipairs(book.all) do
        if r.enabled and r.alias~="-" then linked[r.alias]=r end
      end
    end
    local keys={}
    for k,r in pairs(menu) do
      if r.out then keys[#keys+1]=k end
    end
    table.sort(keys)
    local parts={}
    for _,k in ipairs(keys) do
      local v=menu[k]
      parts[#parts+1]=k..v.per..v.out..(v.info or "")..tostring(v.heat)
    end
    local stamp=table.concat(parts,"|")
    if signature==stamp then return end
    signature,results,extra=stamp,nil,{}
    for _,k in ipairs(keys) do
      local v=menu[k]
      local old=linked[k]
      if v.heat or not old or old.n~=v.per or old.out~=v.out then
        local ns,label=v.out:match("^([^:]+):(.+)$")
        local kind=v.heat and "Furnace" or "Craft"
        label=(label or v.out):gsub("_"," "):gsub("^ingot (.+)$","%1 ingot")
        extra[#extra+1]={direct=true,enabled=true,alias=k,n=v.per,id=v.out,out=v.out,
          ns=ns or "minecraft",shape=kind,info=v.info,label=label.." ["..kind.."]",
          search=normal(v.out).." "..normal(label).." "..normal(k).." "..normal(kind)}
      end
    end
  end
  local function paint(w,h,bar,row,live,view,selectOrder)
    local grid=false
    if live then
      for _,v in ipairs(view.workers) do if v.grid then grid=true; break end end
    end
    if not open() then
      row(5," Catalog unavailable",nil,c.orange)
      row(7,problem)
      row(9," Install /workshop.ct")
      return
    end
    local function section(y,i,total,label,bg,fn)
      local start=math.floor((i-1)*w/total)
      bar(start+1,y,math.floor(i*w/total)-start,label,bg,c.white,fn)
    end
    local function pager(y,current,pages,set)
      section(y,1,3," < Prev",c.blue,function() set(math.max(1,current-1)) end)
      section(y,2,3," "..current.."/"..pages,c.gray)
      section(y,3,3," Next >",c.blue,function() set(math.min(pages,current+1)) end)
    end
    refresh(live and view.recipes or {})
    if recipe then
      local r=recipe
      local function back()
        if slot then slot=nil else recipe=nil end
        detailPage=1
      end
      section(3,1,3," < Back",c.blue,back)
      bar(math.floor(w/3)+1,3,w-math.floor(w/3)," "..r.shape.."  x"..r.n,c.gray)
      local y=4
      local function wrap(text,fg)
        for i=1,#text,w do row(y,text:sub(i,i+w-1),nil,fg); y=y+1 end
      end
      if slot then
        wrap("Slot "..slot.index.." / choices",c.yellow)
        local lines={}
        for i,v in ipairs(slot.ids) do
          local label=i.." "..v
          for j=1,#label,w do lines[#lines+1]=label:sub(j,j+w-1) end
        end
        local size=h-y
        local pages=math.max(1,math.ceil(#lines/size))
        detailPage=math.min(detailPage,pages)
        for i=1,size do
          local v=lines[(detailPage-1)*size+i]
          if v then row(y+i-1,v) end
        end
        pager(h,detailPage,pages,function(n) detailPage=n end)
        return
      end
      wrap(r.out=="minecraft:air" and "Dynamic result" or r.out,c.yellow)
      if r.id~=r.out then wrap(r.id,c.lightBlue) end
      if r.direct then
        wrap(r.shape.." / "..r.alias,c.lightBlue)
        wrap(r.info or "Plan to check ingredients")
        if r.shape=="Furnace" then wrap("Fuel checked during planning",c.orange) end
      else
        local slots={}
        for id in r.slots:gmatch("%d+") do slots[#slots+1]=tonumber(id) end
        local title=r.shape:find("!") and "Special | inspect in game" or
          r.shape=="s" and "Shapeless | tap ingredient" or
          r.shape=="?" and "Custom | inspect in game" or "Row order | tap ingredient"
        row(y,title,c.gray); y=y+1
        local size=math.max(1,h-y-1)
        local pages=math.max(1,math.ceil(#slots/size))
        detailPage=math.min(detailPage,pages)
        for i=1,size do
          local index=(detailPage-1)*size+i
          local id=slots[index]
          if not id then break end
          local choices={}
          if book.groups[id] then
            for a in book.groups[id]:gmatch("%d+") do choices[#choices+1]=book.items[tonumber(a)] end
          elseif id>0 then choices[1]=book.items[id] end
          local first=choices[1] and choices[1]:gsub("^minecraft:","") or "---"
          local label=#choices>1 and ("["..#choices.."] ") or ""
          bar(1,y+i-1,w," "..index.." "..label..first,nil,id==0 and c.gray or c.white,
            id>0 and function() slot={index=index,ids=choices}; detailPage=1 end or nil)
        end
        if pages>1 then pager(h-1,detailPage,pages,function(n) detailPage=n end) end
      end
      local linked=live and view.recipes[r.alias]
      if not linked or linked.per~=r.n or (linked.out and linked.out~=r.out) then linked=nil end
      if r.enabled and live and (linked or (grid and not r.direct)) then
        local function order(action)
          if linked then selectOrder(r.alias,nil,action)
          else selectOrder(r.out,specFor(r),action) end
        end
        section(h,1,2," Plan x1",c.blue,function() order("plan") end)
        section(h,2,2," Craft >",c.green,function() order("make") end)
      else
        row(h,not r.enabled and " Reference only" or " Worker recipe unavailable",c.gray)
      end
      return
    end
    local label=mod=="all" and "All mods" or mod and (mod.index.." "..mod.label) or "Select mod"
    bar(1,3,7," Mods",c.blue,nil,function() choose(nil) end)
    bar(8,3,5," All",mod=="all" and c.cyan or c.gray,nil,function() choose("all") end)
    if mod and mod~="all" then
      bar(13,3,w-18," "..label,c.purple,nil,function() choose(nil) end)
      bar(w-5,3,3," < ",c.blue,nil,function() choose(book.mods[(mod.index-1)%#book.mods+1]) end)
      bar(w-2,3,3," > ",c.cyan,nil,function() choose(book.mods[(mod.index+1)%#book.mods+1]) end)
    else
      bar(13,3,w-12," "..label,c.purple,nil,function() choose(nil) end)
    end
    local src=not mod and book.mods or mod=="all" and book.all or mod.rows
    if not results or filter~=src then
      results,filter={},src
      local q=normal(search)
      local index=not mod and tonumber(search)
      local global=not mod and not index and q~=""
      if global then
        for _,m in ipairs(book.mods) do
          if m.search:find(q,1,true) then results[#results+1]=m end
        end
      end
      if mod or global then
        for _,r in ipairs(extra) do
          if (global or mod=="all" or mod.ns==r.ns) and (q=="" or r.search:find(q,1,true)) then
            results[#results+1]=r
          end
        end
      end
      for _,r in ipairs(global and book.all or src) do
        if (index and r.index==index) or (not index and (q=="" or r.search:find(q,1,true))) then
          results[#results+1]=r
        end
      end
    end
    local field=search~="" and search:sub(-(w-10)) or (mod and "Search items" or "Search mods/items")
    bar(1,4,w-7," "..field..(editing and "_" or ""),editing and c.cyan or c.gray,nil,function() editing=not editing end)
    bar(w-6,4,7," Clear",c.red,nil,function() change("") end)
    local bottom=h-(editing and 5 or 0)
    local size=bottom-6
    local pages=math.max(1,math.ceil(#results/size))
    page=math.min(page,pages)
    row(5," "..#results..(mod and " recipes  + orderable" or (search~="" and not tonumber(search) and " matches" or " mods  |  0 Vanilla")),nil,c.lightBlue)
    for i=1,size do
      local r=results[(page-1)*size+i]
      if not r then break end
      local bg=i%2==0 and c.gray or c.black
      if r.rows then
        local total=#r.rows
        for _,v in ipairs(extra) do if v.ns==r.ns then total=total+1 end end
        local tail=tostring(total)
        local title=" "..r.index.." "..r.label
        bar(1,i+5,w,title:sub(1,w-#tail-1)..string.rep(" ",math.max(1,w-#title-#tail))..tail,
          bg,c.white,function() choose(r) end)
      else
        local link=live and view.recipes[r.alias]
        local ready=r.enabled and ((grid and not r.direct) or link and link.per==r.n and (not link.out or link.out==r.out))
        local tail=r.n>1 and " x"..r.n or ""
        local title=(ready and "+ " or "  ")..r.label
        if not mod or mod=="all" then title=title.." / "..(r.ns or r.id:match("^[^:]+")) end
        bar(1,i+5,w,title:sub(1,w-#tail)..tail,bg,ready and c.lime or c.white,
          function() recipe=r; editing=false; detailPage=1 end)
      end
    end
    if #results==0 then row(6," No matches. Tap Clear.",nil,c.orange) end
    pager(bottom,page,pages,function(n) page=n end)
    if editing then
      keyboard(section,bottom,h,search,change,function() editing=false end)
    end
  end
  return {paint=paint,input=input,find=find,reset=function() choose(nil) end}
end

local miningProtocol="ChristmasTurtles.scout.1"
local function miningPanel()
  local state,stamp,y,confirm=nil,0,-10,nil
  local selected=1
  local c=colors
  local function request(action)
    rednet.send(6,{action=action,scout=selected,y=y,ticket=action=="check" and now() or state and state.ticket},miningProtocol)
  end
  local function open()
    confirm=nil
    request("poll")
  end
  local function receive(m)
    state,stamp=m,now()
    if (m.busy or m.finished) and m.y then y=m.y end
    if not m.ready or m.y~=y then confirm=nil end
  end
  local function paint(w,h,bar,row)
    local live=state and now()-stamp<8000
    local busy=state and (state.busy or state.finished)
    local roster=live and state.scouts or {}
    local index=1
    for i,r in ipairs(roster) do if r.id==selected then index=i end end
    local unit=roster[index]
    if unit and selected~=unit.id then selected,confirm=unit.id,nil end
    local scout=live and (unit and unit.status=="Docked" or not unit and state.online)
    local ready=scout and (state.scout or 1)==selected and state.ready and state.y==y and now()<state.untilTime
    if not ready or confirm and now()>confirm then confirm=nil end
    row(1," Central > Mining > Scout",c.blue)
    row(4," MINING #6  "..(live and "Online" or "No reply"),nil,live and c.lime or c.orange)
    local status=not live and "Unknown" or unit and unit.status or state.finished and "At FOB"
      or busy and "On mission" or scout and "Docked" or "Off wire"
    bar(1,5,w," SCOUT #"..selected.."  "..status..(#roster>1 and "  >" or ""),nil,c.lightBlue,function()
      if #roster>1 then selected,confirm=roster[index%#roster+1].id,nil end
    end)
    row(6,unit and unit.location or " Y 77 / right modem / left",c.gray)
    row(7," FOB modem Y "..y.."  ("..(77-y).."m)",nil,c.yellow)
    for i,d in ipairs({-10,-1,1,10}) do
      local x=math.floor((i-1)*w/4)
      bar(x+1,8,math.floor(i*w/4)-x,string.format(" %+d",d),busy and c.gray or c.blue,nil,
        function()
          if not busy then y=math.min(74,math.max(-63,y+d)); confirm=nil end
        end)
    end
    local same=state and (not state.y or state.y==y) and (busy or not state.ticket or state.scout==nil or state.scout==selected)
    local phase=not live and "Run scout base 15 on #6" or same and state.phase or "Check new target"
    if live and state.fleet then row(9,state.fleet,nil,c.lime) end
    row(10," "..phase,c.gray,c.white)
    local text=not live and "Check wired network" or not same and "Chest 15 / Scout #"..selected or
      (state.detail or (scout and "Ready for kit check" or "Run scout serve on #"..selected))
    if same and state.chest then text=state.chest.." / "..text end
    for i=0,h-15 do row(11+i,text:sub(i*w+1,(i+1)*w)) end
    if not busy then
      bar(1,h-2,w," Check kit  /  chest 15",scout and c.blue or c.gray,nil,function()
        if scout then confirm=nil; state.ready=false; request("check") end
      end)
      bar(1,h,w,confirm and " CONFIRM DIG to Y "..y or " Launch FOB >",ready and (confirm and c.red or c.green) or c.gray,nil,function()
        if not ready or now()-stamp>=8000 or now()>=state.untilTime then return end
        if confirm and now()<confirm then
          confirm=nil
          state.ready=false
          request("launch")
        else confirm=now()+7000 end
      end)
    else
      row(h,state.finished and " Deployment complete" or " Check local scout status",c.gray)
    end
  end
  return {open=open,receive=receive,paint=paint}
end

local function screen()
  local name=key
  if not name then
    for _,n in ipairs(peripheral.getNames()) do
      if peripheral.hasType(n,"monitor") and peripheral.call(n,"isColor") then
        assert(not name,"Use orders screen <monitor name>")
        name=n
      end
    end
  end
  assert(name,"Connect advanced monitor. Use orders status for terminal.")
  local mon=assert(peripheral.wrap(name),"Monitor missing")
  mon.setTextScale(0.5)
  local c=colors
  local view,stamp,buttons,notice=nil,0,{},"Waiting for Crafting #5"
  local book=browser()
  local store=storePanel()
  local mining=miningPanel()
  local tab,page,selected,count,worker=1,1,"alloy",1,nil
  local confirm,pending,lastTouch,spec
  local function submit(action)
    if pending or not view or now()-stamp>8000 then return end
    local m=request(action,selected,count,worker)
    m.spec=spec
    pending=m.request
    confirm=nil
    notice="Sending to #5..."
    send(5,m)
  end
  local function draw()
    local w,h=mon.getSize()
    buttons={}
    mon.setBackgroundColor(c.black)
    mon.clear()
    local function bar(x,y,len,label,bg,fg,fn)
      if len<1 or y>h then return end
      mon.setCursorPos(x,y)
      mon.setBackgroundColor(bg or c.black)
      mon.setTextColor(fg or c.white)
      mon.write((label..string.rep(" ",len)):sub(1,len))
      if fn then buttons[#buttons+1]={x=x,y=y,right=x+len-1,fn=fn} end
    end
    local function row(y,label,bg,fg) bar(1,y,w,label,bg,fg) end
    if w<26 or h<17 then row(1,"Need 26 x 17 display") return end
    local live=view and now()-stamp<=8000
    row(1,live and " CENTRAL  /  WORKSHOP" or " CENTRAL  /  #5 OFFLINE",live and c.blue or c.red)
    for i,title in ipairs({"Orders","Queue","Crew","Craft","Store"}) do
      local x=math.floor((i-1)*w/5)
      local focus=tab==i or i==1 and tab>5
      bar(x+1,2,math.floor(i*w/5)-x,title,focus and c.cyan or c.gray,c.white,
        function()
          tab=i; page=1; confirm=nil
          if i==5 then store.open("stock") end
        end)
    end
    if tab==5 then store.paint(w,h,bar,row); return end
    if tab==4 then
      book.paint(w,h,bar,row,live,view,function(alias,pattern,action)
        selected,count,tab,confirm,spec=alias,1,8,nil,pattern
        worker=nil
        notice="Check quantity, then Plan"
        if action=="plan" then submit("plan") end
      end)
      return
    end
    if tab==1 then
      row(4," NEW ORDER",nil,c.lightBlue)
      local function task(y,title,info,color,fn)
        bar(1,y,w," "..title,color,c.white,fn)
        bar(1,y+1,w," "..info,nil,c.lightGray,fn)
      end
      task(5,"Craft  >", "Crafting and smelting",c.green,function() tab=4; book.reset() end)
      task(8,"Mining  >", "Controller #6 / Scouts",c.purple,function() tab=7; mining.open() end)
      task(11,"Storage  >", "Retrieve or deposit",c.blue,function() tab=5; store.open("stock") end)
      if live and h>=20 then
        row(h-3," Storage "..view.storage.." | "..#view.queue.." waiting",nil,c.lightBlue)
        row(h-2,view.active and (" "..describe(view.active)) or " No active craft",nil,c.yellow)
      end
      row(h," "..notice,c.gray)
      return
    elseif tab==7 then
      mining.paint(w,h,bar,row)
      return
    end
    if not live then row(3," Waiting for controller...") return end
    local active=view.active
    row(3,active and (" "..active.phase.." "..describe(active)) or (" Storage "..view.storage.." | "..#view.queue.." queued"),nil,c.lightBlue)
    local latest=view.history[1]
    row(h-1,latest and (" #"..latest.id.." "..(latest.ok and "OK " or "STOP ")..latest.summary) or " No completed orders",nil,
      latest and not latest.ok and c.orange or c.lime)
    row(h," "..notice,c.gray)
    if tab==8 then
      bar(1,4,w," < Recipe details",c.blue,nil,function() tab=4; confirm=nil end)
      local choice=view.recipes[selected]
      local title=spec and spec.out or choice and choice.out or selected
      for i=1,#title,w do row(5+math.floor((i-1)/w),title:sub(i,i+w-1),nil,c.lightBlue) end
      if spec then row(h-7," Book grid | check result",nil,c.orange)
      elseif choice then row(h-7,(choice.heat and " Furnace / " or " Craft / ")..selected,nil,c.lightBlue) end
      local half=math.floor(w/2)
      local recipe=spec or view.recipes[selected]
      if not recipe then row(8," Worker unavailable",nil,c.orange) return end
      row(h-6," "..count.." batches = "..(recipe.per*count).." items",nil,c.yellow)
      for i,d in ipairs({-10,-1,1,10}) do
        local x=math.floor((i-1)*w/4)
        bar(x+1,h-5,math.floor(i*w/4)-x,string.format(" %+d",d),i%2==1 and c.gray or c.blue,nil,
          function() count=math.min(999,math.max(1,count+d)); confirm=nil end)
      end
      bar(1,h-4,w," Worker: "..(worker and "#"..worker or "Auto").."  >  change",c.purple,nil,function()
        local nextID
        for _,t in ipairs(view.workers) do if not worker or t.id>worker then nextID=t.id; break end end
        worker=nextID; confirm=nil
      end)
      row(h-3,confirm and " Confirm production below" or " Quantities are batches",nil,c.lightGray)
      bar(1,h-2,half," Plan",c.blue,nil,function() submit("plan") end)
      bar(half+1,h-2,w-half,confirm and " CONFIRM" or " Make >",confirm and c.red or c.green,nil,function()
        if confirm and now()<confirm then submit("make") else confirm=now()+7000 end
      end)
    elseif tab==2 then
      local rows={}
      for _,j in ipairs(view.queue) do rows[#rows+1]="Wait "..describe(j) end
      for _,j in ipairs(view.history) do
        rows[#rows+1]=(j.ok and "OK " or "STOP ")..describe(j)
        rows[#rows+1]=" "..j.summary
      end
      local size=h-6
      page=math.min(page,math.max(1,math.ceil(#rows/size)))
      for i=1,size do row(i+3,rows[(page-1)*size+i] or "") end
      bar(1,h-2,w," Next page  "..page,c.blue,nil,function() page=page*size>=#rows and 1 or page+1 end)
    else
      row(5," Storage #4  "..view.storage,nil,c.yellow)
      row(6," Crafting #5  Online",nil,c.lime)
      for i,t in ipairs(view.workers) do
        if 7+i<h-1 then row(7+i," #"..t.id.." "..t.state..(t.heat and " +furnace" or "")) end
      end
    end
  end
  print("Touchscreen: "..name)
  send(5,{kind="view?"})
  draw()
  local timer=os.startTimer(2)
  while true do
    local event,a,b,d=os.pullEvent()
    if event=="rednet_message" and a==5 and d==protocol and type(b)=="table" then
      if b.kind=="view" then
        if not view then notice="Tap recipe, then Plan" end
        view,stamp=b,now()
        draw()
      elseif b.kind=="ack" and pending and b.request==pending then
        pending=nil; notice=b.text; draw()
      end
    elseif event=="rednet_message" and a==6 and d==miningProtocol and type(b)=="table" and b.kind=="mining" then
      mining.receive(b)
      if tab==7 then draw() end
    elseif event=="rednet_message" and a==4 and d==protocol and type(b)=="table" then
      if store.receive(b) and tab==5 then draw() end
    elseif tab==5 and store.input(event,a) then draw()
    elseif event=="ct_book_search" then
      tab=4; confirm=nil; book.find(a); draw()
    elseif tab==4 and book.input(event,a) then draw()
    elseif event=="monitor_touch" and a==name and (not lastTouch or now()-lastTouch>((tab==4 or tab==5) and 80 or 250)) then
      lastTouch=now()
      for _,btn in ipairs(buttons) do
        if d==btn.y and b>=btn.x and b<=btn.right then btn.fn(); draw(); break end
      end
    elseif event=="monitor_resize" and a==name then confirm=nil; draw()
    elseif event=="timer" and a==timer then
      timer=os.startTimer(2)
      if tab==7 then rednet.send(6,{action="poll"},miningProtocol); draw() end
      if store.timer() and tab==5 then draw() end
      if confirm and now()>confirm then confirm=nil; draw() end
      if pending and now()-pending>6000 then pending=nil; notice="Check queue before retry"; draw() end
      if not view or now()-stamp>8000 then confirm=nil; draw(); send(5,{kind="view?"}) end
    end
  end
end
if role==0 and ({nearest=true,mine=true,recall=true,fleet=true,clear=true})[cmd] then
  local args={...}
  local m={action=cmd}
  if cmd=="recall" then
    m.index,m.worker=tonumber(key),tonumber(qty)
    assert(m.index and m.worker,"orders recall <FOB number> <worker ID>")
  elseif cmd=="clear" then m.worker=assert(tonumber(key),"orders clear <worker ID>")
  elseif cmd=="nearest" then
    m.x,m.y,m.z=tonumber(key),tonumber(qty),tonumber(target)
    assert(m.x and m.y and m.z,"orders nearest X Y Z")
  elseif cmd=="mine" then
    m.worker=assert(tonumber(key),"orders mine <worker ID> <FOB number | xyz X Y Z> <miner command>")
    local first=4
    if qty=="xyz" then
      m.x,m.y,m.z=tonumber(args[4]),tonumber(args[5]),tonumber(args[6])
      assert(m.x and m.y and m.z,"Need XYZ")
      first=7
    else m.index=assert(tonumber(qty),"Use FOB number or xyz X Y Z") end
    m.job={}
    for i=first,#args do table.insert(m.job,args[i]) end
    assert(m.job[1],"Specify a Miner command")
    if m.job[1]=="excavate" then m.job[1]="tunnel" end
  end
  connect()
  rednet.send(6,m,miningProtocol)
  local limit=now()+6000
  repeat
    local from,result=rednet.receive(miningProtocol,1)
    if from==6 and type(result)=="table" and result.kind=="fleet" then
      print(result.detail);return
    end
  until now()>=limit
  print("No receipt. Check orders fleet before retrying.")
  return
end
if role==0 and cmd=="find" then
  os.queueEvent("ct_book_search",table.concat({...}," ",2))
  print("Sent search to the running Orders tab.")
  return
end
assert(role==0 or role==5,"Use #0 Central or #5 Crafting")
connect()
if role==5 then
  assert(not cmd,"Run orders on #5 without arguments")
  controller()
elseif not cmd or cmd=="screen" then screen()
else console() end
