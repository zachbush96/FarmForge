extends RefCounted
# “Apricot Lane” — original Cider Hollow score and instrument synthesis, CC0-1.0.
# The native mixer resamples six short notes. Only the score runs during play.
enum { BASS, STRUM, PICK, MALLET, BRUSH, SEED }
const HZ=22050
const ROOT=[43,60,69,69,60,60]
const DURATION=[.88,.55,1.12,1.18,.19,.12]
const PAN=[0.0,-.19,.08,.17,.04,.21]
const LEAD=.16
const EIGHTH=.30
const SWING=.026
const AHEAD=.046
const ARPEGGIO=[2,-1,3,4,-1,3,2,-1]

# Two bass pitches and an open three-note voicing. MIDI 60 = middle C.
const SHAPES={
 "G":[43,38,55,59,62], "G6":[43,38,55,59,64], "G/B":[35,38,55,59,62],
 "Em":[40,47,55,59,64], "Em7":[40,47,55,59,62], "Bm":[35,42,54,59,62],
 "C":[36,43,55,60,64], "C6":[36,43,57,60,64], "Am7":[33,40,55,60,64],
 "A7":[33,40,55,61,64], "D":[38,45,57,62,66], "D/F#":[42,45,57,62,66],
 "D7":[38,45,54,57,60], "D9":[38,45,54,60,64], "Dsus":[38,45,55,57,62]
}
const CHANGES=[
 ["G6","D/F#","Em7","Bm","C6","G/B","Am7","D7"],
 ["G","D/F#","Em","G/B","C","G/B","D7","G6"],
 ["C6","G","D","Em7","C","G/B","Am7","D9"],
 ["Em7","Bm","C","G","Am7","G/B","A7","Dsus"],
 ["G6","D/F#","Em7","Bm","C6","G/B","Am7","D7"],
 ["C","G/B","Am7","D","G6","C6","Dsus","D7"]
]
# Eight swung eighths per bar. A zero leaves room for the backing and game cues.
const TUNE=[
 [[0,0,71,74,76,0,74,71],[69,0,0,66,69,0,0,0],
  [67,0,71,0,74,71,0,67],[66,0,62,0,0,0,66,67],
  [69,0,72,0,69,67,64,0],[0,67,71,74,71,0,67,0],
  [64,0,67,69,72,0,0,71],[69,66,0,62,0,0,0,0]],
 [[0,67,71,74,79,0,0,76],[74,0,69,0,0,0,66,0],
  [67,0,71,0,76,74,71,0],[0,0,0,0,62,0,64,67],
  [72,0,0,71,67,64,0,0],[62,67,71,0,74,0,71,0],
  [69,0,66,0,64,0,62,0],[67,0,0,0,0,0,0,0]],
 [[76,0,0,72,69,0,0,0],[71,74,0,71,67,0,0,0],
  [69,0,0,66,62,0,0,66],[67,0,71,0,0,0,0,0],
  [0,0,0,0,67,64,60,0],[62,0,0,0,0,0,0,0],
  [64,0,0,67,69,0,72,0],[74,0,0,0,0,0,0,0]],
 [[0,0,0,0,0,0,0,0],[0,0,0,0,66,0,69,0],
  [67,0,64,0,60,0,0,0],[59,0,62,64,67,0,0,0],
  [69,0,67,0,64,0,0,0],[62,0,0,0,0,0,0,0],
  [64,0,67,69,73,0,71,69],[67,0,0,0,0,0,0,0]],
 [[0,0,71,74,76,0,74,71],[69,0,0,66,69,0,0,74],
  [76,0,71,0,67,0,0,0],[66,0,62,0,0,0,66,67],
  [69,0,72,0,76,74,72,0],[71,0,67,0,62,0,0,0],
  [0,0,64,67,69,0,72,71],[69,0,0,66,62,0,0,0]],
 [[0,64,67,0,72,0,67,64],[62,0,59,0,0,0,0,0],
  [60,0,64,0,69,0,0,0],[66,0,62,0,0,0,0,0],
  [67,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0],
  [0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0]]
]

