extends "res://scripts/workshop_models.gd"
# Original CC0-1.0 Farm Road rail stock. +X is the direction of travel.
# Reuse the market's paint and indexed geometry for the whole siding.
const COAL="243343"
const BLUE="24606c"
const LIGHT="ffef91"
const RIM="8ea2a1"
const ENAMEL="de4536"
const DARK="8a3540"
const MILK="ffebbf"

func shape()->ArrayMesh:
 var model=surface.commit()
 begin()
 return model

# Twenty-six copies make a continuous raised rail bed across grass and water.
func track()->ArrayMesh:
 box(0,.006,0,4,.118,1.864,"67514a")
 for side in [-1,1]:
  box(0,.023,side*.937,4,.109,.14,"937456")
  box(0,.133,side*.562,4,.084,.106,IRON)
  box(0,.18,side*.562,4,.032,.124,RIM)
 for i in range(6):
  var x=(i-2.5)*4./6.
  box(x,.081,0,.255,.082,1.836,"ac7746" if i%2 else "985b40")
  for side in [-1,1]:
   box(x,.116,side*.564,.151,.055,.358,IRON)
 return shape()

func crossing()->ArrayMesh:
 for i in range(11):
  var x=(i-5)*.426
  box(x,.146,0,.403,.061,.94,OAK if i%2 else "bd7947")
  for side in [-1,1]:
   box(x,.142,side*.811,.401,.064,.341,WOOD if i%2 else OAK)
 return shape()

func engine()->ArrayMesh:
 # Running boards, outside steam chests, couplers and a raked pilot.
 deck(-.11,.78,0,3.79,.333,1.028,.086,COAL)
 deck(-.11,.988,0,3.873,.145,1.68,.108,DARK)
 deck(-.11,1.069,0,3.895,.065,1.705,.114,BRASS)
 for side in [-1,1]:
  drum(1.316,.652,.764*side,.124,.647,BLUE,SIDE)
  drum(1.115,.652,.764*side,.146,.092,BRASS,SIDE)
  drum(.82,.652,.764*side,.049,.685,RIM,SIDE)
  drum(1.933,.809,.472*side,.124,.293,COAL,SIDE)
  drum(2.072,.809,.472*side,.141,.082,BRASS,SIDE)
 for i in range(-3,4):
  box(2.048,.535,i*.219,.106,.599,.126,ENAMEL,slant(36))
 box(2.204,.292,0,.149,.108,1.571,COAL)
 box(1.823,.792,0,.194,.319,1.655,ENAMEL)
 # Enamel boiler, riveted front plate, bell dome, steam pipe and lamp.
 drum(.524,1.542,0,.536,2.146,timber,SIDE)
 for x in [-.324,.424,1.211]:
  drum(x,1.542,0,.559,.094,BRASS,SIDE)
 drum(1.536,1.542,0,.566,.409,INK,SIDE)
 drum(1.764,1.542,0,.478,.086,RIM,SIDE)
 drum(1.827,1.542,0,.417,.076,COAL,SIDE)
 drum(1.886,1.542,0,.224,.091,fabric,SIDE)
 drum(1.944,1.542,0,.122,.089,LIGHT,SIDE)
 for i in range(8):
  var a=i*PI*.25
  box(1.879,1.542+.337*cos(a),.337*sin(a),.041,.056,.055,BRASS)
 for side in [-1,1]:
  drum(.636,1.547,side*.598,.031,1.911,MILK,SIDE)
  for x in [-.191,1.14]:
   box(x,1.527,.563*side,.057,.087,.159,BRASS)
 drum(1.118,2.19,0,.17,.421,COAL)
 drum(1.118,2.379,0,.215,.112,BRASS)
 drum(1.118,2.564,0,.214,.301,INK,Vector3.ZERO,1.681)
 drum(1.118,2.766,0,.384,.136,COAL)
 drum(1.118,2.832,0,.376,.047,BRASS)
 drum(1.118,2.861,0,.31,.028,INK)
 drum(.162,2.106,0,.22,.291,BRASS)
 orb(.162,2.252,0,.445,.304,.445,BRASS)
 drum(.162,2.412,0,.068,.108,ENAMEL)
 drum(1.759,2.074,0,.172,.298,BRASS,SIDE)
 drum(1.919,2.074,0,.136,.049,LIGHT,SIDE)
 # Short, glazed cab with a rolled roof and the property's crop badge.
 deck(-1.206,1.377,0,1.448,.589,1.486,.051,fabric)
 deck(-1.206,1.68,0,1.462,.094,1.524,.041,BRASS)
 box(-1.199,2.026,0,1.302,.723,1.334,GLASS)
 for side in [-1,1]:
  for x in [-1.833,-1.153,-.548]:
   box(x,2.048,side*.689,.123,.741,.125,fabric)
  for x in [-1.536,-.841]:
   box(x,2.076,side*.673,.074,.46,.013,"bdf8e6",slant(-26))
  box(-1.197,2.377,side*.714,1.508,.142,.123,fabric)
  box(-.518,2.047,side*.194,.096,.696,.071,fabric)
 crest(-1.202,1.391,.756,.276)
 deck(-1.224,2.468,0,1.747,.133,1.801,.106,COAL)
 deck(-1.224,2.575,0,1.637,.128,1.648,.156,IRON)
 deck(-1.224,2.657,0,1.116,.076,.574,.076,COAL)
 for x in [-1.613,-1.421,-1.229,-1.037,-.845]:
  box(x,2.708,0,.074,.05,.495,IRON)
 return shape()

