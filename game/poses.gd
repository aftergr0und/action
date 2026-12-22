extends RefCounted

# Hip height, lean, grip x/y, blade degrees, off hand x/y, lead and trailing ankle x/lift.
const Frames = preload("res://attack_frames.gd")
const REST = [21,1,10,20,-33,7,18,9,0,-8,0]
const GUARD = [17,3,12,24,-79,9,21,10,0,-9,0]
const LOW = [15,8,4,17,-196,1,16,13,0,-11,0]
const MOVES = {
	# Third pose: where the blade runs on to after the cut. The angle keeps counting one way, so the edge goes all the way round.
	# Dragged from behind the hip over the head and through; turned about and cut back up; leapt and split.
	"j1":[[16,9,-12,20,-192,-8,20,14,0,-11,0],[15,10,14,20,24,9,18,15,0,-13,0],[14,13,-3,13,138,-5,13,15,0,-10,0]],
	"j2":[[14,11,-11,14,168,-7,14,12,0,-14,0],[18,-1,14,30,-34,9,28,12,0,-13,0],[20,-5,-8,39,-204,-4,36,11,0,-10,0]],
	"j3":[[20,-9,-10,39,-232,-6,36,7,4,-9,6],[12,13,17,14,30,13,14,16,0,-15,0],[11,16,6,8,118,3,9,16,0,-14,0]],
	"upper":[[13,11,-11,12,160,-7,13,13,0,-14,0],[21,-3,12,39,-76,8,36,7,0,-8,4],[22,-7,-7,44,-206,-4,40,7,3,-6,9]],
	"draw":[LOW,[14,11,20,21,-5,-3,16,16,0,-16,0],[14,14,-4,20,-232,-7,19,16,0,-13,0]],
	"charged":[LOW,[12,13,21,18,-11,-4,15,18,0,-16,0],[12,16,-6,18,-236,-9,17,18,0,-14,0]],
	"step":[[14,9,-7,17,172,3,16,13,0,-14,0],[14,13,20,20,3,-8,20,15,0,-16,0]],
	"fall":[[20,7,11,30,82,7,28,12,9,-6,11],[13,10,13,12,58,10,15,14,0,-14,0]],
	"still":[[19,-2,8,27,-150,0,22,9,0,-8,0],[18,3,4,18,-196,1,17,10,0,-9,0]],
	"scale":[[19,-8,-12,40,-250,-5,38,9,0,-10,0],[13,13,17,14,24,13,14,16,0,-15,0],[12,16,-2,9,130,-5,10,16,0,-13,0]],
	"flash":[[14,8,3,14,-189,0,13,13,0,-14,0],[14,12,19,20,-4,-6,12,17,0,-16,0]],
	"counter":[GUARD,[18,5,16,31,-383,-8,21,11,0,-9,0]]
}
const RECOIL = [17,-9,-12,34,-132,9,25,10,0,-7,0]
const KNIGHT = [20,2,10,18,32,16,22,9,0,-9,0]
const BEATS = {
	"cut":[[17,-4,-8,34,-148,9,22,10,0,-7,0],[16,8,19,20,18,14,22,14,0,-10,0]],
	"reverse":[[16,6,13,12,61,12,22,12,0,-8,0],[19,-3,10,37,-64,7,22,6,0,-11,0]],
	"chop":[[20,-3,1,44,-118,10,22,7,0,-9,0],[14,10,18,12,13,16,18,14,0,-14,0]],
	"late":[[14,-8,-14,38,-178,20,26,6,0,-14,0],[14,10,18,12,13,16,18,14,0,-14,0]],
	"rush":[[14,5,-9,17,175,14,20,11,0,-14,0],[15,11,-4,20,194,19,21,14,0,-14,5]],
	"slam":[[19,-4,1,40,-168,10,22,8,9,-9,7],[13,9,8,16,77,15,17,13,0,-14,0]],
	"duel":[[21,-1,10,35,-90,7,22,6,0,-6,0],[14,10,24,24,2,16,22,16,0,-15,0]],
	"fan":[[17,-6,-12,25,105,7,22,8,0,-9,0],[20,2,8,39,-35,15,22,6,0,-8,0]],
	"thrust":[[17,-5,-13,26,-4,10,24,7,0,-12,0],[14,12,23,25,-1,-2,22,16,0,-15,0]],
	"bash":[[16,-4,-12,16,118,3,24,7,0,-12,0],[15,9,-9,19,150,23,25,15,0,-13,0]],
	"spin":[[14,6,-12,21,176,9,20,11,0,-12,0],[16,3,17,22,0,-10,22,12,0,-12,0]],
	"crescent":[[16,-5,-13,18,152,8,23,8,0,-12,0],[17,7,14,34,-52,9,21,13,0,-11,0]],
	"blades":[[21,-3,5,42,-268,9,36,6,0,-7,0],[13,9,12,25,-272,9,26,12,0,-13,0]],
	"stance":[[17,-3,-9,22,158,15,25,12,0,-11,0],[16,-2,-9,21,160,17,26,13,0,-12,0]],
	"riposte":[[15,-6,-13,27,-172,14,24,9,0,-13,0],[15,11,21,26,10,10,20,14,0,-14,0]],
	"throw":[[17,-7,-13,34,-150,12,24,7,0,-13,0],[16,11,22,30,-4,-4,19,13,0,-13,0]],
	"rift":[[14,-2,-13,12,204,10,20,10,0,-13,0],[18,4,16,32,-58,8,20,11,0,-10,0]],
	"blast":[[12,7,6,14,62,9,17,12,0,-13,0],[20,-7,-12,40,-140,15,36,8,0,-8,0]],
	"fast":[[16,-6,-12,22,-196,8,19,7,0,-11,0],[16,7,17,28,-7,13,21,13,0,-11,0]],
	"rise":[[13,8,5,7,46,14,22,13,0,-14,0],[21,-6,4,43,-134,7,22,8,0,-6,4]]
}

