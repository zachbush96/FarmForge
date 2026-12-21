extends RefCounted
# The road book is a live view over the same payments as the ground pads.
# A click spends no more than the amount on the button at press time.
const Cat=preload("res://systems/farm_catalog.gd")
const Postcard=preload("res://scripts/postcard.gd")
const MINT=Color("daeddb")
const SUB=Color("3c6258")
const PAGE=5
var active=false
var tab=0
var offset=0
var records={}
var metrics={}
var sites=[]
var banner=""
var banner_for=0.
var timer=0.
var offer
var details
var terms
var order_name
var order_line
var output
var total
var title
var ui
var generation=0
var press_quotes={}

func clear():
 generation+=1
 active=false
 records.clear()
 metrics.clear()
 sites.clear()
 press_quotes.clear()
 offer=null
 details=null
 terms=null
 order_name=null
 order_line=null
 output=null
 total=null
 title=null
 ui=null

func open(panel,section:int):
 offset=0
 banner=""
 banner_for=0.
 render(panel,section)

func switch(section:int):
 redraw.call_deferred(generation,section,0)

func redraw(token:int,section:int,scroll:int):
 if not active or generation!=token or not ui.sheet.visible: return
 render(ui,section)
 if scroll>0: scroll_later(generation,scroll)

func scroll_later(token:int,pos:int):
 var tree=ui.get_tree()
 await tree.process_frame
 await tree.process_frame
 if active and token==generation: ui.sheet_scroll.scroll_vertical=pos

func render(panel,section:int):
 var f=panel.farm
 var r=f.sim.road
 panel.begin("Farm road" if section==0 else ("Shared tools" if section==3 else r.current.spec.name if r.current else "Cider Hollow"))
 ui=panel
 active=true
 tab=section
 ui.status.show()
 title=ui.head.get_child(0)
 fit(title,title.text,27,ui.sheet_panel.size.x-180)
 var row=ui.line()
 for i in range(4):
  var b=ui.action(row,["Farms","Build","Orders","Tools"][i],switch.bind(i),Button.new(),ui.GOLD if tab==i else MINT)
  b.add_theme_font_size_override("font_size",19)
  b.custom_minimum_size.x=72
 if tab==0: ownership(r)
 elif tab==1 and r.current: investments(Cat.LOCAL)
 elif tab==2 and r.current: orders(r.current)
 elif tab==3: investments(Cat.TOOLS)
 else:
  note("Build a crew and fill orders on each farm you buy.")
  ui.action(ui.page,"Choose a new farm",switch.bind(0),Button.new(),ui.GOLD)
  ui.action(ui.page,"Cider Hollow upgrades",home)
  ui.action(ui.page,"Manage the home team",home.bind(1))
 var foot=ui.line()
 if r.current: ui.action(foot,"Go home",visit.bind(0),Button.new(),MINT)
 else: ui.action(foot,"Home farm",home,Button.new(),MINT)
 ui.action(foot,"Save slots",home.bind(2),Button.new(),MINT)
 timer=0.
 ui.tick(f,0.)

func fit(l:Label,value:String,pt:int,width:float):
 var n=pt
 while n>13 and ui.bold.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>maxf(100.,width): n-=1
 l.add_theme_font_size_override("font_size",n)
 l.text=value

func note(value:String)->Label:
 var l=ui.line_note(value)
 l.custom_minimum_size.y=32
 l.add_theme_font_size_override("font_size",18)
 return l

func home(section:int=0):
 go_home_page.call_deferred(generation,section)

func go_home_page(token:int,section:int):
 if active and token==generation: ui.show_farm(section)

func visit(number:int):
 travel.call_deferred(generation,number)

func travel(token:int,number:int):
 if not active or token!=generation: return
 var panel=ui
 var f=panel.farm
 panel.close_sheet()
 f.visit_farm(number)
 panel.layout()
 panel.tick(f,0.)

