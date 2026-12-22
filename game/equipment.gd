extends "res://rig.gd"

var id: String
var white_hot := false
# How the staff stands: 0 in the hands, 1 planted on the floor, 2 under the feet.
var pole := 0
const SILVER = Color("dce0e5")
const JADE = Color("65efd9")
const LIME = Color("b5df75")
const AZURE = Color("8fb8ff")
const ROSE = Color("f59ac1")
const FIRE = Color("f48b39")

func _init(kind):
	super(false)
	id = kind

func support(edge,drink,_sheathed):
	if id=="staff" and not drink and pole!=2:
		return grip+edge*(12 if pole else -13)
	if id in ["hammer","great"] and not drink:
		return grip+edge*8
	return off

func scabbard(h,_sheathed):
	match id:
		"bow":
			for i in 3:
				var nock = point(-15+i*3,h+17+i)
				bone(point(-4,h-2),nock,0,SILVER)
				stroke(nock,nock+Vector2(-1,-4),1,SILVER)
			bone(point(-4,h-3),point(-10,h+11),3,Color("373b42"))
			stroke(point(-12,h+10),point(-8,h+12),1,SILVER)
		"dual":
			for i in 2:
				var end = point(-12,h-5-i*5)
				bone(point(0,h),end,1,Color("373b42"))
				stroke(end,end,1,SILVER)
		"knuckle": gauntlet(off,joints[0].j,false)
		"charge": reactor(off,joints[0].j,false)
		"hammer":
			bone(point(-4,h),point(-8,h-4),2,Color("373b42"))
			stroke(point(-8,h-4),point(-8,h-4),1,SILVER)

func dagger(hand,axis):
	var cross = axis.orthogonal()
	bone(hand-axis*4,hand+axis*5,1,Color("373b42"))
	var base = hand+axis*4
	var end = hand+axis*27-cross*2
	var belly = base+axis*11
	polygon([base-cross*4,base+cross*3,belly+cross*4,end,belly-cross*3],INK)
	polygon([base-cross*2,base+cross*2,belly+cross*3,end-axis*3,belly-cross*2],Color("747d89"))
	polygon([base,belly,end-axis*3,belly+cross*3,base+cross*2],Color("d6dce3"))
	stroke(belly+cross*3,end-axis*3,0,Color.WHITE)
	stroke(base-cross,belly-cross,0,Color("414859"))
	bone(base-cross*4-axis,base+cross*4+axis,0,Color("bfc6cb"))
	disc(base,1.6,INK)
	disc(base,0.8,Color.WHITE)

# What each boss leaves on the slab: rivets, candle wax, crystal, a gauge line, a moon.
func slab_mark(root,edge,n,family):
	var glow = AURA[family]
	match family:
		"garon":
			for i in 5: disc(root+edge*(8+i*11),1.5,Color("cd683d"))
		"iella":
			for i in 4: stroke((root+edge*(10+i*13)+n*6).round(),(root+edge*(10+i*13)-n*(1+i%2*3)).round(),1,glow)
		"volkar":
			for i in 4: spike(root+edge*(12+i*12)+n*6,root+edge*(17+i*12)+n*12,2.0,glow)
		"orgon":
			stroke((root+edge*5).round(),(root+edge*50).round(),1,Color("4a352c"))
			stroke((root+edge*5).round(),(root+edge*50).round(),0,glow)
			disc(root+edge*28,4.0,Color("c39350"))
			disc(root+edge*28,2.0,INK)
		"serin":
			for i in 13:
				var a = -2.4+i*0.36
				disc(root+edge*(34+cos(a)*6)+n*sin(a)*5,1.0,glow)
		"nidgran":
			for i in 5: spike(root+edge*(8+i*11)-n*5,root+edge*(13+i*11)-n*(12-i),2.0,Color("d8f7fb"))
			stroke((root+edge*6).round(),(root+edge*50).round(),0,glow)
		"astra":
			for i in 5:
				var star_ = root+edge*(9+i*10)+n*(3 if i%2 else -3)
				disc(star_,1.5,glow)
				if i: stroke((root+edge*(9+(i-1)*10)+n*(-3 if i%2 else 3)).round(),star_.round(),0,Color("e2c889"))
		"shade":
			stroke((root+edge*5).round(),(root+edge*52).round(),1,INK)
			stroke((root+edge*5).round(),(root+edge*52).round(),0,glow)
		_:
			for i in 6: stroke((root+edge*(6+i*9)-n*3).round(),(root+edge*(10+i*9)+n*3).round(),0,glow)

