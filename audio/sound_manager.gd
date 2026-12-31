extends Node

const BGM_PATH = "res://audio/bgm/4yue5ri_bgm.mp3"
const SFX_PATHS = {
	"string":"res://audio/sfx/string.wav",
	"slice":"res://audio/sfx/slice.wav",
	"pistol":"res://audio/sfx/pistol.wav",
	"smg":"res://audio/sfx/smg.wav",
	"shotgun":"res://audio/sfx/shotgun.wav",
	"sniper":"res://audio/sfx/sniper.wav",
	"astra":"res://audio/sfx/astra.wav",
	"volt":"res://audio/sfx/volt.wav",
	"jade":"res://audio/sfx/jade.wav",
	"charged":"res://audio/sfx/charged.wav",
	"plunge":"res://audio/sfx/plunge.wav",
	"eclipse":"res://audio/sfx/eclipse.wav",
	"surge":"res://audio/sfx/surge.wav",
	"rain":"res://audio/sfx/jade.wav",

	"bell":"res://audio/sfx/bell.wav",
	"oar":"res://audio/sfx/oar.wav",
	"heaven":"res://audio/sfx/heaven.wav",
	"sword":"res://audio/sfx/sword.wav",
	"charge": "res://audio/sfx/charge.wav",
	"ready": "res://audio/sfx/ready.wav",
	"equip": "res://audio/sfx/equip.wav",

	"wave_complete": "res://audio/sfx/wave_complete.wav",
	"pet_purchase": "res://audio/sfx/pet_purchase.wav",
	"hit": "res://audio/sfx/hit.mp3",
	"shoot": "res://audio/sfx/shoot.wav",
	"enemy_dead": "res://audio/sfx/enemy_dead.wav",
	"boss_spawn": "res://audio/sfx/boss_spawn.wav",
	"boss_dead": "res://audio/sfx/boss_dead.wav",
	"player_hurt": "res://audio/sfx/player_hurt.wav",
}

var streams:Dictionary={}
var closing:=false
var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_PATHS:
		if Main.mobile_lite or LIMIT.has(key) or key in PRIORITY:
			var path:String=SFX_PATHS[key]
			if not cached.has(path): cached[path]=load(path) if ResourceLoader.exists(path) else null
			streams[key]=cached[path]
	bgm_player = AudioStreamPlayer.new()
	bgm_player.bus = "Master"
	bgm_player.volume_db = -18.0
	add_child(bgm_player)
	var breeze:=load("res://audio/sfx/night.wav").duplicate() as AudioStreamWAV
	breeze.loop_mode=AudioStreamWAV.LOOP_FORWARD
	breeze.loop_end=roundi(breeze.get_length()*breeze.mix_rate)
	air.stream=breeze
	add_child(air)
	for k in range(3):
		var bell:=AudioStreamPlayer.new()
		bell.stream=load("res://audio/sfx/bell.wav")
		add_child(bell)
		bells.append(bell)
	for i in range(10):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		sfx_players.append(player)

func play_default_bgm(volume_db := -18.0):
	play_bgm(BGM_PATH, volume_db)

func play_bgm(path: String, volume_db := -18.0):
	if closing: return
	if !ResourceLoader.exists(path):
		return
	var stream = load(path)
	if bgm_player.stream != stream:
		bgm_player.stop()
		bgm_player.stream = stream
	if active_story or bgm_player.playing:
		mix_story(false,volume_db)
	else:
		bgm_player.volume_db=volume_db
	if !bgm_player.playing:
		bgm_player.play()

func stop_bgm():
	if bgm_player:
		bgm_player.stop()

