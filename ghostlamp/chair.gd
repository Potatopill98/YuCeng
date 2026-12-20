extends RefCounted
## The same bentwood cinema seat is used for the model, the optical test
## and the baked occlusion atlas. All positions below are relative to its foot.
const F:=preload("res://ghostlamp/focus.gd")
const LO:=1.44
const W:=5.93
const H:=5.28
const PINE:=Color("#985936")
const PAD:=Color("#a3312f")
const FE:=Color("#515e5a")
const TRIM:=Color("#b19052")
static func pieces()->Array:
	var parts:=[]
	for x in [-.232,.232]:
		for z in [-.202,.202]:
			parts.append([Vector3(x,.229,z),Vector3(.049,.458,.045),FE,.543,Vector3(.176*signf(z),.0,-.097*signf(x))])
			parts.append([Vector3(x*1.078,.036,z*1.157),Vector3(.058,.071,.051),TRIM,.548,Vector3.ZERO])
		parts.append([Vector3(x,.204,.0),Vector3(.035,.034,.432),PINE,.282,Vector3.ZERO])
		parts.append([Vector3(x,.731,-.206),Vector3(.048,.669,.06),PINE,.294,Vector3(-.076,.0,.0)])
		parts.append([Vector3(x,.55,.143),Vector3(.029,.219,.044),FE,.545,Vector3.ZERO])
		parts.append([Vector3(x,.659,-.004),Vector3(.07,.045,.448),PINE,.294,Vector3.ZERO])
	parts.append([Vector3(.0,.43,.0),Vector3(.567,.072,.50),PINE,.294,Vector3.ZERO])
	parts.append([Vector3(.0,.482,.013),Vector3(.485,.056,.431),PAD,.634,Vector3.ZERO])
	parts.append([Vector3(.0,.186,.216),Vector3(.461,.023,.023),FE,.535,Vector3.ZERO])
	for i in 4:parts.append([Vector3(.0,.735+i*.088,-.206-i*.007),Vector3(.447,.065,.039),PAD if i<3 else PINE,.618 if i<3 else .297,Vector3(-.076,.0,.0)])
	parts.append([Vector3(.0,1.063,-.231),Vector3(.546,.061,.065),PINE,.297,Vector3(-.076,.0,.0)])
	return parts

static func project(p:Vector3)->Vector2:
	var k:=(F.SHEET-F.HOUSE.z)/(p.z-F.HOUSE.z)
	return Vector2(lerpf(F.HOUSE.x,p.x,k)-LO,lerpf(F.HOUSE.y,p.y,k))/Vector2(W,H)

static func world(uv:Vector2)->Vector3:
	return Vector3(LO+W*uv.x,H*uv.y,F.SHEET)
