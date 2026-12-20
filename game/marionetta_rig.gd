extends "res://rig.gd"
# The puppeteer above and her three puppets: wooden limbs on ball joints, each with its own outline.
# A puppet pose: hip, lean, two hands, two feet, blade angle - pixels from its feet, mirrored by its face.

const ROBE = [Color("241a33"),Color("4a2b52"),Color("7a3d68"),Color("b9688a")]
const PALE = [Color("8d7c84"),Color("d9cdc4"),Color("fff6e6")]
const WOOD = [Color("5a3a2b"),Color("9a6a43"),Color("d3a268")]
const THREAD = Color("ffe3a0")
const COATS = {
	"knight":[Color("2d3648"),Color("5b6b82"),Color("93a6b8"),Color("dfe9ee")],
	"clown":[Color("4c2340"),Color("a8394f"),Color("e0714f"),Color("ffd98a")],
	"dancer":[Color("2b3560"),Color("5a66b0"),Color("a7a4e0"),Color("f4e6ff")]
}
# Half width of a limb, length of each bone of arm and leg, length of the trunk.
const BUILD = {"knight":[3.6,14.0,16.0,25.0],"clown":[2.6,13.0,13.0,22.0],"dancer":[2.2,14.0,18.0,22.0]}
# hip x,y | lean | hand x,y | other hand x,y | foot x,y | other foot x,y | blade
const STAND = {
	"knight":[0,-30,6,15,-34,6,-30,9,0,-9,0,-62],
	"clown":[0,-24,4,17,-40,-16,-38,8,0,-8,0,0],
	"dancer":[0,-34,-2,16,-44,-15,-50,5,0,-7,-2,20]
}
# Limp on their strings while another puppet acts.
const HANG = {
	"knight":[0,-33,-4,14,-50,-13,-50,4,-3,-6,-4,70],
	"clown":[0,-28,3,16,-50,-16,-50,6,-4,-6,-5,0],
	"dancer":[0,-37,4,13,-58,-13,-58,3,-4,-4,-5,80]
}
const LYING = {
	"knight":[-6,-10,82,34,-5,24,-3,-30,-2,-34,-4,4],
	"clown":[-4,-9,76,28,-4,20,-3,-24,-2,-26,-5,0],
	"dancer":[-8,-13,78,32,-6,24,-4,-34,-2,-38,-4,6]
}
# Wind-up and blow.
const MOVES = {
	"cleave":[[-5,-27,-16,-12,-52,-6,-46,10,0,-14,0,-158],[9,-24,22,24,-22,16,-24,20,0,-13,0,18]],
	"cleave2":[[2,-25,16,-8,-20,-2,-22,14,0,-12,0,156],[6,-28,-6,22,-48,12,-44,16,0,-14,0,-38]],
	"crush":[[-4,-33,-14,2,-64,-3,-62,8,0,-12,0,-112],[10,-20,34,27,-14,20,-16,20,0,-14,0,32]],
	"balls":[[-2,-22,-12,-12,-50,14,-40,9,0,-9,0,0],[3,-25,12,22,-44,-12,-30,11,0,-9,0,0]],
	"bombs":[[-3,-21,-16,-15,-46,-4,-50,9,0,-9,0,0],[3,-26,10,18,-58,10,-52,11,0,-8,-2,0]],
	"hop":[[0,-28,6,17,-54,-17,-54,9,-10,-9,-9,0],[0,-13,0,21,-32,-21,-32,17,0,-17,0,0]],
	"lunge":[[-9,-26,24,-16,-30,-18,-36,12,0,-18,0,196],[8,-28,42,26,-34,20,-40,18,0,-24,-8,4]],
	"whirl":[[0,-33,0,9,-34,-9,-34,3,0,-3,-9,60],[0,-35,0,30,-42,-30,-42,2,0,15,-22,0]],
	"kick":[[-4,-32,-26,-12,-54,-16,-46,16,-20,-4,-12,120],[6,-30,-24,-10,-50,-14,-44,27,-12,-4,0,140]],
	"union":[[-3,-33,-12,10,-64,-8,-60,8,0,-10,0,-100],[8,-22,28,24,-18,18,-20,18,0,-13,0,28]]
}
static var plates := {}
static var bust: Image
var now := {}
var clock := 0

