-- ChristmasTurtles workshop 1.0 | Central #0 and Crafting #5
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
    if not live then row(3," Waiting for controller...") return end
    for i,title in ipairs({" Orders"," Queue"," Crew"}) do
      local x=math.floor((i-1)*w/3)
      bar(x+1,2,math.floor(i*w/3)-x,title,tab==i and c.cyan or c.gray,c.white,
        function() tab=i; page=1; confirm=nil end)
    end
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
    elseif event=="monitor_touch" and a==name and (not lastTouch or now()-lastTouch>250) then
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
assert(role==0 or role==5,"Use #0 Central or #5 Crafting")
connect()
if role==5 then
  assert(not cmd,"Run orders on #5 without arguments")
  controller()
elseif not cmd or cmd=="screen" then screen()
else console() end