static func mix_pose(a,b,t):
	var out = []
	for i in a.size():
		out.append(roundi(lerpf(a[i],b[i],clampf(t,0,1))))
	return out

# Like mix_pose, but the upper body may swing past its goal; planted feet never do.
static func beyond(a,b,t):
	var out = []
	for i in a.size():
		out.append(roundi(lerpf(a[i],b[i],t if i<7 else clampf(t,0,1))))
	return out

# The hands travel round the shoulder the way the blade turns, not straight through the chest.
static func around(a,b,t):
	var turn = b[4]-a[4]
	var from = Vector2(a[2]-a[1]*0.8,-(a[3]-a[0]-11))
	var to = Vector2(b[2]-b[1]*0.8,-(b[3]-b[0]-11))
	var sweep = wrapf(to.angle()-from.angle(),-PI,PI)
	if absf(turn)>90 and signf(sweep)!=signf(turn) and absf(sweep)>0.6: sweep += TAU*signf(turn)
	var at = Vector2.RIGHT.rotated(from.angle()+sweep*t)*maxf(6,lerpf(from.length(),to.length(),t))
	return at

# How the whole body goes with a blow: [pixels forward, pixels off the ground, turns on the heel].
# Turns above zero happen while winding up, below zero the weight drags the body round afterwards.
const BODY = {
	"katana":{"j1":[9,0,0],"j2":[10,0,1],"j3":[12,9,0],"upper":[7,6,0],"draw":[14,0,0],"charged":[14,0,0],"scale":[12,5,1],"counter":[10,0,0]},
	"hammer":{"h1":[10,0,-1],"h2":[12,9,0],"tap":[8,0,0],"smash1":[9,0,0],"smash2":[11,4,0],"smash3":[14,10,1],"collapse":[14,14,1],"uplift":[8,8,0],"crush":[10,0,0],"bulwark":[14,0,1]},
	"dual":{"d1":[8,0,0],"d2":[8,0,1],"d3":[10,0,0],"d4":[8,0,0],"d5":[12,0,1],"a1":[6,0,0],"a2":[6,0,1],"a3":[6,0,0],"a4":[8,0,1],"shadow":[10,0,1]},
	"bow":{"shot1":[-6,0,0],"shot2":[-7,3,0],"pierce":[-12,5,0],"snap":[-10,5,1],"scatter":[-13,9,0],"boom":[-14,10,0],"shot3":[-9,4,0],"brand":[-12,5,1],"gust":[0,0,0],"tap":[-6,0,0],"focus":[-4,0,0]},
	"great":{"g1":[11,0,-1],"g2":[10,4,0],"tap":[9,0,0],"slash1":[10,0,0],"slash2":[12,5,0],"slash3":[14,10,0],"apex":[14,14,1],"awake":[14,16,1],"quick":[12,0,0],"backcut":[12,0,1],"rift":[14,8,0]},
	"sickle":{"w1":[8,0,0],"w2":[8,0,1],"w3":[10,8,1],"s1":[8,0,0],"s2":[10,0,1],"a1":[5,0,0],"a2":[5,0,1],"a3":[6,0,1],"throw":[10,0,0],"reap":[12,0,1],"recoil":[-12,6,1]},
	"knuckle":{"p1":[7,0,0],"p2":[9,0,0],"p3":[10,0,0],"p4":[12,9,0],"blow":[12,0,0],"iron":[14,0,0],"finish":[14,6,1],"cjab":[12,0,0],"cblow":[10,8,0],"ascend":[8,0,1],"stomp":[6,10,0],"release":[14,0,0]},
	"staff":{"t1":[9,0,0],"t2":[9,0,0],"t3":[10,0,1],"t4":[12,6,0],"v1":[10,0,0],"v2":[10,0,1],"v3":[14,0,0],"trip":[8,0,1],"fell":[14,12,0],"extend":[6,0,0]},
	"charge":{"e1":[8,0,0],"e2":[8,0,0],"e3":[8,0,0],"e4":[8,3,0],"cuff":[10,0,0],"piston":[16,0,0],"jolt":[14,0,0],"cannon":[-8,0,0],"reactor_blast":[13,0,0],"nova":[8,16,0],"volley":[12,0,0],"overdrive":[0,8,0],"surge":[0,6,0]}
}

