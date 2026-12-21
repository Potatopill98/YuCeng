extends RefCounted
## A guest only supplies a code or address. Never use their menu selection.
const Picker=preload("res://office/chapter_picker.gd")
const PORT=28448
const ROUND="LC7" # Chapter 5 now replicates exposures, not reservoir levels.
const AIRWELL="FW09"
const MIRROR="MS10"
const PREFIX="YC4/"
# Only locally registered adapters can be loaded from an invitation.
const ROOMS={
	AIRWELL: {number=9,scene=Picker.FLOODWORKS_DEV_SCENE,meta=Picker.FLOODWORKS_DEV_META},
	MIRROR: {number=10,scene=Picker.MIRROR_ROOM,meta=Picker.MIRROR_META}
}

static func for_host(index:int)->String:
	var number=Picker.Catalog.number_at(index)
	for tag in ROOMS:
		if ROOMS[tag].number==number:return tag
	return ROUND if Picker.host_route(index)==Picker.HostRoute.LEGACY_ROUND else ""

static func announce(api:SceneMultiplayer,id:int,tag:String):
	api.send_bytes((PREFIX+tag).to_ascii_buffer(),id,MultiplayerPeer.TRANSFER_MODE_RELIABLE,0)

static func announced(sender:int,data:PackedByteArray)->String:
	if sender!=1 or data.size()>20:return ""
	var line=data.get_string_from_ascii()
	if not line.begins_with(PREFIX):return ""
	var tag=line.substr(PREFIX.length())
	return tag if tag==ROUND or ROOMS.has(tag) else ""

static func connected(api:SceneMultiplayer,network:ENetMultiplayerPeer,id:int)->bool:
	if not network or not api.get_peers().has(id):return false
	var socket=network.get_peer(id)
	return socket!=null and socket.get_state()==ENetPacketPeer.STATE_CONNECTED

static func local_v4(ip:String)->bool:
	if ":" in ip or not ip.is_valid_ip_address():return false
	return ip.begins_with("10.") or ip.begins_with("192.168.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32))

# Refresh at room creation. Windows may enumerate VMware/WSL before Wi-Fi.
# Keep a second physical address visible when Ethernet and Wi-Fi are both up.
static func lan_addresses(interfaces:Array=IP.get_local_interfaces())->Array:
	var primary:=[]
	var other:=[]
	var virtual:=[]
	for adapter in interfaces:
		var label:String=(str(adapter.get("friendly",""))+" "+str(adapter.get("name",""))).to_lower()
		var bucket:=other
		if "wlan" in label or "wi-fi" in label or "wifi" in label or "无线" in label:bucket=primary
		for hint in ["vmware","vethernet","vbox","virtualbox","wsl","tun","docker","虚拟","vpn","zerotier","tailscale"]:
			if hint in label:bucket=virtual;break
		for ip in adapter.addresses:
			if local_v4(ip) and ip not in bucket:bucket.append(ip)
	var result:=[]
	for ip in primary+other:
		if ip not in result:result.append(ip)
	return virtual if result.is_empty() else result

static func invite_text(net,host:bool)->String:
	if not host:return ("公网"+net.path if net else "局域网")+"    /    已跟随房主"
	if net:
		if net.room.is_empty():return "房间号服务断开，当前队伍可继续" if net.ready else net.status
		return ("仅同网  " if net.limited_host else "房间号  ")+net.room+"    Ctrl+C 复制"
	var addresses:=lan_addresses()
	return "局域网  "+" / ".join(addresses.slice(0,2)) if not addresses.is_empty() else "未检测到局域网 IPv4 地址"

# Shared, non-interactive connection progress. Gameplay never waits for a start button.
static func connecting(parent:Node,layer:CanvasLayer,status:Label,back:Callable):
	parent.add_child(layer)
	var background=ColorRect.new()
	background.color=Color("181812")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(background)
	var center=CenterContainer.new()
	background.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper=PanelContainer.new()
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("e1d7b9")
	skin.border_color=Color("852d1d")
	skin.border_width_top=5
	skin.set_content_margin_all(30.)
	paper.add_theme_stylebox_override("panel",skin)
	center.add_child(paper)
	var box=VBoxContainer.new()
	box.custom_minimum_size.x=500
	box.add_theme_constant_override("separation",18)
	paper.add_child(box)
	var title=Label.new()
	title.text="岭川市总务处     /     联机值班"
	title.add_theme_color_override("font_color",Color("882b1a"))
	title.add_theme_font_size_override("font_size",25)
	box.add_child(title)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y=58
	status.add_theme_color_override("font_color",Color("392e23"))
	status.add_theme_font_size_override("font_size",20)
	status.text="正在同步房间…"
	box.add_child(status)
	var cancel=Button.new()
	cancel.text="Esc    返回主菜单"
	cancel.focus_mode=Control.FOCUS_NONE
	cancel.pressed.connect(back)
	box.add_child(cancel)
