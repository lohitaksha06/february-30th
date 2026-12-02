extends Node
## Headless smoke test for the prologue's new player-driven flow.
## Run: godot --headless res://tests/test_prologue.tscn
##
## State numbers come from prologue.gd's enum:
##   0 SELECT, 1 LYING, 2 SITUP, 3 FREE, 4 RETURN, 5 KNOCK,
##   6 DOOR_OPEN, 7 TALK, 8 MOM, 9 FALL, 10 TITLE

var _fails := 0


func _check(name: String, ok: bool) -> void:
	if ok:
		print("CHECK ", name, ": PASS")
	else:
		_fails += 1
		print("CHECK ", name, ": FAIL")


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


## Feed a real E key event. Input.action_press() sets is_action_pressed but
## not is_action_just_pressed, so it cannot exercise the push guard.
func _key(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	ev.keycode = KEY_E
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _ready() -> void:
	var pro: Node3D = load("res://scenes/prologue.tscn").instantiate() as Node3D
	get_tree().root.add_child.call_deferred(pro)
	await get_tree().process_frame
	await get_tree().process_frame

	_check("scene_loaded", pro != null)
	_check("starts_in_select", int(pro.get("state")) == 0)
	_check("clock_starts_1159", Clock.hour == 11 and Clock.minute == 59)
	_check("mouse_visible_for_select", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)

	# Pick. The wake is deliberately slow: the prompt must not appear at once.
	pro.call("_on_pick", "girl")
	await _wait(0.3)
	_check("lying_after_pick", int(pro.get("state")) == 1)
	_check("physics_held_in_bed", not (pro.get("player") as CharacterBody3D).is_physics_processing())
	_check("wake_not_ready_immediately", not bool(pro.get("_wake_ready")))
	var cam: Camera3D = (pro.get("player") as Node).get_node("Head/Camera3D") as Camera3D
	_check("lying_eye_near_mattress", cam.global_position.y < 1.25)
	_check("wardrobe_door_found", pro.get("_door") != null)

	await _wait(9.0)
	_check("wake_ready_after_intro", bool(pro.get("_wake_ready")))

	pro.call("_sit_up")
	await _wait(3.4)
	_check("free_after_situp", int(pro.get("state")) == 3)
	_check("physics_back_on", (pro.get("player") as CharacterBody3D).is_physics_processing())
	_check("can_move_after_situp", bool((pro.get("player") as CharacterBody3D).get("can_move")))
	_check("clock_label_1159", (pro.get("clock3d") as Label3D).text == "11:59")

	# Walk test: from the sit-up spot, dead centre of the bedroom door, the
	# player must be able to cross into the hall without clipping the jamb.
	var player: CharacterBody3D = pro.get("player")
	player.teleport(2.30, 0.1, 2.20, -PI * 0.5)
	await _wait(0.3)
	Input.action_press("move_forward")
	await _wait(1.6)
	Input.action_release("move_forward")
	await _wait(0.2)
	_check("walked_through_bedroom_door", player.global_position.x > 4.9)
	_check("walking_on_floor", player.is_on_floor())

	# The other two doorways must be just as walkable.
	player.teleport(5.60, 0.1, 2.80, -PI * 0.5)
	await _wait(0.2)
	Input.action_press("move_forward")
	await _wait(1.2)
	Input.action_release("move_forward")
	await _wait(0.2)
	_check("walked_into_living_room", player.global_position.x > 6.5)

	player.teleport(10.60, 0.1, 4.70, PI)
	await _wait(0.2)
	Input.action_press("move_forward")
	await _wait(1.2)
	Input.action_release("move_forward")
	await _wait(0.2)
	_check("walked_into_kitchen", player.global_position.z > 5.5)

	# Clock.
	player.teleport(2.30, 0.1, 2.20, -PI * 0.5)
	await _wait(0.2)
	pro.call("_check_clock")
	await _wait(9.5)
	_check("clock_done", bool(pro.get("_clock_done")))
	_check("still_1159", Clock.hour == 11 and Clock.minute == 59)

	# Cake.
	player.teleport(8.20, 0.1, 2.90, 0.0)
	await _wait(0.3)
	pro.call("_see_cake")
	await _wait(9.8)
	_check("cake_seen", bool(pro.get("_seen_cake")))
	_check("still_free", int(pro.get("state")) == 3)

	# Returning to the bedroom starts midnight.
	player.teleport(3.00, 0.1, 2.20, -PI * 0.5)
	await _wait(1.5)
	_check("midnight_started", bool(pro.get("_midnight_done")))
	_check("return_state", int(pro.get("state")) == 4)
	_check("clock_is_1200", Clock.hour == 12 and Clock.minute == 0)

	# The midnight set piece takes ~15 s and must end with the wardrobe prompt.
	await _wait(17.0)
	_check("knock_state", int(pro.get("state")) == 5)
	_check("knock_ready", bool(pro.get("_knock_ready")))
	_check("wardrobe_dread_on", bool((pro.get("_house") as Node).get("_dread")))

	# Wren is in front of the wardrobe, not inside its solid mesh.
	var wren: Node3D = pro.get("wren") as Node3D
	_check("wren_in_front_of_wardrobe", wren.global_position.z > 1.7 and wren.global_position.z < 2.4)

	# ESC settings.
	var pause: Node = pro.get("_pause")
	pause.call("open")
	await get_tree().process_frame
	_check("pause_opens", get_tree().paused)
	_check("pause_visible", (pause as CanvasItem).visible)
	pause.call("close")
	await get_tree().process_frame
	_check("pause_closes", not get_tree().paused)
	_check("pause_hidden", not (pause as CanvasItem).visible)

	# Opening the wardrobe: slow swing, empty beat, reveal, dialogue.
	pro.call("_open_wardrobe")
	await _wait(3.4)
	_check("talk_state", int(pro.get("state")) == 7)
	_check("wren_visible", (pro.get("wren") as Node3D).visible)

	var dlg: Node = pro.get("_dlg")
	dlg.call("close")
	pro.call("_show_title")
	await _wait(0.3)
	_check("title_state", int(pro.get("state")) == 10)
	_check("title_act1", (pro.get("_title_sub") as Label).text.contains("ACT I"))
	_check("title_continue_prompt", (pro.get("_title_prompt") as Label).text.contains("ENTER"))

	# The E that ends the conversation must not also push Wren in. Close the
	# dialogue box first: in the real flow _start_mom only runs after it ends.
	var dlg_end: Node = pro.get("_dlg")
	dlg_end.call("close")
	await _wait(0.1)
	pro.call("_start_mom")
	await _wait(0.1)
	_key(true)
	await _wait(0.2)
	_key(false)
	_check("push_guard_blocks_same_press", not GameState.pushed)
	await _wait(1.4)
	_key(true)
	await _wait(0.2)
	_key(false)
	_check("push_after_guard", GameState.pushed)

	if _fails == 0:
		print("SMOKE PASS (0 fails)")
	else:
		print("SMOKE FAIL (%d fails)" % _fails)
	get_tree().quit()
