extends RefCounted
# A deed stores a number and a fork in the road. Generation 1 never rerolls
# existing terrain or prices when the game is restarted.
const CROPS=[
 {"kind":"apple","crop":"Apples","unit":"apple","product":"Cider","place":"Orchard","color":"ed5949","biome":"Autumn hills","share":100,"speed":16.0,"market":2.0},
 {"kind":"berry","crop":"Blueberries","unit":"berry","product":"Berry jam","place":"Lake","color":"6570d7","biome":"Pine lakes","share":117,"speed":21.0,"market":1.85},
 {"kind":"grape","crop":"Grapes","unit":"grape","product":"Grape juice","place":"Vines","color":"a460ce","biome":"Sunlit vineyards","share":114,"speed":20.0,"market":2.0},
 {"kind":"sunflower","crop":"Sunflowers","unit":"sunflower","product":"Seed oil","place":"Prairie","color":"ffba28","biome":"Honey prairie","share":93,"speed":13.0,"market":2.35},
 {"kind":"pumpkin","crop":"Pumpkins","unit":"pumpkin","product":"Pumpkin pie","place":"Hollow","color":"ed812c","biome":"Maple woods","share":131,"speed":24.0,"market":1.7},
 {"kind":"lavender","crop":"Lavender","unit":"sprig","product":"Perfume","place":"Heights","color":"a575cf","biome":"Misty foothills","share":121,"speed":19.0,"market":1.95},
 {"kind":"cotton","crop":"Cotton","unit":"boll","product":"Cloth","place":"Delta","color":"fdf3dc","biome":"River flats","share":96,"speed":14.0,"market":2.4},
 {"kind":"pear","crop":"Pears","unit":"pear","product":"Pear nectar","place":"Grove","color":"bad340","biome":"Spring meadows","share":107,"speed":17.0,"market":2.2}
]
const NAMES=["Willow","Honey","Foxglove","Sunrise","Briar","Juniper","Meadow","Elder","Copper","Rosy","Silver","Clover","Cedar","Hazel","Wildflower","Moonrise","Rosewood","Brook","Poppy","Golden","Bluebird","Wren","Sweetwater","Fern","Maple","Thistle","Aspen","Robin","Dawn","Summer","Rainy","Finch"]
const TITLES={
 "crew":"Pickers","haul":"Delivery truck","press":"Workshop","shop":"Market stalls",
 "land":"Field extension","water":"Water tower","bank":"Auto deposit","manager":"Farm manager",
 "home_bank":"Bank both tills","express":"Express cart","boots":"Trail boots","reach":"Harvest tools",
 "belt":"Loading belt","quality":"Seed research","deed":"New farm","rail":"Freight line",
 "outlet":"Town store","outfit":"Starter crew"
}
const COSTS={
 # Prices are in units of a property's base crop value, paid in dollars.
 "crew":[26,45,70,108,160,225,320,455],
 "haul":[40,128,305],
 "press":[52,102,175,295,475],
 "water":[34,78,157,310],
 "land":[46,114,235],
 "shop":[32,76,164,310,525],
 "bank":[50],
 "manager":[196],
 "rail":[132,345,735]
}
const LOCAL=["crew","haul","press","shop","land","water","bank","manager","rail"]
const FREIGHT_CAP=[0,6,14,26]
const FREIGHT_TIME=[0.,36.,32.,28.]
const FREIGHT_PERCENT=[0,180,215,255]
const TRAITS={
 "spring":"25% less growing time",
 "crossroads":"1 extra sale per second",
 "depot":"50% larger truckloads",
 "craft":"Products worth 25% more",
 "fair":"75% bigger order bonuses",
 "lodge":"25% off pickers and trucks",
 "port":"50% more manager income",
 "gears":"25% less processing time"
}
const OPENING_CREW=["crew","crew","haul","press","bank"]
const SHOPS=["Market","Bakery","Pantry","Deli","Grocer","Café","Trading Post","Farm Shop"]
const CLERKS=["Mae","Leo","Ivy","Noah","Sam","Olive","Lou","Isa","Kit","Jun","Zoe","Finn","Eli","May","Rob","Rose"]
const PERMITS=3

# Each manager supplies three town shops. Net income is a flat wholesale
# margin, independent of any crate that can also be sold in the player's shop.
static func outlet(index:int)->Dictionary:
 var section=(index-1)/PERMITS+1
 var unit=base(section)
 var name=NAMES[(index*11+section*2)%NAMES.size()]+" "+SHOPS[(index*3+index/8)%SHOPS.size()]
 return {"name":name,"seller":CLERKS[(index*7+section)%CLERKS.size()],"index":index,
  "price":unit*(150+5*index),"rate":unit*(7+(index-1)%PERMITS)}

static func local_max()->int:
 var n=0
 for k in LOCAL: n+=COSTS[k].size()
 return n
const TOOLS=["home_bank","express","boots","reach","belt","quality"]
const HOME={
 "home_bank":[675],
 "express":[900,2350,6200],
 "boots":[560,1600,4900,14000],
 "reach":[740,1850,5700,15200,39500],
 "belt":[450,1300,3800,12500],
 "quality":[1200,3100,8000,18500,39000,78000,145000,260000,420000,700000]
}
const CARRIERS=[0,6,15,30]
const PRESS_TIME=[0.,2.4,1.6,1.05,.69,.45]
const PARTNERS=["Railway café","Hilltop fair","Valley grocer","Harbor kitchen","Sunday market","Cider Hollow","Orchard inn","Riverside stores"]