# Iron glove over hand and forearm.
func gauntlet(hand,elbow,front):
	var back = (elbow-hand).limit_length(12)
	var plate = Color("969da5") if front else Color("60666f")
	var shine = SILVER if front else Color("969da5")
	var d = -back.normalized()
	var n = d.orthogonal()
	var shell = func(coords,c):
		polygon(coords.map(func(v): return hand+d*v[0]+n*v[1]),c)
	shell.call([[-12,-4],[-5,-5],[-2,-7],[5,-6],[8,-3],[8,4],[4,7],[-4,6],[-12,4]],INK)
	shell.call([[-11,-3],[-5,-4],[-6,4],[-11,3]],plate.darkened(0.4))
	shell.call([[-5,-3],[-1,-5],[4,-4],[5,4],[-2,5]],plate.darkened(0.25))
	shell.call([[-5,2],[-2,5],[3,4],[1,1]],shine)
	stroke(hand-d*9-n*3,hand-d*9+n*3,0,plate)
	for i in [-1,0,1]:
		var at = hand+d*(5-abs(i))+n*i*3.5
		bone(at-d,at+d,1,plate)
		stroke(at+n-d,at+n+d,0,shine)

# A machine over the whole forearm: a blunt block of a fist, a piston sleeve and copper coils.
func reactor(hand,elbow,front):
	var d = (hand-elbow).normalized() if hand.distance_to(elbow)>1 else Vector2.RIGHT
	var n = d.orthogonal()
	# Lit from above whichever way the arm points.
	if n.y<0: n = -n
	var shell = func(coords,c):
		polygon(coords.map(func(v): return hand+d*v[0]+n*v[1]),c)
	var plate = Color("5d6f80") if front else Color("414e5e")
	shell.call([[-17,-6],[-7,-7],[-4,-8],[6,-8],[10,-5],[10,5],[6,8],[-4,8],[-7,7],[-17,6]],INK)
	shell.call([[-16,-5],[-8,-6],[-8,6],[-16,5]],plate.darkened(0.3))
	shell.call([[-16,-5],[-8,-6],[-8,-2],[-16,-2]],plate.lightened(0.25))
	for i in 2: stroke(hand-d*(15-i*4)-n*4,hand-d*(15-i*4)+n*4,0,Color("c9824f") if front else Color("8a5a3c"))
	shell.call([[-4,-7],[6,-7],[9,-4],[9,4],[6,7],[-4,7]],plate)
	shell.call([[-4,-7],[3,-7],[4,-4],[-4,-3]],SILVER if front else Color("8593a0"))
	shell.call([[-4,4],[4,4],[4,7],[-4,7]],plate.darkened(0.35))
	# Four square knuckles and the thumb under them.
	for i in 4:
		var y = -6+i*3.6
		var far_ = [7,9,9,7][i]
		stroke(hand+d*4+n*(y+1.8),hand+d*far_+n*(y+1.8),0,INK)
		bone(hand+d*(far_-2)+n*y,hand+d*far_+n*y,0,SILVER if i<2 and front else Color("8593a0"))
	stroke(hand-d*2+n*4,hand+d*4+n*3,0,INK)
	stroke(hand-d*2+n*5,hand+d*4+n*4,0,plate.lightened(0.2))
	# The vent between sleeve and fist glows.
	stroke(hand-d*6-n*4,hand-d*6+n*4,0,Color("9ff4ff") if front else Color("3f8fa6"))

func attack_motion(w,go):
	super(w,go)
	pole = w.planted() if id=="staff" else 0

# The hands slide along the staff, so it never has to bend away from the ground.
func edge_of(p,hand):
	return Vector2.RIGHT.rotated(deg_to_rad(p[4])+spin) if id=="staff" else super(p,hand)

func staff(edge):
	var a = grip-edge*30
	var b = grip+edge*34
	var low = maxf(a.y,b.y)-(ORIGIN.y-2)
	if absf(edge.y)>0.1 and (low>0 or pole==1):
		var slide = edge*clampf(low/edge.y,-26,26)
		a -= slide
		b -= slide
		a.y = minf(a.y,ORIGIN.y-2)
		b.y = minf(b.y,ORIGIN.y-2)
	tip = b.round()
	if pole==2:
		a = ORIGIN+Vector2(1,-2)
		b = ORIGIN+Vector2(1,48)
	a = a.round()
	b = b.round()
	var d = (b-a).normalized()
	var n = d.orthogonal()
	if n.y>0: n = -n
	bone(a,b,1,Color("8a5a3c"))
	stroke((a+n).round(),(b+n).round(),0,Color("d9a56c"))
	for k in [0.42,0.5,0.58]: stroke((a.lerp(b,k)-n).round(),(a.lerp(b,k)+n).round(),0,Color("5a3a34"))
	for end in [[a,d],[b,-d]]:
		bone(end[0],(end[0]+end[1]*8).round(),1,Color("7b8593"))
		stroke((end[0]+n).round(),(end[0]+end[1]*8+n).round(),0,SILVER)
		stroke((end[0]+end[1]*11-n).round(),(end[0]+end[1]*11+n).round(),0,Color("fbb954"))

