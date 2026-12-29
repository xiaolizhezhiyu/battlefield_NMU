extends RefCounted
# Fixed-size game state. Positions use centimetres, speed uses 1/100 m/s.
const HEADER=60
const BOT=25
const PERSON=52
const COUNT=23
const BASE=HEADER+COUNT*BOT
static func encode(data:Dictionary)->PackedByteArray:
	var buffer=PackedByteArray()
	var players:Dictionary=data.guests
	var bots:Array=data.bots
	if players.size()>4 or bots.size()!=COUNT:return buffer
	buffer.resize(BASE+PERSON*players.size())
	buffer.encode_u8(0,players.size())
	buffer.encode_u8(1,int(data.over))
	buffer.encode_float(2,data.timer)
	buffer.encode_float(6,data.points[0])
	buffer.encode_float(10,data.points[1])
	for j in 5:
		buffer.encode_u8(14+j,data.control_side[j])
		buffer.encode_s16(19+2*j,roundi(data.claims[j]*30000.))
	buffer.encode_u8(29,int(data.get("started",false)))
	buffer.encode_u8(30,int(data.get("lake",true)))
	buffer.encode_u8(31,int(data.get("versus",false)))
	buffer.encode_u32(32,data.get("round_id",1))
	var cursor=36
	for guest in data.get("teams",{}):
		var seat=data.get("seats",{}).get(guest,1+(cursor-36)/5)
		if seat<1 or seat>3:return PackedByteArray()
		var offset=36+5*(seat-1)
		buffer.encode_u32(offset,guest)
		buffer.encode_u8(offset+4,data.teams[guest])
		cursor+=5
	for team in 2:
		var base=51+team*3
		buffer.encode_u8(base,data.get("orders",[2,2])[team])
		buffer.encode_u8(base+1,clampi(ceili(data.get("clocks",[0.,0.])[team]*10.),0,150))
		buffer.encode_u8(base+2,clampi(ceili(data.get("rallies",[0.,0.])[team]*10.),0,70))
	var i=HEADER
	for bot in bots:
		pose(buffer,i,bot[0],bot[1],bot[2])
		buffer.encode_u8(i+8,int(bot[3]))
		status_encode(buffer,i+9,bot[4])
		i+=BOT
	for id in players:
		var v=players[id]
		pose(buffer,i,v.p,v.yaw,v.speed)
		buffer.encode_u32(i+8,id)
		buffer.encode_u8(i+12,v.role)
		buffer.encode_u8(i+13,int(v.active))
		buffer.encode_u16(i+14,v.pulse&65535)
		buffer.encode_s8(i+16,v.order)
		var immersion=clampi(roundi(v.get("depth",0.)*64.),0,127)
		buffer.encode_u8(i+17,(immersion<<1)|int(v.get("bike",false)))
		buffer.encode_u8(i+18,v.get("team",0))
		buffer.encode_u16(i+19,v.get("accepted",0))
		buffer.encode_u8(i+21,v.get("saves",0))
		status_encode(buffer,i+22,v)
		buffer.encode_float(i+38,v.get("score",0.))
		buffer.encode_float(i+42,v.get("held",0.))
		buffer.encode_u16(i+46,v.get("caps",0))
		buffer.encode_u16(i+48,v.get("order_id",0)&65535)
		buffer.encode_u16(i+50,v.get("missions",0))
		i+=PERSON
	return buffer
static func status_encode(b,i,v):
	b.encode_u8(i,clampi(ceili(v.lock*20.),0,255))
	b.encode_u8(i+1,clampi(ceili(v.protect*20.),0,255))
	b.encode_u8(i+2,v.energy)
	b.encode_u8(i+3,clampi(ceili(v.regen*20.),0,255))
	b.encode_u16(i+4,v.cast_id)
	b.encode_u32(i+6,v.cast_target+1)
	b.encode_u8(i+10,v.kind)
	b.encode_u16(i+11,v.returns)
	b.encode_u16(i+13,v.outs)
	b.encode_u8(i+15,v.get("help_slot",0))
static func status_decode(b,i):
	return {"help_slot":int(b[i+15]),"lock":b[i]*.05,"protect":b[i+1]*.05,"energy":int(b[i+2]),"regen":b[i+3]*.05,"cast_id":b.decode_u16(i+4),"cast_target":b.decode_u32(i+6)-1,"kind":int(b[i+10]),"returns":b.decode_u16(i+11),"outs":b.decode_u16(i+13)}
static func pose(b:PackedByteArray,i:int,p:Vector2,a:float,v:float)->void:
	b.encode_s16(i,roundi(p.x*100.))
	b.encode_s16(i+2,roundi(p.y*100.))
	b.encode_s16(i+4,roundi(wrapf(a,-PI,PI)*10000.))
	b.encode_u16(i+6,roundi(v*100.))
static func decode(b:PackedByteArray)->Dictionary:
	if b.size()<BASE or b[0]>4 or b.size()!=BASE+PERSON*b[0]:return {}
	var data={"control_side":[],"claims":[],"points":[b.decode_float(6),b.decode_float(10)],"timer":b.decode_float(2),"over":bool(b[1]),"started":bool(b[29]),"lake":bool(b[30]),"bots":[],"guests":{}}
	data.versus=bool(b[31])
	data.round_id=b.decode_u32(32)
	data.teams={}
	data.seats={}
	for slot in 3:
		var at=36+slot*5
		var id=b.decode_u32(at)
		if id>1:
			data.teams[id]=int(b[at+4]&1)
			data.seats[id]=slot+1
	data.orders=[]
	data.clocks=[]
	data.rallies=[]
	for team in 2:
		var base=51+team*3
		data.orders.append(clampi(b[base],0,4))
		data.clocks.append(b[base+1]*.1)
		data.rallies.append(b[base+2]*.1)
	for j in 5:
		data.control_side.append(b[14+j])
		data.claims.append(b.decode_s16(19+j*2)/30000.)
	var i=HEADER
	for j in COUNT+b[0]:
		var p=Vector2(b.decode_s16(i),b.decode_s16(i+2))*.01
		var a=b.decode_s16(i+4)*.0001
		var v=b.decode_u16(i+6)*.01
		if j<COUNT:
			data.bots.append([p,a,v,bool(b[i+8]),status_decode(b,i+9)])
			i+=BOT
		else:
			data.guests[b.decode_u32(i+8)]={"p":p,"yaw":a,"speed":v,"role":int(b[i+12]),"active":bool(b[i+13]),"pulse":b.decode_u16(i+14),"order":b.decode_s8(i+16),"bike":bool(b[i+17]&1),"depth":(b[i+17]>>1)/64.,"team":int(b[i+18]&1),"accepted":b.decode_u16(i+19),"saves":int(b[i+21])}
			var player=data.guests[b.decode_u32(i+8)]
			player.merge(status_decode(b,i+22),true)
			player.score=b.decode_float(i+38)
			player.held=b.decode_float(i+42)
			player.caps=b.decode_u16(i+46)
			player.order_id=b.decode_u16(i+48)
			player.missions=b.decode_u16(i+50)
			i+=PERSON
	return data