func _init():
	super(true)
	if plates.is_empty(): build()
	page.blend_rect(bust,Rect2i(Vector2i.ZERO,bust.get_size()),Vector2i(ORIGIN)+Vector2i(-bust.get_width()/2,2-bust.get_height()))
	tip = ORIGIN+Vector2(30,-40)
	grip = tip

static func blend_rows(a,b,k):
	var out = []
	for i in a.size(): out.append(lerpf(a[i],b[i],k))
	return out

static func pose(g,f,death):
	var t = f.time
	var low = f.cfg.floor
	var out = {}
	var ready = 1.0-float(g.warn)/maxi(1,g.duration) if g.warn else 1.0
	var on = g.id!="" and g.warn==0
	var key = g.id.rstrip("2") if g.id=="lunge2" else g.id
	var beat_who = g.beat.get("who","") if g.id else ""
	for i in g.puppets.size():
		var p = g.puppets[i]
		var acts = i==g.lead and not g.down
		var at = Vector2(f.b.x if acts else p.x,f.b.y if acts else low)
		var row = STAND[p.kind].duplicate()
		var sway_ = sin(t*0.05+i*2)
		if acts and g.stun or death: row = LYING[p.kind].duplicate()
		elif not acts and g.id!="union" or g.id!="" and beat_who=="" and g.id!="union":
			row = HANG[p.kind].duplicate()
			row[2] += 4*sway_
			row[7] += 2*sway_
			row[9] += 2*sway_
			at.y -= 3+2*sway_
		elif g.roar or g.intro: row = blend_rows(HANG[p.kind],STAND[p.kind],0.5+0.5*sway_)
		elif g.reel and acts: row = blend_rows(STAND[p.kind],[-12,-26,-34,-18,-56,-20,-48,10,0,-12,0,-140],1.0)
		elif MOVES.has(key):
			var pair = MOVES[key]
			if not on: row = blend_rows(STAND[p.kind],pair[0],smoothstep(0,0.75,ready))
			else: row = pair[1].duplicate()
			if key=="whirl" and on: row[11] = g.active*50.0
			if key in ["balls","bombs"] and on: row = blend_rows(pair[0],pair[1],0.5+0.5*sin(g.active*TAU/g.beat.every-PI/2))
		else:
			# Walking on strings: high knees, loose hands.
			var walk = absf(at.x-g.target)>0 and g.gap==0 and g.id==""
			row[1] += 1.5*sin(t*0.09+i)
			if walk or g.gap and absf(f.p.x-f.b.x)>g.cfg.engage+16:
				for k in 2:
					var u = t*0.2+k*PI
					row[7+k*2] = 9*cos(u)
					row[8+k*2] = minf(0,-8*sin(u))
				row[2] += 5
		out["p%d" % i] = {"at":at,"row":row,"live":1.0 if p.live else 0.0}
	# Herself: she leans towards the player, hands over the puppets she plays.
	var o = Vector2(lerpf(CENTRE_X,f.p.x,0.22)+6*sin(t*0.021),88+3*sin(t*0.037))
	var body = {"o":o,"tilt":clampf((f.p.x-o.x)*0.04,-9,9),"mask":6*sin(t*0.03),"l":o+Vector2(-84,14+4*sin(t*0.05)),"r":o+Vector2(84,14+4*sin(t*0.05+2)),"grip":0.0,"low":1.0,"eye":0.6}
	var live = range(g.puppets.size()).filter(func(i): return g.puppets[i].live)
	for i in live:
		var hand = "l" if out["p%d" % i].at.x<o.x else "r"
		body[hand] = body[hand].lerp(Vector2(out["p%d" % i].at.x,100),0.4)
	if g.id!="":
		body.eye = 1.0
		var side = "r" if g.target>=o.x else "l"
		match g.id:
			"hand","hand2":
				body[side] = Vector2(g.target,lerpf(104,74,ready)) if not on else Vector2(g.target,low-16)
				body.grip = 0.0 if not on else 1.0
				body.tilt *= 1.8
			"net": body.merge({"l":o+Vector2(-128,20-44*ready),"r":o+Vector2(128,20-44*ready)},true)
			"lights","needles": body.merge({"l":o+Vector2(-66,-34-8*ready),"r":o+Vector2(66,-34-8*ready)} if not on else {"l":o+Vector2(-78,26),"r":o+Vector2(78,26)},true)
			"union": body.merge({"l":o+Vector2(-44,-24*ready),"r":o+Vector2(44,-24*ready),"eye":1.6} if not on else {"l":o+Vector2(-58,44),"r":o+Vector2(58,44),"eye":1.6},true)
			"tie":
				body[side] = Vector2(g.target,lerpf(90,150,ready)) if not on else Vector2(g.target,124)
				body.grip = 1.0
	if g.roar or g.intro: body.merge({"l":o+Vector2(-120,-24+4*sin(t*0.9)),"r":o+Vector2(120,-24-4*sin(t*0.9)),"eye":1.6},true)
	if g.down or death:
		var k = death/8.0
		var s = Vector2(CENTRE_X if g.down else o.x,low-34+10*k)
		body = {"o":s,"tilt":16.0+12*k+1.5*sin(t*0.2),"mask":20.0+14*k,"l":s+Vector2(-44,25-8*k),"r":s+Vector2(46,25-8*k),"grip":0.0,"low":0.0,"eye":0.3*(1-k)}
	out.body = body
	return out