var voices:Array[AudioStreamPlayer]=[]
var bank:Array[AudioStreamWAV]=[]
var gains:=PackedFloat32Array()
var prep:Thread
var volume:=.45
var paused=false
var next_note:=.05
var step:=0
var cursor:=0

func setup(farm:Node):
 if not voices.is_empty(): return
 if AudioServer.get_driver_name()=="Dummy" and Engine.get_write_movie_path().is_empty(): return
 var parent=Node.new()
 parent.name="ApricotLane"
 farm.add_child(parent)
 parent.tree_exiting.connect(_close,CONNECT_ONE_SHOT)
 for i in range(16):
  var player=AudioStreamPlayer.new()
  parent.add_child(player)
  voices.append(player)
  gains.append(0)
 _levels()

# Test and movie harnesses can stop the soundtrack before the audio driver
# drains its last buffer. A focus change uses suspend() to retain the beat.
func stop():
 paused=true
 for player in voices: player.stop()
 step=0
 next_note=.05
 cursor=0

func _close():
 if prep and prep.is_started(): prep.wait_to_finish()
 prep=null
 voices.clear()
 gains.clear()
 bank.clear()

func set_volume(linear:float):
 volume=clampf(linear,0,1)
 _levels()

func suspend(value:bool):
 paused=value
 _levels()

func _levels():
 for i in range(voices.size()):
  voices[i].volume_db=linear_to_db(maxf(.0001,volume*gains[i]))-4.0
  voices[i].stream_paused=paused or volume<=0

# Build PCM arrays once off the main thread. All Godot nodes and resources
# stay on the main thread. Nothing is synthesized in a muted or headless session.
func _ready_bank()->bool:
 if not bank.is_empty(): return true
 var sounds:Array
 if not Engine.get_write_movie_path().is_empty():
  # Offline video can render much faster than wall clock. Start the music on
  # the same frame of each capture irrespective of the recorder throughput.
  sounds=_render()
 else:
  if not prep:
   prep=Thread.new()
   if prep.start(_render)!=OK: return false
  if not prep.is_started() or prep.is_alive(): return false
  sounds=prep.wait_to_finish()
  prep=null
 for data in sounds:
  var sample=AudioStreamWAV.new()
  sample.mix_rate=HZ
  sample.stereo=true
  sample.format=AudioStreamWAV.FORMAT_16_BITS
  sample.data=data
  bank.append(sample)
 return true

func tick(_farm:Node,dt:float):
 if voices.is_empty() or paused or volume<=0 or dt<=0: return
 if not _ready_bank(): return
 next_note-=minf(.1,dt)
 if next_note>AHEAD: return
 var part=floori(step/64.0)
 var bar=floori(step/8.0)%8
 _play_step(part,bar,step%8)
 next_note+=EIGHTH+(SWING if step%2==0 else -SWING)
 step=(step+1)%(64*CHANGES.size())

func _note(voice:int,key:int,strength:float,delay:float=0):
 var ratio:float=pow(2.0,(key-ROOT[voice])/12.0)
 # Offset into leading silence so strums and swing follow the score even
 # between frame boundaries. Playback speed also scales the silence.
 var offset:=maxf(0,LEAD-maxf(0,next_note+delay)*ratio)
 var player=voices[cursor]
 gains[cursor]=strength
 cursor=(cursor+1)%voices.size()
 player.stream=bank[voice]
 player.pitch_scale=ratio
 player.volume_db=linear_to_db(strength*volume)-4.0
 player.play(offset)

