extends "res://rig.gd"

var id: String
var white_hot := false
const JADE = Color("65efd9")
const LIME = Color("b5df75")
const AZURE = Color("8fb8ff")
const ROSE = Color("f59ac1")
const FIRE = Color("f48b39")

func _init(kind):
	super(false)
	id = kind

func support(edge,drink,_sheathed):
	if id in ["hammer","great"] and not drink:
		return grip+edge*8
	return off

func scabbard(h,_sheathed):
	match id:
		"bow":
			for i in 3:
				var nock = point(-15+i*3,h+17+i)
				bone(point(-4,h-2),nock,0,LIGHT)
				stroke(nock,nock+Vector2(-1,-4),1,LIME)
			bone(point(-4,h-3),point(-10,h+11),3,Color("694f62"))
			stroke(point(-12,h+10),point(-8,h+12),1,LIGHT)
		"dual":
			for i in 2:
				var end = point(-12,h-5-i*5)
				bone(point(0,h),end,1,Color("26324b"))
				stroke(end,end,1,JADE)
		"knuckle": gauntlet(off,joints[0].j,false)
		"hammer":
			bone(point(-4,h),point(-8,h-4),2,Color("694f62"))
			stroke(point(-8,h-4),point(-8,h-4),1,FIRE)

func dagger(hand,axis):
	var cross = axis.orthogonal()
	bone(hand-axis*4,hand+axis*17,1,Color("50596d"))
	spike(hand+axis*16,hand+axis*23,1.5,STEEL)
	stroke(hand+axis*4,hand+axis*21,0,JADE)
	stroke(hand+axis*5+cross,hand+axis*18+cross,0,STEEL)
	bone(hand+axis*3-cross*3,hand+axis*3+cross*3,0,LIGHT)
	stroke(hand,hand,1,Color("ab947a"))

# Iron glove over hand and forearm.
func gauntlet(hand,elbow,front):
	var back = (elbow-hand).limit_length(12)
	var plate = Color("7d8aa5") if front else Color("50596d")
	var shine = STEEL if front else Color("7d8aa5")
	tube(hand,hand+back,[3.5,3.0],INK,1)
	disc(hand,6.0,INK)
	tube(hand,hand+back,[3.5,3.0],plate.darkened(0.2))
	stroke(hand+back*0.5+Vector2(0,-2),hand+back+Vector2(0,-2),0,shine)
	disc(hand,5.0,plate)
	disc(hand+Vector2(0,-1.5),3.0,shine)
	var dir = -back.normalized()
	var side = dir.orthogonal()
	for i in 3:
		var at = hand+dir*4.5+side*(i-1)*3
		stroke(at,at,1,INK)
		stroke(at,at,0,Color.WHITE if front else STEEL)
	stroke(hand+back*0.45-side*3,hand+back*0.45+side*3,0,AZURE)

