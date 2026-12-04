extends StoryRoom
## The Hall patrol and its connection to the Machine Room.

const MACHINE_SCENE := "res://scenes/machine_room.tscn"
const UPPER_SCENE := "res://scenes/upper_stacks.tscn"
const AMBIENCE: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-library.wav")
const DRIP_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/water-drop.wav")
const WARNING_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/stop-switch.wav")
const DOOR_LATCH_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/gate-latch.wav")
const KEY_WOOD_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/duty-key-wood.wav")
const KEY_BRASS_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/duty-key-brass.wav")
const CLICK_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/lever-click.wav")
const WINDOW_RATTLE_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/step-wood.wav")
const ClockRecords := preload("res://scripts/prologue_notebook_records.gd")
const CLOCK_TICK_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/clock-tick.wav")
const PAGE_TURN_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/page-turn.wav")
const WIND_SOUND: AudioStream = preload("res://prologue-asset-pack-v1/audio/amb-road.wav")
const WIND_DB := -23.0
# From the centre of the case to Kath’s feet when her hand meets its side.
const CLOCK_REACH_OFFSET := 117.0
## After a hands-on task and Kath's line, an idle close-up eases back by itself.
const AUTORETURN_SECONDS := 10.0
const ICON_ANCHORS := {
	&"door": Vector2(92, 426),
	&"window": Vector2(602, 451),
	&"clock": Vector2(969, 387),
	&"notice": Vector2(269, 441),
	&"keys": Vector2(1370, 473),
	&"upper-stacks": Vector2(1530, 483),
}
const SHELF_ICON_ANCHOR := Vector2(1178, 409)
const CLOSEUPS := "res://prologue-asset-pack-v1/hall-closeups-v2/"

const INSPECTIONS := {
	&"archive-door": {"title": "Doors and windows", "body": ClockRecords.OPENINGS_NOTE},
	&"clock-housing": {"title": "Hall clock", "body": ClockRecords.CLOCK_NOTE},
	&"duty-keys": {"title": "Duty keys", "body": "I sorted the Machine Room, Kath’s Room, and Service Road keys on their matching hooks."},
	&"evening-round-filed": {"title": "Evening rounds", "body": "Door set for the night, high window fastened, old clock wound. All quiet up here."},
	&"emergency-procedure": {"title": "Emergency notice", "body": "Beyond the red line, compare the upper needle with the last pencil mark. Follow the procedure plate inside the machine room."},
	&"old-plaque": {"title": "An older name", "body": "The duty key rack is marked GRAND ARCHIVE. I've only ever known this place as the library."},
	&"catalogue-card": {"title": "An unlabelled shelf", "body": "Art, Biography, History, Literature, Poetry, and Travel all have their places. Between Poetry and Travel, two bookends stand beneath a torn label: SCI… What used to go here?"},
}

## Close-up views. "subject"/"part" pair views the player can switch between
## inside the same close shot.
const FOCUS_VIEWS := {
	&"door": {"subject": &"door", "part": 0, "zoom": 2.2, "stand_x": 215.0, "view": {
		"title": "ARCHIVE DOOR · NIGHT LOCK",
		"action_text": "Slide to the moon or hold %s",
		"texture": preload(CLOSEUPS + "night-lock.png"),
		"before_region": Rect2(0, 0, 1672, 941),
		"after_region": Rect2(0, 0, 1672, 941),
		"source": Vector2(106, 521),
		"before_text": "Day",
		"after_text": "Night",
		"night_lock": true,
		"gesture": {"handle": Rect2(510, 402, 572, 223), "track": Vector2(346, 0), "stick_pixels": 6.0, "stick_seconds": 0.07},
		"shot": {
			"crop": Rect2(0, 0, 1672, 941),
			"figure": {"texture": preload("res://prologue-asset-pack-v1/characters/kath-climb.png"), "region": Rect2(41, 80, 414, 737), "grip": Vector2(372, 168), "scale": 3.2, "rotation": -0.1, "at": Vector2(590, 563), "travel": Vector2(346, 0)},
		},
		"parts": [{"label": "Night lock", "action": "secure_door_bolt"}],
	}},
	&"window": {"subject": &"window", "part": 0, "zoom": 1.4, "stand_x": 500.0, "view": {
		"title": "HIGH WINDOW · CATCH",
		"texture": preload(CLOSEUPS + "window-catch-states.png"),
		"before_region": Rect2(0, 0, 768, 1024),
		"after_region": Rect2(768, 0, 768, 1024),
		"source": Vector2(602, 501),
		"before_text": "The loose catch lets the frame knock in the wind.",

		"gesture": {"handle": Rect2(0, 0, 134, 134), "pivot": Vector2(864, 550), "grip": Vector2(707, 653), "sweep": 0.585, "track": Vector2(-0.3, -1)},
		"shot": {
			"crop": Rect2(0, 303, 768, 432),
			"rattle": true,
			"glass": [Rect2(460, 80, 117, 455), Rect2(635, 85, 110, 365), Rect2(935, 82, 104, 338), Rect2(1110, 65, 194, 385)],
			"figure": {"texture": preload("res://prologue-asset-pack-v1/characters/kath-climb.png"), "region": Rect2(41, 80, 414, 737), "grip": Vector2(372, 168), "scale": 3.2, "rotation": -0.10, "at": Vector2(707, 653)},
		},
		"parts": [{"label": "Window catch", "action": "fix_window_catch"}],
	}},
	&"clock": {"subject": &"clock", "part": 0, "view": {
		"clock": true,
	}},
	&"keys": {"subject": &"keys", "part": 0, "zoom": 1.2, "stand_x": 1300.0, "view": {
		"keys": true,
		"source": Vector2(1370, 506),
		"parts": [],
	}},
}
## Where Wick looks when Kath opens a close-up.
const WICK_FOCUS_TARGETS := {&"door": Vector2(190, 470), &"window": Vector2(560, 430), &"keys": Vector2(1370, 482)}

