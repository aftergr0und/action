extends AudioStreamPlayer
# Sound effects are synthesized at startup, so the project ships no audio files.

# Seconds, start and end pitch, noise share, decay, metallic ring, gain.
const CUES = {
	"coil1":[0.16,220,330,0.04,15,0.3,0.45], "coil2":[0.18,330,440,0.04,14,0.3,0.45],
	"coil3":[0.2,440,660,0.04,13,0.3,0.5], "coil4":[0.28,660,990,0.04,10,0.4,0.55],
	"swing":[0.12,520,180,0.9,22,0.0,0.16], "hit_light":[0.12,320,90,0.55,30,0.10,0.5],
	"hit_finish":[0.2,240,60,0.5,18,0.18,0.65], "hit_heavy":[0.34,150,36,0.45,11,0.15,0.85],
	"hit_skill":[0.5,190,30,0.4,8,0.3,0.9], "hit_arrow":[0.09,700,220,0.5,38,0.05,0.42],
	"parry_perfect":[0.6,900,880,0.08,7,0.7,0.62], "parry_guard":[0.2,420,300,0.3,18,0.35,0.5],
	"parry_miss":[0.18,200,120,0.6,18,0.0,0.3], "dodge_perfect":[0.4,380,1150,0.25,7,0.12,0.4],
	"combo_milestone":[0.38,660,1320,0.0,8,0.2,0.4], "player_hurt":[0.22,210,70,0.6,16,0.0,0.7],
	"player_hurt_big":[0.45,130,34,0.55,8,0.05,0.95], "boss_stagger":[0.75,420,50,0.35,5,0.4,0.85],
	"boss_roar":[0.95,95,55,0.5,3,0.0,0.75], "boss_attack":[0.2,170,90,0.75,14,0.05,0.34],
	"menu_move":[0.05,620,560,0.0,50,0.0,0.16], "menu_ok":[0.16,520,780,0.0,18,0.15,0.26],
	"stamp":[0.3,160,50,0.35,14,0.1,0.75], "loot":[0.22,880,1320,0.0,14,0.35,0.3],
	"bolt":[0.4,240,40,0.8,9,0.0,0.5], "lantern":[0.3,520,300,0.1,9,0.35,0.22],
	"steam":[0.5,900,500,1.0,6,0.0,0.4], "clank":[0.3,260,90,0.4,14,0.55,0.5],
	"bell":[1.3,196,194,0.02,3,0.55,0.6], "crash":[0.6,110,28,0.6,7,0.2,0.95], "core":[0.22,330,120,0.2,18,0.45,0.5],
	"silk":[0.24,900,260,0.85,14,0.12,0.36], "petal":[0.5,1250,1500,0.02,7,0.4,0.24],
	"sand":[0.7,160,50,0.95,5,0.0,0.7], "gulp":[0.26,240,70,0.7,12,0.0,0.6], "pillar":[0.8,120,40,0.75,5,0.12,0.9],
	"snap":[0.45,1500,220,0.25,10,0.5,0.6],
	"victory":[1.1,440,880,0.0,3,0.3,0.5], "defeat":[1.0,200,60,0.1,3,0.0,0.5]
}
const RATE = 22050
static var streams := {}
# The worker that fills `streams`: -2 not started, -1 done.
static var job := -2

# Browsers have one thread, so the web build carries its sounds ready made (web/bake.gd). Null elsewhere.
static func baked(id):
	var file = "res://web/%s.res" % id
	return load(file) if OS.has_feature("web") and ResourceLoader.exists(file) else null

static func build(data):
	var bytes = PackedByteArray()
	var count = int(data[0]*RATE)
	bytes.resize(count*2)
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	var phase = 0.0
	var soft = 0.0
	for i in count:
		var t = float(i)/RATE
		phase += TAU*lerpf(data[1],data[2],sqrt(t/data[0]))/RATE
		soft = lerpf(soft,rng.randf_range(-1,1),0.45)
		var ring = (sin(TAU*2637*t)+sin(TAU*3951*t)*0.6+sin(TAU*5274*t)*0.3)*0.5
		var value = sin(phase)*(1-data[3])+soft*data[3]*1.6+ring*data[5]
		value *= exp(-data[4]*t)*minf(1,i/40.0)*minf(1,(count-i)/200.0)*data[6]
		bytes.encode_s16(i*2,int(clampf(value,-1,1)*30000))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav

func _ready():
	stream = AudioStreamPolyphonic.new()
	stream.polyphony = 16
	level()
	if job==-2 and baked("sfx_swing"):
		for cue in CUES: streams[cue] = baked("sfx_"+cue)
		job = -1
	if job==-2:
		# Reserve every key here: the worker only fills them, it never resizes the dictionary.
		for cue in CUES: streams[cue] = null
		job = WorkerThreadPool.add_task(func():
			for cue in CUES: streams[cue] = build(CUES[cue]))
	play()

func _exit_tree():
	if job<0: return
	WorkerThreadPool.wait_for_task_completion(job)
	job = -1

# The first cues of a session may come before they are ready; those stay silent.
func cue(id):
	if streams.get(id):
		get_stream_playback().play_stream(streams[id],0,0,randf_range(0.94,1.06))

func level():
	volume_db = linear_to_db(maxf(0.0001,preload("res://settings.gd").sound/10.0*0.625))
