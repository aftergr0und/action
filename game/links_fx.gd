extends RefCounted
# How links look: each one lists its strokes in data/links.json. Distances along the swing are shares of its reach.
# "x" is fx.gd, "c" the scene, "s" the swing.

const Chain = preload("res://sickle_fx.gd")
const TONES = {"white":Color("f6fbff"),"gold":Color("fbb954"),"fire":Color("f48b39"),"azure":Color("8fb8ff"),"violet":Color("b79ae0"),"stone":Color("8a7f86"),"dust":Color("b9b4b8")}

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	var w = c.f.weapon
	var one = w.links.known[s.id]
	# An arrow has no reach of its own.
	var bow = w.config.get("id")=="bow" and not one.do.has("melee")
	if bow: r = 1.0
	var hits = int(one.move.get("hits",1))
	var tone = func(name): return w.tint if name=="own" else TONES[name]
	var chest = c.f.b-Vector2(0,c.f.boss.cfg.height*0.5)
	for q in one.look:
		match q[0]:
			"arc": arc.call(q[1]*r,q[2],q[3]*r,q[4],q[5],q[6],q[7],tone.call(q[8]),q[9],q[10])
			"line": line.call(q[1]*r,q[2],q[3]*r,q[4],q[5],tone.call(q[6]))
			"spin":
				for i in 2: x.sweep(c,o+Vector2(0,q[1]+i*5),Vector2(q[2]*r,q[3]),s.age*q[4]*face+i*PI,2.7*face,1,out,q[5]*(1-out*0.6),tone.call(q[6]),fade,(i-0.5)*0.16)
			"cuts":
				# One stroke for each blow, every one from another side.
				for i in hits:
					var k = s.age-i*s.active/float(hits)
					var gone = clampf(k/8.0,0,1)
					if k<0 or gone>=1: continue
					var dir = Vector2.RIGHT.rotated([-0.6,0.5,-0.15,1.0,-1.0,0.2][i%6])*q[3]*0.5
					var at = o+Vector2(q[1]*r*face,q[2])
					x.cut(c,at-dir,at+dir,q[4]*(1-gone),tone.call(q[5]),1-gone)
			"beat_ring":
				if live and s.age%maxi(1,int(s.active/hits))==0: x.ring(o+Vector2(q[1]*r*face,q[2]+[-5,4,0][int(s.age)%3]),q[3],w.tint,8,1.0,2)
			"fall":
				for i in 3: x.cut(c,o+Vector2((i-1)*13,-q[1]+absi(i-1)*30),o+Vector2((i-1)*8,0),(q[2] if i==1 else q[2]*0.5)*(1-out),tone.call(q[3]) if i!=1 else TONES.white,fade)
			"ghost":
				for i in int(q[1]): c.hero.paint(c,o-Vector2((22+i*q[2])*face,0),face,Color(w.tint.r*1.6,w.tint.g*1.6,w.tint.b*1.6,(0.46-i*0.13)*fade))
			"spikes":
				for i in int(q[1]):
					var foot = ground+Vector2((14+i*r/q[1])*face,2)
					var high = q[2]*(0.55+0.45*absf(sin(i*2.3+1)))*minf(1,maxf(0,s.age*0.4+0.5-i*0.15))*(1-out)
					if high>4: x.cut(c,foot,foot+Vector2((4+i%3*4)*face,-high),9-i%3*2,TONES.white if i%3==1 else tone.call(q[3]),fade)
			"chain": Chain.lash(x,c,o+Vector2(0,-30),r,q[3],q[1],q[2],s,out,fade,face,20,1.25)
			"tie": Chain.links(c,Chain.bow(c.hero.world(c.f.p,face,c.hero.grip),chest,sin(s.age*0.9)*5),fade)
			"boss_cuts":
				for i in hits:
					var gone = clampf((s.age-i*s.active/float(hits))/8.0,0,1)
					if s.age<i*s.active/float(hits) or gone>=1: continue
					c.draw_arc(chest,q[1]*(1-0.55*gone),0,TAU,28,Color(w.tint,1-gone),q[2]*0.4*(1-gone)+1)
	if not first: return
	for q in one.look:
		match q[0]:
			"slam":
				var at = ground+Vector2(q[1]*r*face,0)
				x.slam(at,q[2],tone.call(q[3]))
				x.marks[-1].c = tone.call(q[3])
			"ring": x.ring(o+Vector2((22 if bow else q[1]*r)*face,q[2]),q[3],tone.call(q[4]),12)
			"flare": x.flare(o+Vector2((22 if bow else q[1]*r)*face,q[2]),q[3],tone.call(q[4]),8)
			"spray": x.spray(o+Vector2(q[1]*r*face,q[2]),Vector2(q[3]*face,q[4]).normalized(),int(q[5]),q[6],0.6,tone.call(q[7]),q[8],24)
			"boss_slam":
				var at = Vector2(c.f.b.x,c.f.cfg.floor)
				x.slam(at,q[1],w.tint)
				x.flare(at-Vector2(0,16),q[1]*2,w.tint,8)
