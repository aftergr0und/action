extends RefCounted
# How the greatsword looks: wide, bright and late. "x" is fx.gd, "c" the scene, "s" the swing.

const GOLD = Color("ffd36b")
const PALE = Color("fff4d2")
const WHITE = Color("f6fbff")
const DEEP = Color("b9742e")
const STONE = Color("8a7f86")

static func paint(x,c,s,arc,line,first,live,ground,r,face,o,fade,out):
	match s.id:
		"g1":
			if first: x.spray(ground+Vector2(r*0.6*face,0),Vector2(face*0.5,-1),10,6,0.7,STONE,"chip",30)
		"g2":
			if first: x.spray(ground+Vector2(14*face,0),Vector2(face,-0.6),10,6,0.6,STONE,"chip",30)
		"backcut":
			arc.call(0,-32,r,38,0.5,-3.9,28,WHITE)
			arc.call(0,-32,r*0.86,46,0.6,-3.7,14,GOLD,0.15,0.12)
			line.call(r*0.9,-20,-r*0.7,-44,5,GOLD)
		"quick":
			line.call(-40,-18,r+18,-30,20,GOLD)
			line.call(-20,-32,r,-22,6,WHITE)
			if first: x.ring(o+Vector2(r*0.8*face,-27),34,WHITE,11)
		"rise":
			arc.call(0,-52,r,92,1.5,-3.5,32,GOLD)
			arc.call(0,-52,r*0.7,66,1.4,-3.2,12,WHITE,0.15)
			for i in 4: line.call(18+i*11,2,26+i*10,-70-i*15,6-i,PALE if i%2 else GOLD)
			if first: x.spray(ground+Vector2(26*face,0),Vector2(0.15*face,-1),16,9,0.35,STONE,"chip",36)
		"tap","slash1","slash2","slash3","apex","awake","cleave":
			var power = {"tap":0,"cleave":1,"slash1":1,"slash2":2,"slash3":3,"apex":4,"awake":5}[s.id]
			var high = 52+power*12
			# A slab of light: three blades thick, the white one last.
			arc.call(0,-34,r,high,-2.6,3.1,24+power*7,DEEP)
			arc.call(0,-34,r*0.95,high*0.94,-2.6,3.1,18+power*6,GOLD,0.05)
			arc.call(0,-34,r*0.84,high*0.82,-2.5,2.9,7+power*3,WHITE,0.12)
			var at = ground+Vector2(r*0.62*face,0)
			if first:
				x.slam(at,20+power*9,GOLD)
				x.marks[-1].c = GOLD
				x.flare(at-Vector2(0,20),40+power*16,GOLD,9)
				x.spray(at,Vector2(face*0.3,-1),8+power*6,7+power,0.9,GOLD,"spark",28)
				x.spray(at,Vector2.UP,4+power*4,8,0.7,STONE,"chip",40)
			if power>2:
				# The cut goes on after the blade has stopped.
				var long = (150 if power==3 else 220 if power==4 else 330)*(1-pow(out,3))
				x.cut(c,at-Vector2(30*face,2),at+Vector2(long*face,-3),(11+power*2)*(1-out),GOLD,fade)
				x.cut(c,at+Vector2(0,10),at+Vector2(26*face,-110-power*24),(7+power*2)*(1-out),PALE,fade)
				for i in power:
					var far = at+Vector2((24+i*30)*face,0)
					x.cut(c,far,far+Vector2((8+i*4)*face,-(76-i*9)),(9-i)*(1-out),GOLD if i%2 else PALE,fade)
				if first:
					for i in 3: x.ring(at-Vector2(0,24),50+i*34+power*8,[WHITE,GOLD,DEEP][i],14+i*5,1.0,6-i)
					for side in [-1,1]: x.spray(at,Vector2(side,-0.2),16,8,0.3,Color("d8cdb8"),"smoke",34)
			if power==5:
				for i in 5:
					var px = ground.x+(i*46-30)*face
					var h = 150*minf(1,0.5+s.age*0.14-i*0.05)
					if h>8: x.cut(c,Vector2(px,ground.y+4),Vector2(px+10*face,ground.y-h),9*(1-out),[WHITE,GOLD][i%2],fade)
		"rift":
			# The ground splits along a line that runs ahead of the sword.
			var run = r*minf(1,0.25+s.age*0.13)
			for i in 12:
				var d = 14+i*r/12.0
				if d>run: break
				var h = (26+absf(sin(i*2.7))*44)*(1-out)
				var foot = ground+Vector2(d*face,2)
				x.cut(c,foot,foot+Vector2((6+i%3*4)*face,-h),13-i%3*3,[GOLD,WHITE,DEEP][i%3],fade)
			x.cut(c,ground,ground+Vector2(run*face,0),14*(1-out),GOLD,fade)
			arc.call(0,-34,74,66,-2.6,3.1,34,GOLD)
			if live and s.age%2==0: x.spray(ground+Vector2(run*face,0),Vector2.UP,7,8,0.8,STONE,"chip",36)
		"whirl":
			for i in 3:
				x.sweep(c,o+Vector2(0,-30+i*9),Vector2(r+4-i*10,24-i*4),s.age*0.52*face+i*2.1,4.2*face,1,out,(26-i*6)*(1-out*0.6),[GOLD,WHITE,DEEP][i],fade,(i-1)*0.1)
			if live: x.spray(o+Vector2(cos(s.age*0.52)*r,-24),Vector2(0,-0.5),3,5,1.2,GOLD)
		"skyfall":
			for i in 5: line.call((i-2)*9,-190,(i-2)*5,0,[6,11,22,11,6][i],[DEEP,GOLD,WHITE,GOLD,DEEP][i])
			arc.call(0,-8,r*1.2,22,0.0,TAU*0.97,20,GOLD)
			if first:
				x.slam(ground,58,GOLD)
				x.marks[-1].c = GOLD
				x.flare(ground-Vector2(0,20),120,GOLD,12)
				x.spray(ground,Vector2.UP,30,10,1.1,STONE,"chip",46)
		"unleash":
			for n in 3:
				var k = s.age-n*s.active/3
				if k<0: continue
				var gone = clampf((k-4)/13.0,0,1)
				if gone>=1: continue
				var up = n==1
				x.sweep(c,o+Vector2(0,-38),Vector2((r+n*8)*face,80+n*14),1.2 if up else -2.6,-3.5 if up else 3.2,maxf(0.75,minf(1,(k+1)/4.0)),gone,(40+n*8)*(1-gone*0.5),[GOLD,WHITE,GOLD][n],1-gone)
				x.sweep(c,o+Vector2(0,-38),Vector2((r*0.8)*face,62),1.1 if up else -2.5,-3.3 if up else 3.0,1,gone,15*(1-gone),WHITE,1-gone)
				if k==0 and s.get("beat",-1)!=n:
					s.beat = n
					x.slam(ground+Vector2((46+n*16)*face,0),34+n*14,GOLD)
					x.marks[-1].c = GOLD
		_: return false
	return true