@onready var focus: CanvasLayer = $HallPropFocus
@onready var round_book: CanvasLayer = $HallRoundBook
@onready var archive_door: Node2D = $ArchiveDoor
@onready var high_window: Node2D = $HighWindow
@onready var door_bolt_world: Node2D = $DoorBoltWorld
@onready var window_catch_world: Node2D = $WindowCatchWorld
@onready var clock_motion: Node2D = $OldClock/ClockMotion
@onready var key_rack_world: Sprite2D = $DutyKeys/RackVisual
var pocket := preload("res://scripts/hall_round_book_world.gd").new()
var pencil_audio: AudioStreamPlayer
var finish_line_pending := false
var downstairs_pending := false
var reminder_text := ""
var finish_quiet_until := 0
var put_book_away := 0.0
var shelf_observation: Node2D
@onready var upper_stacks_entry: Node2D = $UpperStacksEntry
@onready var far: Sprite2D = $Far
@onready var rain_streaks: Node2D = $RainStreaks
@onready var camera: Camera2D = $Camera2D

var rounds_tag := preload("res://scripts/hall_rounds_tag.gd").new()
var interaction_icon := preload("res://scripts/hall_interaction_icon.gd").new()
var prompt_button_down := false
var completion_played := false
var focus_subject: StringName = &""
var focus_part := 0
var window_click_audio: AudioStreamPlayer
var window_rattle_audio: AudioStreamPlayer
var window_rattle_seconds := 1.8
var key_contact_audio: AudioStreamPlayer
var clock_tick_audio: AudioStreamPlayer
var clock_wind_audio: AudioStreamPlayer
const WIND_SECONDS := 3.2
const Works := preload("res://scripts/hall_clock_works.gd")
var dawn_alarm_delay := -1.0
var dawn_alarm_reply_delay := -1.0
var dawn_alarm_player: AudioStreamPlayer2D
var dawn_alarm_lines: Array[String] = []
var clock_winding_progress := 0.0
var clock_wind_click_stage := 0
var clock_winding_held := false
var wind_audio: AudioStreamPlayer
var slide_audio: AudioStreamPlayer
var slide_tick_stage := 0
## Kath's line waits a beat after the sound of the thing she just did.
var return_cue_seconds := 0.0
var pending_line_id := ""
var pending_line_delay := 0.0
var queued_captions: Array[String] = []
var focus_autoreturn := -1.0
## Where Kath stood before she stepped beside a prop for its close shot.
var focus_return_x := -1.0
var clock_step: Tween
var entry_tween: Tween
var entry_fade: ColorRect
var door_knock_audio: AudioStreamPlayer


