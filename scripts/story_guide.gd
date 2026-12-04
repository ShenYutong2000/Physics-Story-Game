extends RefCounted
## One source for the journal objective and optional, progressively clearer hints.
## The current step is derived from saved story evidence; no parallel quest state is saved.

const DampShelf := preload("res://scripts/stacks_damp_shelf.gd")

const FOCUS_SCENES := {
	"Library Hall": "res://scenes/library_hall.tscn",
	"Machine Room": "res://scenes/machine_room.tscn",
	"Upper Stacks": "res://scenes/upper_stacks.tscn",
	"Kath's Room": "res://scenes/kath_room.tscn",
	"Service Road": "res://scenes/service_road.tscn",
	"Control Walkway": "res://scenes/castle_control_walkway.tscn",
	"Inverted Room": "res://scenes/chapter1_inverted_room.tscn",
	"Maintenance Shaft": "res://scenes/chapter1_maintenance_shaft.tscn",
	"Engine Room": "res://scenes/chapter1_engine_room.tscn",
	"Observatory": "res://scenes/chapter1_observatory.tscn",
}

# The position in each edge is the exit visible in the scene on the left.
const ROUTES := {
	"library_hall": {"machine_room": Vector2(120, 540), "upper_stacks": Vector2(1530, 590)},
	"machine_room": {"library_hall": Vector2(104, 573), "service_road": Vector2(1560, 572)},
	"upper_stacks": {"library_hall": Vector2(500, 480), "kath_room": Vector2(100, 470)},
	"kath_room": {"upper_stacks": Vector2(100, 560)},
	"service_road": {"machine_room": Vector2(100, 570), "castle_control_walkway": Vector2(1510, 570)},
	"castle_control_walkway": {"service_road": Vector2(150, 570), "chapter1_inverted_room": Vector2(615, 540)},
	"chapter1_inverted_room": {"castle_control_walkway": Vector2(145, 570), "chapter1_maintenance_shaft": Vector2(1460, 500)},
	"chapter1_maintenance_shaft": {"chapter1_inverted_room": Vector2(190, 570), "chapter1_engine_room": Vector2(775, 570)},
	"chapter1_engine_room": {"chapter1_maintenance_shaft": Vector2(130, 540), "chapter1_observatory": Vector2(1540, 540)},
	"chapter1_observatory": {"chapter1_engine_room": Vector2(1510, 580)},
}

const FOCUS_IDS := {
	"sketch": &"stacks-sketchbook",
	"leak": &"stacks-leak", "lamp": &"room-lamp", "compare_page": &"room-notebook",
	"rest": &"room-bed", "pack": &"room-bag", "return_hall": &"stacks-hall-exit",
	"baseline": &"machine-reading", "compare_alarm": &"machine-reading", "valves": &"normal-controls", "stop": &"emergency-stop", "bridge_warning": &"bridge-warning",
	"road_gate": &"service-gate", "road_end": &"road-end", "return_test": &"castle-return-console",
	"ladder_check": &"room-shaft-ladder", "contact_erin": &"shaft-speaking-tube",
	"inspect_rig": &"shaft-rope-path", "send_tools": &"shaft-winch",
	"spare_wheel": &"shaft-rope-path", "top_anchor": &"shaft-top-anchor",
	"lock_empty": &"shaft-lower-dock", "take_rope": &"shaft-long-rope",
	"notebook": &"personal-book",
	"rethread": &"shaft-rope-path", "board_erin": &"shaft-speaking-tube",
	"tension": &"shaft-winch", "check_load": &"shaft-winch",
	"lower_dock": &"shaft-lower-dock", "help_erin": &"shaft-lower-dock",
	"isolate_drive": &"engine-isolator", "clear_track": &"engine-obstruction",
	"dry_run": &"engine-linkage", "restore_wing": &"engine-drive",
	"archive": &"observatory-records", "stitch_page": &"observatory-worktable",
	"talk_erin": &"engine-erin-conversation",
}