func ownership(r):
 var locked=r.paid.has("deed")
 var lead=note("Farm %d   •   %s"%[r.farms.size()+1,"Reserved for you" if locked else "Choose your land"])
 lead.add_theme_color_override("font_color",ui.GOLD)
 var row=ui.line()
 for index in range(2):
  if locked and index!=r.fork: continue
  var spec=r.plan(index)
  var card=Postcard.new()
  card.spec=spec
  card.chosen=index==r.fork
  card.typeface=ui.bold
  card.worth=Cat.raw(spec,{"water":0,"land":0},r.tools.quality)
  card.tooltip_text=spec.name
  card.accessibility_name="%s, %s, %d plots"%[spec.name,spec.crop,spec.cols*spec.start_rows]
  card.custom_minimum_size=Vector2(90,201)
  card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  for state in ["normal","focus","hover","pressed","hover_pressed"]: card.add_theme_stylebox_override(state,StyleBoxEmpty.new())
  row.add_child(card)
  card.pressed.connect(select.bind(index))
  sites.append(card)
 details=note("")
 offer=ui.action(ui.page,"",acquire,Button.new(),ui.GOLD)
 offer.tooltip_text="Get farm"
 offer.add_theme_stylebox_override("disabled",ui.skin(Color("c8ddcd"),20,1))
 offer.add_theme_color_override("font_disabled_color",SUB)
 offer.button_down.connect(hold_quote.bind("deed"))
 offer.custom_minimum_size.y=72
 offer.add_theme_font_size_override("font_size",20)
 terms=note("")
 if not r.farms.is_empty():
  var lot=r.farms.back()
  if lot.requirement()!="":
   meter("work","Upgrades",lot.targets().work)
   meter("orders","Orders",lot.targets().orders)
   meter("sales","Sales",lot.targets().sales)
   if r.current!=lot:
    ui.action(ui.page,"Visit "+lot.spec.name,visit.bind(lot.spec.number),Button.new(),MINT)
  var count=r.farms.size()
  var from=clampi(count-offset,1,count)
  var to=maxi(1,from-PAGE+1)
  var label=note("Your farms    •    %d–%d of %d"%[to,from,count])
  label.add_theme_color_override("font_color",ui.GOLD)
  for n in range(from,to-1,-1):
   var site=r.farms[n-1]
   var here=r.active==n
   var text="%d.  %s"%[n,site.spec.name]
   var b=ui.action(ui.page,text,switch.bind(1) if here else visit.bind(n),Button.new(),MINT if here else ui.PAPER)
   b.icon=ui.icons.get_icon(site.spec.kind)
   b.add_theme_constant_override("icon_max_width",40)
   b.add_theme_font_size_override("font_size",18)
   b.alignment=HORIZONTAL_ALIGNMENT_LEFT
   b.clip_text=true
   var info="Build" if here else Cat.money(site.pay_per_minute())+"/min" if site.pay_per_minute() else "Visit"
   var tag=at(b,info,17,ui.INK,0,12,-14,-12)
   tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
   for key in ["normal","pressed","hover","focus","hover_pressed"]: b.get_theme_stylebox(key).content_margin_right=127
  if count>PAGE:
   var pager=ui.line()
   if to>1: ui.action(pager,"Older farms",flip.bind(PAGE))
   if offset>0: ui.action(pager,"Newer farms",flip.bind(-PAGE))
 else:
  note("Travel back anytime. Your wallet and pack size travel with you. Each farm keeps its own crops and stock.")

func flip(step:int):
 offset=maxi(0,offset+step)
 redraw.call_deferred(generation,tab,ui.sheet_scroll.scroll_vertical)

func select(index:int):
 var f=ui.farm
 var r=f.sim.road
 if index==r.fork or not r.choose(index): return
 for card in sites:
  card.chosen=card.spec.fork==index
  card.queue_redraw()
 f.troupe.play(f,"deposit")
 f.save_game()
 update_offer(f.sim,r)

func hold_quote(id:String):
 if records.has(id): press_quotes[id]=records[id].pay

func update_offer(s,r):
 var spec=r.plan()
 var due=r.remaining("deed")
 var full=r.price("deed")
 var price=r.market_price()
 var early=price>due
 var quote=price if early else installment(due,s.money)
 var raw=Cat.raw(spec,{"water":0,"land":0},r.tools.quality)
 var made=Cat.finished(spec,{"water":0,"land":0,"press":1},r.tools.quality)
 details.text="%s    •    %.0fs to grow    •    %s %s"%[spec.biome,spec.speed,spec.product,Cat.money(made)]
 if early:
  var lot=r.farms.back()
  update_meter("work",lot.built())
  update_meter("orders",lot.contracts)
  update_meter("sales",lot.sold)
  terms.text="Earn the %s price at %s. Each goal cuts the premium."%[Cat.exact(full),lot.spec.name]
  offer.text="Buy early   "+Cat.exact(price)
  if price>s.money: offer.text+="    •    Need "+Cat.money(price-s.money)
 elif due>s.money:
  offer.text="Pay "+Cat.exact(quote)+" toward "+spec.name if quote else "Save up   •   "+Cat.exact(due)+" left"
  terms.text="%s of %s paid. The first payment reserves this farm."%[Cat.exact(full-due),Cat.exact(full)]
 else:
  offer.text="Buy & visit    •    "+Cat.exact(due)
  terms.text="%s   •   %s each   •   Up to %d plots"%[spec.name,Cat.money(raw),spec.cols*spec.rows]
 offer.disabled=quote<=0 or quote>s.money
 offer.add_theme_font_size_override("font_size",17 if offer.text.length()>32 else 21)
 records.deed={"pay":quote}

