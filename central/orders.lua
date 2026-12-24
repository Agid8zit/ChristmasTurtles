-- ChristmasTurtles workshop 1.1 | Central #0 and Crafting #5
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
  local workers,recipes={},{}
  local storage,seen="Offline",0
  local function roster()
    local list={}
    for id,w in pairs(workers) do
      if now()-w.at<13000 or (state.active and state.active.worker==id) then
        local label=now()-w.at<13000 and w.state or "No update"
        if state.active and state.active.worker==id and label~="No update" then label=state.active.phase end
        list[#list+1]={id=id,state=label,heat=w.heat}
      end
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    return list
  end
  local function snapshot(full)
    local recent={}
    for i,h in ipairs(state.history) do
      recent[i]={}
      for k,v in pairs(h) do if k~="detail" or full then recent[i][k]=v end end
    end
    local m={kind="view",workers=roster(),recipes=recipes,active=state.active,
      queue=state.queue,history=recent,storage=now()-seen<9000 and storage or "Offline"}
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
      elseif not recipes[m.key] or not (m.action=="plan" or m.action=="make")
        or not valid(m.n,999) or (m.target~=nil and not valid(m.target,2147483647)) then
        reply="Unknown order. Check worker and recipe."
      elseif #state.queue>=20 then reply="Queue full"
      else
        local eligible=false
        for id,w in pairs(workers) do
          if (not m.target or m.target==id) and w.recipes[m.key] then eligible=true end
        end
        if not eligible then reply="No matching turtle"
        else
          state.serial=state.serial+1
          local j={id=state.serial,key=m.key,n=m.n,target=m.target,action=m.action}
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
          if w.state=="Ready" and (not q.target or q.target==w.id) and workers[w.id].recipes[q.key] then
            pick=pick or w.id
            if w.id>(state.previous or -1) then pick=w.id; break end
          end
        end
        if pick then
          j=table.remove(state.queue,i)
          j.worker,j.phase=pick,"Holding"
          state.active=j
          save()
          print(describe(j))
          break
        end
      end
    end
    if j and j.phase=="Holding" then send(4,{kind="hold",id=j.id})
    elseif j and j.phase=="Releasing" then send(4,{kind="release",id=j.id})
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
      if j and m.id==j.id then
        if j.phase=="Holding" and m.held then
          j.phase="Assigned"
          save()
          send(j.worker,{kind="do",id=j.id,key=j.key,n=j.n,action=j.action})
        elseif j.phase=="Releasing" and not m.held then
          state.previous=j.worker
          state.active=nil
          save()
          snapshot()
        end
      end
    elseif id~=4 and id~=5 and m.kind=="worker" and type(m.recipes)=="table" and type(m.last)=="table" then
      workers[id]={at=now(),state=m.state,heat=m.heat,recipes=m.recipes}
      for name,r in pairs(m.recipes) do
        if type(name)=="string" and name:match("^%w+$") and type(r)=="table" and valid(r.per,64) then
          recipes[name]={per=r.per,heat=r.heat}
        end
      end
      if j and j.worker==id and j.phase=="Assigned" then
        if m.last.id==j.id and type(m.last.ok)=="boolean" then
          j.phase="Releasing"
          local h={id=j.id,key=j.key,n=j.n,action=j.action,worker=id,ok=m.last.ok,
                   detail=tostring(m.last.detail),summary=tostring(m.last.summary)}
          table.insert(state.history,1,h)
          state.history[7]=nil
          save()
          print(describe(j),h.ok and "OK" or "Stopped",h.summary)
          send(4,{kind="release",id=j.id})
          snapshot()
        elseif type(m.last.id)=="number" and m.last.id<j.id then
          -- Only retry the same ID on the original turtle, never reassign.
          send(id,{kind="do",id=j.id,key=j.key,n=j.n,action=j.action})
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
local function console()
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
local function loadBook()
  local f=assert(fs.open("/workshop.ct","r"),"Missing /workshop.ct")
  local data=f.readAll()
  f.close()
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
      local r={id=rid,out=out,n=tonumber(n),shape=shape,alias=alias,slots=slots,
        label=label:gsub("_"," "),search=normal(out).." "..normal(rid).." "..normal(alias)}
      mod.rows[#mod.rows+1]=r
      all[#all+1]=r
    end
  end
  assert(#all==tonumber(total) and #mods==tonumber(num) and mods[1].ns=="minecraft","Incomplete catalog")
  return {items=items,groups=groups,mods=mods,all=all}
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
  local function paint(w,h,bar,row,live,view,selectOrder)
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
      local linked=live and view.recipes[r.alias]
      if linked and linked.per==r.n then
        bar(1,h,w," Open order > "..r.alias,c.green,nil,function() selectOrder(r.alias) end)
      else
        row(h,r.alias=="-" and " Reference only" or " Worker recipe unavailable",c.gray)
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
      for _,r in ipairs(src) do
        if (index and r.index==index) or (not index and (q=="" or r.search:find(q,1,true))) then
          results[#results+1]=r
        end
      end
    end
    local field=search~="" and search:sub(-(w-10)) or (mod and "Search items" or "Search mods")
    bar(1,4,w-7," "..field..(editing and "_" or ""),editing and c.cyan or c.gray,nil,function() editing=not editing end)
    bar(w-6,4,7," Clear",c.red,nil,function() change("") end)
    local bottom=h-(editing and 5 or 0)
    local size=bottom-6
    local pages=math.max(1,math.ceil(#results/size))
    page=math.min(page,pages)
    row(5," "..#results..(mod and " recipes  + orderable" or " mods  |  0 Vanilla"),nil,c.lightBlue)
    for i=1,size do
      local r=results[(page-1)*size+i]
      if not r then break end
      local bg=i%2==0 and c.gray or c.black
      if not mod then
        local tail=tostring(#r.rows)
        local title=" "..r.index.." "..r.label
        bar(1,i+5,w,title:sub(1,w-#tail-1)..string.rep(" ",math.max(1,w-#title-#tail))..tail,
          bg,c.white,function() choose(r) end)
      else
        local link=live and view.recipes[r.alias]
        local ready=link and link.per==r.n
        local tail=r.n>1 and " x"..r.n or ""
        local title=(ready and "+ " or "  ")..r.label
        if mod=="all" then title=title.." / "..r.id:match("^[^:]+") end
        bar(1,i+5,w,title:sub(1,w-#tail)..tail,bg,ready and c.lime or c.white,
          function() recipe=r; editing=false; detailPage=1 end)
      end
    end
    if #results==0 then row(6," No matches. Tap Clear.",nil,c.orange) end
    pager(bottom,page,pages,function(n) page=n end)
    if editing then
      for i,letters in ipairs({"1234567890","qwertyuiop","asdfghjkl","zxcvbnm"}) do
        for j=1,#letters do
          local ch=letters:sub(j,j)
          section(bottom+i,j,#letters," "..ch,j%2==0 and c.gray or c.blue,function() change(search..ch) end)
        end
      end
      section(h,1,3," Space",c.blue,function() change(search.." ") end)
      section(h,2,3," Del",c.gray,function() change(search:sub(1,-2)) end)
      section(h,3,3," Done",c.green,function() editing=false end)
    end
  end
  return {paint=paint,input=input,find=find}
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
  local tab,page,selected,count,worker=1,1,"alloy",1,nil
  local confirm,pending,lastTouch
  local function submit(action)
    if pending or not view or now()-stamp>8000 then return end
    local m=request(action,selected,count,worker)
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
    row(1,live and " CENTRAL  /  CRAFTING  #5" or " CRAFTING #5 OFFLINE",live and c.blue or c.red)
    for i,title in ipairs({"Orders"," Queue"," Crew"," Book"}) do
      local x=math.floor((i-1)*w/4)
      bar(x+1,2,math.floor(i*w/4)-x,title,tab==i and c.cyan or c.gray,c.white,
        function() tab=i; page=1; confirm=nil end)
    end
    if tab==4 then
      book.paint(w,h,bar,row,live,view,function(alias)
        selected,count,tab,page,confirm=alias,1,1,1,nil
        local before=0
        for k in pairs(view.recipes) do if k<alias then before=before+1 end end
        page=1+math.floor(before/((h-11)*2))
        notice="Check quantity, then Plan"
      end)
      return
    end
    if not live then row(3," Waiting for controller...") return end
    local active=view.active
    row(3,active and (" "..active.phase.." "..describe(active)) or (" Storage "..view.storage.." | "..#view.queue.." queued"),nil,c.lightBlue)
    local latest=view.history[1]
    row(h-1,latest and (" #"..latest.id.." "..(latest.ok and "OK " or "STOP ")..latest.summary) or " No completed orders",nil,
      latest and not latest.ok and c.orange or c.lime)
    row(h," "..notice,c.gray)
    if tab==1 then
      local names={}
      for k in pairs(view.recipes) do names[#names+1]=k end
      table.sort(names)
      if #names==0 then row(5," Start crafty worker",nil,c.yellow) return end
      local size=(h-11)*2
      local pages=math.ceil(#names/size)
      page=math.min(page,pages)
      for i=1,size do
        local k=names[(page-1)*size+i]
        if not k then break end
        local x=(i-1)%2*math.floor(w/2)
        local r=view.recipes[k]
        bar(1+x,4+math.floor((i-1)/2),math.floor(w/2), " "..k.." x"..r.per,
          selected==k and c.blue or i%2==0 and c.gray or c.black,
          r.heat and c.orange or c.white,function() selected=k; count=1; confirm=nil end)
      end
      local half=math.floor(w/2)
      bar(1,h-7,half," < Prev "..page.."/"..pages,c.gray,nil,function() page=math.max(1,page-1); confirm=nil end)
      bar(half+1,h-7,w-half," Next >",c.blue,nil,function() page=math.min(pages,page+1); confirm=nil end)
      local recipe=view.recipes[selected]
      if not recipe then return end
      row(h-6," "..selected.." x"..count.." = "..(recipe.per*count).." items",nil,c.yellow)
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
    elseif event=="ct_book_search" then
      tab=4; confirm=nil; book.find(a); draw()
    elseif tab==4 and book.input(event,a) then draw()
    elseif event=="monitor_touch" and a==name and (not lastTouch or now()-lastTouch>(tab==4 and 80 or 250)) then
      lastTouch=now()
      for _,btn in ipairs(buttons) do
        if d==btn.y and b>=btn.x and b<=btn.right then btn.fn(); draw(); break end
      end
    elseif event=="monitor_resize" and a==name then confirm=nil; draw()
    elseif event=="timer" and a==timer then
      timer=os.startTimer(2)
      if confirm and now()>confirm then confirm=nil; draw() end
      if pending and now()-pending>6000 then pending=nil; notice="Check queue before retry"; draw() end
      if not view or now()-stamp>8000 then confirm=nil; draw(); send(5,{kind="view?"}) end
    end
  end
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