func _ready() -> void:
	var icon_layer := CanvasLayer.new()
	icon_layer.layer = 35
	add_child(icon_layer)
	icon_layer.add_child(interaction_icon)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 90
	add_child(fade_layer)
	entry_fade = ColorRect.new()
	entry_fade.size = Vector2(1672, 941)
	entry_fade.color = Color(0, 0, 0, 0)
	entry_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry_fade.visible = false
	fade_layer.add_child(entry_fade)
	# Keep the task note ID while updating the description for the new arrangement.
	for note: Dictionary in state.notes:
		if note["id"] == &"duty-keys" and ("OBSERVATORY CASTLE" in note["body"] or "EAST DUTY" in note["body"]):
			note["body"] = INSPECTIONS[&"duty-keys"]["body"]
	hotspots = [archive_door, high_window, $OldClock, $EmergencyNotice, $DutyKeys, upper_stacks_entry]
	completion_played = _flag("hall_complete_line_seen")
	archive_door.exit_requested.connect(_on_exit_requested)
	upper_stacks_entry.exit_requested.connect(_on_exit_requested)
	focus.dismissed.connect(_on_focus_dismissed)
	focus.keys_view.maintenance_attempt.connect(_on_maintenance_attempt)
	focus.keys_view.key_contact.connect(_on_key_contact)
	focus.keys_view.archive_name_seen.connect(_on_archive_name_seen)
	focus.keys_view.observation_finished.connect(_on_key_wear_observed)
	focus.clock_view.timebase = clock_motion
	focus.clock_view.winding_changed.connect(_on_clock_hold_changed)
	focus.clock_view.turned.connect(_advance_clock)
	focus.clock_view.blocked.connect(_clock_stop_click)
	focus.clock_view.maintenance_attempt.connect(_on_maintenance_attempt)
	focus.clock_view.cover_released.connect(func() -> void: _play_effect(CLICK_SOUND, -10))
	focus.clock_view.observation_finished.connect(_on_clock_observed)
	focus.gesture_progress.connect(_on_focus_gesture_progress)
	focus.gesture_committed.connect(_run_focus_action)
	focus.glass_touched.connect(_on_glass_touched)
	focus.rattled.connect(_on_focus_rattled)
	focus.broke_free.connect(_on_focus_broke_free)
	add_child(rounds_tag)
	round_book.opened.connect(_on_notebook_opened)
	round_book.unfolding.connect(func() -> void: _play_effect(PAGE_TURN_SOUND, -13.0))
	round_book.unfolded.connect(_on_checklist_discovered)
	round_book.dismissed.connect(_on_round_book_dismissed)
	kath.add_child(pocket)
	window_click_audio = _add_audio("WindowClick", CLICK_SOUND, 0.0)
	window_rattle_audio = _add_audio("WindowRattle", WINDOW_RATTLE_SOUND, -28.0)
	pencil_audio = _add_audio("RoundPencil", PENCIL_SOUND, -12.0)
	key_contact_audio = _add_audio("DutyKeyContact", null, 0.0)
	clock_tick_audio = _add_audio("HallClockTick", CLOCK_TICK_SOUND, -12.0)
	clock_motion.beat.connect(clock_tick_audio.play.bind(0.0))
	clock_wind_audio = _add_audio("HallClockWinding", CLICK_SOUND, -14.0)
	clock_wind_audio.max_polyphony = 4
	_add_audio("HallAmbience", AMBIENCE, -17.0, true)
	wind_audio = _add_audio("HallWind", WIND_SOUND, WIND_DB, true)
	slide_audio = _add_audio("FocusSlide", WINDOW_RATTLE_SOUND, -21.0)
	slide_audio.pitch_scale = 0.7
	door_knock_audio = _add_audio("DoorKnock", WINDOW_RATTLE_SOUND, -17.0)
	door_knock_audio.pitch_scale = 0.52
	_update_wind(false)
	clock_winding_progress = 1.0 if _clock_is_wound() else clampf(float(state.flags.get("hall_clock_winding_progress", 0.0)), 0.0, 1.0)
	clock_wind_click_stage = floori(clock_winding_progress * Works.TURNS * Works.TEETH)
	clock_motion.works.overnight = _flag("dawn_reached") and _clock_is_wound()
	clock_motion.set_wound(_clock_is_wound())
	clock_motion.set_winding_progress(clock_winding_progress)
	_refresh_world_latches(false)
	# The rack is an optional observation during this stage. Keep legacy placements in the save.
	key_rack_world.set_arrangement(key_rack_world.SORTED)
	shelf_observation = preload("res://scripts/hall_shelf_observation.gd").new()
	add_child(shelf_observation)
	for entry in state.notes:
		if entry.id in [&"archive-door", &"emergency-procedure", &"evening-round-filed", &"catalogue-card"]:
			entry.title = INSPECTIONS[entry.id].title
			entry.body = INSPECTIONS[entry.id].body
	_finish_round_if_ready(false)
	_refresh_rounds()
	pocket.prompting = not state.hall_checklist_discovered() and not _flag("hall_notebook_opened_once")
	pocket.pose(0, false, false)
	var spawn_tag: StringName = state.take_spawn_tag()
	if spawn_tag == &"from-machine-room" and _flag("machine_baseline_recorded") and not _flag("dawn_reached"):
		state.flags["hall_rain_heavy"] = true
	_apply_archive_weather(far, rain_streaks)
	if spawn_tag == &"from-machine-room":
		kath.position.x = 120.0
		_play_machine_return_cue()
	elif spawn_tag == &"from-upper-stacks":
		kath.position.x = 1530.0
	elif not _flag("hall_intro_seen") and not _flag("prologue_departure_ready"):
		if not state.hall_checklist_discovered():
			pocket.begin_intro()
			_play_effect(PAGE_TURN_SOUND, -14.0)
			wick.look_at_book()
		state.flags["hall_intro_seen"] = true
		# Kath can walk at once; her first thought arrives a moment later.
		_queue_line("D01", 1.0)
	elif _flag("hall_notebook_opened_once") and state.hall_checklist_discovered() and not _flag("line_D02"):
		_queue_line("D02", 0.3)
	if _flag("prologue_departure_ready") and not _flag("machine_alarm_seen"):
		dawn_alarm_delay = 1.0


func _update_dawn_alarm(delta: float) -> void:
	if mode != &"roam":
		return
	if dawn_alarm_delay >= 0:
		dawn_alarm_delay -= delta
		if dawn_alarm_delay > 0:
			if dawn_alarm_delay <= 0.55 and dawn_alarm_delay + delta > 0.55:
				_play_effect(DRIP_SOUND, -24.0)
			return
		dawn_alarm_delay = -1.0
		state.flags["machine_alarm_seen"] = true
		state.flags["machine_incident_active"] = true
		dawn_alarm_player = AudioStreamPlayer2D.new()
		dawn_alarm_player.stream = WARNING_SOUND
		dawn_alarm_player.position = archive_door.position
		dawn_alarm_player.max_distance = 2400.0
		dawn_alarm_player.attenuation = 0.45
		dawn_alarm_player.volume_db = -3.0
		dawn_alarm_player.bus = &"Effects"
		add_child(dawn_alarm_player)
		dawn_alarm_player.play()
		wick.look_toward(archive_door.global_position.x)
		dawn_alarm_reply_delay = 0.32
		dawn_alarm_lines.assign(["D26", "D27"])
		state.save_checkpoint(scene_file_path, &"from-upper-stacks")
	elif dawn_alarm_reply_delay >= 0:
		dawn_alarm_reply_delay -= delta
		if dawn_alarm_reply_delay <= 0:
			dawn_alarm_reply_delay = -1.0
			dawn_alarm_player.play()
	elif not dawn_alarm_lines.is_empty() and not ui.caption_panel.visible:
		_say(dawn_alarm_lines.pop_front())
		state.save_checkpoint(scene_file_path, &"from-upper-stacks")


