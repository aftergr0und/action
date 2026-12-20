extends RefCounted

# Hip height, lean, grip x/y, blade degrees, off hand x/y, lead and trailing ankle x/lift.
const REST = [21,1,10,20,-33,7,18,9,0,-8,0]
const GUARD = [17,3,12,24,-79,9,21,10,0,-9,0]
const LOW = [15,8,4,17,-196,1,16,13,0,-11,0]
const MOVES = {
	# From over the shoulder down across the body, back up along the same line, then the thrust.
	"j1":[[19,-3,-3,40,-142,-7,38,7,0,-9,0],[16,9,15,15,34,11,17,14,0,-12,0]],
	"j2":[[15,7,11,12,52,7,14,13,0,-12,0],[18,-4,9,36,-72,5,33,11,0,-13,0]],
	"j3":[[17,-6,-9,25,-3,-5,25,7,0,-11,0],[13,13,17,24,-1,13,24,17,0,-15,0]],
	"upper":[[14,7,9,10,74,-6,21,12,0,-14,0],[21,-3,7,42,-117,-10,21,7,0,-7,3]],
	"draw":[LOW,[16,8,20,21,-5,-3,16,14,0,-13,0]],
	"charged":[LOW,[14,11,23,18,-11,-4,15,16,0,-15,0]],
	"step":[[14,9,-7,17,172,3,16,13,0,-14,0],[14,13,20,20,3,-8,20,15,0,-16,0]],
	"fall":[[20,7,11,30,82,7,28,12,9,-6,11],[13,10,13,12,58,10,15,14,0,-14,0]],
	"still":[[19,-2,8,27,-150,0,22,9,0,-8,0],[18,3,4,18,-196,1,17,10,0,-9,0]],
	"scale":[[18,-6,-6,41,-146,-3,35,9,0,-10,0],[14,12,20,14,24,14,17,16,0,-15,0]],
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

# The foot lands first, the body turns over it, the hands and the weapon come last.
static func chain(a,b,feet,body,hands):
	var out = []
	for i in a.size():
		out.append(roundi(lerpf(a[i],b[i],clampf(feet,0,1) if i>6 else body if i<2 else hands)))
	return out

# Coil and creep deeper, snap within two frames, be carried past the goal, settle.
# "heft" is the weight of the weapon (0 to 2): a heavy one falls late, drags the rear foot along and comes back slowly.
static func swing(rest,ready,strike,age,wind,active,end,heft=0,shake=false):
	if age<=wind:
		var x = float(age)/maxf(1,wind)
		var coil = beyond(rest,ready,(1-pow(1-x,3))*(1+0.14*x*x))
		if wind-age<2 and wind>3:
			# The leading foot is already on its way.
			for i in [7,9]: coil[i] = roundi(lerpf(coil[i],strike[i],0.5 if wind-age else 1.0))
		return coil
	if age<=wind+active:
		var k = age-wind
		var go = [0.0,0.5,0.97] if heft<2 else [0.0,0.32,0.86]
		var arms = go[k] if k<3 else 1.0+0.1*minf(1,(k-2)/4.0)
		return chain(ready,strike,1,minf(arms+0.3,1.04),arms)
	var passed = age-wind-active
	var y = clampf(float(passed)/maxf(1,end),0,1)
	var hold = [0.28,0.34,0.36][heft]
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
	var p = beyond(done,rest,smoothstep(0,1,z) if heft<2 else z*z*(3-2*z)*z+z*(1-z)*0.4)
	if shake and end>=12:
		# Shake the blade clean before it returns to guard.
		var flick = sin(PI*clampf((z-0.15)/0.5,0,1))
		p[4] += roundi(62*flick)
		p[2] += roundi(5*flick)
		p[3] -= roundi(3*flick)
	return p

static func walk(t, moving, base):
	var p = base.duplicate()
	if moving:
		var i = int(t/4.0)%8
		for j in 2:
			var k = (i+4*j)%8
			p[7+j*2] = [12,6,-1,-8,-13,-10,1,10][k]
			p[8+j*2] = [0,0,0,0,4,10,11,5][k]
		p[0] = [19,18,20,21][i%4]
		p[1] = 6
		if base==REST:
			# The sword stays on guard; only the hips carry it.
			p[1] = 4
			p[4] += p[7]>>2
		else:
			# Each hand swings against the leg on its own side.
			p[2] -= roundi(p[7]*0.5)
			p[3] += absi(p[7])>>2
			p[4] += p[7]
			p[5] += roundi(p[7]*0.5)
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
	if w.config.has("id") or death or hurt or f.miss_until>f.time or w.charging or w.stance_until>f.time or w.sheathed() or f.drink_until or (not f.grounded and not w.move) or f.time-f.roll_at<f.cfg.roll:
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
	if hurt and w.brace()>=1:
		return mix_pose(REST,[16,-10,2,34,-114,-15,21,10,0,-6,3],ceil(hurt/4.0)/3)
	if f.miss_until > t:
		return mix_pose(REST,[15,12,14,9,52,-2,27,14,0,-5,4],ceil((f.miss_until-t)/6.0)/4)
	var special = w.pose(f,guarding,moving)
	if special:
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
		if w.move=="fall" and not f.grounded: return pair[0]
		if age<=0 and (pair[0]==LOW or w.move=="counter"):
			return pair[0]
		if age>0 and age<=s.active and (pair[0]==LOW or w.move=="flash"):
			return pair[1]
		return swing(REST,pair[0],pair[1],w.age,s.wind,s.active,s.end,0,true)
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
	return walk(t,moving,REST)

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