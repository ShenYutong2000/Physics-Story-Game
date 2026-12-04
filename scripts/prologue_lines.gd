extends RefCounted
## Kath's prologue lines by Dialogue ID.
## Source of truth: docs/prologue/Kath_Prologue_Dialogue_Lines_v1_3.csv
## (tests/prologue_lines_test.gd checks that this table matches the CSV).

const LINES := {
	# S01 — Hall
	"D00": "I'd better find tonight's page before I begin.",
	"D02b": "There you are, tucked between yesterday's pages.",
	"D01": "Evening again. The light leaves the hall so quietly.",
	"D02": "Three small things to set right before the rain.",
	"D_ROUNDS_REASON": "I like to leave everything ready for the night.",
	"D03": "There. It'll lock behind me now.",
	"D04": "The sky is restless tonight. This window can rest.",
	"D05": "There. That should keep it going until tomorrow.",
	"D07": "There. All quiet up here.",
	"D_DOWNSTAIRS": "Time to check the gauge downstairs.",
	"O01": "Warm inside... yet the glass carries the evening chill.",
	"O02": "Funny. The weight went up, but the ticking never changed.",
	"O03": "The brass is worn smooth. Whose hands held it before mine?",
	"D00_EXIT": "I still need to %s.",
	"O04": "Grand Archive? I've only ever known this place as the library.",

	"O06": "What used to go here?",
	# S02 — Machine Room
	"D08": "A little higher than the last mark. Still below red, and the castle is home.",
	"D08_RETRY": "Let me look again.",
	"D09": "I'll draw where it is, not where I expected it to be.",
	"D10_IDLE": "No reason to change these now.",
	"D10": "A route to the Observatory Castle.",
	"D11": "That sound... is it coming from upstairs?",
	"D11_EARLY": "I haven't recorded the machine-room reading yet. I'll check the gauge before going upstairs.",
	# S03 — Top Library
	"D12": "Oh, no. The books.",
	"D12_WET": "The water is reaching the lower shelves.",
	"D12_MISS": "Not quite.",
	"D12_CAUGHT": "There. That should keep the books dry.",
	"D13": "Why is it still hanging there?",
	"D14": "It seems faster near the floor. Why?",
	"D15": "The roof is slanted, but the drop falls almost straight down.",
	"D16": "It fell down. What sent those little drops up?",
	"D17": "That one fell sooner.",
	"D18": "Wait... I want to see that again.",
	"D19": "I can draw what happened. I still need to find out why.",
	"D19_DAMP": "Is it running behind the shelf, too?",
	"D19_BOX": "There's a box behind those books.",
	"D20": "I wrote this. I know I did.",
	"D21": "Why would I keep a wrong mark?",
	"D22": "I drew what I saw tonight. The questions can stay beside it.",
	# S04 — Kath's Room
	"D23": "The torn edge fits. I took this page out of my own notebook.",
	"D_ROOM_ENTRY": "First, the desk lamp. Then I can look at this page.",
	"D_ROOM_LIGHT": "There. I can read the pencil marks now.",
	"D_ROOM_DARK": "Too dark to compare the page. I'll turn on the lamp.",
	"D_ROOM_NO_PAGE": "I should take another look at that page upstairs.",
	"D_ROOM_MARKS": "I made a mistake here, too.",
	"D_ROOM_KEEP": "Neither will I.",
	"D_ROOM_COMPARE_FIRST": "I should match the torn page first.",
	"D_ROOM_TIDY_FIRST": "I should put the notes together on the desk.",
	"D_ROOM_PACK_REMINDER": "My notes. I should take them.",
	"D24": "I was due back at the castle. I don't remember what I meant to check.",
	"D25": "I'll leave these notes here. Tomorrow I may notice something I missed.",
	# S05 — Alarm
	"D26": "That alarm is from the machine room. The needle was below red last night.",
	"D27": "I have a mark to compare it with.",
	"D28": "It was below the red line yesterday. Now it's over.",
	"D29": "Two and four. The needle fell... and now it's climbing again.",
	"D30": "The Archive drive is stopped.",
	"D31": "The bridge warning is sent. No one should cross until the castle is home.",
	"D32": "The fixed tower is still upright... but the wing isn't.",
	"D33": "I'll record what I saw. Someone at the castle may know what to check there.",
	"D_MACHINE_RESPONSE_FIRST": "I should finish securing the controls and send the bridge warning.",
	"D_MACHINE_WINDOW_FIRST": "I should check the castle from the observation window.",
	"D_MACHINE_NOTES_FIRST": "I should write down what I saw before I leave.",
	# S06 — Maintenance Road
	"D34": "The fixed tower is upright. The wing isn't.",
	"D35": "One hanging cable tells me where it falls here. I still need to see what happened inside.",
	"D36": "I came for an answer. I'll start with what I can check.",
	"D_ROAD_GATE_OPEN": "The service gate is open. The road continues beyond it.",
	"D_ROAD_INVERTED_CABLE": "The cable still hangs toward the paving.",
	"D_ROAD_INVERTED_WING": "The wing has turned over inside the fixed ring. I need to find Erin another route.",
}


static func text(id: String) -> String:
	if not LINES.has(id):
		push_error("Unknown prologue line '%s'." % id)
		return ""
	return LINES[id]