func _play_machine_return_cue() -> void:
	if _flag("incident_complete") and not _flag("incident_return_line_seen"):
		state.flags["incident_return_line_seen"] = true
		_start_dialogue(["The Archive drive is quiet. Through the window, the castle wing is still tilted.", "I recorded what I saw. I need to reach the Observatory Castle and find out why."])
	elif _flag("machine_baseline_recorded") and not _flag("hall_return_cue_seen"):
		_play_effect(DRIP_SOUND, -6.0)
		wick.react_to(1460, 420)
		camera.focus_on(Vector2(1300, 300), 1.02, 0.45)
		return_cue_seconds = 1.8
		_queue_line("D11", 0.45)
	elif not _flag("early_return_cue_seen"):
		state.flags["early_return_cue_seen"] = true
		_start_dialogue([Lines.text("D11_EARLY")])


func _flag(key: String) -> bool:
	return bool(state.flags.get(key, false))


func _process(delta: float) -> void:
	_update_dawn_alarm(delta)
	if return_cue_seconds > 0:
		return_cue_seconds = maxf(0, return_cue_seconds - delta) if mode == &"roam" else 0.0
		if return_cue_seconds == 0 and mode in [&"roam", &"paused"]:
			camera.release(0.4)
	var lifting_book: bool = mode == &"round_book" and round_book.is_raising_book()
	pocket.visible = mode == &"roam" or lifting_book
	if mode == &"roam":
		put_book_away = 0.0 if kath.is_walking else maxf(0.0, put_book_away - delta)
		pocket.pose(delta, kath.animated_sprite.flip_h, kath.is_walking, put_book_away > 0.0)
	elif lifting_book:
		pocket.pose(delta, kath.animated_sprite.flip_h, false, true)
	pocket.update_cue(delta, mode == &"roam", settings.key_label("toggle_journal"))
	kath.holding_notebook = pocket.visible and pocket.in_hand
	if finish_line_pending and mode == &"roam" and pending_line_id.is_empty() and not ui.caption_panel.visible and not rounds_tag.visible:
		finish_line_pending = false
		_say("D07")
		state.save_checkpoint(scene_file_path)
		rounds_tag.dismiss()
		finish_quiet_until = ui.caption_deadline + 1500
		downstairs_pending = true
	if downstairs_pending and mode == &"roam" and Time.get_ticks_msec() >= finish_quiet_until and pending_line_id.is_empty() and not ui.caption_panel.visible:
		downstairs_pending = false
		wick.look_toward(archive_door.global_position.x)
		_say("D_DOWNSTAIRS")
		state.save_checkpoint(scene_file_path)
	var quiet: bool = (finish_line_pending and mode == &"roam") or Time.get_ticks_msec() < finish_quiet_until
	ui.guidance_suppressed = quiet
	get_node("HallAmbience").volume_db = -80.0 if quiet else -17.0
	_update_clock_winding(delta)
	if not pending_line_id.is_empty() and mode != &"paused":
		pending_line_delay -= delta
		var wait_for_caption: bool = ui.caption_text.text in [reminder_text, Lines.text("D03"), Lines.text("D04"), Lines.text("D05")] or (pending_line_id == "D04" and ui.caption_text.text == Lines.text("O01"))
		if pending_line_delay <= 0.0 and not (wait_for_caption and ui.caption_panel.visible):
			var line_id := pending_line_id
			pending_line_id = ""
			_say(line_id)
			if line_id == "D11":
				state.flags["hall_return_cue_seen"] = true
				state.save_checkpoint(scene_file_path)
			if not queued_captions.is_empty():
				pending_line_id = queued_captions.pop_front()
				pending_line_delay = maxf(0.4, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0)
			if line_id in PROP_LINES or line_id in ["D02", "O06"]:
				state.save_checkpoint(scene_file_path)
	if mode == &"focus" and focus_autoreturn > 0.0:
		focus_autoreturn -= delta
		if focus_autoreturn <= 0.0:
			_cancel()
	_update_interaction_icon(quiet)
	if mode != &"roam" or finish_line_pending or Time.get_ticks_msec() < finish_quiet_until:
		return
	if not _window_is_fixed():
		window_rattle_seconds -= delta
		if window_rattle_seconds <= 0.0:
			window_rattle_seconds = 4.2
			window_rattle_audio.play()


func _update_interaction_icon(quiet: bool) -> void:
	if quiet or mode != &"roam" or (shelf_observation != null and shelf_observation.head != null):
		interaction_icon.hide()
		return
	if _shelf_has_icon():
		interaction_icon.present(&"observe", get_canvas_transform() * SHELF_ICON_ANCHOR)
		return
	var closest := nearest_hotspot(kath.position.x)
	if closest == null:
		interaction_icon.hide()
		return
	var view: StringName = closest.content_key
	var key_label: String = settings.key_label("interact") if not _flag("hall_interact_key_learned") else ""
	interaction_icon.present(_icon_kind(view), get_canvas_transform() * (ICON_ANCHORS[view] as Vector2), key_label)


func _shelf_has_icon() -> bool:
	# Leave most of the clock interaction range to the clock.
	return shelf_observation != null and kath.position.x >= 1114.0 and shelf_observation.can_glance()


func _icon_kind(view: StringName) -> StringName:
	if (view == &"door" and state.hall_checks_complete()) or (view == &"upper-stacks" and state.upper_stacks_unlocked()):
		return &"travel"
	if view in [&"notice", &"upper-stacks"] or _focus_done(view):
		return &"observe"
	return &"operate"