const CENTRE_X = 240.0

# --- Parts, drawn once.
func sheet(w,h,draw):
	var keep = page
	page = Image.create(w,h,false,Image.FORMAT_RGBA8)
	draw.call()
	var out = page
	page = keep
	return out

func solid(points,colors,grow=1.6):
	var mid = Vector2.ZERO
	for p in points: mid += p/points.size()
	polygon(points.map(func(p): return p+(p-mid).normalized()*grow),INK)
	polygon(points,colors[0])
	polygon(points.map(func(p): return p.lerp(mid,0.12)+Vector2(0.5,-1)),colors[1])
	polygon(points.map(func(p): return p.lerp(mid,0.45)+Vector2(2,-2)),colors[2])

func build():
	for kind in COATS:
		var c = COATS[kind]
		plates[kind+"_trunk"] = sheet(48,44,func(): trunk(kind,c))
		plates[kind+"_head"] = sheet(48,48,func(): head_of(kind,c))
	plates.sword = sheet(70,22,func(): cleaver())
	plates.blade = sheet(30,14,func(): fan())
	plates.mask = sheet(56,64,func(): mask())
	plates.ruff = sheet(96,44,func(): ruff())
	plates.robe = sheet(112,96,func(): robe())
	plates.palm = sheet(40,44,func(): claw(false))
	plates.fist = sheet(40,44,func(): claw(true))
	bust = Image.create(120,112,false,Image.FORMAT_RGBA8)
	for spot in [["robe",4,48],["ruff",12,38],["mask",32,0]]:
		bust.blend_rect(plates[spot[0]],Rect2i(Vector2i.ZERO,plates[spot[0]].get_size()),Vector2i(spot[1],spot[2]))
	for key in plates: plates[key] = ImageTexture.create_from_image(plates[key])

