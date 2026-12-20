extends "res://rig.gd"

const M = preload("res://data/mobs.json").data
var kind

func _init(type):
	super(true)
	kind = type

func bake(p,t,angle,drink,short_blade,sheathed=false,reach=0):
	bare = kind in [1,7,8]
	super(p,t,angle,drink,short_blade,sheathed,reach)

func paint(c,pos,face,tint,_outline=false):
	var g = c.f.boss
	var scale = M.size[kind]
	var color = Color(M.colors[kind]).darkened(0.22)*tint
	if pos in g.decoys: color = color.darkened(0.36)
	var light = color.lightened(0.52)
	var shadow = color.darkened(0.47)
	var t = c.f.time
	var wind = 1.0-float(g.warn)/g.duration if g.warn else 0.0
	var thrust = 12 if g.active else -6*wind
	var spin = t*0.35 if kind==12 and g.active else (PI if kind==12 and g.stun else 0.0)
	if g.hp<=0:
		if c.transition<=0: return
		var age = preload("res://run.gd").C.death-c.transition
		for i in 16:
			var offset = Vector2.RIGHT.rotated(i*2.4+kind)*(i%4+1)*age*0.55
			match kind/5:
				0: offset.y += age*age*0.05
				1: offset = offset.rotated(age*0.14)-Vector2(0,age*2)
				2: offset.x += face*age*sin(i*1.8)
			c.draw_rect(Rect2(pos+offset-Vector2(0,g.cfg.height/2-age*age*0.08),Vector2.ONE*(4-age/6)),light if i%3==0 else color)
		return
	c.draw_set_transform(pos.round()-Vector2(0,19 if spin else 0),spin,Vector2(face,1)*scale)
	if kind<5 or kind in [7,8]:
		c.draw_texture(texture,-ORIGIN,color.lightened(0.22))
		if kind in [7,8]:
			for i in 12: c.tile(-4-i*2,-94+i*2,6+i*3,3,shadow if i<10 else color)
			c.tile(-29,-72,54,4,light)
			c.draw_line(Vector2(14,-18),Vector2(31+thrust,-62),shadow,4)
			c.draw_circle(Vector2(31+thrust,-62),6,light)
			if kind==8: c.tile(-12,-81,16,4,Color("f1c485"))
		elif kind==2 and not g.broken:
			c.tile(9,-58,22,47,c.INK)
			c.tile(11,-56,18,43,color)
			c.tile(18,-54,4,38,light)
		elif kind==1:
			c.tile(4,-41,39,6,shadow)
			c.tile(30,-52,4,26,light)
			c.draw_polyline(PackedVector2Array([Vector2(32,-52),Vector2(7,-38),Vector2(32,-26)]),light,2)
			c.tile(13,-39,34,2,Color("f1c485"))
		else:
			c.tile(-13,-76,17,5,light)
			for i in kind+1: c.tile(-10+i*4,-81-i,3,7+i,color)
	else:
		var y = -32+roundi(wind*6)
		if kind in [10,13]:
			var tail = Vector2(-54,y-14+7*sin(t*0.2))
			for width in [14,10]:
				c.draw_polyline(PackedVector2Array([Vector2(-18,y),Vector2(-40,y+4),tail]),c.INK if width==14 else shadow,width)
			c.tile(tail.x-4,tail.y-4,9,7,light)
		if kind==11:
			for side in [-1,1]:
				for i in 8:
					var high = y-24+i*3+roundi(sin(t*0.23)*i*3)
					c.tile(side*(12+i*5),high,7,24-i,c.INK)
					c.tile(side*(12+i*5)+1,high+2,5,17-i,light)
		if kind==14:
			for i in 6:
				var theta = t*0.09+i*PI/3
				var star = Vector2(cos(theta)*38,y+sin(theta)*36)
				c.tile(star.x,star.y,6,6,light)
		if kind in [5,14]: y -= 8
		for side in [-1,1]:
			for i in 4 if kind==9 else 2:
				var stride = roundi(sin(t*0.16+i*PI)*6)
				var joint = Vector2(side*(19+i*6),y-4+i*3)
				var foot = Vector2(side*(29+i*7)+stride,-2)
				if kind in [5,11,14]:
					foot = Vector2(side*(36+i*10),y+sin(t*0.22)*20-i*9)
				for w in [9,5]:
					c.draw_polyline(PackedVector2Array([Vector2(0,y+9),joint,foot]),c.INK if w==9 else color,w)
		for i in 10:
			var r = (36 if kind in [10,12,13] else 25)-abs(i-5)*3
			c.tile(-r-2,y-21+i*4,r*2+4,7,c.INK)
		for i in 10:
			var r = (36 if kind in [10,12,13] else 25)-abs(i-5)*3
			c.tile(2-r,y-20+i*4,r*2-4,4,light if i==0 else (color if i<5 else shadow))
		var x = 0 if kind in [5,9,14] else 19+thrust
		c.tile(x-10,y-13,26,21,c.INK)
		c.tile(x-8,y-11,22,17,color)
		c.tile(x+4,y-7,9,4,Color("fff2b8"))
		if kind in [10,13]:
			for i in 9:
				c.tile(x-15,y-29+i*2,i+3,3,c.INK)
				c.tile(x-13,y-27+i*2,i,3,light)
				c.tile(x-22-i,y-17+i*4,12,3,light if kind==13 else color)
			c.tile(x+10,y,18,9,c.INK)
			c.tile(x+10,y,14,5,light)
			c.tile(x+14,y+5,3,4,Color.WHITE)
		elif kind==11: c.tile(x+13,y,11,6,Color("d9ac70"))
		elif kind==6: c.tile(x-3,y-18,13,9,light)
		elif kind==12:
			for i in 3:
				c.tile(-26+i*14,y-13,12,18,shadow)
				c.tile(-26+i*14,y-14,12,5,light)
			c.tile(-32,y+5,59,5,light)
		else:
			if kind==5:
				c.tile(-17,y-25,34,6,c.INK)
				c.tile(-17,y+17,34,6,c.INK)
				c.tile(-2,y+22,5,13,light)
			c.tile(-5,y-10,10,19,light)
			c.tile(-2,y-7,4,12,Color("fff1cb"))
	c.draw_set_transform(Vector2.ZERO)