static func current(state: Node) -> Dictionary:
	var f: Dictionary = state.flags
	if not state.hall_checklist_discovered():
		return _step("notebook", "Find tonight's page", "Library Hall", "Library Hall", "A page is slipping from your notebook.", "Look at the folded corner by your hand.", "Open the notebook and unfold the slip.", [], 1212.0, 510.0)
	if not state.hall_checks_complete():
		return _step("hall", "Complete the evening rounds", "Library Hall", "Library Hall", "Set the door for the night, fasten the high window and wind the old clock. Any order will do.", "The door is left of the high window. The clock stands by the desk.", "Slide the lock to the moon, lift the window catch and wind the clock to the worn line.", [&"archive-door", &"clock-housing"], 967.0, 510.0)
	if not f.get("machine_baseline_recorded", false):
		return _step("baseline", "Record the castle auxiliary load", "Machine Room", "Machine Room", "The load meter and Castle home window belong to the evening record.", "Go through the door on the left of the hall. In the basement, climb the short steps to the lit workbench.", "Press E at the gauge, compare its pointer with the old mark, move your pencil with Left/Right or drag it, then press Enter to record it.", [&"archive-door"], 1105.0, 393.0)
	if not f.get("stacks_bucket_moved", false):
		var bucket_x := clampf(float(f.get("stacks_bucket_x", 430.0)), 430.0, 1530.0)
		return _step("leak", "Keep the water away from the books", "Upper Stacks", "Upper Stacks", "The water is getting close to the books.", "The bucket starts beside the desk on the left.", "Drag the bucket beneath the drip, or press E to take hold, move it with Left/Right, then press E to set it down.", [&"machine-reading"], bucket_x, 593.0)
	if not f.get("stacks_page_collected", false):
		if not f.get("stacks_sketches_done", false) and not f.get("stacks_case_open", false):
			return _step("sketch", "Record the four observations", "Upper Stacks", "Upper Stacks", "Follow the next drop from the seam to the bucket.", "Press Up or click the eye beside the leak.", "After watching, press R or click Record this drop in the close-up. Place your marks and compare them with the drop. O returns to observation.", [&"leak-observation"], 1410.0, 310.0)
		if f.get("stacks_case_revealed", false) or f.get("stacks_case_open", false):
			return _step("page", "Look inside the wooden box", "Upper Stacks", "Upper Stacks", "The box was behind the damp books.", "Roll the ladder to the brass floor plate and lock its wheels.", "Climb to the box and open it. Press Enter to keep the page.", [&"leak-observation"], DampShelf.BOX.x, DampShelf.BOX.y)
		return _step("page", "Check the middle bookcase", "Upper Stacks", "Upper Stacks", "Listen for something shifting on the shelves.", "A few damp books are starting to slip off the middle bookcase.", "Look at the shelf above the fallen books.", [&"leak-observation"], DampShelf.BOX.x, DampShelf.BOX.y)
	if not f.get("room_lamp_on", false):
		return _step("lamp", "Light Kath's desk", "Kath's Room", "Kath's Room", "The torn page may belong with Kath's old notes.", "Enter Kath's room from the upper stacks and find the desk lamp.", "Press E at the desk lamp before comparing the page.", [&"newton-note"], 1281.0, 460.0)
	if not f.get("room_notebook_compared", false):
		return _step("compare_page", "Compare the torn page", "Kath's Room", "Kath's Room", "Look for a missing leaf in the everyday notebook.", "The notebook is on the desk beside the lamp.", "Press E at the notebook. Drag the leaf or move it with Left/Right to match the torn edge and holes, then press Enter. Tab checks the old index before the match. After matching, turn with Left/Right.", [&"newton-note"], 1028.0, 475.0)
	if not f.get("room_rested", false):
		if not f.get("room_notes_tidied", false) and not f.get("dawn_reached", false):
			return _step("rest", "Tidy the notes", "Kath's Room", "Kath's Room", "The torn page belongs with the notebook.", "Put the papers together at the desk before resting.", "Use the notebook at the desk to tidy the notes.", [&"notebook-match"], 1028.0, 475.0)
		return _step("rest", "Rest until morning", "Kath's Room", "Kath's Room", "The notes can wait on the desk.", "The bed is the next stop before travelling at dawn.", "Use the bed and choose Yes to rest.", [&"notebook-match"], 560.0, 540.0)
	if not f.get("room_bag_packed", false):
		return _step("pack", "Pack the notebook", "Kath's Room", "Kath's Room", "Kath wants to take her observations to the castle.", "The notebook and papers are where she left them on the desk.", "Use the notebook at the desk, then leave through the upper stacks.", [&"notebook-match"], 1028.0, 475.0)
	if not f.get("machine_incident_active", false):
		return _step("return_hall", "Return to the hall", "Upper Stacks", "Library Hall", "Kath is ready to leave for the castle.", "Return through the upper stacks to the library hall.", "Use E at the room door, then E at the hall stairway.", [&"notebook-match"], 500.0, 530.0)
	if not f.get("machine_alarm_gauge_compared", false) and not f.get("incident_drive_stopped", false) and not f.get("incident_valve_two_open", false) and not f.get("incident_valve_four_open", false) and not f.get("incident_complete", false):
		return _step("compare_alarm", "Compare the morning reading", "Machine Room", "Machine Room", "The alarm is coming from the basement.", "Use the small staircase to reach the duty platform and find the load gauge.", "Open the load gauge to compare last night's mark with the live needle and home status.", [&"machine-reading"], 1105.0, 393.0)
	if not f.get("incident_valve_two_open", false) or not f.get("incident_valve_four_open", false):
		return _step("valves", "Set HOLD and ISOLATE", "Machine Room", "Machine Room", "The Castle has not reported home.", "Find the numbered controls to the left of the gauge. The guide is on the console.", "Use lever 2 to hold automatic return and lever 4 to isolate the auxiliary feed.", [&"machine-reading"], 1045.0, 453.0)
	if not f.get("incident_drive_stopped", false):
		return _step("stop", "Stop the local drive", "Machine Room", "Machine Room", "The feed is isolated. The Archive supply is still running.", "Find the red emergency stop on the machine-room control wall.", "Press E at the emergency stop; the castle's own controls are separate.", [&"machine-reading"], 1207.0, 439.0)
	if not f.get("incident_bridge_warning_sent", false) and not f.get("incident_tilt_observed", false) and not f.get("incident_complete", false):
		return _step("bridge_warning", "Send the bridge warning", "Machine Room", "Machine Room", "The Castle has not confirmed home.", "Find the bridge signal on the wall beside the observation window.", "Use the signal plate and confirm KEEP CLEAR.", [&"machine-reading"], 1405.0, 455.0)
	if not f.get("incident_tilt_observed", false):
		return _step("tilt", "Watch the castle wing", "Machine Room", "Machine Room", "The local drive is stopped, but the remote signal is still abnormal.", "Go to the observation window on the right of the platform.", "Use the observation window to check the castle.", [&"machine-reading"], 1515.0, 320.0)
	if not f.get("incident_complete", false):
		return _step("record_incident", "Save the incident notes", "Machine Room", "Machine Room", "Kath has seen the wing stop out of alignment.", "Return to the observation window to put the evidence together.", "Use E at the window, then E to open the incident notes. Press Enter or click Save notes.", [&"machine-reading"], 1515.0, 320.0)
	if not f.get("service_gate_open", false):
		return _step("road_gate", "Open the castle service gate", "Service Road", "Service Road", "The service road leads toward the fixed tower.", "Follow the path to the spring latch on the service gate.", "Press E at the gate, then hold E or drag the latch left.", [&"castle-alarm"], 1287.0, 698.0)
	if not f.get("service_road_end_reached", false):
		return _step("road_end", "Reach the castle", "Service Road", "Control Walkway", "The open gate leads toward a fixed tower beside the turning wing.", "Walk to the far right end of the service road.", "At the Chapter I card, press Enter to enter the castle walkway.", [&"castle-alarm"], 1510.0, 560.0)
	if not f.get("control_dial_checked", false) or not f.get("control_erin_briefed", false):
		return _step("control_checks", "Compare the dial with Erin's report", "Control Walkway", "Control Walkway", "The wing is tilted while the central tower remains upright.", "Inspect the position dial and speak with Erin on the fixed walkway.", "Press E at the dial and at Erin; both observations are needed before testing the return.", [&"castle-alarm", &"castle-position-baseline", &"castle-basket-sketch"], 438.0, 465.0)
	if not f.get("control_inversion_complete", false):
		return _step("return_test", "Test the return control", "Control Walkway", "Control Walkway", "The dial and visible wing should agree before the test.", "Find the return console beside the support ring.", "Press E at the return console and observe where the moving wing stops.", [&"castle-position-baseline", &"castle-basket-sketch"], 568.0, 480.0)
	if not f.get("room_water_observed", false) or not f.get("room_plumb_observed", false):
		return _step("find_down", "Find the real downward direction", "Inverted Room", "Inverted Room", "The room turned, but loose things still fall. You may mark a chalk guess first.", "Inspect both the falling water and the hanging weight in the inverted room.", "Use E at the chalk mark for an optional prediction, then E on the water and weight to test it.", [&"castle-on-site-inversion", &"castle-water-path", &"castle-plumb-weight"], 900.0, 460.0)
	if not f.get("castle_down_confirmed", false):
		return _step("compare_down", "Compare the two observations", "Inverted Room", "Inverted Room", "Do the drops and chain point toward the same surface?", "Use the old ceiling and old floor as reference points.", "Press Enter through Kath's comparison to record the safe lower ledge.", [&"castle-water-path", &"castle-plumb-weight"], 870.0, 510.0)
	if not f.get("room_ladder_checked", false):
		return _step("ladder_check", "Inspect the maintenance ladder", "Inverted Room", "Inverted Room", "The safe ledge continues toward a ladder.", "Check the ladder's anchors at the far end of the turned room.", "Press E at the ladder to inspect it, then E to climb.", [&"castle-down-confirmed"], 1460.0, 480.0)
	if not f.get("shaft_erin_contacted", false):
		return _step("contact_erin", "Contact Erin", "Maintenance Shaft", "Maintenance Shaft", "A voice can carry across the fixed shaft.", "Find the speaking tube on the safe lower platform.", "Press E at the tube to ask Erin what blocks her landing.", [&"castle-shaft-access"], 770.0, 420.0)
	if not f.get("shaft_rig_inspected", false):
		return _step("inspect_rig", "Examine the basket route", "Maintenance Shaft", "Maintenance Shaft", "The basket hangs between your platform and Erin's ledge.", "Inspect the rope path and hand winch before loading anything.", "Use E on the rope and winch to identify the first rope arrangement.", [&"shaft-erin-rail"], 610.0, 480.0)
	if not f.get("shaft_tools_loaded", false):
		return _step("load_tools", "Load the tools safely", "Maintenance Shaft", "Maintenance Shaft", "Kath cannot step beyond the platform edge.", "Find the tool chest and loading tray on the lower platform.", "Press E at the tool chest to place tools into the basket.", [&"shaft-erin-rail", &"shaft-direct-rope"], 570.0, 620.0)
	if not f.get("shaft_tool_trip_complete", false):
		return _step("send_tools", "Lift the tools to Erin", "Maintenance Shaft", "Maintenance Shaft", "The hand winch controls the empty basket's height.", "Operate the winch from the lower platform, then stop the basket at Erin's ledge.", "E at winch; Up to top; release and E to pass tools; Down to return; close and E at winch to confirm.", [&"shaft-direct-rope"], 450.0, 620.0)
	if not f.get("shaft_passenger_rig_inspected", false):
		return _step("spare_wheel", "Inspect the passenger rope path", "Maintenance Shaft", "Maintenance Shaft", "The first rope route has not carried a person.", "Look at the covered spare wheel on the basket and the pilot line.", "Press E at the basket rig to inspect the spare wheel.", [&"shaft-tool-trip"], 610.0, 520.0)
	if not f.get("shaft_top_anchor_inspected", false):
		return _step("top_anchor", "Check the top anchor", "Maintenance Shaft", "Maintenance Shaft", "A second support needs a secure point above the basket.", "Look toward the top anchor and its maintenance pull line.", "Press E at the top anchor; Erin can confirm the latch from her ledge.", [&"shaft-spare-pulley"], 540.0, 430.0)
	if not f.get("shaft_lower_dock_locked", false) and not f.get("shaft_passenger_rethread_complete", false):
		return _step("lock_empty", "Secure the empty basket", "Maintenance Shaft", "Maintenance Shaft", "The old rope should be unloaded before rethreading.", "Use the lower dock catch beside the platform.", "Press E at the lower dock to lock the empty basket.", [&"shaft-tool-trip"], 700.0, 620.0)
	if not f.get("shaft_long_rope_taken", false):
		return _step("take_rope", "Take the longer rope", "Maintenance Shaft", "Maintenance Shaft", "The spare basket wheel needs a longer working line.", "Open the accessible rope cabinet on the lower platform.", "Press E at the long-rope cabinet to take the rope.", [&"shaft-spare-pulley", &"shaft-top-anchor"], 310.0, 600.0)
	if not f.get("shaft_passenger_rethread_complete", false):
		return _step("rethread", "Reconnect the rope for a passenger", "Maintenance Shaft", "Maintenance Shaft", "The basket is locked and the longer rope is available.", "The pilot line can carry the new rope through the spare wheel.", "Press E at the rig inspection point and follow the rope path to the top anchor.", [&"shaft-spare-pulley", &"shaft-top-anchor", &"shaft-long-rope"], 610.0, 520.0)
	if not f.get("shaft_empty_test_complete", false):
		return _step("empty_test", "Test the new rope with an empty basket", "Maintenance Shaft", "Maintenance Shaft", "A short empty lift can reveal whether the new rope stays seated.", "Release the lower dock, then operate the winch and observe the rope marks.", "Lift until the test mark, release Up to prove the brake holds, then lower the basket to its berth.", [&"shaft-passenger-rope"], 450.0, 620.0)
	if not f.get("shaft_upper_dock_locked", false) and not f.get("shaft_erin_aboard", false):
		return _step("raise_empty", "Bring the empty basket to Erin", "Maintenance Shaft", "Maintenance Shaft", "The tested basket is ready for a full empty lift.", "Release the lower dock and wind to Erin's upper ledge.", "Hold Up at the winch until level, release to stop, then press E at the speaking tube to dock.", [&"shaft-empty-passenger-test"], 450.0, 620.0)
	if not f.get("shaft_erin_aboard", false):
		return _step("board_erin", "Help Erin board", "Maintenance Shaft", "Maintenance Shaft", "The upper catch must support the basket while Erin enters.", "Speak through the tube once the basket is docked.", "Press E at the speaking tube to invite Erin aboard.", [&"shaft-empty-passenger-test"], 805.0, 420.0)
	if not f.get("shaft_load_tensioned", false):
		return _step("tension", "Take up the occupied load", "Maintenance Shaft", "Maintenance Shaft", "Erin boarding changes the pull shown by the rope indicator.", "The upper catch still protects the basket; use the winch to take up slack.", "Hold Up at the winch until the indicator settles, then release to check the brake. This dial does not measure mass directly.", [&"shaft-empty-passenger-test"], 450.0, 620.0)
	if not f.get("shaft_load_verified", false):
		return _step("check_load", "Check the occupied basket", "Maintenance Shaft", "Maintenance Shaft", "A still basket still needs support.", "Inspect the rope runs, top anchor, load indicator and brake.", "Press E at the winch; use Left/Right and E for four checks, then Enter to confirm.", [&"shaft-empty-passenger-test"], 450.0, 620.0)
	if not f.get("shaft_lower_arrived", false):
		return _step("lower_erin", "Lower Erin with room to brake", "Maintenance Shaft", "Maintenance Shaft", "The basket gains speed when rope is paid out.", "Release the upper catch through the speaking tube, then control the winch.", "Hold Down to descend; release early to slow and use Space for stronger braking.", [&"shaft-occupied-load"], 450.0, 620.0)
	if not f.get("shaft_lower_dock_locked", false):
		return _step("lower_dock", "Secure the basket at the lower berth", "Maintenance Shaft", "Maintenance Shaft", "Erin has reached the lower level but is still inside the basket.", "The lower dock catch is beside Kath's platform.", "Press E at the lower dock to lock the basket before Erin crosses.", [&"shaft-occupied-load"], 700.0, 620.0)
	if not f.get("shaft_rescue_complete", false):
		return _step("help_erin", "Bring Erin onto the platform", "Maintenance Shaft", "Maintenance Shaft", "A loading bridge joins the docked basket to Kath's platform.", "Check that the lower catch is engaged.", "Press E at the lower dock to help Erin across.", [&"shaft-occupied-load"], 700.0, 620.0)
	if not f.get("engine_fault_traced", false):
		return _step("trace_fault", "Trace the missed home stop", "Engine Room", "Engine Room", "A moving part may have failed to signal the home position.", "Inspect the wall chart, track, linkage, brake and signal, then return to the chart.", "After all five observations, press E at the chart. Compare the causal order, then choose the safe repair order: isolate, clear, dry-run test, return.", [&"shaft-rescue", &"engine-orientation-chart", &"engine-jammed-track"], 805.0, 470.0)
	if not f.get("engine_drive_isolated", false):
		return _step("isolate_drive", "Isolate the automatic drive", "Engine Room", "Engine Room", "The mechanism should be still before the obstruction is removed.", "Find the drive isolator beside the home linkage.", "Press E at the isolator and confirm the drive is separated.", [&"engine-fault-chain"], 585.0, 500.0)
	if not f.get("engine_jam_cleared", false):
		return _step("clear_track", "Clear the blocked linkage", "Engine Room", "Engine Room", "The wet grit and fragment prevent the rod from travelling.", "Return to the jammed track after isolating the drive.", "Press E at the jam to remove the obstruction with Erin's help.", [&"engine-fault-chain"], 805.0, 515.0)
	if not f.get("engine_checks_verified", false):
		return _step("dry_run", "Test the home stop path", "Engine Room", "Engine Room", "A clear rod does not yet prove that the whole stop path works.", "Use the linkage for an isolated dry run of signal, brake and lock.", "Press E at the linkage; select each check with Left/Right, press E, then Enter.", [&"engine-track-cleared"], 945.0, 480.0)
	if state.castle_pose != &"restored":
		return _step("restore_wing", "Return the wing slowly", "Engine Room", "Engine Room", "The stop path passed its dry run while the wing was still inverted.", "Use the local maintenance drive and watch the return progress.", "Press E at the maintenance drive, hold Left to return, and release to brake.", [&"engine-home-stop-test"], 1275.0, 470.0)
	if not f.get("observatory_archive_complete", false):
		return _step("archive", "Read the observatory records", "Observatory", "Observatory", "The restored wing has opened the observatory route.", "Open the shaken drawer and read all three surviving papers.", "Press E to open the archive drawer, use Left/Right to change pages, and Enter to keep each observation.", [&"engine-wing-restored", &"observatory-work-record", &"observatory-floating-slip", &"observatory-withdrawn"], 460.0, 500.0)
	if not f.get("observatory_page_stitched", false):
		return _step("stitch_page", "Return the loose page to the notebook", "Observatory", "Observatory", "The page and Kath's notebook can now be compared with the castle record.", "Find the worktable in the observatory.", "Press E at the notebook, then Enter to stitch the page in place.", [&"observatory-work-record", &"observatory-floating-slip", &"observatory-withdrawn"], 1320.0, 500.0)
	if not f.get("chapter1_complete", false):
		return _step("talk_erin", "Share the archive finding with Erin", "Engine Room", "Engine Room", "The castle record names both Kath and Erin.", "Return to Erin in the engine room.", "Press E to talk with Erin and finish this chapter.", [&"observatory-grand-archive-link", &"observatory-page-stitched"], 495.0, 520.0)
	return _step("complete", "Continue the investigation", "Castle", "Castle", "The castle is restored, but its records leave new questions.", "Review the observations in Kath's notebook.", "The next trail points toward the Floating Isles.", [&"chapter1-departure"])