# Trunks stand upright, the hip at (24,38).
func trunk(kind,c):
	var v = func(x,y): return Vector2(24+x,38+y)
	match kind:
		"knight":
			solid([v.call(-8,0),v.call(8,0),v.call(10,-6),v.call(-10,-6)],[c[0],c[1],c[1]])
			solid([v.call(-7,-5),v.call(7,-5),v.call(12,-18),v.call(8,-27),v.call(-9,-27),v.call(-12,-18)],[c[0],c[1],c[2]])
			stroke(v.call(1,-6),v.call(2,-25),0,c[3])
			for y in [-10,-14]: stroke(v.call(-7,y),v.call(-1,y-1),0,c[0])
			spike(v.call(-9,-24),v.call(-18,-31),4.0,c[2])
			spike(v.call(8,-24),v.call(16,-30),4.0,c[2])
		"clown":
			# A barrel in harlequin cloth.
			solid([v.call(-7,1),v.call(7,1),v.call(13,-8),v.call(11,-18),v.call(5,-24),v.call(-5,-24),v.call(-11,-18),v.call(-13,-8)],[c[0],c[1],c[1]])
			for k in [[-5,-8],[5,-8],[0,-15],[-9,-14],[9,-14],[0,-2]]:
				polygon([v.call(k[0],k[1]-5),v.call(k[0]+4,k[1]),v.call(k[0],k[1]+5),v.call(k[0]-4,k[1])],c[3] if k[0]==0 else c[2])
			for i in 5: spike(v.call(-8+i*4,-23),v.call(-11+i*5.5,-18),2.0,PALE[2])
		"dancer":
			solid([v.call(-4,-3),v.call(4,-3),v.call(3,-12),v.call(6,-22),v.call(-6,-22),v.call(-3,-12)],[c[0],c[1],c[2]],1.2)
			stroke(v.call(1,-6),v.call(1,-20),0,c[3])
			# A tutu of stiff petals.
			for pass_ in 2:
				for i in 7:
					var x = -21+i*7
					spike(v.call(x*0.3,-5),v.call(x,-4+absf(i-3)*1.6+pass_*3),3.5,[c[2],c[3]][pass_],pass_==0)

# Heads look along +x, the neck at (22,40).
func head_of(kind,c):
	var v = func(x,y): return Vector2(22+x,40+y)
	match kind:
		"knight":
			for i in 3: spike(v.call(-2,-17),v.call(-12-i*3,-27+i*6),3.0,[Color("a8394f"),Color("d0503f"),Color("7c2b3f")][i])
			solid([v.call(-7,1),v.call(5,2),v.call(11,-4),v.call(9,-13),v.call(3,-19),v.call(-6,-17),v.call(-9,-9)],[c[0],c[1],c[2]])
			stroke(v.call(1,-9),v.call(11,-7),1,INK)
			stroke(v.call(4,-8),v.call(8,-8),0,THREAD)
			for x in [3,6,9]: stroke(v.call(x,-4),v.call(x-1,0),0,INK)
			stroke(v.call(2,-18),v.call(4,-10),0,c[3])
		"clown":
			for k in [[-3,-13,-17,-20,0],[4,-14,15,-25,1]]:
				spike(v.call(k[0],k[1]),v.call(k[2],k[3]),5.0,c[1+k[4]])
				disc(v.call(k[2],k[3]+1),3,INK)
				disc(v.call(k[2],k[3]+1),2,c[3])
			solid([v.call(-7,0),v.call(5,1),v.call(9,-5),v.call(7,-13),v.call(-6,-14),v.call(-9,-6)],PALE)
			disc(v.call(10,-6),2.5,Color("e2443d"))
			stroke(v.call(0,-2),v.call(7,-2),0,Color("a8394f"))
			stroke(v.call(7,-2),v.call(9,-4),0,Color("a8394f"))
			stroke(v.call(4,-11),v.call(4,-6),0,INK)
			stroke(v.call(-1,-10),v.call(-1,-7),0,INK)
		"dancer":
			disc(v.call(-8,-15),5,INK)
			disc(v.call(-8,-15),3.5,Color("3a2f5e"))
			solid([v.call(-4,1),v.call(4,1),v.call(8,-6),v.call(5,-13),v.call(-4,-14),v.call(-7,-7)],PALE,1.2)
			polygon([v.call(-8,-6),v.call(-6,-15),v.call(3,-16),v.call(7,-12),v.call(0,-11),v.call(-4,-6)],Color("3a2f5e"))
			stroke(v.call(-5,-14),v.call(3,-15),0,Color("7a6fb8"))
			polygon([v.call(1,-10),v.call(9,-9),v.call(7,-6),v.call(2,-6)],c[1])
			stroke(v.call(4,-8),v.call(6,-8),0,Color.WHITE)
			stroke(v.call(4,-2),v.call(6,-3),0,Color("c94f6a"))

