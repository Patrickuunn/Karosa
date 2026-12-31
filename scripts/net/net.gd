class_name Net
extends Node
## Multiplayer, first version: up to 4 players on the same Wi-Fi or a
## virtual LAN (Tailscale, ZeroTier) over ENet. One player hosts; the
## host's save is the shared world and the host's game settles anything
## two players could fight over (who drives, who sits where, when the day
## ends). Everyone keeps their own money and can give some to another.
## There is one karosa: one driver, three back seats and a front seat.
## The day ends when everyone is in bed.
##
## Not done yet (see the handoff): accounts and sign-in, internet room
## codes, co-op parade, shared shop stock across days, reconnecting.

const PORT := 24680
const MAX_PLAYERS := 4
## Players on different versions can't play together.
const VERSION := "karosa-mp-1"
## Seat 0 is beside the driver; 1 to 3 are the back seats.
const SEATS := [Vector3(0.55, 0.0, 0.15), Vector3(-0.55, 0.0, 1.25), Vector3(0.55, 0.0, 1.25), Vector3(0.0, 0.0, 1.55)]
const SEND_EVERY := 0.1

signal roster_changed
signal status_changed(text: String)
signal game_started

## The one Net node (under the scene root), or null in singleplayer.
static var instance: Net

var active := false
var hosting := false
var my_name := "Player"
var status := ""
## Peer id -> { name, outfit, pos, yaw, driving, seat, in_bed, scene }.
var players := {}
## Who drives the karosa (peer id, 0 = nobody).
var driver_id := 0
## Seat index -> peer id.
var seats := {}
## The free-roam world while playing (set by the world).
var world: Node
## The driver's last cart pose: { pos, yaw, speed, steer }.
var cart_pose := {}
var _send_in := 0.0
var _peer: ENetMultiplayerPeer


static func on() -> bool:
	return instance != null and instance.active


## Gets (or makes) the Net node under the scene root.
static func ensure(tree: SceneTree) -> Net:
	if instance == null or not is_instance_valid(instance):
		instance = Net.new()
		instance.name = "Net"
		tree.root.add_child.call_deferred(instance)
	return instance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func me() -> int:
	return multiplayer.get_unique_id() if active else 1


# --- Lobby ---

func host(player_name: String, port := PORT) -> Error:
	leave()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		_set_status("Couldn't host on port %d (is another game using it?)." % port)
		return err
	multiplayer.multiplayer_peer = _peer
	_connect_signals()
	active = true
	hosting = true
	my_name = _clean(player_name)
	players = {1: _new_player(my_name, Wardrobe.STARTER)}
	_set_status("Hosting on port %d. Friends join with your IP address." % port)
	roster_changed.emit()
	return OK


func join(player_name: String, address: String, port := PORT) -> Error:
	leave()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(address.strip_edges() if address.strip_edges() != "" else "127.0.0.1", port)
	if err != OK:
		_set_status("Couldn't reach %s." % address)
		return err
	multiplayer.multiplayer_peer = _peer
	_connect_signals()
	active = true
	hosting = false
	my_name = _clean(player_name)
	_set_status("Connecting to %s..." % address)
	return OK


func leave() -> void:
	if _peer:
		_peer.close()
	_peer = null
	if is_inside_tree():
		multiplayer.multiplayer_peer = null
	active = false
	hosting = false
	players.clear()
	seats.clear()
	driver_id = 0
	world = null


func _connect_signals() -> void:
	for pair: Array in [[multiplayer.peer_connected, _on_peer_connected], [multiplayer.peer_disconnected, _on_peer_left],
			[multiplayer.connected_to_server, _on_connected], [multiplayer.connection_failed, _on_failed], [multiplayer.server_disconnected, _on_host_left]]:
		var sig: Signal = pair[0]
		if not sig.is_connected(pair[1]):
			sig.connect(pair[1])


static func _clean(text: String) -> String:
	var t := text.strip_edges().substr(0, 16)
	return t if t != "" else "Player"