# Where the body stands against its own box, and how far it has turned (one is a full turn).
static func carry(w):
	var id = w.config.get("id","katana")
	# On the run the feet already carry the body.
	if id=="bow" and absf(w.slide)>0.4: return [0.0,0.0,0.0]
	if w.move in Frames.KEYS: return [Frames.sample(w,true),0.0,0.0]
	if not w.move or w.move in ["fly","swing"]: return [0.0,0.0,0.0]
	var s = w.stats
	var own = w.links.of(w).get("body",BODY[id].get(w.move,[0,0,0]))
	var k = w.age-s.wind
	var load_ = smoothstep(0,1,float(w.age)/maxf(1,s.wind-1))
	var drive = smoothstep(-minf(2,s.wind),1.0,float(k))
	var back = smoothstep(0.12,1,(k-s.active)/maxf(1,s.end))
	if s.has("spins") and k>0 and k<=s.active: return [0.0,0.0,fposmod(s.spins*k/s.active,1.0)]
	var distance = own[0]
	if id=="bow":
		drive = smoothstep(0,2,float(k))
		if distance==0: distance = -4
	var shift = lerpf(-distance*0.32*load_,distance,drive)
	var jump = sin(PI*clampf((k+minf(s.wind,5))/(minf(s.wind,5)+3.0),0,1))
	var turn = 0.0
	if own[2]>0: turn = smoothstep(0,1,clampf(w.age/(s.wind+1.0),0,1))
	elif own[2]<0: turn = smoothstep(0,1,clampf((w.age-s.wind-2)/(s.active+s.end*0.35),0,1))
	return [shift*(1-back),own[1]*jump,fposmod(turn,1.0)]

