extends RefCounted

# Use monotonic presentation intervals. Engine delta is scaled during bullet time.
# Detail is allowed to drop during a fight. A viewport allocation always waits
# for a round boundary (or explicit input in the paused settings panel).
const MODES:=["自动","流畅","精细"]
const SIZES:=[Vector2i(960,540),Vector2i(1200,675),Vector2i(1280,720)]
var mode:=0
var detail:=1
var surface:=-1
var target:=60
var previous:=0
var over:=0
var total:=0
var slow_windows:=0
var fast_windows:=0
var avg_fps:=0
var p95:=0.0
var samples:=PackedInt32Array()
var count:=0

func configure(win:Window,setting:int,cap:int) -> void:
	mode=clampi(setting,0,2)
	target=30 if cap==30 else 60
	Engine.max_fps=target
	detail=[1,0,2][mode]
	slow_windows=0
	fast_windows=0
	avg_fps=0
	p95=0
	samples.resize(128)
	win.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	boundary(win)

func boundary(win:Window) -> void:
	reset_clock()
	if surface==detail: return
	surface=detail
	# All maps, camera drags, HUD hit tests and touch positions stay at 1920 x 1080.
	win.content_scale_size=SIZES[surface]
	win.content_scale_factor=float(SIZES[surface].x)/1920.0

func reset_clock() -> void:
	previous=0
	total=0
	over=0
	count=0

func tick() -> void:
	var now:=Time.get_ticks_usec()
	var elapsed:=now-previous
	previous=now
	if elapsed<=0 or elapsed>350000:
		reset_clock()
		previous=now
		return
	measure(elapsed)

func measure(elapsed:int) -> void:
	samples[count]=elapsed
	total+=elapsed
	count+=1
	if elapsed*target>1280000: over+=1
	if total<1100000 and count<samples.size(): return
	avg_fps=roundi(count*1000000.0/total)
	var ordered:=samples.slice(0,count)
	ordered.sort()
	p95=ordered[ceili(count*0.95)-1]/1000.0
	if mode==0:
		var slow:=over*8>=count or avg_fps<target*0.86
		var steady:=over*40<=count and avg_fps>=target*0.97
		slow_windows=slow_windows+1 if slow else 0
		fast_windows=fast_windows+1 if steady else 0
		if slow_windows>=2:
			detail=0
			slow_windows=0
		elif fast_windows>=12:
			detail=1
			fast_windows=0
	total=0
	count=0
	over=0

func caption() -> String:
	return "画质  "+MODES[mode]+"   ·   "+str(SIZES[surface].y)+"p"

func reading() -> String:
	if avg_fps==0: return "战斗帧率采样中"
	return "%d 帧/秒   P95 %.1f ms"%[avg_fps,p95]
