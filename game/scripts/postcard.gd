extends Button
# Original miniature farm landscapes. The same offer supplies the art,
# number of plots, crop, processing recipe and expected starting price.
const Cat=preload("res://systems/farm_catalog.gd")
const PALETTES=[
 ["99dbe4","ffcc67","82aa55","cc6430"],["8ed8ea","b7d8e3","529d83","236b67"],
 ["ffcf91","d59882","89af51","557f37"],["a7dfef","ffe89b","a8bd4c","578036"],
 ["ffbc8b","ffd369","97a945","af5434"],["e1c8fb","f9d7ae","a7bb82","6556a3"],
 ["7fdaec","f1ddb1","73aa61","378567"],["c3ebd7","ffd899","85c86a","40794d"]]
const INK=Color("143e3b")
const GOLD=Color("ffc44e")
var spec:Dictionary
var chosen=false
var typeface:Font
var worth=0

func caption(value:String,mid:float,height:float,limit:float,pt:int,col:Color):
 while pt>12 and typeface.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>limit: pt-=1
 draw_string(typeface,Vector2(mid-limit*.5,height),value,HORIZONTAL_ALIGNMENT_CENTER,limit,pt,col)

func polygon(points:Array,tint:Color):
 draw_colored_polygon(PackedVector2Array(points),tint)

func _draw():
 if spec.is_empty(): return
 var w=size.x
 var accent=Color(spec.color)
 var color=PALETTES[spec.theme]
 var W=w-14.
 var low=Color(color[2])
 var top=Color(color[3])
 var tint=Color(color[0])
 var sun=Color(color[1])
 var panel=StyleBoxFlat.new()
 panel.bg_color=GOLD if chosen else Color("fff6de")
 panel.set_corner_radius_all(17)
 draw_style_box(panel,Rect2(Vector2.ZERO,size))
 draw_set_transform(Vector2(7,7),0.,Vector2(W/220.,1.))
 var sky=StyleBoxFlat.new()
 sky.bg_color=tint
 sky.corner_radius_top_left=13
 sky.corner_radius_top_right=13
 draw_style_box(sky,Rect2(0,0,220,101))
 draw_circle(Vector2(165,28),18,sun)
 for x in [22.,38.,49.,58.,104.,118.,135.]:
  var y=23 if x<70 else 13
  draw_circle(Vector2(x,y),7+4*sin(x),Color("fffce8ce"))
 for i in range(4):
  var x=26.+i*56.
  var y=29.+9*sin(spec.seed*.01+i*2.8)
  polygon([Vector2(maxf(0,x-55),62),Vector2(x,y),Vector2(minf(220,x+55),62)],top.lerp(tint,.5))
  polygon([Vector2(x,y),Vector2(minf(220.,x+31),62),Vector2(minf(220.,x+55),62)],top.lerp(tint,.7))
 draw_rect(Rect2(0,54,220,47),low)
 for x in [13.,26.,92.,105.,117.,183.,192.,208.]:
  var y=51.+sin(x*.3)*5
  draw_rect(Rect2(x-1.5,y,3,14),Color("966131"))
  if spec.theme in [1,5]:
   polygon([Vector2(x-10,y+6),Vector2(x,y-18),Vector2(x+10,y+6)],top)
  else:
   draw_circle(Vector2(x,y),10,top)
   draw_circle(Vector2(x-3,y-4),6,top.lightened(.14))
 if spec.theme in [1,6]:
  polygon([Vector2(0,61),Vector2(220,56),Vector2(220,67),Vector2(0,78)],Color("52bfd1"))
  draw_line(Vector2(151,62),Vector2(192,61),Color("d1ffee"),1.4)
 for i in range(9):
  var x=6.+i*24.
  var x2=29.+i*19.
  polygon([Vector2(maxf(0,x-8),101),Vector2(x2-3,70),Vector2(x2+4,70),Vector2(minf(220,x+10),101)],low.darkened(.18))
  for j in range(4):
   var p=Vector2(lerpf(x2,x,.18+j*.235),74+j*7)
   draw_circle(p,3.6+j*.55,accent)
   draw_circle(p-Vector2.ONE,1.67,accent.lightened(.56))
 polygon([Vector2(96,101),Vector2(71,76),Vector2(58,65),Vector2(75,65),Vector2(95,75),Vector2(138,101)],Color("ffe2a3"))
 draw_rect(Rect2(40,50,38,18),Color("c7553b"))
 draw_rect(Rect2(61,50,20,18),Color("a0392d"))
 polygon([Vector2(39,52),Vector2(51,37),Vector2(65,52)],Color("ed7142"))
 polygon([Vector2(51,36),Vector2(72,36),Vector2(85,52),Vector2(63,52)],Color("374e49"))
 draw_polyline(PackedVector2Array([Vector2(36,53),Vector2(51,36),Vector2(64,53)]),Color("fff5d7"),3.)
 draw_rect(Rect2(46,54,11,14),Color("fff5d7"))
 draw_rect(Rect2(48,56,7,12),Color("663f32"))
 if chosen:
  draw_circle(Vector2(198,19),14,INK)
  draw_polyline(PackedVector2Array([Vector2(191,19),Vector2(196,24),Vector2(205,14)]),GOLD,4.,true)
 draw_set_transform(Vector2.ZERO)
 caption(spec.name,w*.5,135,w-15,23,INK)
 caption("%d plots    %s each"%[spec.cols*spec.start_rows,Cat.money(worth)],w*.5,161,w-14,17,INK)
 var txt=spec.crop+" → "+spec.product
 caption(txt,w*.5,187,w-14,17,INK)
 if has_focus():
  var edge=StyleBoxFlat.new()
  edge.bg_color=Color.TRANSPARENT
  edge.border_color=Color("fffff4")
  edge.set_border_width_all(3)
  edge.set_corner_radius_all(16)
  draw_style_box(edge,Rect2(Vector2.ZERO,size))