# The foot lands first, the body turns over it, the hands and the weapon come last.
static func chain(a,b,feet,body,hands):
	var out = []
	for i in a.size():
		out.append(roundi(lerpf(a[i],b[i],clampf(feet,0,1) if i>6 else body if i<2 else hands)))
	if absf(b[4]-a[4])>90:
		var at = around(a,b,hands)
		out[2] = roundi(at.x+out[1]*0.8)
		out[3] = maxi(3,roundi(out[0]+11-at.y))
	return out

# Coil and creep deeper, snap within two frames, be carried past the goal, settle.
# "heft" is the weight of the weapon (0 to 2): a heavy one falls late, drags the rear foot along and comes back slowly.
# "after" is where a cut that is not stopped by the ground runs out: across the body and behind it.
static func swing(rest,ready,strike,age,wind,active,end,heft=0,shake=false,after=[]):
	if age<=wind:
		var x = float(age)/maxf(1,wind)
		var draw = smoothstep(0,0.65,x)
		var coil = beyond(rest,ready,draw)
		if heft and absf(ready[4]-rest[4])>270:
			coil[4] = ready[4]+wrapf(rest[4]-ready[4],-180,180)*(1-draw)
		var step = smoothstep(0.48,1,x)
		if wind>=2:
			# Plant the lead foot while the weapon is still behind the shoulder.
			if x>0.85:
				coil = chain(ready,strike,step,0.42*step,0.19*step)
			coil[7] = lerpf(rest[7],strike[7],step)
			coil[8] += (3+heft)*sin(PI*step)
			coil[0] -= sin(PI*x)*(1.4+heft*0.4)
		return coil
	if age<=wind+active:
		var k = age-wind
		# Contact comes on the first frame after the wind-up, with the whole arc already behind the blade.
		var go = [0.0,0.92,1.0] if heft==0 else [0.0,0.84,1.0]
		if after and k>2:
			var arc = run(k-2,active,end)
			var follow = chain(strike,after,arc,smoothstep(0,1,arc),arc)
			follow[10] += sin(PI*arc)*4
			return follow
		var arms = go[k] if k<3 else 1.0+0.1*minf(1,(k-2)/4.0)
		return chain(ready,strike,1,minf(arms+0.3,1.04),arms)
	var passed = age-wind-active
	var y = clampf(float(passed)/maxf(1,end),0,1)
	var hold = [0.28,0.34,0.36][heft]
	if after:
		hold = 0.45
		if y<hold: return chain(strike,after,1,run(active-2+passed,active,end),run(active-2+passed,active,end))
		var last = after.duplicate()
		last[4] = roundi(rest[4]+wrapf(last[4]-rest[4],-180,180))
		return settle(last,rest,(y-hold)/(1-hold),shake and end>=12)
	if y<hold:
		# Heavy heads stay where they fell; blades run on.
		var out = strike.duplicate() if heft==2 else chain(ready,strike,1,1.04,1.1+0.05*sin(PI*y/hold))
		if heft:
			out[9] += roundi(6*smoothstep(0,1,y/hold))
			out[10] += roundi(3*sin(PI*y/hold))
		return out
	var done = strike.duplicate() if heft==2 else chain(ready,strike,1,1.04,1.1)
	if heft:
		done[9] += 6
		# Over the top, the way the weight can be carried.
		if done[4]-rest[4]>270: done[4] -= 360
	else:
		done[4] = roundi(rest[4]+wrapf(done[4]-rest[4],-180,180))
	var z = (y-hold)/(1-hold)
	return settle(done,rest,z,shake)

# Share of the follow-through: fast at first, then the weight runs out.
static func run(k,active,end):
	return 1-pow(1-clampf(float(k)/maxf(3,active-2+end*0.22),0,1),2.2)