func cleaver():
	stroke(Vector2(3,11),Vector2(16,11),1,WOOD[0])
	disc(Vector2(3,11),2,THREAD)
	polygon([Vector2(14,5),Vector2(18,5),Vector2(18,17),Vector2(14,17)],INK)
	polygon([Vector2(17,4),Vector2(60,1),Vector2(69,9),Vector2(62,17),Vector2(17,17)],INK)
	polygon([Vector2(18,6),Vector2(59,3),Vector2(66,9),Vector2(60,15),Vector2(18,15)],Color("5b6b82"))
	polygon([Vector2(18,10),Vector2(66,9),Vector2(60,15),Vector2(18,15)],Color("b8c8d2"))
	stroke(Vector2(20,14),Vector2(60,14),0,Color.WHITE)
	for x in [26,38,50]: stroke(Vector2(x,6),Vector2(x+2,9),0,Color("2d3648"))

func fan():
	polygon([Vector2(1,5),Vector2(12,0),Vector2(29,6),Vector2(13,6),Vector2(2,10)],INK)
	polygon([Vector2(2,6),Vector2(12,1.5),Vector2(26,5.5),Vector2(12,5)],Color("f4e6ff"))

func mask():
	var v = func(x,y): return Vector2(28+x,40+y)
	# Hat pins fan out like a dark halo.
	for i in 7:
		var d = Vector2(0,-1).rotated((i-3)*0.36)
		spike(v.call(0,-6)+d*12,v.call(0,-6)+d*(32-absf(i-3)*2),2.5,ROBE[2] if i%2 else ROBE[3])
		disc(v.call(0,-6)+d*(31-absf(i-3)*2),1.5,THREAD)
	solid([v.call(-15,-16),v.call(0,-23),v.call(15,-16),v.call(17,-2),v.call(9,12),v.call(0,21),v.call(-9,12),v.call(-17,-2)],PALE,2.0)
	polygon([v.call(-15,-16),v.call(0,-23),v.call(0,21),v.call(-9,12),v.call(-17,-2)],Color("b9a9a8"))
	polygon([v.call(-14,-14),v.call(0,-21),v.call(0,2),v.call(-13,-3)],PALE[1])
	for side in [-1,1]:
		polygon([v.call(side*3,-3),v.call(side*13,-8),v.call(side*12,-2),v.call(side*6,1)],INK)
		stroke(v.call(side*7,2),v.call(side*6,12),0,Color("a8394f"))
		stroke(v.call(side*4,-9),v.call(side*13,-13),0,ROBE[1])
	polygon([v.call(-5,10),v.call(0,8),v.call(5,10),v.call(0,14)],Color("a8394f"))
	stroke(v.call(0,-21),v.call(2,-12),0,ROBE[0])
	stroke(v.call(2,-12),v.call(-1,-6),0,ROBE[0])

func ruff():
	for pass_ in 2:
		for i in 11:
			var d = Vector2(1,0).rotated(PI*i/10.0)*Vector2(44-pass_*10,26-pass_*6)
			spike(Vector2(48,10),Vector2(48,10)+d,6.0,[ROBE[3],PALE[1]][pass_],pass_==0)
	disc(Vector2(48,10),9,ROBE[0])

