extends Control
# An original shop sign for the next tenant of the wholesale route.
const WALLS=["da6e43","39978a","5887bb","d59543","9b78bf","ed9e75","729d53","c76071"]
const TONES=["995336","ffc493","ce8354","ef9d65","874b39","f5b881"]
var offer:Dictionary
var font:Font

func block(x:float,y:float,w:float,h:float,tone:String,r:int=0):
 var paper=StyleBoxFlat.new()
 paper.bg_color=Color(tone)
 paper.set_corner_radius_all(r)
 draw_style_box(paper,Rect2(x,y,w,h))

func _draw():
 if offer.is_empty(): return
 var accent=WALLS[(offer.index-1)%WALLS.size()]
 var tone=TONES[offer.index%TONES.size()]
 var x=(size.x-360.)*.5
 var span=size.x-16.
 block(1,3,size.x-2,160,"103634",18)
 block(8,9,span,147,"f5d79c",15)
 block(15,30,span-14,110,accent,11)
 block(25,49,span-34,81,"294b44",5)
 # Folded striped valance and a shaded trading window.
 var sections=17
 var step=span/sections
 for i in range(sections):
  var c="fff5db" if i%2 else accent
  block(8+i*step,9,step+.15,38,c,7)
  draw_circle(Vector2(8+(i+.5)*step,45.),step*.5,Color(c))
  draw_line(Vector2(8+(i+.5)*step,14),Vector2(8+(i+.5)*step,37),Color.WHITE*.13+Color(c),3.)
 draw_set_transform(Vector2(x,0))
 # Clerk, hat, apron and two produce trays.
 block(35,95,54,49,"57c49b",18)
 block(45,104,34,36,"ec8b35",8)
 block(55,88,14,15,tone,5)
 block(40,65,44,37,tone,13)
 block(37,65,9,20,"65362d",4)
 block(40,58,43,16,"f9bb3b",6)
 block(32,69,61,7,"ffda6a",4)
 for at in [55,72]: draw_circle(Vector2(at,84),2.2,Color("302b2b"))
 draw_arc(Vector2(64,88),5,.45,2.68,9,Color("863f31"),1.9,true)
 for i in range(8):
  var left=i<4
  var pos=Vector2(20+i*9 if left else 81+(i-4)*9,122-(i%2)*5)
  draw_circle(pos,8,Color("e9523b" if left else "a6c54a"))
  draw_circle(pos-Vector2(2,3),2,Color("ffedb1"))
 for at in [13,74]: block(at,125,45,9,"c4773b",2)
 draw_string(font,Vector2(128,90),offer.name,HORIZONTAL_ALIGNMENT_LEFT,223,20,Color("fff2c2"))
 draw_string(font,Vector2(128,117),"Hire "+offer.seller,HORIZONTAL_ALIGNMENT_LEFT,222,18,Color("97eed0"))
 draw_set_transform(Vector2.ZERO)
 block(8,133,span,17,"965335",5)
 block(8,130,span,8,"f7b55e",4)