static func settle(from,rest,z,shake):
	var p = beyond(from,rest,smoothstep(0,1,z))
	p[0] = lerpf(from[0],rest[0],smoothstep(0,0.85,z))
	p[1] = lerpf(from[1],rest[1],smoothstep(0,0.9,z))
	p[8] += 2*sin(PI*z)
	if shake:
		# Shake the blade clean before it returns to guard.
		var flick = sin(PI*clampf((z-0.15)/0.5,0,1))
		p[4] += roundi(40*flick)
		p[2] += roundi(5*flick)
	return p

# One gait per weapon: ticks for two steps, share of the cycle a foot stays down, lift, hip height, bob, lean, shift of the feet.
# Ground speed is the same for all, so a longer cycle is a longer stride.
const GAIT = {
	"katana":[20.0,0.56,5.0,17,0.6,9,1],
	"great":[36.0,0.46,9.0,17,2.6,12,0],
	"hammer":[32.0,0.5,6.0,17,2.0,7,0],
	"dual":[22.0,0.44,8.5,20,2.4,7,0],
	"bow":[22.0,0.46,7.5,18,1.3,3,2],
	"sickle":[26.0,0.48,8.0,19,1.4,5,0],
	"knuckle":[16.0,0.48,4.5,18,2.6,5,0],
	"staff":[26.0,0.42,9.0,19,2.4,6,0],
	"charge":[26.0,0.56,5.0,16,1.5,4,0]
}
const PACE = 2.27

static func stride(t,base,id):
	var g = GAIT[id]
	# Use the same phase on every loop, even at half-degree rounding boundaries.
	t = fposmod(t,g[0])
	var p = base.duplicate()
	var span = PACE*g[0]*g[1]/1.45
	var foot = []
	for j in 2:
		var u = fposmod(t/g[0]+j*0.5,1.0)
		if u<g[1]: foot.append([lerpf(span/2,-span/2,u/g[1])+g[6],0.0])
		else:
			var v = (u-g[1])/(1-g[1])
			var swing = smoothstep(0,1,v)
			var lift = sin(PI*v)*g[2]
			if id=="great":
				lift = maxf(1,lift)
			else:
				swing -= 0.105*sin(TAU*v)
				lift *= 1+0.28*cos(PI*v)
			foot.append([lerpf(-span/2,span/2,swing)+g[6],lift])
	for j in 2:
		p[7+j*2] = roundi(foot[j][0])
		p[8+j*2] = roundi(foot[j][1])

	var a = TAU*t/g[0]
	if id=="great":
		p[0] = roundi(g[3]-cos(2*a)*g[4]*0.5)
		p[1] = g[5]
		var bounce = cos(TAU*(t-4)*2/g[0])
		p[3] = base[3]+p[0]-base[0]-roundi(bounce*1.3)
		p[4] += roundi(bounce*5)
		p[2] += 3
		return p
	# Weight settles after contact, then the hands follow the torso.
	var step = cos(a-0.26)
	var beat = cos(2*a-0.78)
	var late = cos(2*a-1.5)
	p[0] = g[3]-g[4]*beat*0.56
	p[1] = g[5]+step*0.7
	match id:
		"katana":
			p[2] = 12-step
			p[3] = 17-late*0.5
			p[4] = -13+late*1.6
			p[5] = 3-step
			p[6] = 18-late*0.5
		"hammer":
			p[1] = 6+2*step
			p[2] = -3+1.7*step
			p[3] = 21-beat*0.8
			p[4] = -194+4*sin(a-0.6)
		"dual":
			p[2] = 5-9*step
			p[3] = 19+3*step*step-2*step
			p[4] = 156+step*10
			p[5] = 6+10*step
			p[6] = 20+step
		"bow":
			p[1] = 5+1.2*step
			p[2] = 15-step*1.5
			p[3] = 19-late*0.65
			p[4] = 26+6*sin(a-0.5)
			p[5] = 4-step
			p[6] = 22-late*0.65
		"sickle":
			p[2] = 13-2*step
			p[3] = 20-late
			p[4] = -55+4*sin(a)
			p[5] = -12+sin(a)
			p[6] = 20+cos(a)
		"knuckle":
			p[1] = 4+step
			p[2] = 10+step
			p[3] = 28-beat
			p[5] = 19-step*2
			p[6] = 24-late*1.6
		"charge":
			# Heavy fists: low, swinging wide with each stamp.
			p[1] = 9+step
			p[2] = 6+9*step
			p[3] = 17-late*1.4
			p[5] = 8-9*step
			p[6] = 17-late*1.4
		"staff":
			# Carried level at the hip, seesawing with the steps.
			p[2] = 9-2*step
			p[3] = 21-late*0.8
			p[4] = -14+7*sin(a)
			p[5] = -2-2*step
			p[6] = 18-late*0.8
	return p