func axle(powered:bool)->ArrayMesh:
 # Each mesh is a matched pair. The far-side driver is quartered.
 var r=.429 if powered else .278
 drum(0,0,0,.071,1.235,INK,FRONT)
 for side in [-1,1]:
  var q=PI*.5 if side<0 else 0.
  drum(0,0,.577*side,r,.178,COAL,FRONT)
  drum(0,0,.664*side,r*.888,.047,RIM,FRONT)
  drum(0,0,.694*side,r*.776,.041,DARK if powered else INK,FRONT)
  for i in range(4 if powered else 2):
   box(0,0,.72*side,r*1.524,.062,.035,ENAMEL if powered else BRASS,Vector3(0,0,q+i*PI*.25))
  drum(0,0,.744*side,r*.296,.068,BRASS,FRONT)
  if powered:
   drum(.18*cos(q),.18*sin(q),.79*side,.074,.143,MILK,FRONT)
 return shape()

func rod(coupling:bool)->ArrayMesh:
 var length=1.005 if coupling else 1.
 box(length*.5,0,0,length,.077,.064,RIM if coupling else MILK)
 for x in [0,length]:
  drum(x,0,0,.086,.093,BRASS,FRONT)
  drum(x,0,0,.041,.114,INK,FRONT)
 return shape()

func wagon()->ArrayMesh:
 deck(0,.592,0,3.825,.217,1.175,.086,COAL)
 deck(0,.725,0,3.972,.158,1.556,.056,timber)
 for i in range(13):
  box((i-6)*.301,.831,0,.289,.086,1.479,OAK if i%2 else "f4b85f")
 for side in [-1,1]:
  box(0,.789,.781*side,3.94,.093,.065,BRASS)
  for i in range(5):
   box((i-2)*.914,.858,.728*side,.087,.318,.098,INK)
   box((i-2)*.914,1.016,.728*side,.093,.072,.107,BRASS)
  for h in [.973,1.178]:
   box(1.9*side,h,0,.098,.129,1.373,fabric)
  for z in [-.596,.596]: box(1.928*side,1.04,z,.074,.442,.109,shade)
  box(1.964*side,.675,0,.584,.153,.242,IRON)
 box(-2.137,.767,0,.138,.187,1.241,ENAMEL)
 return shape()

func crate()->ArrayMesh:
 # Shipping boxes are grouped by capacity. Keep the silhouette legible
 # from above with a cream packing strap and the farm's painted seal.
 box(0,0,0,.761,.298,.526,"c5793d")
 for side in [-1,1]:
  box(0,.102*side,0,.814,.119,.567,OAK)
  box(0,.149*side,0,.186,.043,.577,MILK)
  box(.249*side,.163,0,.032,.013,.506,WOOD)
 box(0,0,0,.174,.345,.588,WARM)
 box(0,.178,0,.178,.025,.178,fabric,Vector3(0,.785,0))
 return shape()


