extends RefCounted

# Hip height, lean, grip x/y, blade degrees, off hand x/y, lead and trailing ankle x/lift.
const REST = [20,2,10,22,-37,-10,23,9,0,-8,0]
const GUARD = [17,3,12,24,-79,9,21,10,0,-9,0]
const LOW = [12,8,4,17,-196,1,16,13,0,-11,0]
const MOVES = {
	"j1":[[17,-3,-6,17,24,10,25,7,0,-9,0],[16,6,15,22,-27,-8,22,12,0,-9,0]],
	"j2":[[19,2,13,37,-107,-5,16,9,0,-7,0],[15,-3,10,17,26,9,31,5,0,-12,0]],
	"j3":[[16,-5,-9,22,-4,11,26,6,4,-9,0],[13,10,21,21,0,-6,26,17,0,-14,0]],
	"upper":[[11,7,9,10,74,-6,21,12,0,-10,0],[21,-3,7,42,-117,-10,22,7,0,-7,3]],
	"draw":[LOW,[14,8,20,21,-5,-3,16,14,0,-13,0]],
	"charged":[LOW,[11,11,23,18,-11,-4,15,16,0,-15,0]],
	"flash":[[10,8,3,14,-189,0,13,13,0,-12,0],[12,12,19,20,-4,-6,12,17,0,-16,0]],
	"counter":[GUARD,[18,5,16,31,-383,-8,27,11,0,-9,0]]
}
const KNIGHT = [19,2,10,18,32,16,26,9,0,-9,0]
const BEATS = {
	"cut":[[17,-4,-8,34,-148,9,25,10,0,-7,0],[14,8,19,20,18,-3,23,14,0,-10,0]],
	"reverse":[[14,6,13,12,61,6,30,12,0,-8,0],[20,-3,10,37,-64,1,22,6,0,-11,0]],
	"chop":[[20,-3,1,44,-118,10,23,7,0,-9,0],[11,10,18,12,13,2,18,14,0,-12,0]],
	"rush":[[11,5,-9,17,175,14,20,11,0,-11,0],[12,11,-4,20,194,19,21,14,0,-14,5]],
	"slam":[[19,-4,1,40,-168,10,29,8,9,-9,7],[9,9,8,16,77,0,17,13,0,-12,0]],
	"duel":[[21,-1,10,35,-90,0,22,6,0,-6,0],[13,10,24,24,2,-4,28,16,0,-15,0]],
	"fan":[[16,-6,-12,25,105,7,26,8,0,-9,0],[20,2,8,39,-35,15,25,6,0,-8,0]],
	"fast":[[15,-6,-12,22,-196,8,19,7,0,-11,0],[15,7,17,28,-7,-3,21,13,0,-11,0]],
	"rise":[[9,8,5,7,46,12,23,13,0,-12,0],[21,-6,4,43,-134,-8,23,8,0,-6,4]]
}

static func mix_pose(a,b,t):
	var out = []
	for i in a.size():
		out.append(roundi(lerpf(a[i],b[i],clampf(t,0,1))))
	return out

static func walk(t, moving, base):
	var p = base.duplicate()
	if moving:
		var i = int(t/4.0)%8
		for j in 2:
			var k = (i+4*j)%8
			p[7+j*2] = [11,7,0,-7,-11,-10,-3,6][k]
			p[8+j*2] = [0,0,0,0,2,8,11,6][k]
		p[0] = [17,16,18,20][i%4]
		p[1] = 6
		p[2] -= p[7]
		p[4] += p[7]*2
		p[5] += p[7]
	else:
		var i = int(t/9.0)%6
		p[0] -= [0,1,2,2,1,0][i]
		p[3] -= [0,0,1,2,2,1][i]
		p[4] += [0,2,4,6,4,2][i]
	return p

static func fall(base,frame):
	return mix_pose(base,[3,-16,7,3,0,-9,4,17,0,9,0],frame/8.0)