static func money(dollars:int)->String:
 return "$"+compact(dollars)

static func count(n:int,noun:String)->String:
 return str(n)+" "+noun+("" if n==1 else "s")

static func compact(n:int)->String:
 if n<10000: return str(n)
 for unit in [[1000000000000,"T"],[1000000000,"B"],[1000000,"M"],[1000,"k"]]:
  if n>=unit[0]:
   # Truncate so the display never rounds a short wallet up to a purchase.
   var tens=floori(float(n)*10./unit[0])
   return str(tens/10)+((".%d"%(tens%10)) if tens%10!=0 else "")+unit[1]
 return str(n)

static func exact(n:int)->String:
 var s=str(n)
 var i=s.length()-3
 while i>0:
  s=s.insert(i,",")
  i-=3
 return "$"+s

static func base(number:int)->int:
 # Smooth growth, with a long linear tail so prices remain integer dollars.
 var n=maxi(0,number-1)
 return 12+4*n+mini(n,1000)*n/2

static func deed(number:int)->int:
 if number<=1: return 1250
 var i=number-2
 return base(number-1)*(390+mini(i,240)*105+mini(i,60)*mini(i,240))

static func offer(number:int,fork:int)->Dictionary:
 var seed=(number*48271+fork*113327+8179)%2147483647
 var t=posmod(number-1+3*(int((number-1)/8))+fork*5,8)
 var spec=CROPS[t].duplicate()
 var cols=8+mini(6,2*((number-1)/2))+2*(fork if number<=2 else (seed/97)%2)
 var rows=8+mini(6,2*(number/3))+2*((seed/137)%2 if number>=3 else 0)
 var prefix=NAMES[(seed/17+number*7+fork*9)%NAMES.size()]
 if number==1: prefix="Copper" if fork==0 else "Moonrise"
 var perk=TRAITS.keys()[posmod(number*3+((number-1)/8)*2+5*fork,TRAITS.size())] if number>1 else ""
 if perk=="spring": spec.speed*=.75
 if perk=="crossroads": spec.market+=1.
 spec.merge({"number":number,"fork":fork,"theme":t,"seed":seed,"name":prefix+" "+spec.place,
  "perk":perk,"bonus":TRAITS.get(perk,""),
  "cols":cols,"start_rows":rows,"rows":rows+6,"open_rows":rows,
  "base":base(number),"price":deed(number)},true)
 return spec

static func next_goal(number:int)->Dictionary:
 return {"sales":mini(900,155+35*number),"work":mini(15,4+number),"orders":mini(8,1+number/2)}

static func fresh_levels(keys:Array)->Dictionary:
 var levels={}
 for id in keys: levels[id]=0
 return levels

static func raw(spec:Dictionary,lv:Dictionary,research:int)->int:
 return maxi(1,roundi(spec.base*spec.share*(100+lv.water*8+lv.land*6+research*8)/10000.0))

static func finished(spec:Dictionary,lv:Dictionary,research:int)->int:
 return roundi(raw(spec,lv,research)*(3.1+.24*lv.press)*(1.25 if spec.perk=="craft" else 1.))

static func cargo_limit(spec:Dictionary,tier:int)->int:
 return CARRIERS[tier]*3/2 if spec.perk=="depot" else CARRIERS[tier]

static func production_time(spec:Dictionary,tier:int)->float:
 return PRESS_TIME[tier]*(.75 if spec.perk=="gears" else 1.)

static func local_price(spec:Dictionary,id:String,tier:int)->int:
 var price=spec.base*COSTS[id][tier]
 return ceili(price*.75) if spec.perk=="lodge" and id in ["crew","haul"] else price

static func regen(spec:Dictionary,lv:Dictionary)->float:
 return spec.speed/(1.+.24*lv.water)

static func sell_rate(spec:Dictionary,lv:Dictionary)->float:
 return spec.market+lv.shop*.90

static func share(spec:Dictionary,lv:Dictionary)->int:
 # A manager runs a wholesale route while the player is working elsewhere.
 var rate=spec.base*(4+lv.crew*2+lv.press*2+lv.haul*2+lv.water+lv.shop+lv.land*2+lv.rail*3)
 return rate*3/2 if spec.perk=="port" else rate

static func contract(spec:Dictionary,lv:Dictionary,serial:int)->Dictionary:
 var seed=posmod(spec.seed+serial*971,2147483647)
 var goal=mini(96,18+serial*4+spec.number*2)
 var kind=["sell","pick","deliver","sell","pack","pick","sell","pack"][serial%8]
 if kind=="pack" and lv.press==0: kind="sell"
 var target=goal if kind!="pack" else maxi(8,goal/3)
 if kind=="deliver": target=mini(40,goal)
 var task={"sell":"Sell at the market","pick":"Harvest crops","deliver":"Deliver by hand","pack":"Make "+spec.product.to_lower()}[kind]
 var reward=spec.base*(7+goal/3+serial%4*2)
 if spec.perk=="fair": reward=roundi(reward*1.75)
 return {"kind":kind,"target":target,"title":task,"reward":reward,"client":PARTNERS[seed%PARTNERS.size()]}
