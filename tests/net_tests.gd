extends SceneTree
## Multiplayer over a real ENet connection on this computer: a host and a
## guest, each with its own MultiplayerAPI, in one process.
## Run: godot --headless --script res://tests/net_tests.gd

var _failures := 0


func _init() -> void:
	Sfx.music_enabled = false
	var host_root := Node.new()
	host_root.name = "HostSide"
	var guest_root := Node.new()
	guest_root.name = "GuestSide"
	root.add_child(host_root)
	root.add_child(guest_root)
	await process_frame
	set_multiplayer(SceneMultiplayer.new(), host_root.get_path())
	set_multiplayer(SceneMultiplayer.new(), guest_root.get_path())
	var host := Net.new()
	host.name = "Net"
	var guest := Net.new()
	guest.name = "Net"
	host_root.add_child(host)
	guest_root.add_child(guest)
	await process_frame
	var port := 24690
	_check(host.host("Ana", port) == OK and host.hosting and host.players.size() == 1, "host a game")
	_check(guest.join("Ben", "127.0.0.1", port) == OK, "join it")
	await _until(func() -> bool: return host.players.size() == 2 and guest.players.size() == 2, 300)
	_check(host.players.size() == 2 and guest.players.size() == 2, "both see two players (%d, %d)" % [host.players.size(), guest.players.size()])
	var guest_id := guest.me()
	_check(guest.players.get(1, {}).get("name", "") == "Ana" and host.players.get(guest_id, {}).get("name", "") == "Ben", "names arrive")
	# One driver: the host takes the karosa, the guest gets a seat instead.
	host.ask_drive(true)
	await _until(func() -> bool: return guest.driver_id == 1, 120)
	_check(host.driver_id == 1 and guest.driver_id == 1 and not guest.can_drive(), "the host drives; the guest can't take the wheel")
	guest.ask_seat(true)
	await _until(func() -> bool: return guest.my_seat() == 0, 120)
	_check(guest.my_seat() == 0 and host.seats.get(0, -1) == guest_id, "the guest sits beside the driver")
	guest.ask_seat(true)
	await _until(func() -> bool: return host.seats.size() == 1, 60)
	_check(host.seats.size() == 1, "one seat per player")
	# Money: separate, but you can give some.
	var host_shop := Workshop.new(SlotGrid.new(load("res://data/chassis/starter.tres")))
	host_shop.money = 300
	RunState.workshop = host_shop
	_check(host.give_money(guest_id, 120) and host_shop.money == 180, "the host gives PHP 120")
	await _frames(20)
	# Both sides share RunState in this test, so the guest's gift lands on the same workshop.
	_check(host_shop.money == 300, "...and it arrives (%d)" % host_shop.money)
	_check(not host.give_money(guest_id, 99999), "you can't give more than you have")
	# Bedtime: the day ends only when everyone is in bed.
	host.set_bed(true)
	await _frames(10)
	_check(not host.everyone_in_bed() and host.in_bed_count() == 1, "one in bed: the day goes on")
	guest.set_bed(true)
	await _until(func() -> bool: return host.in_bed_count() == 0, 120)
	_check(host.in_bed_count() == 0, "everyone in bed: the day ends and the beds reset")
	# A different version is turned away.
	var odd_root := Node.new()
	odd_root.name = "OddSide"
	root.add_child(odd_root)
	await process_frame
	set_multiplayer(SceneMultiplayer.new(), odd_root.get_path())
	var odd := Net.new()
	odd.name = "Net"
	odd_root.add_child(odd)
	await process_frame
	odd.join("Cara", "127.0.0.1", port)
	await _until(func() -> bool: return odd.multiplayer.multiplayer_peer != null and odd.multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 200)
	odd.hello.rpc_id(1, "Cara", "karosa-mp-0", {})
	await _until(func() -> bool: return not odd.active, 200)
	_check(not odd.active and odd.status.contains("version"), "a different game version can't join (%s)" % odd.status)
	# The guest leaves: the host frees their seat.
	guest.leave()
	await _until(func() -> bool: return host.players.size() == 1, 300)
	_check(host.players.size() == 1 and host.seats.is_empty(), "a player leaves: their seat is free again")
	host.leave()
	RunState.reset()
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _until(test: Callable, max_frames: int) -> void:
	for i in max_frames:
		if test.call():
			return
		await process_frame


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + label)
