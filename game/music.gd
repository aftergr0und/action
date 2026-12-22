extends AudioStreamPlayer
# Looping background tunes, synthesized like the sound effects. Swap `streams` entries for real files later.

const RATE = 11025
# Seconds per step, bass notes, melody notes (semitones from A2; 99 = rest), drum pattern.
const TUNES = {
	"title":[0.42,[0,0,-4,-4,-7,-7,-5,-5],[24,99,31,99,28,99,26,99,20,99,27,99,24,99,23,99],""],
	"camp":[0.36,[0,-4,3,-2],[12,99,15,19,99,15,99,99,8,99,12,15,99,12,99,99],""],
	"garon":[0.16,[0,0,0,3,0,0,-2,-4],[12,99,12,15,99,14,12,99,10,99,7,99,10,11,12,99],"x..xx..."],
	"iella":[0.19,[0,1,0,-4],[24,23,24,99,27,99,24,99,20,19,20,99,23,99,19,99],"x...o..."],
	"volkar":[0.135,[0,0,-2,0,3,3,1,-1],[12,12,99,12,99,15,99,12,17,99,15,99,12,99,10,99],"x.xxo.x."],
	"orgon":[0.17,[-5,-5,-5,-4,-5,-5,-2,-7],[7,99,14,99,7,99,15,14,7,99,14,99,19,99,15,99],"x.o.x.oo"],
	"karsha":[0.155,[-4,-4,-3,-4,-4,-4,-6,-1],[8,99,9,12,99,9,8,99,8,12,13,99,12,9,8,99],"x..ox.o.x.xox.o."],
	"marionetta":[0.18,[-5,-5,-1,-5,-4,-4,-5,-10],[19,99,23,99,26,99,23,26,24,99,20,99,18,99,19,99],"x.oox.oo"],
	"serin":[0.15,[0,0,-4,-4,-2,-2,-5,-5],[24,99,27,31,99,27,26,99,24,99,22,24,99,19,22,99],"x..o..x.x..o.o.."],
	"nidgran":[0.165,[-7,-7,-3,-7,-7,-7,-5,-2],[17,99,20,17,99,24,99,20,17,99,20,99,22,20,17,99],"x.o.xxo.x.o.x.oo"],
	"astra":[0.17,[0,-3,-5,-1,0,-3,2,-1],[24,28,31,99,35,99,31,28,24,99,27,31,34,99,31,99],"x..o.x..x..ox.o."],
	"shade":[0.14,[0,0,1,0,-4,-4,-2,-1],[12,99,13,12,99,19,12,99,20,99,19,99,13,99,12,24],"x.xox.xox.xoxxoo"]
}
static var streams := {}
static var jobs := {}
# Tunes nobody waits for any more; their worker gives up at the next step.
static var dropped := {}
var wanted := ""

static func build(id):
	var tune = TUNES[id]
	var step = int(tune[0]*RATE)
	var steps = 64
	var mix = PackedFloat32Array()
	mix.resize(step*steps)
	var span = 4 if tune[3] else 8
	for i in steps:
		if dropped.has(id): return null
		var bass = tune[1][(i/8)%tune[1].size()]
		if i%span==0:
			add(mix,i*step,step*span,bass-12,0.34,1.2)
			add(mix,i*step,step*span,bass+7,0.10,1.0)
		var note = tune[2][i%tune[2].size()]
		if note<99 and (i/16)%4!=3:
			add(mix,i*step,step*3,note,0.15,3.5)
		var hit = tune[3][i%tune[3].length()] if tune[3] else "."
		if hit!=".":
			for k in 1400:
				mix[i*step+k] += (randf_range(-0.16,0.16)*exp(-k/260.0)) if hit=="o" else sin(k*0.045*exp(-k/900.0))*0.4*exp(-k/420.0)
	var bytes = PackedByteArray()
	bytes.resize(mix.size()*2)
	for i in mix.size():
		bytes.encode_s16(i*2,int(clampf(mix[i],-1,1)*26000))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = mix.size()
	return wav

# Notes that run past the end wrap round, so the loop has no seam.
static func add(mix,start,length,note,gain,decay):
	var rate = 110.0*pow(2,note/12.0)/RATE
	for i in length:
		var wave = absf(fposmod(i*rate,1.0)*4-2)-1
		mix[(start+i)%mix.size()] += wave*gain*exp(-decay*i/RATE)*minf(1,i/60.0)*minf(1,(length-i)/200.0)

# Built on a worker thread; a scene never waits for its music.
func tune(id):
	wanted = id
	if not jobs.has(id):
		var ready_made = preload("res://sfx.gd").baked("music_"+id)
		if ready_made:
			streams[id] = ready_made
			jobs[id] = -1
	if DisplayServer.get_name()!="headless" and not jobs.has(id):
		# Reserve the key here: workers only fill it, they never resize the dictionary.
		streams[id] = null
		jobs[id] = WorkerThreadPool.add_task(func(): streams[id] = build(id))

func _process(_delta):
	if playing or not jobs.has(wanted):
		return
	if jobs[wanted]>=0:
		if not WorkerThreadPool.is_task_completed(jobs[wanted]):
			return
		WorkerThreadPool.wait_for_task_completion(jobs[wanted])
		jobs[wanted] = -1
	stream = streams[wanted]
	level()
	play()

# Leaving before the tune is ready stops its worker: the next scene gets the processor to itself,
# and the game cannot hang on closing with unfinished work in the pool.
func _exit_tree():
	if jobs.get(wanted,-1)<0: return
	dropped[wanted] = true
	WorkerThreadPool.wait_for_task_completion(jobs[wanted])
	dropped.erase(wanted)
	if streams[wanted]: jobs[wanted] = -1
	else: jobs.erase(wanted)

func level():
	volume_db = linear_to_db(maxf(0.0001,preload("res://settings.gd").music/10.0*0.5))