func _new_player(player_name: String, outfit: Dictionary) -> Dictionary:
	return {"name": player_name, "outfit": outfit, "pos": Vector3.ZERO, "yaw": 0.0, "driving": false, "seat": -1, "in_bed": false}


func _set_status(text: String) -> void:
	status = text
	status_changed.emit(text)


func _on_peer_connected(_id: int) -> void:
	pass


func _on_connected() -> void:
	_set_status("Connected. Waiting for the host to start.")
	hello.rpc_id(1, my_name, VERSION, Wardrobe.STARTER)


func _on_failed() -> void:
	_set_status("Couldn't connect. Check the address and that the host is waiting.")
	leave()


func _on_host_left() -> void:
	_set_status("The host left the game.")
	var was_playing := world != null
	leave()
	if was_playing and is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu/main_menu.tscn")


func _on_peer_left(id: int) -> void:
	players.erase(id)
	if hosting:
		if driver_id == id:
			driver_id = 0
		for seat: int in seats.keys():
			if seats[seat] == id:
				seats.erase(seat)
		_share_roster.call_deferred()
	if world and world.has_method("net_player_left"):
		world.net_player_left(id)
	roster_changed.emit()


## A new player says hello. The host checks the version and room.
@rpc("any_peer", "reliable")
func hello(player_name: String, version: String, outfit: Dictionary) -> void:
	if not hosting:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != VERSION:
		refused.rpc_id(id, "Different game version (yours %s, host %s). Update both to the same version." % [version, VERSION])
		return
	if players.size() >= MAX_PLAYERS:
		refused.rpc_id(id, "The game is full (%d players)." % MAX_PLAYERS)
		return
	players[id] = _new_player(_clean(player_name), outfit)
	_share_roster()
	roster_changed.emit()
	# Joining a game that's already going: send the world straight away.
	if world:
		start_world.rpc_id(id, _world_data())


@rpc("authority", "reliable")
func refused(reason: String) -> void:
	_set_status(reason)
	leave()


func _share_roster() -> void:
	if not active or multiplayer.multiplayer_peer == null:
		return
	# One by one, so a player who is just leaving is skipped.
	var data := _roster_data()
	for id in multiplayer.get_peers():
		if players.has(id):
			roster.rpc_id(id, data, driver_id, seats)


func _roster_data() -> Dictionary:
	var out := {}
	for id: int in players:
		out[id] = {"name": players[id].name, "outfit": players[id].outfit, "seat": players[id].seat, "in_bed": players[id].in_bed}
	return out


@rpc("authority", "reliable")
func roster(data: Dictionary, driver: int, seat_map: Dictionary) -> void:
	for id: int in data:
		if not players.has(id):
			players[id] = _new_player(data[id].name, data[id].outfit)
		players[id].name = data[id].name
		players[id].outfit = data[id].outfit
		players[id].seat = data[id].seat
		players[id].in_bed = data[id].in_bed
	for id: int in players.keys():
		if not data.has(id):
			players.erase(id)
	driver_id = driver
	seats = seat_map
	roster_changed.emit()


# --- Starting the shared game ---

## The host starts: everyone loads the host's save into free roam.
func start_game() -> void:
	if not hosting:
		return
	start_world.rpc(_world_data())
	_load_world(_world_data())


func _world_data() -> Dictionary:
	var shop: Workshop = RunState.workshop
	return {"shop": shop.to_dict() if shop else {}, "map": Maps.current}


@rpc("authority", "reliable")
func start_world(data: Dictionary) -> void:
	_load_world(data)


func _load_world(data: Dictionary) -> void:
	var shop_data: Dictionary = data.get("shop", {})
	if not hosting:
		# Guests play on a copy: their own money starts at the starting amount.
		var shop := Workshop.from_dict(shop_data, load("res://data/chassis/starter.tres"))
		shop.money = Workshop.START_MONEY
		shop.tutorial_pending = false
		shop.fresh_start = false
		RunState.workshop = shop
		RunState.grid = shop.grid
		RunState.world_state = {}
	Maps.use(str(data.get("map", "karosa")))
	game_started.emit()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/world/world.tscn")