func _interact() -> void:
	if not _shelf_has_icon():
		super()


func _set_mode(value: StringName) -> void:
	interaction_icon.hide()
	prompt_button_down = false
	# The notebook puts Kath's captions across the top of the screen.
	rounds_tag.reason.visible = value in [&"roam", &"focus"]
	super(value)


# --- Input -------------------------------------------------------------------

func _room_input(event: InputEvent) -> bool:
	if shelf_observation != null and event.is_pressed():
		if mode == &"roam" and event is InputEventKey and event.physical_keycode == KEY_UP:
			return shelf_observation.try_start_glance()
		shelf_observation.cancel_glance()
	match mode:
		&"focus":
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				var prompt: StringName = focus.prompt_at(event.position) if event.pressed else &""
				match prompt:
					&"exit":
						_cancel()
						return true
					&"alternate":
						focus_autoreturn = -1.0
						if focus_subject == &"window":
							event = _prompt_event(&"move_up" if focus.glass_selected else &"move_down", true)
						else:
							return true
					&"primary":
						prompt_button_down = true
						event = _prompt_event(&"interact", true)
					_:
						if not event.pressed and prompt_button_down:
							prompt_button_down = false
							event = _prompt_event(&"interact", false)
			var pressed: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventAction) and event.is_pressed()
			if pressed:
				# Any deliberate input means the player is still looking.
				focus_autoreturn = -1.0
			if focus_subject == &"keys":
				if focus.keys_view.handle_event(event, state.hall_checklist_discovered()):
					return true
				if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
					return true
			if focus_subject == &"clock":
				if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
					_cancel()
				else:
					focus.clock_view.handle_event(event, state.hall_checklist_discovered())
				return true
			if focus_subject == &"window" and not focus.transitioning:
				if focus.window_input(event):
					return true
			if not state.hall_checklist_discovered() and not focus.transitioning:
				var attempt: bool = event.is_action_pressed("interact") and focus.selected_action() in [&"secure_door_bolt", &"fix_window_catch", &"wind_clock"]
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and focus.gesture != null:
					attempt = focus.can_grab(event.position)
				if attempt:
					if _say("D00"):
						wick.react_to(kath.position.x, kath.position.y - 140)
					return true
			if focus_subject == &"door" and _door_is_latched() and not state.hall_checks_complete() and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and focus.lock_contains(event.position):
				_remind_round()
				return true
			if focus.handle_event(event):
				return true
			if event is InputEventMouseButton and event.pressed:
				# Right-click, or a click on the hall around the detail, steps back.
				if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and focus.is_outside_picture(event.position)):
					_cancel()
				elif event.button_index == MOUSE_BUTTON_LEFT and focus.link_at(event.position) != &"":
					# Open the linked detail from the shot.
					_open_focus(focus.link_at(event.position))
				return true
			if event.is_action_released("interact"):
				clock_winding_held = false
				return true
			if event.is_action_pressed("interact"):
				if _door_is_latched() and focus_subject == &"door" and focus_part == 0 and not state.hall_checks_complete():
					_remind_round()
					return true
				# A hands-on view is operated through its gesture, never by one press.
				if not focus.uses_gesture():
					_run_focus_action(focus.selected_action())
				return true
			if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
				focus.select_part(-1 if event.is_action_pressed("move_left") else 1)
				return true
		&"roam":
			if event.is_action_pressed("toggle_journal") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and pocket.hit(event.position)):
				_open_personal_book()
				return true
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and interaction_icon.hit(event.position):
				if _shelf_has_icon():
					shelf_observation.try_start_glance()
				else:
					_interact()
				return true
			if event is InputEventKey and event.is_action_pressed("interact") and not _flag("hall_interact_key_learned") and not _shelf_has_icon():
				var target := nearest_hotspot(kath.position.x)
				if target != null:
					# Set this before inspecting so exits include it in the destination save.
					state.flags["hall_interact_key_learned"] = true
					_inspect(target)
					if is_inside_tree() and mode != &"travel":
						state.save_checkpoint(scene_file_path)
					return true
		&"round_book":
			if event.is_action_pressed("toggle_journal") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed):
				_cancel()
				return true
			if round_book.pointer(event):
				return true
			if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
				round_book.act()
				return true
			if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
				round_book.turn_page(-1 if event.is_action_pressed("move_left") else 1)
				return true
	return false


func _prompt_event(action_name: StringName, pressed: bool) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	return event


func _cancel() -> void:
	match mode:
		&"focus":
			clock_winding_held = false
			state.save_checkpoint(scene_file_path)
			focus_autoreturn = -1.0
			door_bolt_world.set_preview(0.0)
			window_catch_world.set_preview(0.0)
			_set_mode(&"focus_closing")
			if focus_subject == &"clock":
				if clock_step != null:
					clock_step.kill()
					clock_step = null
				kath.stop_reaching()
			focus.close_view()
			camera.release(focus.CLOSE_SECONDS)
			if focus_return_x >= 0.0:
				create_tween().tween_property(kath, "position:x", focus_return_x, focus.CLOSE_SECONDS * 0.8)
				focus_return_x = -1.0
		&"round_book":
			_set_mode(&"focus_closing")
			round_book.close_view()
			camera.release(0.14)
		&"focus_closing":
			pass
		_:
			super()


func _run_focus_action(action: StringName) -> void:
	match action:
		&"secure_door_bolt":
			_secure_door_bolt()
		&"fix_window_catch":
			_fix_window_catch()


# --- Hotspots and close-ups ----------------------------------------------------