func sword(edge):
	match id:
		"knuckle":
			tip = (grip+(grip-joints[-1].j).normalized()*6).round()
			gauntlet(grip,joints[-1].j,true)
		"sickle":
			# Handle, hooked blade, and the chain looped over the other hand.
			var n = Vector2(-edge.y,edge.x)
			tip = (grip+edge*17).round()
			bone(grip-edge*7,tip,1,Color("8a5a52"))
			var at = tip
			for i in range(1,10):
				var t = i/9.0
				var next = tip+n*20*t+edge*(10*sin(t*PI*0.75)-19*t*t)
				tube(at,next,[3.7*(1-t)+0.4,3.4*(1-t)+0.2],INK,1)
				at = next
			at = tip
			for i in range(1,10):
				var t = i/9.0
				var next = tip+n*20*t+edge*(10*sin(t*PI*0.75)-19*t*t)
				tube(at,next,[3.7*(1-t)+0.4,3.4*(1-t)+0.4],STEEL)
				stroke(at+edge,next+edge,0,Color.WHITE)
				at = next
			stroke(tip,tip,2,ROSE)
			var from = grip-edge*7
			for i in 15:
				var t = i/14.0
				var q = from.lerp(off,t)+Vector2(0,11*sin(PI*t))
				q.y = minf(q.y,ORIGIN.y-3)
				stroke(q,q,1,INK)
				stroke(q,q,0,STEEL if i%2 else Color("8f9bb0"))
			# The loose end is kept spinning; its own pull stretches the chain straight.
			var turn = Vector2.RIGHT.rotated(last_tick*0.42)
			var lead = off+Vector2(turn.x*13,turn.y*6+2)
			lead.y = minf(lead.y,ORIGIN.y-4)
			for i in 7:
				var q = off.lerp(lead,i/6.0)
				stroke(q.round(),q.round(),1,INK)
			for i in 7:
				var q = off.lerp(lead,i/6.0)
				stroke(q.round(),q.round(),0,Color("8f9bb0") if i%2 else STEEL)
			spike(lead-turn*2,lead+turn*5,2.5,STEEL)
		"great":
			# As tall as its owner: a dark spine between two bright edges.
			var n = edge.orthogonal()
			tip = (grip+edge*57).round()
			if not spin: tip.y = minf(tip.y,ORIGIN.y-3)
			var axis = (tip-grip).normalized()
			n = axis.orthogonal()
			bone(grip-axis*11,grip+axis*5,1,Color("694f62"))
			stroke(grip-axis*12,grip-axis*12,2,LIGHT)
			var root = grip+axis*8
			var point_ = tip-axis*8
			for part in [[6,INK],[5,Color("9babb2")],[2,Color("50596d")]]:
				tube(root,point_,[part[0],part[0]*0.9],part[1])
				tube(point_,tip,[part[0]*0.9,0.5],part[1])
			stroke(root+n*4,point_+n*4,0,Color.WHITE)
			stroke(root-n*4,point_-n*4,0,STEEL)
			for i in 3: stroke(root.lerp(point_,0.25+i*0.25),root.lerp(point_,0.33+i*0.25),0,LIGHT)
			bone(root-n*9,root+n*9,2,Color("ab7a3c"))
			stroke(root-n*8,root+n*8,0,LIGHT)
		"hammer":
			var n = edge.orthogonal()
			tip = (grip+edge*35).round()
			if not spin:
				tip.y = minf(tip.y,ORIGIN.y-roundi(17*absf(n.y)+9*absf(edge.y)))
			bone(grip-edge*11,tip,1,Color("966c6c"))
			stroke(grip+edge*5,tip,0,LIGHT)
			# A block of iron wider than its owner's chest: bevelled faces, a hot seam, a spike on top.
			var head = func(along,side,c): polygon([tip-n*along-edge*(side-3),tip-n*(along-3)-edge*side,tip+n*(along-3)-edge*side,tip+n*along-edge*(side-3),tip+n*along+edge*(side-3),tip+n*(along-3)+edge*side,tip-n*(along-3)+edge*side,tip-n*along+edge*(side-3)],c)
			head.call(17.5,10.5,INK)
			spike(tip+edge*8,tip+edge*15,3.0,Color("758297"))
			head.call(16,9,Color("343c51"))
			polygon([tip-n*13-edge*9,tip+n*13-edge*9,tip+n*9-edge*4,tip-n*9-edge*4],Color("50596d"))
			for side in [-1,1]:
				var end = tip+n*side*14
				polygon([end-n*side*3-edge*9,end+n*side*2-edge*6,end+n*side*2+edge*6,end-n*side*3+edge*9],STEEL if white_hot else Color("758297"))
				stroke(end+n*side*2-edge*6,end+n*side*2+edge*6,0,STEEL)
				stroke(end-n*side*5-edge*7,end-n*side*5+edge*7,1,FIRE)
			polygon([tip-n*6,tip-edge*6,tip+n*6,tip+edge*6],Color("9e4539"))
			polygon([tip-n*3,tip-edge*3,tip+n*3,tip+edge*3],Color.WHITE if white_hot else LIGHT)
			stroke(grip,grip,2,Color("ab947a"))
		"dual":
			tip = grip+edge*21
			# With the arms spread for a spin the far blade turns over into a reverse grip.
			var apart_ = absf(off.x-grip.x)>30 and (off.x-ORIGIN.x)*(grip.x-ORIGIN.x)<0
			dagger(off,-edge if apart_ else Vector2(1,-0.55 if edge.y>=0 else 0.65).normalized().rotated(spin))
			dagger(grip,edge)
		"bow":
			var n = edge.orthogonal()
			var pull = off if grip.distance_to(off)<39 else grip-edge*12
			for side in [-1,1]:
				var mid = grip+n*side*14
				var end = grip+n*side*24-edge*9
				stroke(end,pull,0,Color("50596d"))
				bone(grip,mid,1,Color("966c6c"))
				bone(mid,end,1,LIGHT)
				stroke(mid+edge,end+edge,0,LIME)
				stroke(end,end,1,LIME)
			tip = grip+edge*9
			bone(pull,tip,0,STEEL)
			stroke(tip,tip+edge*3,1,LIME)
			stroke(grip,grip,2,Color("ab947a"))