static func discovered_clues(state: Node, objective: Dictionary) -> PackedStringArray:
	var results := PackedStringArray()
	for clue_id in objective.get("clue_ids", []):
		for note in state.notes:
			if note["id"] == clue_id:
				results.append(String(note["title"]))
				break
	return results


static func progress_signature(state: Node) -> String:
	# Only saved evidence contributes. UI hint state and movement never count as progress.
	var keys: Array = state.flags.keys()
	keys.sort()
	var pieces := PackedStringArray([String(state.castle_pose)])
	for key in keys:
		pieces.append("%s=%s" % [key, state.flags[key]])
	for note in state.notes:
		pieces.append("note:%s" % note["id"])
	return "|".join(pieces)


static func focus_candidates(state: Node, objective: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var f: Dictionary = state.flags
	match String(objective["id"]):
		"hall":
			var checks: Array[bool] = state.hall_task_checks()
			if not checks[0]:
				result.append(_candidate(&"archive-door", Vector2(120, 515), "archive door"))
			if not checks[1]:
				result.append(_candidate(&"high-window", Vector2(476, 500), "high window"))
			if not checks[2]:
				result.append(_candidate(&"clock-housing", Vector2(967, 530), "old clock"))

		"control_checks":
			if not f.get("control_dial_checked", false):
				result.append(_candidate(&"castle-position-dial", Vector2(438, 465), "position dial"))
			if not f.get("control_erin_briefed", false):
				result.append(_candidate(&"castle-erin-station", Vector2(305, 480), "Erin's station"))
		"find_down":
			if not f.get("room_water_observed", false):
				result.append(_candidate(&"room-water-path", Vector2(900, 460), "falling water"))
			if not f.get("room_plumb_observed", false):
				result.append(_candidate(&"room-plumb-weight", Vector2(704, 450), "hanging weight"))
		"trace_fault":
			for item in [["engine_chart_seen", &"engine-wall-chart", Vector2(335, 470), "wall chart"], ["engine_jam_seen", &"engine-obstruction", Vector2(805, 515), "blocked track"], ["engine_linkage_seen", &"engine-linkage", Vector2(945, 480), "linkage"], ["engine_brake_seen", &"engine-brake", Vector2(1090, 480), "brake"], ["engine_signal_seen", &"engine-stop-indicator", Vector2(1430, 470), "stop signal"]]:
				if not f.get(item[0], false):
					result.append(_candidate(item[1], item[2], item[3]))
			if result.is_empty():
				result.append(_candidate(&"engine-wall-chart", Vector2(335, 470), "wall chart"))
		"page":
			var ladder_x := float(f.get("stacks_ladder_x", 1198.0))
			var focus: Vector2 = objective["focus_position"]
			if not (f.get("stacks_case_revealed", false) or f.get("stacks_case_open", false)):
				result.append(_candidate(&"", focus, "middle bookcase"))
			elif absf(ladder_x - DampShelf.DOCK_X) <= DampShelf.ALIGN and f.get("stacks_ladder_locked", true):
				result.append(_candidate(&"stacks-case", focus, "wooden box"))
			else:
				result.append(_candidate(&"stacks-ladder", Vector2(ladder_x, 450), "rolling ladder"))
		"load_tools":
			result.append(_candidate(&"shaft-tool-chest", Vector2(750, 610), "tool chest"))
		"empty_test":
			result.append(_candidate(&"shaft-lower-dock" if f.get("shaft_lower_dock_locked", false) else &"shaft-winch", Vector2(700, 610) if f.get("shaft_lower_dock_locked", false) else Vector2(450, 610), "lower dock" if f.get("shaft_lower_dock_locked", false) else "hand winch"))
		"raise_empty":
			result.append(_candidate(&"shaft-speaking-tube" if float(f.get("shaft_basket_progress", 0.0)) >= 0.995 else &"shaft-winch", Vector2(805, 610) if float(f.get("shaft_basket_progress", 0.0)) >= 0.995 else Vector2(450, 610), "speaking tube" if float(f.get("shaft_basket_progress", 0.0)) >= 0.995 else "hand winch"))
		"lower_erin":
			result.append(_candidate(&"shaft-speaking-tube" if f.get("shaft_upper_dock_locked", false) else &"shaft-winch", Vector2(805, 610) if f.get("shaft_upper_dock_locked", false) else Vector2(450, 610), "speaking tube" if f.get("shaft_upper_dock_locked", false) else "hand winch"))
		_:
			var focus: Vector2 = objective["focus_position"]
			if focus.x >= 0.0:
				result.append(_candidate(FOCUS_IDS.get(String(objective["id"]), &""), focus, String(objective["title"]).to_lower()))
	return result


static func focus_target(state: Node, objective: Dictionary, scene_path: String, kath_x: float) -> Dictionary:
	var goal: String = objective.get("focus_scene", "")
	if goal.is_empty():
		return {}
	if scene_path != goal:
		var exit_position := route_focus(scene_path, goal)
		return _candidate(&"exit", exit_position, String(objective["next_area"])) if exit_position.x >= 0.0 else {}
	var options := focus_candidates(state, objective)
	var best: Dictionary = {}
	var best_distance := INF
	for option in options:
		var distance: float = absf(option["position"].x - kath_x)
		if distance < best_distance:
			best = option
			best_distance = distance
	return best


static func route_focus(from_scene: String, to_scene: String) -> Vector2:
	var start := from_scene.get_file().get_basename()
	var goal := to_scene.get_file().get_basename()
	if not ROUTES.has(start) or not ROUTES.has(goal):
		return Vector2(-1, -1)
	var queue: Array[String] = [start]
	var first_exit: Dictionary = {start: Vector2(-1, -1)}
	while not queue.is_empty():
		var current_scene: String = queue.pop_front()
		for neighbor in ROUTES[current_scene]:
			if first_exit.has(neighbor):
				continue
			first_exit[neighbor] = ROUTES[current_scene][neighbor] if current_scene == start else first_exit[current_scene]
			if neighbor == goal:
				return first_exit[neighbor]
			queue.append(neighbor)
	return Vector2(-1, -1)


static func hint_text(state: Node, objective: Dictionary, level: int, scene_path: String, kath_x: float) -> String:
	var hint: String = objective["hints"][level - 1]
	if objective["id"] == "baseline" and scene_path == FOCUS_SCENES["Library Hall"]:
		return ["Time for the evening reading downstairs.", "The door to the machine room is left of the high window.", "Use the door on the left, then climb the short steps to the gauge."][level - 1]
	if objective["id"] == "hall":
		var target: Dictionary = focus_target(state, objective, scene_path, kath_x) if scene_path == objective["focus_scene"] else focus_candidates(state, objective)[0]
		if not target.is_empty():
			var target_id: StringName = target["id"]
			if level == 1:
				var task: String = state.ROUND_NAMES[[&"archive-door", &"high-window", &"clock-housing"].find(target_id)]
				return "%s is unfinished. Look by the %s." % [task, target["label"]]
			if level == 2:
				return "Look closely at the %s; it should change when you operate it." % target["label"]
			match target_id:
				&"archive-door":
					return "Stand by the archive door, press E, then slide the brass knob from the sun to the moon or hold E."
				&"high-window":
					return "Stand by the high window, press E, then drag the loose catch upward or hold E until it clicks."
				&"clock-housing":
					return "Press E to look at the clock, press E again to open its housing, then turn the handle clockwise or hold E. Raise the brass weight to the worn line."

	if scene_path != objective["focus_scene"] and level == 1:
		return "The next clue is in %s. %s" % [objective["next_area"], hint]
	if objective["id"] == "leak" and state.flags.has("stacks_bucket_x") and level == 2:
		return "Watch where the next drop actually lands."
	if level >= 2 and String(objective["id"]) in ["hall", "control_checks", "find_down", "trace_fault"]:
		var target: Dictionary = focus_target(state, objective, scene_path, kath_x) if scene_path == objective["focus_scene"] else focus_candidates(state, objective)[0]
		if not target.is_empty():
			var area_prefix := "In %s, " % objective["area"] if scene_path != objective["focus_scene"] else ""
			return "%slook near the %s." % [area_prefix, target["label"]] if level == 2 else "%sstand beside the %s and press E to examine it." % [area_prefix, target["label"]]
	return hint


static func _candidate(id: StringName, position: Vector2, label: String) -> Dictionary:
	return {"id": id, "position": position, "label": label}


static func _step(id: String, title: String, area: String, next_area: String, first: String, second: String, third: String, clue_ids: Array = [], focus_x: float = -1.0, focus_y: float = -1.0) -> Dictionary:
	return {"id": id, "title": title, "area": area, "next_area": next_area, "hints": [first, second, third], "clue_ids": clue_ids, "focus_scene": FOCUS_SCENES.get(area, ""), "focus_position": Vector2(focus_x, focus_y)}