# --- Playing: players, the karosa, money and the day ---

## Called by the world every physics frame.
func tick(delta: float, pos: Vector3, yaw: float, driving: bool) -> void:
	if not active:
		return
	_send_in -= delta
	if _send_in > 0.0:
		return
	_send_in = SEND_EVERY
	pose.rpc(pos, yaw, driving, my_seat())
	if driving and driver_id == me() and world:
		var cart: Node3D = world.get("cart")
		send_cart_pose.rpc(cart.global_position, cart.rotation.y, float(world.get("_cart_speed")), float(world.get("_steer")))


@rpc("any_peer", "unreliable_ordered")
func pose(pos: Vector3, yaw: float, driving: bool, seat: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	players[id].pos = pos
	players[id].yaw = yaw
	players[id].driving = driving
	players[id].seat = seat


@rpc("any_peer", "unreliable_ordered")
func send_cart_pose(pos: Vector3, yaw: float, speed: float, steer: float) -> void:
	if multiplayer.get_remote_sender_id() != driver_id:
		return
	cart_pose = {"pos": pos, "yaw": yaw, "speed": speed, "steer": steer, "time": Time.get_ticks_msec()}


func my_seat() -> int:
	for seat: int in seats:
		if seats[seat] == me():
			return seat
	return -1


## True if this player may drive now (nobody else is).
func can_drive() -> bool:
	return not active or driver_id == 0 or driver_id == me()


func ask_drive(wanted: bool) -> void:
	if not active:
		return
	if hosting:
		_drive_request(me(), wanted)
	else:
		drive_request.rpc_id(1, wanted)


@rpc("any_peer", "reliable")
func drive_request(wanted: bool) -> void:
	if hosting:
		_drive_request(multiplayer.get_remote_sender_id(), wanted)


func _drive_request(id: int, wanted: bool) -> void:
	if wanted and (driver_id == 0 or driver_id == id):
		driver_id = id
		_free_seat_of(id)
	elif not wanted and driver_id == id:
		driver_id = 0
	_share_roster()
	roster_changed.emit()


## Sit in the karosa: the front seat first, then the back seats.
func ask_seat(wanted: bool) -> void:
	if not active:
		return
	if hosting:
		_seat_request(me(), wanted)
	else:
		seat_request.rpc_id(1, wanted)


@rpc("any_peer", "reliable")
func seat_request(wanted: bool) -> void:
	if hosting:
		_seat_request(multiplayer.get_remote_sender_id(), wanted)


func _seat_request(id: int, wanted: bool) -> void:
	_free_seat_of(id)
	if wanted and id != driver_id:
		for seat in SEATS.size():
			if not seats.has(seat):
				seats[seat] = id
				break
	_share_roster()
	roster_changed.emit()


func _free_seat_of(id: int) -> void:
	for seat: int in seats.keys():
		if seats[seat] == id:
			seats.erase(seat)


## Anyone changed the karosa: everyone gets its new build.
func send_cart(shop: Workshop) -> void:
	if active:
		cart_state.rpc(cart_dict(shop))


static func cart_dict(shop: Workshop) -> Dictionary:
	var full := shop.to_dict()
	var out := {}
	for key: String in ["placed", "wheels_on", "wheel_level", "rims", "horn", "covered", "chassis_level", "width_level", "condition", "tires",
			"punctured", "steering", "motor", "motor_broken", "solar_broken", "sealed", "gear", "brake", "windshield", "headlight", "taillight",
			"cart_battery", "bent_axle", "karosa_name", "team_name", "licensed", "plate", "float_chassis"]:
		out[key] = full.get(key)
	return out


## Puts a shared karosa build onto a local workshop.
static func apply_cart(shop: Workshop, data: Dictionary) -> void:
	var merged := shop.to_dict()
	for key: String in data:
		merged[key] = data[key]
	var copy := Workshop.from_dict(merged, shop.grid.chassis)
	for slot in shop.grid.chassis.slots:
		shop.grid.remove(slot.id)
	for slot in copy.grid.chassis.slots:
		var placed := copy.grid.placement(slot.id)
		if not placed.is_empty():
			shop.grid.place(slot.id, placed.scrap, placed.state, placed.tint)
	for key: String in data:
		if key != "placed" and key in shop:
			shop.set(key, copy.get(key))


@rpc("any_peer", "reliable")
func cart_state(data: Dictionary) -> void:
	if world and world.has_method("net_cart_changed"):
		world.net_cart_changed(data)


## Give some of your money to another player.
func give_money(to: int, amount: int) -> bool:
	var shop: Workshop = RunState.workshop
	if not active or shop == null or amount <= 0 or shop.money < amount or not players.has(to) or to == me():
		return false
	shop.money -= amount
	receive_money.rpc_id(to, amount, my_name)
	return true


@rpc("any_peer", "reliable")
func receive_money(amount: int, from_name: String) -> void:
	var shop: Workshop = RunState.workshop
	if shop == null or amount <= 0:
		return
	shop.money += amount
	if world and world.has_method("net_message"):
		world.net_message("%s gave you PHP %d!" % [from_name, amount])


## In bed or up again. The host ends the day when everyone is in bed.
func set_bed(wanted: bool) -> void:
	if not active:
		return
	if hosting:
		_bed(me(), wanted)
	else:
		bed.rpc_id(1, wanted)


@rpc("any_peer", "reliable")
func bed(wanted: bool) -> void:
	if hosting:
		_bed(multiplayer.get_remote_sender_id(), wanted)


func _bed(id: int, wanted: bool) -> void:
	if not players.has(id):
		return
	players[id].in_bed = wanted
	_share_roster()
	roster_changed.emit()
	if everyone_in_bed():
		for p: int in players:
			players[p].in_bed = false
		sleep_now.rpc()
		_sleep_here()


func everyone_in_bed() -> bool:
	return not players.is_empty() and players.values().all(func(p: Dictionary) -> bool: return p.in_bed)


func in_bed_count() -> int:
	return players.values().filter(func(p: Dictionary) -> bool: return p.in_bed).size()


@rpc("authority", "reliable")
func sleep_now() -> void:
	_sleep_here()


func _sleep_here() -> void:
	if world and world.has_method("go_to_sleep"):
		world.go_to_sleep()


## The host's clock is everyone's clock.
func share_clock(hour: float, day: int) -> void:
	if hosting:
		clock.rpc(hour, day)


@rpc("authority", "unreliable_ordered")
func clock(hour: float, day: int) -> void:
	var shop: Workshop = RunState.workshop
	if shop and shop.day == day:
		shop.hour = hour


## A pickup was taken: remove it everywhere.
func send_taken(id: String, pos: Vector3, daily: int) -> void:
	if active:
		taken.rpc(id, pos, daily)


@rpc("any_peer", "reliable")
func taken(id: String, pos: Vector3, daily: int) -> void:
	if world and world.has_method("net_taken"):
		world.net_taken(id, pos, daily)


static func send_outfit(outfit: Dictionary) -> void:
	if on():
		instance.outfit_changed.rpc(outfit)
		instance.players[instance.me()].outfit = outfit


@rpc("any_peer", "reliable")
func outfit_changed(outfit: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		players[id].outfit = outfit
		if world and world.has_method("net_outfit"):
			world.net_outfit(id)


# --- Karosa racing together ---

## The host starts a race for everyone with the same seed.
func start_race(seed_value: int, laps: int, map_id := "karosa", rivals := 3) -> void:
	if hosting:
		race_go.rpc(seed_value, laps, map_id, rivals)


@rpc("authority", "reliable")
func race_go(seed_value: int, laps: int, map_id := "karosa", rivals := 3) -> void:
	RaceRun.pending = {"seed": seed_value, "laps": laps, "map": map_id, "rivals": rivals}
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/race/race_run.tscn")


## Each racer shares where they are on the track.
@rpc("any_peer", "unreliable_ordered")
func racer(s: float, x: float, lap: int, speed: float, done: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id):
		players[id].race = {"s": s, "x": x, "lap": lap, "speed": speed, "done": done}