func robe():
	var v = func(x,y): return Vector2(56+x,6+y)
	var hem = [v.call(-34,4),v.call(-14,-2),v.call(14,-2),v.call(34,4),v.call(26,30)]
	for i in 7: hem.append(v.call(22-i*7.3,[58,40,80,52,88,44,62][i]))
	hem.append(v.call(-26,30))
	polygon(hem.map(func(p): return p+(p-v.call(0,30)).normalized()*2),INK)
	polygon(hem,ROBE[0])
	for k in [[-22,-12,-10,74,1],[-6,6,4,70,2],[12,24,14,46,1]]:
		polygon([v.call(k[0],3),v.call(k[1],2),v.call(k[2],k[3])],ROBE[k[4]])
	stroke(v.call(-30,5),v.call(-22,30),0,ROBE[3])
	for i in 4: disc(v.call(0,8+i*10),1.5,THREAD)

# Wrist at (20,6), five long fingers.
func claw(closed):
	for i in 5:
		var d = Vector2(0,1).rotated((i-2)*(0.16 if closed else 0.34))
		var root = Vector2(20,14)+d*5
		var knee = root+d*(8 if closed else 11)
		var end = knee+d.rotated((0.9 if i>2 else -0.9) if closed else (2-i)*0.2)*(7 if closed else 11)
		for pass_ in 2:
			tube(root,knee,[3.0,2.5] if pass_==0 else [1.7,1.4],INK if pass_==0 else PALE[1])
			tube(knee,end,[2.5,1.5] if pass_==0 else [1.3,0.6],INK if pass_==0 else PALE[2])
	solid([Vector2(13,4),Vector2(27,4),Vector2(29,14),Vector2(20,20),Vector2(11,14)],PALE,1.4)
	for p in [Vector2(12,3),Vector2(28,3)]: stroke(Vector2(20,3),p,1,ROBE[3])

# --- Drawing.
func bake(p,t,_angle,_drink,_short,_sheathed=false,_reach=0):
	now = p
	clock = t

func put(canvas,name_,at,angle,pivot,tint,size=Vector2.ONE):
	canvas.draw_set_transform(at.round(),angle,size)
	canvas.draw_texture(plates[name_],-pivot,tint)
	canvas.draw_set_transform(Vector2.ZERO)

func quad(canvas,a,b,wa,wb,c):
	var n = (b-a).normalized().orthogonal() if a.distance_to(b)>0.5 else Vector2.RIGHT
	canvas.draw_colored_polygon(PackedVector2Array([a+n*wa,b+n*wb,b-n*wb,a-n*wa]),c)

func bones(canvas,a,b,long,bend,w,c,tint):
	var d = b-a
	var span = clampf(d.length(),1,long*2-0.5)
	var dir = d.normalized() if d.length()>0.5 else Vector2.DOWN
	var j = a+dir*span/2+dir.orthogonal()*bend*sqrt(maxf(0,long*long-span*span/4))
	var e = a+dir*span
	for k in [[1.4,INK],[0.0,c[1]]]:
		quad(canvas,a,j,w+k[0],w*0.8+k[0],k[1]*tint)
		quad(canvas,j,e,w*0.9+k[0],w*0.65+k[0],k[1]*tint)
	quad(canvas,a.lerp(j,0.1)-Vector2(0,w*0.4),j-Vector2(0,w*0.3),w*0.3,w*0.2,c[2]*tint)
	for p in [a,j,e]:
		canvas.draw_circle(p,w*0.8+1,INK*tint)
		canvas.draw_circle(p,w*0.8,WOOD[2]*tint)
	return e