# The station pivot is (0,0,13.402). Stock has a clear 3.68 by 1.34 m
# patch down the middle. All buildings stay outside the walkable rectangle.
func platform(level:int)->ArrayMesh:
 deck(2.85,.166,0,5.584,.433,1.86,.124,BLUE)
 deck(2.85,.357,0,5.626,.123,1.88,.114,WOOD)
 for i in range(18):
  var x=.24+i*.307
  box(x,.448,0,.293,.087,1.868,OAK if i%2 else "f0ad5b")
  if i%3==1:
   for side in [-1,1]: box(x,.491,.809*side,.069,.023,.063,IRON)
 for x in [.303,1.982,3.677,5.371]:
  box(x,.21,.937,.146,.369,.061,INK)
  box(x,.26,.973,.068,.066,.018,BRASS)
 # Painted loading arrows and steel edging behind the stock.
 for x in [2.126,2.85,3.574]:
  for side in [-1,1]:
   box(x+.108*side,.499,.033,.128,.012,.419,WARM,Vector3(0,-.659*side,0))
 for side in [-1,1]:
  box(2.85,.509,.766*side,3.421,.052,.081,shade)
 # The short signal and crossing boards remain visible over the tender.
 drum(5.243,.736,.231,.212,.521,INK)
 drum(5.243,1.429,.231,.084,1.34,BRASS)
 for j in range(3): drum(5.243,1.027+j*.214,.231,.089,.097,INK)
 for sign_x in [-1,1]:
  box(5.243,1.651,.262+.042*sign_x,.897,.137,.078,WARM,slant(sign_x*35))
  for tip in [-1,1]:
   box(5.243+.288*tip,1.651+.202*sign_x*tip,.314+.042*sign_x,.157,.137,.031,ENAMEL,slant(sign_x*35))
 drum(5.243,2.127,.245,.231,.341,INK,FRONT)
 drum(5.243,2.127,.422,.2,.086,BRASS,FRONT)
 if level==1:
  # Postal scale at a country stop.
  deck(.614,.658,0,.881,.328,.851,.087,timber)
  deck(.614,.859,0,.943,.111,.898,.111,BRASS)
  drum(.614,1.094,-.261,.253,.137,IRON,FRONT)
  drum(.614,1.094,-.184,.205,.038,MILK,FRONT)
  box(.65,1.149,-.15,.033,.156,.04,RED,slant(-28))
 else:
  # A glazed ticket booth, then a pitched dispatch office with a clock.
  deck(.602,.816,0,.977,.641,1.44,.078,shade)
  box(.602,1.417,0,.904,.628,1.181,GLASS)
  for z in [-.635,.635]:
   for x in [.204,.998]: box(x,1.415,z,.098,.59,.097,fabric)
   box(.602,1.112,z,.989,.083,.247,BRASS)
  deck(.602,1.729,0,1.109,.123,1.529,.044,WOOD)
  if level==2:
   for j in range(5):
    box(.151+j*.226,1.822,0,.223,.184,1.605,WARM if j%2 else fabric)
   crest(.601,.811,.729,.249)
  else:
   for side in [-1,1]:
    box(.602,1.988,.434*side,1.163,.143,1.051,fabric,Vector3(.488*side,0,0))
   box(.602,2.212,0,1.186,.11,.141,shade)
   drum(.602,1.987,.621,.464,.412,shade,FRONT)
   drum(.602,1.987,.84,.412,.121,BRASS,FRONT)
   drum(.602,1.987,.909,.364,.031,MILK,FRONT)
   for i in range(12):
    var a=i*PI/6.
    box(.602+.304*cos(a),1.987+.304*sin(a),.929,.072,.026,.022,INK,Vector3(0,0,a))
   box(.602,1.358,.701,.337,.203,.094,INK)
   box(.602,1.372,.766,.242,.069,.039,MINT)
   # A small freight signal horn, with no lettering to localise.
   drum(4.997,.865,-.522,.217,.736,shade)
   drum(5.258,1.231,-.522,.117,.413,BRASS,SIDE,1.923)
   drum(5.472,1.231,-.522,.163,.025,INK,SIDE)
 return shape()

func hand()->ArrayMesh:
 box(0,.097,0,.059,.359,.034,ENAMEL)
 drum(0,0,.018,.074,.044,INK,FRONT)
 return shape()

func lens()->ArrayMesh:
 drum(0,0,0,.151,.084,"ffffff",FRONT)
 return shape()