func sword(edge):
	match id:
		"staff": staff(edge)
		"knuckle":
			tip = (grip+(grip-joints[-1].j).normalized()*6).round()
			gauntlet(grip,joints[-1].j,true)
		"charge":
			tip = (grip+(grip-joints[-1].j).normalized()*7).round()
			reactor(grip,joints[-1].j,true)
		"sickle":
			# Handle, hooked blade, and the chain looped over the other hand.
			var n = Vector2(-edge.y,edge.x)
			tip = (grip+edge*17).round()
			bone(grip-edge*7,tip,1,Color("60666f"))
			var facet = func(coords,c):
				var pts = []
				for v in coords: pts.append(tip+edge*v[0]+n*v[1])
				polygon(pts,c)
			facet.call([[-4,-4],[4,-4],[10,4],[11,12],[7,20],[-3,26],[-27,27],[-6,20],[0,14],[1,8],[-4,3]],INK)
			facet.call([[-3,-3],[3,-3],[9,5],[9,12],[6,19],[-3,25],[-20,26],[-5,21],[1,15],[2,8],[-3,2]],Color("6b7480"))
			facet.call([[2,-2],[9,5],[9,12],[6,19],[3,20],[7,11],[6,5]],Color("b0bbc6"))
			facet.call([[0,3],[5,8],[4,15],[-3,22],[-21,26],[-5,21],[1,15],[2,8]],Color("f2f6fa"))
			facet.call([[-6,20],[-2,26],[-27,27]],INK)
			facet.call([[-5,21],[-3,25],[-21,26]],SILVER)
			stroke(tip+n*26-edge*3,tip+n*27-edge*27,0,INK)
			stroke(tip+n*20+edge*7,tip+n*26-edge*3,0,INK)
			stroke(tip+n*20-edge*6,tip+n*27-edge*27,0,INK)
			stroke(tip+n*24-edge*6,tip+n*26-edge*19,0,Color("dde3ec"))
			bone(grip+edge*9,tip,2,Color("545c68"))
			stroke(grip+edge*10-n*2,grip+edge*10+n*2,0,Color("c5ccd2"))
			disc(tip,3,INK)
			disc(tip,2,Color("929dab"))
			disc(tip-n,1,Color.WHITE)
			var from = grip-edge*7
			for i in 15:
				var t = i/14.0
				var q = from.lerp(off,t)+Vector2(0,11*sin(PI*t))
				q.y = minf(q.y,ORIGIN.y-3)
				stroke(q,q,1,INK)
				stroke(q,q,0,SILVER if i%2 else Color("969da5"))
			# The loose end is kept spinning; its own pull stretches the chain straight.
			var turn = Vector2.RIGHT.rotated(last_tick*TAU/26+orbit*PI)
			var lead = off+Vector2(turn.x*(15 if off.x<ORIGIN.x else 11),turn.y*14)*(1+orbit*0.85)
			lead.y = minf(lead.y,ORIGIN.y-4)
			for i in 7:
				var q = off.lerp(lead,i/6.0)
				stroke(q.round(),q.round(),1,INK)
			for i in 7:
				var q = off.lerp(lead,i/6.0)
				stroke(q.round(),q.round(),0,Color("969da5") if i%2 else SILVER)
			var side = turn.orthogonal()
			disc(lead,4,INK)
			polygon([lead-turn*4,lead+side*3,lead+turn*6,lead-side*3],INK)
			polygon([lead-turn*3,lead+side*3,lead+turn*4,lead-side*3],Color("626d79"))
			polygon([lead-turn*3,lead+side*3,lead+turn*4],Color("c7cdd4"))
		"great":
			var n = edge.orthogonal()
			var root = grip+edge*9
			tip = (grip+edge*length()).round()
			bone(grip-edge*15,root,1,Color("51545a"))
			for i in 5: stroke(grip-edge*(13-i*4)-n,grip-edge*(12-i*4)+n,0,Color("b9bdc4"))
			var bevel = func(w,offset,c):
				var a = root+edge*offset
				var b = tip-edge*offset
				polygon([a-n*(w-3),a+edge*3-n*w,b-edge*13-n*w,b,b-edge*13+n*w,a+edge*3+n*w,a+n*(w-3)],c)
			bevel.call(11,0,INK)
			bevel.call(9.5,1.5,Color("979ea6"))
			bevel.call(6.5,4,Color("353a42"))
			polygon([root+edge*4,root+edge*7+n*6,tip-edge*17+n*6,tip-edge*5],Color("474f5c"))
			polygon([root+edge*5-n*9,tip-edge*15-n*9,tip-edge*17-n*7,root+edge*7-n*7],Color("697484"))
			stroke(root+edge*5+n*9,tip-edge*15+n*9,0,Color("eef2f6"))
			stroke(tip-edge*15+n*9,tip-edge*3,0,Color("ccd5dd"))
			stroke(root+edge*9,tip-edge*18,0,Color("292e38"))
			for k in [16,38]:
				stroke(root+edge*k+n*7,root+edge*(k+3)+n*9,0,Color("757f8b"))
			bone(root-n*6,root+n*6,1,Color("828c99"))
			polygon([root-n*5,root+n*5,root+edge*10],INK)
			polygon([root-n*3,root+n*3,root+edge*7],Color("697484"))
			disc(root+edge*2,1,Color("dbe3ea"))
			var family = worn("weapon")
			if family: slab_mark(root,edge,n,family)
		"hammer":
			var n = edge.orthogonal()
			tip = (grip+edge*35).round()
			if not spin:
				tip.y = minf(tip.y,ORIGIN.y-roundi(17*absf(n.y)+9*absf(edge.y)))
			bone(grip-edge*11,tip,1,Color("60666f"))
			stroke(grip+edge*5,tip,0,SILVER)
			var face = func(coords,c): polygon(coords.map(func(v): return tip+n*v[0]+edge*v[1]),c)
			face.call([[-13,-9],[13,-9],[13,9],[-13,9]],INK)
			face.call([[-12,-7],[12,-7],[12,7],[-12,7]],Color("444b56"))
			face.call([[-11,-7],[11,-7],[8,-4],[-8,-4]],Color("7b8593"))
			for s in [-1,1]:
				face.call([[s*8,-8],[s*11,-11],[s*15,-11],[s*17,-8],[s*17,8],[s*15,11],[s*11,11],[s*8,8]],INK)
				face.call([[s*10,-7],[s*12,-9],[s*15,-9],[s*16,-7],[s*16,7],[s*14,9],[s*12,9],[s*10,7]],Color.WHITE if white_hot else Color("8994a0"))
				face.call([[s*10,-7],[s*12,-9],[s*13,-9],[s*12,9],[s*10,7]],Color("5d6774"))
				stroke(tip+n*s*15-edge*8,tip+n*s*15+edge*7,0,Color("e9eef3"))
				stroke(tip+n*s*11-edge*7,tip+n*s*13-edge*9,0,Color.WHITE)
				stroke(tip+n*s*6-edge*5,tip+n*s*6+edge*5,0,Color("303640"))
			disc(tip,4,INK)
			disc(tip,3,Color("84909c"))
			disc(tip,1.6,Color.WHITE if white_hot else Color("3d4551"))
			stroke(tip-edge*2,tip-edge*2+n,0,Color.WHITE)
			polygon([grip+edge*20-n*3,grip+edge*20+n*3,tip-edge*7+n*4,tip-edge*7-n*4],INK)
			polygon([grip+edge*21-n*2,grip+edge*21+n*2,tip-edge*8+n*3,tip-edge*8-n*3],Color("747f8d"))
			stroke(grip+edge*21-n*2,grip+edge*21+n*2,0,Color("d6dce3"))
			stroke(grip,grip,2,Color("969da5"))
		"dual":
			tip = grip+edge*length()
			var far = Vector2.RIGHT.rotated(0.77-(off.x-ORIGIN.x)*0.014) if walking else far_edge(far_shoulder,off)
			if off.y+far.y*length()>ORIGIN.y-2: far = Vector2(signf(far.x),0)
			dagger(off,far)
			dagger(grip,edge)
		"bow":
			var n = edge.orthogonal()
			var pull = grip-edge*6 if released else off if grip.distance_to(off)<39 else grip-edge*12
			for side in [-1,1]:
				var mid = grip+n*side*10+edge*3
				var joint = grip+n*side*15
				var bend = grip+n*side*22-edge*6
				var end = grip+n*side*27-edge*4
				stroke(end,pull,0,Color("60666f"))
				bone(grip,mid,1,Color("60666f"))
				bone(mid,joint,1,Color("60666f"))
				bone(joint,bend,1,Color("949eaa"))
				bone(bend,end,1,Color("969da5"))
				polygon([grip-edge,mid-edge*2,joint-edge,joint+edge*2,mid+edge*3,grip+edge],Color("555e6a"))
				stroke(joint+edge,bend+edge,0,Color("edf0f2"))
				stroke(grip+edge,mid+edge*2,0,Color("bcc2c8"))
				disc(mid,2,INK)
				disc(mid,1,Color("d8e0e7"))
			tip = grip+edge*9
			if released: return
			bone(pull,tip,0,SILVER)
			spike(tip,tip+edge*5,1.5,Color("aab6c4"))
			stroke(grip,grip,2,Color("969da5"))