func puppet(canvas,i,face,tint):
	var p = now["p%d" % i]
	var g = canvas.f.boss
	var kind = g.puppets[i].kind
	var c = COATS[kind]
	var b = BUILD[kind]
	var r = p.row
	var o = p.at.round()
	var v = func(x,y): return o+Vector2(x*face,y)
	var hip = v.call(r[0],r[1])
	var up = Vector2(0,-1).rotated(deg_to_rad(r[2])*face)
	var neck = hip+up*b[3]
	var shoulder = hip+up*(b[3]-5)
	var hand2 = bones(canvas,shoulder,v.call(r[5],r[6]),b[1],-face,b[0]*0.85,c,tint*Color(0.78,0.78,0.84))
	if kind=="dancer": put(canvas,"blade",hand2,deg_to_rad(180-r[11]) if face>0 else deg_to_rad(r[11]),Vector2(3,7),tint)
	for k in [[9,10,Color(0.78,0.78,0.84)],[7,8,Color.WHITE]]:
		var foot = bones(canvas,hip,v.call(r[k[0]],r[k[1]]-3),b[2],-face,b[0],c,tint*k[2])
		quad(canvas,foot+Vector2(-3*face,2),foot+Vector2(8*face,3),2.6,1.2,INK*tint)
		quad(canvas,foot+Vector2(-2*face,1),foot+Vector2(6*face,2),1.6,0.6,c[2]*tint*k[2])
	var lean = deg_to_rad(r[2])*face
	put(canvas,kind+"_trunk",hip,lean,Vector2(24,38),tint,Vector2(face,1))
	put(canvas,kind+"_head",neck+up*1,lean*0.5,Vector2(22,40),tint,Vector2(face,1))
	var hand = v.call(r[3],r[4])
	var angle = deg_to_rad(r[11]) if face>0 else PI-deg_to_rad(r[11])
	if kind=="knight": put(canvas,"sword",hand,angle,Vector2(7,11),tint,Vector2(1,face))
	hand = bones(canvas,shoulder+Vector2(2*face,1),hand,b[1],-face,b[0],c,tint)
	if kind=="dancer": put(canvas,"blade",hand,angle,Vector2(3,7),tint,Vector2(1,face))
	if kind=="clown" and g.id in ["balls","bombs"] and i==g.lead:
		canvas.draw_circle(hand-Vector2(0,6),7,INK*tint)
		canvas.draw_circle(hand-Vector2(0,6),5.5,(Color("4da6fb") if g.id=="balls" else Color("3b3346"))*tint)
	return [neck+up*16,hand,hand2]

# The glowing string: straight above the puppet, then off to her finger.
func string(canvas,i,crown,finger,worn_):
	var slack = canvas.f.boss.stun>0 and i==canvas.f.boss.lead
	var glow = 0.65+0.35*sin(clock*(0.5 if slack else 0.12)+i)
	var line = PackedVector2Array([crown])
	if slack:
		# It lies loose over the fallen puppet, low enough for any blade.
		for k in 9:
			var u = (k+1)/9.0
			line.append(Vector2(lerpf(crown.x,finger.x,u*u)+9*sin(u*9+clock*0.12)*(1-u),lerpf(crown.y-6,finger.y,u)))
	else:
		line.append(Vector2(crown.x,minf(crown.y-10,118)))
		line.append(finger)
	var c = THREAD.lerp(Color("ff7a4a"),worn_)
	canvas.draw_polyline(line,Color(INK,0.7),5 if slack else 4)
	canvas.draw_polyline(line,Color(c,0.55+0.45*glow),3 if slack else 2)
	canvas.draw_polyline(line,Color(1,1,1,glow),1)
	if worn_>0.25:
		# Frayed ends.
		for k in 3:
			var at = line[0].lerp(line[1],0.4+k*0.2)
			canvas.draw_line(at,at+Vector2((k%2*2-1)*5,-4),c,1)
	canvas.halo(line[1],c,(15 if slack else 8)+4*glow)

func arm_(canvas,a,b,side,tint):
	var d = b-a
	var j = a.lerp(b,0.48)+d.orthogonal().normalized()*side*maxf(6,30-d.length()*0.12)*-1
	if j.y<minf(a.y,b.y)-30: j.y = minf(a.y,b.y)-30
	for k in [[2.0,INK],[0.0,ROBE[1]]]:
		quad(canvas,a,j,9+k[0],7+k[0],k[1]*tint)
		quad(canvas,j,b,7+k[0],3+k[0],k[1]*tint)
	quad(canvas,a,j,3,2,ROBE[2]*tint)
	# The sleeve hangs off the elbow in two points.
	if now.body.low<0.5: return
	for k in 2: canvas.draw_colored_polygon(PackedVector2Array([j.lerp(a,0.3+k*0.1),j.lerp(b,0.35-k*0.1),j+Vector2(side*(4-k*9),22-k*5+2*sin(clock*0.06+k))]),[ROBE[0],ROBE[2]][k]*tint)