static func walk(t, moving, base, id=""):
	if moving and id: return stride(t,base,id)
	var p = base.duplicate()
	if moving:
		var i = int(t/4.0)%8
		for j in 2:
			var k = (i+4*j)%8
			p[7+j*2] = [12,6,-1,-8,-13,-10,1,10][k]
			p[8+j*2] = [0,0,0,0,4,10,11,5][k]
		p[0] = [19,18,20,21][i%4]
		p[1] = 6
		# Each hand swings against the leg on its own side.
		p[2] -= roundi(p[7]*0.5)
		p[3] += absi(p[7])>>2
		p[4] += p[7]
		p[5] += roundi(p[7]*0.5)
	elif id=="knuckle":
		# Never flat on the feet.
		var up = absf(sin(t*0.16))
		p[0] += roundi(up*2)
		p[3] += roundi(up*2)
		p[6] += roundi(up*2)
	else:
		var i = int(t/9.0)%6
		p[0] -= [0,1,2,2,1,0][i]
		p[3] -= [0,0,1,2,2,1][i]
		p[4] += [0,2,4,6,4,2][i]
	return p

static func fall(base,frame):
	return mix_pose(base,[6,-16,7,6,0,-9,7,20,1,17,1],frame/8.0)

# Both hands stay on the katana unless one of them is busy.
# Hip, lean, hands, weapon angle and footwork at release.
const CAST = {
	1:[17,7,17,28,-18,7,17,13,0,-12,0], 2:[16,9,16,13,76,11,18,7,4,-9,6],
	3:[18,-6,9,34,-122,-9,15,13,5,-8,0], 5:[16,4,18,23,8,14,22,12,0,-12,0],
	6:[15,10,16,11,50,12,16,14,0,-10,0], 7:[18,10,22,32,-8,-5,16,14,0,-12,0],
	9:[18,3,16,30,-32,-14,29,9,0,-9,0], 10:[16,-5,4,32,-87,16,28,12,0,-10,0],
	11:[13,13,3,14,162,-10,27,17,0,-15,0], 13:[16,4,17,30,-8,-6,28,12,0,-10,0],
	14:[21,-6,14,34,-20,2,28,7,0,-8,0], 15:[14,7,19,25,0,-8,23,15,0,-12,0],
	116:[19,-3,5,38,-97,13,37,9,0,-7,0], 
	118:[20,4,16,32,-10,10,29,10,0,-9,0], 
	120:[21,-4,1,42,-92,9,23,7,0,-6,0], 
	122:[16,-4,4,31,-131,13,20,11,0,-8,0], 
	 126:[16,9,20,24,6,-7,26,14,0,-11,0], 127:[19,-4,10,40,-84,12,25,8,0,-8,0], 125:[19,-1,9,38,-64,-10,36,11,0,-10,0]
}