func _inspect(hotspot: Node) -> void:
	if hotspot == archive_door and state.hall_checks_complete():
		archive_door.request_exit()
		return
	if hotspot == upper_stacks_entry:
		if state.upper_stacks_unlocked():
			upper_stacks_entry.request_exit()
		else:
			_start_dialogue(["The upper stairs can wait. I should write down the machine-room reading first."])
		return
	var view: StringName = hotspot.content_key
	if WICK_FOCUS_TARGETS.has(view):
		var target: Vector2 = WICK_FOCUS_TARGETS[view]
		wick.react_to(target.x, target.y)
	if view == &"notice":
		camera.focus_on(Vector2(318, 460), 1.45, 0.35)
		ui.hide_prompt()
		_set_mode(&"round_book")
		round_book.open_notice()
		_record(&"emergency-procedure")
	elif FOCUS_VIEWS.has(view):
		_open_focus(view)


func _open_personal_book() -> void:
	if pending_line_id == "D01":
		pending_line_id = ""
		_say("D01")
	if not pocket.in_hand:
		pocket.elapsed = 0.4
	ui.hide_prompt()
	_set_mode(&"round_book")
	var facing := -1.0 if kath.animated_sprite.flip_h else 1.0
	camera.focus_on(kath.position + Vector2(facing * 42.0, -155.0), 1.32, 0.36)
	_play_effect(PAGE_TURN_SOUND, -16.0)
	var checks: Array[bool] = state.hall_task_checks()
	round_book.open_view(checks[0], checks[1], checks[2], state.hall_checklist_discovered())


# If Kath has already moved on, a previous close-up's remark must not start
# over the next prop. Keep the lines for the current prop in their original order.
const PROP_LINES := {"D03": &"door", "D04": &"window", "O01": &"window", "D05": &"clock", "O02": &"clock", "O03": &"keys", "O04": &"keys"}


func _leave_previous_remarks(view: StringName) -> void:
	if ui.caption_text.text == reminder_text:
		ui.hide_caption()
	for id: String in PROP_LINES:
		if PROP_LINES[id] == view:
			continue
		if ui.caption_text.text == Lines.text(id):
			ui.hide_caption()
		queued_captions.erase(id)
		if pending_line_id == id:
			pending_line_id = ""
	if pending_line_id.is_empty() and not queued_captions.is_empty():
		pending_line_id = queued_captions.pop_front()
		pending_line_delay = 0.2


func _open_focus(view: StringName) -> void:
	_leave_previous_remarks(view)
	var entry: Dictionary = FOCUS_VIEWS[view]
	var anchor: Vector2 = to_local(clock_motion.global_position) if view == &"clock" else entry["view"]["source"]
	var zoom: float = entry.get("zoom", 1.35)
	# Left/Right inside a close-up swaps the detail without leaving it.
	var switching: bool = mode == &"focus" and focus.is_open()
	focus_subject = entry["subject"]
	focus_part = entry["part"]
	focus_autoreturn = -1.0
	slide_tick_stage = 0
	door_bolt_world.set_preview(0.0)
	ui.hide_modals()
	ui.hide_prompt()
	_set_mode(&"focus")
	# The camera leads; the close view takes over while it is still moving.
	camera.focus_on(anchor, zoom, 0.45)
	if not switching and view == &"clock":
		_reach_for_clock(anchor.x)
	elif not switching:
		# Kath steps beside the prop so her reach reads in the push-in.
		var stand_x: float = entry.get("stand_x", -1.0)
		if stand_x >= 0.0:
			focus_return_x = kath.position.x
		kath.reach_toward(anchor.x, stand_x)
	var view_config: Dictionary = entry["view"]
	if view == &"keys":
		view_config = view_config.duplicate()
		view_config["archive_name_known"] = _flag("hall_plaque_cleaned") or _flag("line_O04") or state.has_note(&"old-plaque")
	focus.open_view(view_config, _focus_done(view), camera.screen_point_after_focus(anchor, zoom), switching)
	if view == &"door" and _door_is_latched() and not state.hall_checks_complete():
		_remind_round()
	if view == &"clock":
		focus.set_hold_progress(clock_winding_progress)