func acquire():
 if not active: return
 var f=ui.farm
 var s=f.sim
 var r=s.road
 var n=r.farms.size()
 var quoted=press_quotes.get("deed",records.deed.pay)
 var early=r.market_price()>r.remaining("deed")
 var amount=f.invest("deed",quoted,quoted if early else 0)
 if amount<=0: return
 if r.farms.size()>n: visit(n+1)
 else:
  flash(Cat.money(amount)+" paid for "+r.plan().name)
  redraw.call_deferred(generation,0,0)

func at(parent,text:String,pt:int,tint:Color,x:float,y:float,x2:float,y2:float)->Label:
 var l=Label.new()
 ui.label(parent,l,text,pt,tint)
 l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 l.offset_left=x
 l.offset_top=y
 l.offset_right=x2
 l.offset_bottom=y2
 l.clip_text=true
 return l

func meter(key:String,caption:String,maximum:int):
 var row=ui.line()
 var label=Label.new()
 ui.label(row,label,caption,17,ui.PAPER)
 label.custom_minimum_size=Vector2(112,36)
 label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var bar=ProgressBar.new()
 row.add_child(bar)
 bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 bar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 bar.custom_minimum_size=Vector2(66,17)
 bar.show_percentage=false
 bar.max_value=maximum
 for state in ["background","fill"]:
  var style=ui.skin(Color("306155") if state=="background" else ui.GOLD,9,0)
  style.set_content_margin_all(0)
  bar.add_theme_stylebox_override(state,style)
 var value=Label.new()
 ui.label(row,value,"",17,MINT)
 value.custom_minimum_size=Vector2(96,34)
 value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 metrics[key]={"bar":bar,"value":value}

func update_meter(key:String,n:int):
 if not metrics.has(key): return
 var m=metrics[key]
 var maximum=int(m.bar.max_value)
 m.bar.value=n
 m.value.text="%d / %d"%[mini(n,maximum),maximum]
 m.value.modulate=ui.GOLD if n>=maximum else Color.WHITE

func investments(keys:Array):
 var f=ui.farm
 var s=f.sim
 var r=s.road
 if r.current and tab==1:
  var lot=r.current
  note("%d plots   •   %d/30 upgrades   •   %s each"%[lot.open_count(),lot.built(),Cat.money(lot.price_raw())])
 else:
  note("Equipment stays with you on every farm. The cart and home bank serve Cider Hollow.")
 var list=keys.duplicate()
 if tab==3: list.push_front("capacity")
 for id in list:
  var pack=id=="capacity"
  var b=ui.action(ui.page,"",buy.bind(id))
  b.button_down.connect(hold_quote.bind(id))
  b.custom_minimum_size=Vector2(82,94)
  b.icon=ui.icons.get_icon(id)
  b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
  b.add_theme_constant_override("icon_max_width",45)
  var name="Pack +8" if pack else Cat.TITLES[id]
  var lv=s.level(id) if pack else r.level(id)
  var cap=s.max_level(id) if pack else (Cat.COSTS[id].size() if id in Cat.LOCAL else Cat.HOME[id].size())
  var sub="Carry %d items on every farm"%(s.capacity+8) if pack else r.benefit(id)
  var heading=name+("   %d/%d"%[lv,cap] if cap>1 and not pack else "")
  b.tooltip_text=name
  var label=at(b,heading,21,ui.INK,66,4,-140,-46)
  fit(label,heading,21,ui.sheet_panel.size.x-269)
  var desc=at(b,sub,17,SUB,66,41,-140,-5)
  var price=at(b,"",18,ui.INK,0,12,-11,-12)
  price.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
  price.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  price.offset_left=-141
  price.offset_right=-10
  price.offset_top=13
  price.offset_bottom=-13
  var style=ui.skin(ui.GOLD,16,1)
  style.content_margin_left=4
  style.content_margin_right=4
  price.add_theme_stylebox_override("normal",style)
  b.add_theme_stylebox_override("disabled",ui.skin(Color("c8ddcd"),20,1))
  var due=s.remaining(id) if pack else r.remaining(id)
  var full=s.price(id) if pack else r.price(id)
  records[id]={"button":b,"price":price,"detail":desc,"style":style,"sub":sub,"pay":0,"name":name,"due":due,"full":full,"last":""}
 note("A payment below the price stays on that upgrade. You get the benefit as soon as it’s paid off.")

func installment(due:int,wallet:int)->int:
 if wallet>=due: return due
 # Small, deliberate deposits. Passive income cannot turn a held deposit
 # into an unexpectedly large debit when the finger lifts.
 return mini(wallet,maxi(1,ceili(due*.20)))