static func hero(f,moving,death,hurt,guarding):
	var p = stance(f,moving,death,hurt,guarding)
	var id = f.cast.visual
	var age = f.time-f.cast.started
	var span = 44 if id==6 else 24 if id in [5,9] else 16
	if id in CAST and age<span and not death and not hurt and not guarding and not f.weapon.move:
		var released = CAST[id].duplicate()
		if id==6 and not f.grounded: released = [18,-6,-6,41,-132,-1,35,5,9,-10,6]
		if id in [5,9]: released[4] += roundi(age*42)
		return mix_pose(p,released,smoothstep(0,4,age)*(1-smoothstep(span-6,span,age)))
	var w = f.weapon
	if w.move in Frames.KEYS or w.config.has("id") or death or hurt or f.miss_until>f.time or w.charging or w.stance_until>f.time or w.sheathed() or f.drink_until or (not f.grounded and not w.move) or f.time-f.roll_at<f.cfg.roll:
		return p
	p = p.duplicate()
	var a = deg_to_rad(p[4])
	p[5] = roundi(p[2]-cos(a)*4)
	p[6] = roundi(p[3]+sin(a)*4)
	return p

static func stance(f,moving,death,hurt,guarding):
	var w = f.weapon
	var t = f.time
	if death:
		return fall(REST,death)
	if hurt and minf(w.brace(),w.links.brace(w))>=1:
		return mix_pose(REST,[16,-10,2,34,-114,-15,21,10,0,-6,3],ceil(hurt/4.0)/3)
	if f.miss_until > t:
		return mix_pose(REST,[15,12,14,9,52,-2,27,14,0,-5,4],ceil((f.miss_until-t)/6.0)/4)
	if w.links.known.has(w.move): return w.links.pose(w,f)
	if w.move in Frames.KEYS:
		var p = Frames.sample(w)
		return preload("res://weapon_motion.gd").run_under(w,f,p) if w.config.get("id")=="bow" else p
	var special = w.pose(f,guarding,moving)
	if special:
		if w.move and w.config.get("id")=="sickle" and not w.thrown and f.grounded:
			# Allow for the hook extending below the handle during low sweeps.
			var axis = Vector2.RIGHT.rotated(deg_to_rad(special[4]))
			var depth = maxf(28*axis.y+12*axis.x,18*axis.y+26*axis.x)
			if depth>special[3]*1.45:
				special = special.duplicate()
				special[3] = ceilf(depth/1.45)
		return special
	if t-f.roll_at < f.cfg.roll:
		var i = floori(6*(t-f.roll_at)/f.cfg.roll)
		var roll = mix_pose(REST,[12,14,3,14,-188,18,12,15,1,-14,4],[0.45,0.85,1,0.94,0.77,0.32][i])
		roll[4] = [-122,-158,-181,-190,-174,-150][i]
		return roll
	if f.guard >= 0 or guarding:
		return mix_pose(REST,GUARD,1 if guarding else [0.72,1,0.94,0.87][mini(3,int((t-f.guard)/3.0))])
	if w.stance_until > t:
		return [17,2,10,21,-19,0,17,10,0,-10,0]
	if w.charging:
		return mix_pose(REST,LOW,(t-w.charge_at+1)/5.0)
	if w.move != "":
		var pair = w.poses[w.move]
		var s = w.stats
		var age = w.age-s.wind
		# Draw cuts leave the sheath in a single frame.
		if w.move=="fall" and not f.grounded:
			var dive = pair[0].duplicate()
			dive[1] += clampf(f.vy/100,-3,4)
			dive[4] -= dive[1]
			return dive
		if age<=0 and (pair[0]==LOW or w.move=="counter"):
			var windup = smoothstep(0,1,float(w.age)/maxf(1,s.wind))
			var held = pair[0].duplicate()
			held[0] -= 2*windup
			held[1] -= 4*windup
			held[7] += 3*windup
			return held
		if age>0 and age<=s.active and (w.move in ["flash","still"] or pair[0]==LOW and age<3):
			return pair[1]
		return swing(REST,pair[0],pair[1],w.age,s.wind,s.active,s.end,0,true,pair[2] if pair.size()>2 else [])
	if f.drink_until:
		var i = mini(7,int(8*(1-(f.drink_until-t)/f.cfg.drink)))
		return mix_pose(REST,[20,-4,10,16,24,1,39,6,0,-6,0],[0.2,0.53,0.82,1,0.96,0.91,0.64,0.35][i])
	if not f.grounded:
		if t-f.flip_at < 18:
			return mix_pose(REST,[16,6,11,21,-166,12,19,11,13,-5,11],[0.55,0.87,1,0.96,0.72,0.45][int((t-f.flip_at)/3.0)])
		var i = 0 if f.vy < -60 else (2 if f.vy < 60 else 4)
		return mix_pose(REST,[19,[-4,1,7][i>>1],14,28,20,-9,20,9,12,-9,6],0.78 if t%4<2 else 1)
	if t-f.landing < 6:
		return mix_pose(REST,[14,8,11,14,-15,-6,20,12,0,-14,0],[0.88,0.55,0.25][int((t-f.landing)/2.0)])
	return walk(t,moving,REST,"katana")