static func hero(f,moving,death,hurt,guarding):
	var w = f.weapon
	var t = f.time
	if death:
		return fall(REST,death)
	if hurt and not (w.charging and w.config.has("armor")):
		return mix_pose(REST,[15,-10,2,34,-114,-15,26,10,0,-6,3],ceil(hurt/4.0)/3)
	if f.miss_until > t:
		return mix_pose(REST,[13,12,14,9,52,-2,27,14,0,-5,4],ceil((f.miss_until-t)/6.0)/4)
	var special = w.pose(f,guarding,moving)
	if special:
		return special
	if t-f.roll_at < f.cfg.roll:
		var i = floori(6*(t-f.roll_at)/f.cfg.roll)
		var roll = mix_pose(REST,[8,13,3,10,-188,20,10,12,6,-13,4],[0.45,0.85,1,0.94,0.77,0.32][i])
		roll[4] = [-122,-158,-181,-190,-174,-150][i]
		return roll
	if f.guard >= 0 or guarding:
		return mix_pose(REST,GUARD,1 if guarding else [0.72,1,0.94,0.87][mini(3,int((t-f.guard)/3.0))])
	if w.stance_until > t:
		return [16,2,10,21,-19,0,17,10,0,-10,0]
	if w.charging:
		return mix_pose(REST,LOW,(t-w.charge_at+1)/5.0)
	if w.move != "":
		var pair = w.poses[w.move]
		var s = w.stats
		var age = w.age-s.wind
		if age <= 0:
			return mix_pose(REST,pair[0],1 if pair[0]==LOW or w.move=="counter" else 0.5+0.5*w.age/s.wind)
		if age <= s.active:
			var p = mix_pose(pair[0],pair[1],0.35+0.65*age/s.active)
			if pair[0]==LOW or w.move=="flash":
				p = pair[1]
			return p
		var finish = pair[1].duplicate()
		finish[4] = wrapi(finish[4],-180,180)
		return mix_pose(finish,REST,(age-s.active-2)/(s.end-2))
	if f.drink_until:
		var i = mini(7,int(8*(1-(f.drink_until-t)/f.cfg.drink)))
		return mix_pose(REST,[20,-4,10,16,24,1,39,6,0,-6,0],[0.2,0.53,0.82,1,0.96,0.91,0.64,0.35][i])
	if not f.grounded:
		if t-f.flip_at < 18:
			return mix_pose(REST,[15,6,11,21,-166,12,19,11,13,-5,11],[0.55,0.87,1,0.96,0.72,0.45][int((t-f.flip_at)/3.0)])
		var i = 0 if f.vy < -60 else (2 if f.vy < 60 else 4)
		return mix_pose(REST,[17,[-4,1,7][i>>1],14,30,27,-11,31,9,12,-9,6],0.78 if t%4<2 else 1)
	if t-f.landing < 6:
		return mix_pose(REST,[11,8,11,14,-15,-6,20,12,0,-10,0],[0.88,0.55,0.25][int((t-f.landing)/2.0)])
	return walk(t,moving,REST)

static func attack(id,index):
	if id=="cut":
		return ["cut","reverse","chop"][index]
	return "reverse" if id=="fast" and index else id

static func knight(f,moving,death):
	var g = f.boss
	if death:
		return fall(KNIGHT,death)
	if g.stun:
		return [9,9,13,7,11,1,13,12,0,-9,0]
	if g.reel or g.roar:
		return mix_pose(KNIGHT,[17,-9,-12,34,-132,9,30,10,0,-7,0],1 if g.roar else g.reel/f.cfg.reel)
	if g.intro:
		return mix_pose(KNIGHT,BEATS.duel[0],sin(PI*g.intro/g.cfg.salute))
	if g.id:
		var pair = g.poses[attack(g.id,g.index)]
		if g.warn:
			var start = g.poses[attack(g.last,g.index-1)][1] if g.index else KNIGHT
			var rate = 3.0 if g.id=="slam" else 1.6
			return mix_pose(start,pair[0],(1.0-float(g.warn)/g.duration)*rate)
		if g.id=="rush":
			var p = pair[1].duplicate()
			p[7] = roundi(14*cos(g.active*0.7))
			p[9] = -p[7]
			return p
		return mix_pose(pair[0],pair[1],0.42+0.58*g.active/g.beat.active)
	if f.time-g.finish < 15:
		return mix_pose(g.poses[attack(g.last,g.index-1)][1],KNIGHT,(f.time-g.finish)/14.0)
	return walk(f.time,moving,KNIGHT)