extends Node

const BGM_PATH = "res://audio/bgm/4yue5ri_bgm.mp3"
const SFX_PATHS = {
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

var closing:=false
var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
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

func play_sfx(name: String, volume_db := 0.0, pitch_scale := 1.0):
	if closing: return
	if name in ["hit","enemy_dead","ready","sword","shoot"]:
		var now:=Time.get_ticks_msec()
		if now-int(last_sound.get(name,-1000))<(105 if name=="sword" else 65): return
		last_sound[name]=now
		volume_db=minf(volume_db,-14.0)
	if !SFX_PATHS.has(name):
		return
	var path = SFX_PATHS[name]
	if !ResourceLoader.exists(path):
		return
	var stream = load(path)
	for player in sfx_players:
		if !player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.pitch_scale = pitch_scale
			player.play()
			return
	var fallback = sfx_players[0]
	fallback.stop()
	fallback.stream = stream
	fallback.volume_db = volume_db
	fallback.pitch_scale = pitch_scale
	fallback.play()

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