static func attack(id,index):
	if id=="cut":
		return ["cut","reverse","chop"][index%3]
	if id=="cut_late":
		return "late"
	if id.begins_with("oath"):
		return ["fast","reverse","cut","chop","duel"][index%5]
	if id=="fast":
		return "reverse" if index%2 else "fast"
	return id.trim_suffix("2")

static func knight(f,moving,death):
	var g = f.boss
	if death:
		return fall(KNIGHT,death)
	if g.stun:
		return [13,9,13,7,11,1,13,12,0,-14,0]
	if g.roar or (g.reel and not g.warn):
		return mix_pose(KNIGHT,RECOIL,1.0 if g.roar else g.reel/f.cfg.reel)
	if g.intro:
		return mix_pose(KNIGHT,BEATS.duel[0],sin(PI*g.intro/g.cfg.salute))
	if g.id:
		var pair = g.poses[attack(g.id,g.index)]
		if g.warn:
			var start = g.poses[attack(g.last,g.index-1)][1] if g.index else KNIGHT
			var x = 1.0-float(g.warn)/g.duration
			var rate = 2.4 if g.id=="slam" else 1.35
			# He settles into the stance, then coils a little deeper right before the blow.
			var ready = beyond(start,pair[0],(1-pow(1-minf(1,x*rate),3))*(1+0.1*smoothstep(0.7,1,x)))
			# A parry shakes him, but the next stance must show early: it tells which blow is coming.
			return mix_pose(ready,RECOIL,g.reel/f.cfg.reel*(1-smoothstep(0.1,0.4,x)))
		if g.id=="spin":
			var p = pair[1].duplicate()
			var turn = g.active*0.8
			p[2] = roundi(cos(turn)*17)
			p[5] = -p[2]
			p[4] = roundi(rad_to_deg(turn))
			p[1] = roundi(sin(turn)*6)
			return p
		if g.id.begins_with("rush"):
			var p = pair[1].duplicate()
			p[7] = roundi(14*cos(g.active*0.7))
			p[9] = -p[7]
			return p
		return beyond(pair[0],pair[1],0.5+0.5*(1-pow(1-minf(1,float(g.active)/mini(6,int(g.beat.get("active",6)))),2.4)))
	if f.time-g.finish < 22 and g.last:
		var pair = g.poses[attack(g.last,g.index-1)]
		var y = (f.time-g.finish)/22.0
		if y<0.3:
			return beyond(pair[0],pair[1],1+0.09*sin(PI*y/0.3))
		return beyond(pair[1],KNIGHT,smoothstep(0,1,(y-0.3)/0.7))
	return walk(f.time,moving,KNIGHT)