func update_purchases(s,r):
 for id in records:
  var rec=records[id]
  var due=rec.due
  var reason=""
  if id!="capacity": reason=r.blocked(s,id)
  var pay=installment(due,s.money) if reason.is_empty() else 0
  var stamp=str(pay)+"/"+reason+"/"+str(roundi(ui.sheet_panel.size.x))
  if stamp==rec.last: continue
  rec.last=stamp
  rec.pay=pay
  var partial=due>pay and reason.is_empty()
  var text=""
  var info=rec.sub
  if not due:
   text="Complete"
   info="All levels owned"
  elif not reason.is_empty():
   text=Cat.exact(due)
   info=reason
  elif partial:
   text="Pay "+Cat.exact(pay) if pay else "Save up"
   text+="\n"+Cat.money(due)+" left"
  else:
   text=("Finish " if rec.full>due else "Buy ")+Cat.exact(due)
  if due and rec.full>due: info=Cat.exact(rec.full-due)+" paid  •  "+Cat.exact(due)+" left"
  rec.button.disabled=pay<=0
  rec.style.bg_color=ui.GOLD if not partial and pay else Color("f5dba9") if pay else Color("b1d3bb")
  rec.button.accessibility_name=rec.name+", "+info+", "+text
  fit(rec.detail,info,17,ui.sheet_panel.size.x-269)
  fit(rec.price,text,18,119.)

func buy(id:String):
 if not active or not records.has(id): return
 var rec=records[id]
 var quoted=press_quotes.get(id,rec.pay)
 var f=ui.farm
 var amount=0
 if id=="capacity":
  amount=f.invest_pack(quoted)
 else: amount=f.invest(id,quoted)
 if amount<=0: return
 flash(rec.name+"   •   "+Cat.money(amount)+(" paid" if amount<rec.due else " spent"))
 redraw.call_deferred(generation,tab,ui.sheet_scroll.scroll_vertical)

func flash(value:String):
 banner=value
 banner_for=1.35
 timer=0.

func orders(lot):
 order_name=note("")
 order_name.add_theme_color_override("font_color",ui.GOLD)
 order_name.add_theme_font_size_override("font_size",22)
 order_line=note("")
 meter("job","Order",lot.order.target)
 note("The bonus goes into this farm’s till. A new order starts right away.")
 output=note("")
 total=note("")
 note("Truck route").add_theme_color_override("font_color",ui.GOLD)
 var row=ui.line()
 for mode in ["smart","fresh","hold"]:
  var caption={"smart":"Smart","fresh":"Sell fresh","hold":"Hold"}[mode]
  var b=ui.action(row,caption,route.bind(mode),Button.new(),ui.GOLD if mode==lot.route else MINT)
  b.add_theme_font_size_override("font_size",19)
 if not lot.levels.haul: note("Hire a picker and buy a truck to run this route.")
 note({"smart":"Feed the workshop first. Sell any extra crops fresh.","fresh":"Take all new loads straight to market. Feed the workshop by hand.","hold":"Leave the harvest on the pallet for you to carry."}[lot.route])
 var line="Managed farms earn %s/min while you work here. Managers keep working for up to eight hours when you leave."%Cat.money(ui.farm.sim.road.shares_at_home())
 if not lot.levels.manager: line+=" Hire a manager to cover delivery orders."
 note(line)

func route(mode:String):
 var f=ui.farm
 f.sim.road.current.route=mode
 f.save_game()
 flash("Truck route updated")
 redraw.call_deferred(generation,2,ui.sheet_scroll.scroll_vertical)

func tick(panel,dt:float):
 if not active or ui!=panel: return
 banner_for-=dt
 timer-=dt
 if timer>0: return
 timer=.12
 var s=ui.farm.sim
 var r=s.road
 var lot=r.current
 var balance=Cat.exact(s.money)
 if lot: balance+="   •   Till "+Cat.money(lot.cash)
 elif r.minute_rate: balance+="   •   +"+Cat.money(r.minute_rate)+"/min"
 var width=ui.sheet_panel.size.x-50
 fit(ui.status,banner if banner_for>0 else balance,20,width)
 ui.status.modulate=ui.GOLD if banner_for>0 else Color.WHITE
 fit(title,title.text,27,width-136)
 if tab==0: update_offer(s,r)
 elif tab==2 and lot:
  order_name.text=lot.order.client+"   •   +"+Cat.exact(lot.order.reward)
  order_line.text=lot.contract_title()
  metrics.job.bar.max_value=lot.order.target
  update_meter("job",lot.progress)
  var product=Cat.money(lot.price_made()) if lot.levels.press else "needs a workshop"
  output.text="%s %s   •   %s %s\n%d on pallet   /   %d in workshop   /   %d for sale"%[lot.spec.crop,Cat.money(lot.price_raw()),lot.spec.product,product,lot.pallet.harvest,lot.hopper,lot.units()]
  total.text="%d sold   •   %d orders   •   %s earned"%[lot.sold,lot.contracts,Cat.money(lot.earned)]
 elif records: update_purchases(s,r)