func _play_step(part:int,bar:int,beat:int):
 var chord:Array=SHAPES[CHANGES[part][bar]]
 var note:int=TUNE[part][bar][beat]
 var hush=part==3 or (part==5 and bar>=4)
 var fingerpick=hush or part==2 or (part==0 and bar<2)
 if beat==0: _note(BASS,chord[0],.31 if hush else .39)
 if beat==4 and not hush: _note(BASS,chord[1],.30,.005)
 if beat==7 and bar in [3,7] and not hush: _note(BASS,chord[0],.22)
 if fingerpick:
  var finger:int=ARPEGGIO[beat]
  if finger>=0: _note(STRUM,chord[finger],.26 if beat==0 else .21,.009)
 elif beat==2 or beat==6:
  for i in range(3):
   _note(STRUM,chord[2+i],.15 if beat==2 else .133,.009*i)
 elif beat==0 or (beat==5 and bar%2==1):
  _note(STRUM,chord[4 if beat==5 else 2],.18,.012)
 if note:
  var voice=MALLET if part in [2,3] else PICK
  _note(voice,note,.32 if beat%2==0 else .245,.008)
 if not hush and (part>0 or bar>0):
  if beat==2 or beat==6: _note(BRUSH,60,.25 if beat==2 else .19,.014)
  if beat%2: _note(SEED,61 if beat==3 else 59,.13 if beat==3 else .092)
  if beat==7 and bar%4==3: _note(SEED,64,.095,.019)

static func _render()->Array:
 var sounds=[]
 for i in range(ROOT.size()): sounds.append(_instrument(i))
 return sounds

static func _instrument(voice:int)->PackedByteArray:
 var frames:int=roundi(DURATION[voice]*HZ)
 var pad:int=roundi(LEAD*HZ)
 var data:=PackedByteArray()
 data.resize((pad+frames)*4)
 var room:=PackedFloat32Array()
 room.resize(frames+2700)
 var noise:=RandomNumberGenerator.new()
 noise.seed=7021+voice
 var hz:float=440.0*pow(2.0,(ROOT[voice]-69)/12.0)
 var filter:float=0.0
 var pan:float=PAN[voice]
 for i:int in range(frames):
  var t:float=float(i)/HZ
  var wave:float=noise.randf_range(-1,1)
  filter+=(wave-filter)*.55
  var brush:float=wave-filter
  var phase:float=TAU*hz*t+.12*(1.0-exp(-80*t))
  var attack:float=exp(-22*t)
  var tone:float=0.0
  match voice:
   BASS:
    tone=.46*sin(phase)+.21*sin(phase*2.001)+.11*sin(phase*2.999)+attack*.095*sin(phase*4)
    tone*=exp(-5.8*t)
   STRUM:
    tone=.33*sin(phase)+.16*sin(phase*2.003)+.11*sin(phase*3.006)+.08*attack*sin(phase*5)
    tone+=.14*sin(phase*.997+.32)+.054*sin(phase*4.006)+.075*attack*sin(phase*7.014)
    tone=(tone+.18*attack*filter)*exp(-9.2*t)
   PICK:
    tone=.33*sin(phase)+.14*sin(2.001*phase)+.11*sin(3.004*phase)+attack*.095*sin(4*phase)
    tone+=.15*sin(phase*1.0025+.23)+.046*sin(4.98*phase)*exp(-10*t)+.07*attack*sin(phase*6.01)
    tone=(tone+.16*attack*filter)*exp(-3.6*t)
   MALLET:
    tone=(.56*sin(phase)+.16*attack*sin(phase*4.08)+.055*sin(phase*2.008))*exp(-4.8*t)
   BRUSH:
    tone=(.52*filter+.1*sin(phase*.72)+.08*sin(phase*1.45))*exp(-24*t)
   SEED:
    tone=brush*.82*exp(-33*t)
  tone*=minf(1,t*230)*minf(1,float(frames-i)/550)
  room[i+2700]=tone+.23*room[i+40]
  var left:float=tone*(1.0-pan)+room[i+2171]*.15+room[i+1414]*.075+room[i+483]*.09
  var right:float=tone*(1.0+pan)+room[i+1993]*.145+room[i+1265]*.07+room[i+221]*.1
  var decay:float=minf(1,float(frames-i)/330)
  var offset:int=(i+pad)*4
  data.encode_s16(offset,clampi(roundi(left*decay*27000),-32768,32767))
  data.encode_s16(offset+2,clampi(roundi(right*decay*27000),-32768,32767))
 return data