# Do not let simultaneous barrels take all the attack channels or cut off the final strike.
const LIMIT={"hit":76,"enemy_dead":82,"ready":90,"sword":110,"shoot":85,"string":90,"slice":86,"pistol":60,"smg":47,"shotgun":105,"sniper":130,"astra":105,"volt":96,"jade":90,"rain":70}
const PRIORITY=["plunge","charged","surge","eclipse","heaven","boss_spawn","boss_dead","wave_complete","player_hurt"]
var cached:Dictionary={}
var channel:=0
var important:=0
var variation:=0
var last_barrel:=-999
func fire(kind:String,heavy:bool=false) -> void:
	var gun:=kind in ["smg","pistol","shotgun","sniper"]
	if gun:
		var now:=Time.get_ticks_msec()
		if now-last_barrel<34 and kind in ["smg","pistol"]: return
		last_barrel=now
	var pitch:float=[1.0,1.036,0.979,1.014][variation%4]
	variation+=1
	if heavy: pitch*=1.17
	play_sfx(kind,(-17.5 if kind=="smg" else -15.5 if gun else -14.5)+(1.5 if heavy else 0.0),pitch)
func play_sfx(name: String, volume_db := 0.0, pitch_scale := 1.0):
	if closing or not SFX_PATHS.has(name): return
	if LIMIT.has(name):
		var now:=Time.get_ticks_msec()
		if now-int(last_sound.get(name,-1000))<int(LIMIT[name]): return
		last_sound[name]=now
		volume_db=minf(volume_db,-18.5 if name=="hit" else -13.0)
	if not streams.has(name):
		streams[name]=load(SFX_PATHS[name]) if ResourceLoader.exists(SFX_PATHS[name]) else null
	var stream:AudioStream=streams[name]
	if not stream: return
	var first:=7 if name in PRIORITY else 0
	var count:=3 if first==7 else 7
	var pos:=important if first==7 else channel
	for k in range(count):
		if not sfx_players[first+(pos+k)%count].playing:
			pos=(pos+k)%count
			break
	var voice:=sfx_players[first+pos]
	if first==7: important=(pos+1)%3
	else: channel=(pos+1)%7
	if voice.playing: voice.stop()
	if voice.stream!=stream: voice.stream=stream
	voice.volume_db=volume_db
	voice.pitch_scale=pitch_scale
	voice.play()

# Release playback references before a normal main-menu exit.
func shutdown_audio() -> void:
	closing=true
	fading=false
	air.stop()
	air.stream=null
	for ch in bells:
		ch.stop()
		ch.stream=null
	if bgm_player:
		bgm_player.stop()
		bgm_player.stream = null
	for player in sfx_players:
		player.stop()
		player.stream = null

var air:=AudioStreamPlayer.new()
var bells:Array[AudioStreamPlayer]=[]
var fading:=false
var fade_start:=0
var music_from:=0.0
var air_from:=0.0
var music_to:=-16.5
var bell_from:Array[float]=[]
var active_story:=false
var last_sound:Dictionary={}
func mix_story(enable:bool,level:float=-16.5) -> void:
	if closing: return
	active_story=enable
	if enable and not air.playing:
		air.volume_db=-54
		air.play()
	air_from=air.volume_db
	music_from=bgm_player.volume_db
	music_to=-27.0 if enable else level
	bell_from.clear()
	for ch in bells: bell_from.append(ch.volume_db)
	fade_start=Time.get_ticks_msec()
	fading=true

# The audio autoload runs even in paused scenes. Use a real clock for slow motion.
func _process(_delta:float) -> void:
	if not fading or closing: return
	var elapsed:float=(Time.get_ticks_msec()-fade_start)/1000.0
	air.volume_db=lerpf(air_from,-16.0 if active_story else -65.0,smoothstep(0.0,0.85,elapsed))
	bgm_player.volume_db=lerpf(music_from,music_to,smoothstep(0.0,0.65,elapsed))
	if not active_story:
		for i in range(bells.size()):
			bells[i].volume_db=lerpf(bell_from[i],-60.0,smoothstep(0.0,0.6,elapsed))
	if elapsed>=0.85:
		fading=false
		if not active_story:
			air.stop()
			for ch in bells: ch.stop()

func toll(i:int) -> void:
	if closing: return
	var ch:=bells[i]
	ch.volume_db=[-9.0,-8.0,-5.5][i]
	ch.pitch_scale=[1.0,0.98,0.73][i]
	ch.play()