func _reach_for_clock(clock_x: float) -> void:
	focus_return_x = kath.position.x
	# Stay on the approach side. When centred, favour the crank side.
	var on_right := focus_return_x >= clock_x
	var side := 1.0 if on_right else -1.0
	var stand_x := clock_x + side * CLOCK_REACH_OFFSET
	kath.animated_sprite.flip_h = on_right
	# Let Wick watch over Kath's shoulder without hiding the dial.
	wick.moth.flip_h = on_right
	wick.react_to(stand_x + side * 136.0, kath.position.y - 356.0)
	# Make room for the arm before lifting it, especially in front of the case.
	clock_step = create_tween()
	clock_step.tween_property(kath, "position:x", stand_x, 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	clock_step.tween_callback(kath.reach_toward.bind(clock_x))


func _focus_done(view: StringName) -> bool:
	match view:
		&"door":
			return _door_is_latched()
		&"window":
			return _window_is_fixed()
		&"clock":
			return _clock_is_wound()
		&"keys":
			return true
	return false


func _on_archive_name_seen() -> void:
	if _flag("hall_plaque_cleaned") or _flag("line_O04") or state.has_note(&"old-plaque"):
		return
	state.flags["hall_plaque_cleaned"] = true
	_record(&"old-plaque")
	state.save_checkpoint(scene_file_path)
	if pending_line_id.is_empty():
		var delay := maxf(0.20, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0) if ui.caption_panel.visible else 0.20
		_queue_line("O04", delay)
	else:
		queued_captions.append("O04")


func _on_key_contact(on_wood: bool, volume_db: float) -> void:
	key_contact_audio.stream = KEY_WOOD_SOUND if on_wood else KEY_BRASS_SOUND
	key_contact_audio.volume_db = volume_db
	key_contact_audio.play()


func _on_key_wear_observed() -> void:
	if _flag("hall_notice_key_wear"):
		return
	state.flags["hall_notice_key_wear"] = true
	var delay := maxf(0.1, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0) if ui.caption_panel.visible else 0.1
	_queue_line("O03", delay)
	state.save_checkpoint(scene_file_path)


func _secure_door_bolt() -> void:
	if _door_is_latched():
		return
	state.flags["hall_door_latched"] = true
	_refresh_world_latches()
	_update_wind()
	# Order of feedback: the bolt seats, the latch sounds, the draught drops, then Kath speaks.
	focus.set_completed()
	_play_effect(DOOR_LATCH_SOUND)
	_try_record_door_window()
	_queue_line("D03", 0.4)
	_mark_round(0)
	focus_autoreturn = AUTORETURN_SECONDS


func _fix_window_catch() -> void:
	if _window_is_fixed():
		return
	state.flags["hall_window_fixed"] = true
	_refresh_world_latches()
	_update_wind()
	window_rattle_audio.stop()
	focus.set_completed()
	window_click_audio.play()
	_queue_line("D04", 0.4)
	_try_record_door_window()
	_mark_round(1)


func _on_glass_touched() -> void:
	if _flag("hall_notice_glass"):
		return
	state.flags["hall_notice_glass"] = true
	if pending_line_id == "D04":
		queued_captions.append("O01")
	elif ui.caption_panel.visible and ui.caption_text.text == Lines.text("D04"):
		_queue_line("O01", maxf(0.1, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0))
	else:
		_say("O01")
	state.save_checkpoint(scene_file_path)


func _update_clock_winding(delta: float) -> void:
	if mode != &"focus" or not clock_winding_held or _clock_is_wound() or not state.hall_checklist_discovered():
		return
	# Ease the last few teeth on the keyboard. Pointer travel stays one-to-one.
	var rate := 1.0 - 0.45 * smoothstep(0.88, 1.0, clock_winding_progress)
	var turn_time: float = focus.clock_view.keyboard_turn_time(delta)
	if turn_time > 0.0:
		_advance_clock(turn_time * rate / WIND_SECONDS)


func _clock_stop_click() -> void:
	clock_wind_audio.pitch_scale = 0.77
	clock_wind_audio.volume_db = -9.0
	clock_wind_audio.play()


func _advance_clock(amount: float) -> void:
	if mode != &"focus" or focus_subject != &"clock" or _clock_is_wound() or not state.hall_checklist_discovered():
		return
	clock_winding_progress = minf(1.0, clock_winding_progress + amount)
	if clock_winding_progress > 0.99999:
		clock_winding_progress = 1.0
	state.flags["hall_clock_winding_progress"] = clock_winding_progress
	clock_motion.set_winding_progress(clock_winding_progress)
	focus.set_hold_progress(clock_winding_progress)
	var next_stage := floori(clock_winding_progress * Works.TURNS * Works.TEETH)
	if next_stage > clock_wind_click_stage:
		clock_wind_click_stage = next_stage
		clock_wind_audio.pitch_scale = 1.6 if next_stage % 2 else 1.53
		clock_wind_audio.volume_db = -14.0
		if clock_winding_progress < 1.0:
			clock_wind_audio.play()
	if clock_winding_progress >= 1.0:
		_complete_clock_winding()


func _complete_clock_winding() -> void:
	if _clock_is_wound():
		return
	clock_winding_held = false
	clock_winding_progress = 1.0
	state.flags["hall_clock_winding_progress"] = 1.0
	state.flags["hall_clock_wound"] = true
	clock_motion.set_wound(true)
	focus.set_completed()
	_clock_stop_click()
	_record(&"clock-housing")
	_queue_clock_line("D05", 0.9)
	_mark_round(2)


func _on_clock_hold_changed(held: bool) -> void:
	clock_winding_held = held
	if not held:
		state.save_checkpoint(scene_file_path)


func _on_maintenance_attempt() -> void:
	if _say("D00"):
		wick.react_to(kath.position.x, kath.position.y - 140)


func _queue_clock_line(id: String, minimum: float) -> void:
	var wait := minimum
	if ui.caption_panel.visible:
		wait = maxf(wait, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0)
	_queue_line(id, wait)


func _on_clock_observed() -> void:
	if _flag("hall_notice_pendulum"):
		return
	state.flags["hall_notice_pendulum"] = true
	_queue_clock_line("O02", 0.1)
	state.save_checkpoint(scene_file_path)


# A note from an earlier save also counts as the check being done.
func _door_is_latched() -> bool:
	return state.hall_task_checks()[0]


func _window_is_fixed() -> bool:
	return state.hall_task_checks()[1]


func _clock_is_wound() -> bool:
	return state.hall_task_checks()[2]


func _try_record_door_window() -> void:
	if _door_is_latched() and _window_is_fixed():
		_record(&"archive-door")


func _refresh_world_latches(animate: bool = true) -> void:
	door_bolt_world.set_secured(_door_is_latched(), animate)
	window_catch_world.set_secured(_window_is_fixed(), animate)


func _queue_line(line_id: String, delay: float) -> void:
	if pending_line_id in PROP_LINES or pending_line_id == "O06":
		queued_captions.append(line_id)
		return
	pending_line_id = line_id
	pending_line_delay = delay


## The draught is loudest with both fixtures loose and never quite goes away.
func _update_wind(animate: bool = true) -> void:
	var target := WIND_DB - (4.0 if _door_is_latched() else 0.0) - (7.0 if _window_is_fixed() else 0.0)
	if animate:
		create_tween().tween_property(wind_audio, "volume_db", target, 0.6)
	else:
		wind_audio.volume_db = target


## The room-scale bolt follows the player's hand, with a faint scrape as it travels.
func _on_focus_gesture_progress(value: float) -> void:
	if focus_subject == &"door" and focus_part == 0:
		door_bolt_world.set_preview(value)
		state.flags["hint_slide_seen"] = true
	elif focus_subject == &"window":
		window_catch_world.set_preview(value)
	var stage := floori(value * 5.0)
	if stage != slide_tick_stage:
		slide_tick_stage = stage
		if value < 1.0:
			# The scrape rises a little as the bolt nears its keeper.
			slide_audio.pitch_scale = 0.62 + 0.24 * value
			slide_audio.play()


## The unlatched door knocks in its frame when a gust leans on it.
func _on_focus_rattled(strength: float) -> void:
	if focus_subject == &"window":
		window_rattle_audio.volume_db = -30.0 + 6.0 * strength
		window_rattle_audio.play()
		return
	door_knock_audio.volume_db = -27.0 + 10.0 * clampf(strength, 0.0, 1.0)
	door_knock_audio.play()


func _on_focus_broke_free() -> void:
	slide_audio.pitch_scale = 0.56
	slide_audio.play()


func _on_focus_dismissed() -> void:
	kath.stop_reaching()
	clock_winding_held = false
	focus_subject = &""
	_set_mode(&"roam")


func _on_notebook_opened() -> void:
	if _flag("hall_notebook_opened_once"):
		_say("D02b")
	state.flags["hall_notebook_opened_once"] = true
	pocket.prompting = false
	state.save_checkpoint(scene_file_path)


func _on_checklist_discovered() -> void:
	state.flags["hall_checklist_discovered"] = true
	pocket.prompting = false
	_refresh_rounds()
	var delay := maxf(0.3, (ui.caption_deadline - Time.get_ticks_msec()) / 1000.0) if ui.caption_panel.visible else 0.3
	_queue_line("D02", delay)
	state.save_checkpoint(scene_file_path)


func _refresh_rounds() -> void:
	rounds_tag.update_rounds(state.hall_checklist_discovered() and not _flag("hall_round_filed"), state.hall_task_checks().count(true))


func _finish_round_if_ready(celebrate: bool) -> void:
	if _flag("hall_round_filed") or not state.hall_checks_complete():
		return
	state.flags["hall_round_filed"] = true
	state.flags["hall_complete_line_seen"] = true
	completion_played = true
	var item: Dictionary = INSPECTIONS[&"evening-round-filed"]
	state.add_note_once(&"evening-round-filed", item.title, item.body)
	finish_line_pending = celebrate
	if celebrate:
		put_book_away = 0.45
		finish_quiet_until = Time.get_ticks_msec() + 1000
	state.save_checkpoint(scene_file_path)


func _on_round_book_dismissed() -> void:
	_set_mode(&"roam")


# --- Notes and patrol completion ---------------------------------------------

func _record(inspection_id: StringName) -> void:
	var item: Dictionary = INSPECTIONS[inspection_id]
	state.add_note_once(inspection_id, item["title"], item["body"])


func _mark_round(index: int) -> void:
	_refresh_rounds()
	rounds_tag.mark(state.ROUND_NAMES[index])
	get_tree().create_timer(0.16).timeout.connect(pencil_audio.play)
	_finish_round_if_ready(true)
	if not _flag("hall_round_filed"):
		state.save_checkpoint(scene_file_path)


func _remind_round() -> void:
	if not state.hall_checklist_discovered():
		_say("D00", false)
		return
	var checks: Array[bool] = state.hall_task_checks()
	var remaining := PackedStringArray()
	for i in checks.size():
		if not checks[i]:
			remaining.append(state.ROUND_NAMES[i].to_lower())
	state.flags["line_D00_EXIT"] = true
	reminder_text = Lines.text("D00_EXIT") % " and ".join(remaining)
	ui.show_caption(reminder_text)


func _on_exit_requested(destination_scene: String, spawn_tag: String) -> void:
	if mode == &"travel":
		return
	if destination_scene == MACHINE_SCENE:
		if not state.hall_checks_complete():
			_remind_round()
			return
		if not _flag("dawn_reached"):
			state.flags["hall_rain_started"] = true
		finish_line_pending = false
		downstairs_pending = false
		pending_line_id = ""
		queued_captions.clear()
		ui.hide_caption()
		ui.hide_prompt()
		ui.hide_modals()
		ui.guidance_suppressed = true
		_set_mode(&"travel")
		entry_fade.visible = true
		entry_fade.color.a = 0.0
		entry_tween = create_tween()
		entry_tween.tween_property(entry_fade, "color:a", 1.0, 0.3)
		entry_tween.tween_callback(func() -> void: state.travel_to(destination_scene, StringName(spawn_tag)))
		return
	if destination_scene == UPPER_SCENE and not state.upper_stacks_unlocked():
		return
	state.travel_to(destination_scene, StringName(spawn_tag))