func herself(canvas,tint):
	var b = now.body
	var o = b.o.round()
	var lean = deg_to_rad(b.tilt)
	if b.low<0.5:
		# The gown pools around her.
		var low = canvas.f.cfg.floor
		for k in 4:
			var w = 74-k*15
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(o.x-w,low+3),Vector2(o.x-w*0.62,low-14+k),Vector2(o.x-18,o.y+2),Vector2(o.x+18,o.y+2),Vector2(o.x+w*0.7,low-11+k),Vector2(o.x+w,low+3)]),[INK,ROBE[1],ROBE[2],ROBE[0]][k]*tint)
	else: put(canvas,"robe",o,lean*0.6,Vector2(56,8),tint)
	for side in [-1,1]:
		var hand = b.l if side<0 else b.r
		arm_(canvas,o+Vector2(side*26,3),hand,side,tint)
	put(canvas,"ruff",o,lean,Vector2(48,10),tint)
	put(canvas,"mask",o+Vector2(0,-9).rotated(lean),lean+deg_to_rad(b.mask),Vector2(28,56),tint)
	if tint.a>=1 and b.eye>0.35:
		var mid = o+Vector2(0,-9).rotated(lean)+Vector2(0,-18).rotated(lean+deg_to_rad(b.mask))
		for side in [-1,1]: canvas.halo(mid+Vector2(side*8,0),Color("ff6a7a"),3+b.eye*4)

func hands(canvas,tint):
	for hand in [now.body.l,now.body.r]:
		# Flat on the boards once she has fallen.
		var turn_ = 0.0 if now.body.low>0.5 else (1.35 if hand.x<now.body.o.x else -1.35)
		put(canvas,"fist" if now.body.grip>0.5 else "palm",hand,turn_,Vector2(20,6),tint)

func paint(canvas,_pos,_face,tint,_outline := false):
	var f = canvas.f
	var g = f.boss
	if tint.a<1: return
	var above = not g.down and now.body.low>0.5
	var hush = Color(0.8,0.78,0.86)
	if above:
		herself(canvas,tint if g.met_time<f.time-20 else hush)
		if g.id not in ["hand","hand2"] or g.warn>0: hands(canvas,hush if g.id else Color(0.9,0.88,0.94))
	var order = range(g.puppets.size()).filter(func(i): return i!=g.lead)+[g.lead]
	for i in order:
		var p = g.puppets[i]
		var snapped = f.time-g.cut[0]<30 and absf(g.cut[1]-p.x)<2
		if now["p%d" % i].live<0.3 and not (snapped and posmod(f.time,4)<2): continue
		var acts = i==g.lead and not g.down
		var face = g.face if acts else (1 if f.p.x>=p.x else -1)
		var mine = tint if acts or f.time-g.met_time<8 and absf(g.met_at.x-p.x)<3 else (Color.WHITE if g.id=="union" else hush)
		# Faint threads to the wrists.
		var finger = now.body.l if absf(now.body.l.x-p.x)<absf(now.body.r.x-p.x) else now.body.r
		finger += Vector2((i-1)*8,26)
		var marks = puppet(canvas,i,face,mine)
		if p.live and above:
			for k in [1,2]: canvas.draw_line(marks[k],Vector2(lerpf(marks[k].x,finger.x,0.5),112),Color(THREAD,0.28),1)
			string(canvas,i,marks[0],finger,1-clampf(p.cord/g.cord_full(),0,1))
		if acts: tip = ORIGIN+Vector2((marks[1].x-f.b.x)*g.face+26,marks[1].y-f.b.y)
	if not above:
		herself(canvas,tint)
		hands(canvas,tint)
	elif g.id in ["hand","hand2"] and not g.warn: hands(canvas,tint)
	canvas.draw_set_transform(Vector2.ZERO)