# The climax of a skill, over everything (see skill_fx.gd). "a" is skill_fx.gd itself.
static func climax(a,c,s,q,ground,alpha,k,u):
	var face = s.face
	match int(s.id)%4:
		0:
			for i in 13:
				var late = clampf((s.age+5-i*0.45)/3.0,0,1)
				var foot = ground+Vector2((i-3)*25*face,3)
				a.shard(c,foot,(46+absf(sin(i*2.3))*74)*late,9,(5+i%3*4)*face,DEEP.darkened(0.45),GOLD if i%2 else PALE,alpha)
			a.streak(c,ground-Vector2(140*face,0),ground+Vector2(420*face,0),24*(1-u*0.6),WHITE,alpha)
			for i in 5: a.streak(c,ground+Vector2(i*52*face,0),ground+Vector2((i*52+22)*face,-190+i*16),13*(1-u),GOLD if i%2 else WHITE,alpha)
		1:
			for i in 4: a.arc(c,q+Vector2(0,i*11-18),Vector2(150-i*17,46-i*7),s.age*0.3+1.3*k+i*1.45,5.2,k,u*0.65,32-i*7,[GOLD,WHITE,DEEP,PALE][i],alpha,(i-1.5)*0.12)
			a.star(c,q,12,20,130*k,15,GOLD,alpha,s.age*0.1)
		2:
			a.blade(c,ground+Vector2(0,6),236*k,13,GOLD,alpha)
			for i in 9:
				var x = (i-4)*27
				a.shard(c,ground+Vector2(x,3),(92-absi(i-4)*15)*clampf((s.age+4-absi(i-4))/3.0,0,1),9,x*0.16,DEEP.darkened(0.45),GOLD,alpha)
			for side in [-1,1]: a.streak(c,ground,ground+Vector2(side*230*k,0),16,WHITE,alpha)
		3:
			# Three true cuts left standing in the air at once.
			for i in 3:
				var dir = Vector2.RIGHT.rotated([-0.62,0.62,-1.5][i])*260
				a.streak(c,q-dir,q-dir+dir*2*clampf((s.age-i*2+2)/2.0,0,1),(30-i*4)*(1-u*0.6),[GOLD,WHITE,GOLD][i],alpha)
				a.streak(c,q-dir*0.8,q+dir*0.8,9*(1-u),WHITE,alpha*smoothstep(-1,2,s.age-i*2)*(1-smoothstep(4,12,s.age-i*2)))
			a.star(c,q,12,18,130*k,9,GOLD,alpha)
			for i in 10:
				var x = q.x-180+i*40
				a.streak(c,Vector2(x,ground.y),Vector2(x+6,ground.y-40-absf(sin(i*1.9))*90),8*(1-u),GOLD,alpha)
