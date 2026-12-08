// Cold Fear
// #ID = 19189
//
// Audit rewrite of the progression/ending logic.
// Only achievements whose logic changes are defined here; titles, descriptions,
// points, badges and types are copied unchanged from the current set.
// Flawless (Unofficial) is included with new logic; untested.

// ---------------------------------------------------------------------------
// Memory (all static, below heap start 0x51DE80)
// ---------------------------------------------------------------------------

// [32-bit] top-level game state index: 0 = front end, 2 = in-game
// (index only changes after the old state's Exit, so it stays 2 while a level unloads)
function game_state() => dword(0x47E134)
STATE_IN_GAME = 2

// MissionManager @ 0x4FD130
//   +0 [32-bit] current mission text ID (0xFFFFFFFF = none)
//   +4 [32-bit] pointer to objective array, 8 bytes per entry: +0 [32-bit] text ID, +4 [8-bit] done
//   +8 [32-bit] objective count
function mission() => dword(0x4FD130)
function objective_text(slot) => dword(dword(0x4FD134) + slot * 8)
function objective_done(slot) => byte(dword(0x4FD134) + slot * 8 + 4)
function objective_count() => dword(0x4FD138)   // ClearMission zeroes it (array contents are kept)

// [8-bit] difficulty: 0 = Easy, 1 = Normal, 2 = Hard, 3 = Extreme
function difficulty() => byte(0x46E2C0)
HARD = 2
EXTREME = 3

// Inventory object @ 0x519170: 88-byte item slots from 0x519174 (+0x00 name, +0x40 name text ID,
// +0x44 description text ID, +0x50 quantity). New items are inserted at slot 0.
// [32-bit] inventory item count
function item_count() => dword(0x51BD74)
function newest_item_text() => dword(0x5191B4)  // slot 0 name text ID
TEXT_E_KEY_1030 = 11                             // STR_OBJ_NAME_E_KEY_1030 (portside key)

// [float] hero health as a fraction of max (hero persistent block; kept in sync with the live
// hero's +0x530 / +0x874, e.g. 230.5 / 250 = 0.922 mid-room). Only goes down on damage.
function hero_health() => float(0x51DC98)

// [8-bit] weapon acquired flags (hero persistent block)
WEAPON_FLAGS = [0x51DCC9, 0x51DCCA, 0x51DCCB, 0x51DCCC, 0x51DCCD, 0x51DCCE]
function weapon_count() => sum_of(WEAPON_FLAGS, a => byte(a))
function prev_weapon_count() => sum_of(WEAPON_FLAGS, a => prev(byte(a)))

// Level / entity table (rebuilt on every level load)
//   0x46E2BC [32-bit] current level number (e.g. 1001, 3010)
//   0x4DD834 [32-bit] pointer to entity pointer array, 0x4DD838 [32-bit] entity count,
//   0x4DD848 [32-bit] hero index. Entity name string at +0x0C.
//   Character classes: +0xB6C [8-bit] alive (1 = alive, 0 = dead), +0x530 [float] health
function current_level() => dword(0x46E2BC)
function level_request() => byte(0x46E2B8)         // 1 = level change requested (reset to 0 when committed)
function next_level() => dword(0x46F240)            // 0xFFFFFFFF = none (with request 1: quit to menu)
// In `level` and unchanged since the previous frame
function in_level(level) => current_level() == level && current_level() == prev(current_level())
function entity(i) => dword(dword(0x4DD834) + i * 4)
// Entity name (ASCII at +0x0C) equals `name`, including the terminating null
function entity_name_is(i, name) => ascii_string_equals(entity(i) + 0x0C, name) && byte(entity(i) + 0x0C + length(name)) == 0
function character_alive(i) => byte(entity(i) + 0xB6C)
// [32-bit] enemy-class death stamp: play-time second of death + [+0xA1C] (900); 0xFFFFFFFF while alive
function death_stamp(i) => dword(entity(i) + 0xA18)
// [32-bit] trigger (class 0x46AE90) armed flag: 1 = armed, 0 = fired
function trigger_armed(i) => dword(entity(i) + 0x1F4)
// [8-bit] DeadBody class (0x46BAD0) head state: 0 = intact, 1 = destroyed (head/neck hit > 5 damage, or explosion)
function head_state(i) => byte(entity(i) + 0xB48)
// [32-bit] DeadBody stimulus count ("NbStimulus"): +1 when the corpse enters its electrocute state (7)
function stimulus_count(i) => dword(entity(i) + 0xB84)
// [32-bit] generic entity state (values are per class; Exocel: 0x0C dormant, 5 chase, 6 tentacle attack, 7 sting attack)
function entity_state(i) => dword(entity(i) + 0x1F4)
// [8-bit] FX entity (class 0x469640) playing flag: set while a scripted sequence runs it
function fx_playing(i) => byte(entity(i) + 0x17D)

// Player character object: entity table slot at the hero index.
// Always reach the hero through this (compiles to A:/K: Remember + I:{recall}); the hero
// index has been 0 in every level checked so far, but that is not guaranteed by the engine.
// Per-frame player data (health, weapon, ammo, weapon flags) lives in the static hero
// block at 0x51DC80 instead; use this only for fields that exist on the live object.
function hero() => dword(dword(0x4DD834) + dword(0x4DD848) * 4)

// Equipped weapon (hero persistent block)
function weapon_equipped() => byte(0x51DC84)       // 5 = speargun
function weapon_switch_target() => byte(0x51DC85)  // 0x0A = not switching
function magazine() => dword(0x51DC88)
WEAPON_SPEARGUN = 5
NOT_SWITCHING = 0x0A

// Mission / objective text IDs (localization indices; identical in EN/FR/ES)
NO_MISSION = 0xFFFFFFFF
MISSION = {
    "WHALER_1": 586,  // Find the emergency radio code
    "WHALER_2": 649,  // Find the radio room
    "WHALER_3": 712,  // Find Yusupov
    "WHALER_4": 766,  // Free Anna
    "WHALER_5": 815,  // Accompany Anna to the radio room
    "WHALER_6": 868,  // Find the autopilot unlocking code
    "WHALER_7": 915,  // Reach Anna in the lock-out post
    "OIL_RIG_1": 296, // Find the medicine cabinet
    "OIL_RIG_2": 360, // Find Anischenko and take his eye
    "OIL_RIG_3": 412, // Deactivate the magnetic field
    "OIL_RIG_4": 471, // Find the antidote for Anna
    "OIL_RIG_5": 534, // Administer the antidote to Anna
    "OIL_RIG_6": 587, // Find Kamsky's laptop
    "OIL_RIG_7": 650, // Find the room with the C4
    "OIL_RIG_8": 713, // Get the C4 and place the charges
    "OIL_RIG_9": 767, // Eliminate Kamsky (final boss)
}
OBJ_WHALER_7_1 = 575   // reach Anna in the lock-out post
OBJ_OIL_RIG_9_2 = 637  // shoot the final boss point-blank (boss kill)
OBJ_OIL_RIG_9_1 = 578  // protect Anna until she boards the helicopter (ending)

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

// In-game and unchanged since the previous frame
function in_game() => game_state() == STATE_IN_GAME && game_state() == prev(game_state())
// In-game on both frames; reset (clears latches) whenever we leave in-game.
function in_game_guard() => in_game() && never(game_state() != STATE_IN_GAME)

// Script transition from mission `from` to `to`. Scripts either Clear+Set in the same
// step (from -> to in one frame) or Clear, Wait(1-2 s), Set (from -> none -> to).
// New game (stale -> WHALER_1), hard reset (state cleared) and save loads from the
// title screen (none -> saved) do not match.
function mission_completed(from, to) =>
    in_game_guard() &&
    (
        (prev(mission()) == MISSION[from] && mission() == MISSION[to]) ||
        (once(prev(mission()) == MISSION[from] && mission() == NO_MISSION) &&
         prev(mission()) == NO_MISSION && mission() == MISSION[to])
    )

// Objective `text` flips from not done to done (slot 0 or 1, depending on script branch).
// The mission is checked on the previous frame only, as ClearMission can run on the same frame.
function objective_completed(text) =>
    any_of(range(0, 16-1), slot => objective_text(slot) == text && prev(objective_done(slot)) == 0 && objective_done(slot) == 1)

function final_objective_completed(text) =>
    prev(game_state()) == STATE_IN_GAME && prev(mission()) == MISSION["OIL_RIG_9"] && objective_completed(text)

// ---------------------------------------------------------------------------
// Progression
// ---------------------------------------------------------------------------

achievement(
    title = "Poor Lansing",
    description = "Find the emergency radio code",
    points = 5,
    id = 246350,
    badge = "273138",
    type = "progression",
    trigger = mission_completed("WHALER_1", "WHALER_2")
)

achievement(
    title = "Radio Room",
    description = "Find the radio room",
    points = 5,
    id = 246351,
    badge = "273139",
    type = "progression",
    trigger = mission_completed("WHALER_2", "WHALER_3")
)

achievement(
    title = "Yusupov",
    description = "Find Yusupov",
    points = 5,
    id = 246352,
    badge = "273140",
    type = "progression",
    trigger = mission_completed("WHALER_3", "WHALER_4")
)

achievement(
    title = "Anna",
    description = "Free Anna",
    points = 5,
    id = 246336,
    badge = "273124",
    type = "progression",
    trigger = mission_completed("WHALER_4", "WHALER_5")
)

achievement(
    title = "Bodyguard",
    description = "Accompany Anna to the radio room",
    points = 5,
    id = 246353,
    badge = "273141",
    type = "progression",
    trigger = mission_completed("WHALER_5", "WHALER_6")
)

achievement(
    title = "AutoPilot",
    description = "Find the autopilot unlocking code",
    points = 5,
    id = 246354,
    badge = "273142",
    type = "progression",
    trigger = mission_completed("WHALER_6", "WHALER_7")
)

achievement(
    title = "Infected",
    description = "Find the medicine cabinet",
    points = 5,
    id = 246337,
    badge = "273125",
    type = "progression",
    trigger = mission_completed("OIL_RIG_1", "OIL_RIG_2")
)

achievement(
    title = "Anischenko",
    description = "Find Anischenko and take his eye",
    points = 5,
    id = 246338,
    badge = "273126",
    type = "progression",
    trigger = mission_completed("OIL_RIG_2", "OIL_RIG_3")
)

achievement(
    title = "Signal Jammer",
    description = "Deactivate the magnetic field",
    points = 5,
    id = 246355,
    badge = "273143",
    type = "progression",
    trigger = mission_completed("OIL_RIG_3", "OIL_RIG_4")
)

achievement(
    title = "Infected Anna",
    description = "Find the antidote for Anna",
    points = 5,
    id = 246340,
    badge = "273128",
    type = "progression",
    trigger = mission_completed("OIL_RIG_4", "OIL_RIG_5")
)

achievement(
    title = "Cure Anna",
    description = "Give the antidote to Anna",
    points = 5,
    id = 246326,
    badge = "273119",
    type = "progression",
    trigger = mission_completed("OIL_RIG_5", "OIL_RIG_6")
)

achievement(
    title = "Laptop",
    description = "Find Kamsky's laptop",
    points = 5,
    id = 246347,
    badge = "273135",
    type = "progression",
    trigger = mission_completed("OIL_RIG_6", "OIL_RIG_7")
)

achievement(
    title = "Ammo Warehouse",
    description = "Find the room with the C4",
    points = 5,
    id = 246348,
    badge = "273136",
    type = "progression",
    trigger = mission_completed("OIL_RIG_7", "OIL_RIG_8")
)

achievement(
    title = "Marathon",
    description = "Get the C4 and place the charges in the right order",
    points = 5,
    id = 246349,
    badge = "273137",
    type = "progression",
    trigger = mission_completed("OIL_RIG_8", "OIL_RIG_9")
)

// Mission WHALER_7 ends with CompleteObjective + Clear in the same script step (L1021);
// L3000 fallback goes straight to OIL_RIG_1. A plain WHALER_7 -> none edge would also match quitting.

achievement(
    title = "On Top of the World",
    description = "Reach Anna in the lock-out post",
    points = 5,
    id = 246345,
    badge = "273133",
    type = "progression",
    trigger = prev(game_state()) == STATE_IN_GAME && prev(mission()) == MISSION["WHALER_7"] &&
        (objective_completed(OBJ_WHALER_7_1) || mission() == MISSION["OIL_RIG_1"])
)

// ---------------------------------------------------------------------------
// Ending
// ---------------------------------------------------------------------------

achievement(
    title = "Boss",
    description = "Kill the final boss on any difficulty",
    points = 10,
    id = 246331,
    badge = "273118",
    type = "win_condition",
    trigger = final_objective_completed(OBJ_OIL_RIG_9_2)
)

// Hard only by design: Extreme is unlocked by clearing Hard

achievement(
    title = "Hardcore",
    description = "Finish the game on Hard",
    points = 25,
    id = 246327,
    badge = "273116",
    trigger = difficulty() == HARD && final_objective_completed(OBJ_OIL_RIG_9_1)
)

achievement(
    title = "The Greatest",
    description = "Finish the game on Extreme",
    points = 50,
    id = 246328,
    badge = "273117",
    trigger = difficulty() == EXTREME && final_objective_completed(OBJ_OIL_RIG_9_1)
)

// The heliport script (level 3303) adds objective 637 when the player arrives for the boss fight;
// mission OIL_RIG_9 has no objectives before that. The window opens when an objective is added
// during OIL_RIG_9 and closes (resets) on any drop in hero health or on leaving the in-game state
// (game over, quit). Awarded on the same boss-kill edge as Boss.

achievement(
    title = "Flawless",
    description = "Kill the final boss on any difficulty and without being damaged",
    points = 0,
    id = 246342,
    badge = "273130",
    type = "missable",
    trigger = in_game_guard() &&
        once(prev(mission()) == MISSION["OIL_RIG_9"] && mission() == MISSION["OIL_RIG_9"] &&
             objective_count() > prev(objective_count())) &&
        never(hero_health() < prev(hero_health())) &&
        final_objective_completed(OBJ_OIL_RIG_9_2)
)

// ---------------------------------------------------------------------------
// Collection (logic kept; heap main-menu flag replaced with the in-game state)
// ---------------------------------------------------------------------------

achievement(
    title = "Bookworm",
    description = "Collect 48 of the documents and objects in the game",
    points = 25,
    id = 246344,
    badge = "273132",
    type = "missable",
    trigger = prev(item_count()) <= 47 && prev(item_count()) >= 43 &&
        measured(item_count() >= 48, when = game_state() == STATE_IN_GAME)
)

achievement(
    title = "Fully Armed",
    description = "Get all the weapons",
    points = 10,
    id = 246357,
    badge = "273145",
    type = "missable",
    trigger = in_game() &&
        unless(dword(0x004dd848) == -1 || byte(hero() + 0x1BCC) == 0) && // prevents the icon from flashing on room transition
        prev_weapon_count() == 5 && measured(weapon_count() == 6)
)

// ---------------------------------------------------------------------------
// Challenges
// ---------------------------------------------------------------------------

// Incinerator (level 3010): mutant_1..3 are entities 1..3, mutant_4 is entity 20
// (verified on Normal; names are checked so a different layout fails safe).
LEVEL_INCINERATOR = 3010
INCINERATOR_MUTANTS = [1, 2, 3, 20]
INCINERATOR_MUTANT_NAMES = { 1: "mutant_1", 2: "mutant_2", 3: "mutant_3", 20: "mutant_4" }

function incinerator_alive() => sum_of(INCINERATOR_MUTANTS, i => character_alive(i))
function prev_incinerator_alive() => sum_of(INCINERATOR_MUTANTS, i => prev(character_alive(i)))

// Ammo spent from a weapon other than the speargun (same weapon on both frames, not mid-switch)
function fired_non_speargun() =>
    weapon_switch_target() == NOT_SWITCHING && prev(weapon_equipped()) == weapon_equipped() &&
    weapon_equipped() != WEAPON_SPEARGUN && magazine() < prev(magazine())

achievement(
    title = "Fried Zombies",
    description = "Kill all the zombies in the incinerator room using only the spear gun and the furnace",
    points = 10,
    id = 246332,
    badge = "273120",
    type = "missable",
    trigger = in_level(LEVEL_INCINERATOR) &&
        in_game_guard() && never(current_level() != LEVEL_INCINERATOR) &&
        all_of(INCINERATOR_MUTANTS, i => entity_name_is(i, INCINERATOR_MUTANT_NAMES[i])) &&
        once(incinerator_alive() == 4) &&
        prev_incinerator_alive() > 0 && incinerator_alive() == 0 &&
        disable_when(fired_non_speargun(), until = current_level() != LEVEL_INCINERATOR)
)


// Cargo hold (level 1034): tied-up zombies mutant_1/mutant_2 are entities 2/3,
// the hoist trap's trigger t_spy_palant_01 is entity 24 (verified on Normal).
LEVEL_CARGO_HOLD = 1034
CARGO_TIED_ZOMBIES = [2, 3]
CARGO_TRAP_TRIGGER = 24
CARGO_NAMES = { 2: "mutant_1", 3: "mutant_2", 24: "t_spy_palant_01" }

function cargo_tied_alive() => sum_of(CARGO_TIED_ZOMBIES, i => character_alive(i))
function prev_cargo_tied_alive() => sum_of(CARGO_TIED_ZOMBIES, i => prev(character_alive(i)))

achievement(
    title = "Sandwiched",
    description = "Kill 2 tied up zombies in cargo hold using the trap",
    points = 5,
    id = 246343,
    badge = "273131",
    type = "missable",
    trigger = in_level(LEVEL_CARGO_HOLD) &&
        in_game_guard() && never(current_level() != LEVEL_CARGO_HOLD) &&
        all_of([2, 3, 24], i => entity_name_is(i, CARGO_NAMES[i])) &&
        once(cargo_tied_alive() == 2) &&
        trigger_armed(CARGO_TRAP_TRIGGER) == 0 &&
        prev_cargo_tied_alive() > 0 && cargo_tied_alive() == 0 &&
        death_stamp(2) - death_stamp(3) == 0
)


// Cargo hold corridor (level 1031): the seven hanging corpses Dead_Body_02,04,05,06,07,01,08
// are entities 9..15 (verified on Normal). Head state is saved per corpse, so progress
// survives leaving the room; the table-pointer check ignores the restore during a level load.
LEVEL_CARGO_CORRIDOR = 1031
CORRIDOR_CORPSES = [9, 10, 11, 12, 13, 14, 15]
CORRIDOR_CORPSE_NAMES = { 9: "Dead_Body_02", 10: "Dead_Body_04", 11: "Dead_Body_05", 12: "Dead_Body_06",
                          13: "Dead_Body_07", 14: "Dead_Body_01", 15: "Dead_Body_08" }

function corridor_heads_destroyed() => sum_of(CORRIDOR_CORPSES, i => head_state(i))
function prev_corridor_heads_destroyed() => sum_of(CORRIDOR_CORPSES, i => prev(head_state(i)))

achievement(
    title = "HeadHunter",
    description = "Headshot all the hanging corpses in cargo hold corridor",
    points = 5,
    id = 246346,
    badge = "273134",
    type = "missable",
    trigger = in_level(LEVEL_CARGO_CORRIDOR) &&
        in_game_guard() &&
        prev(dword(0x4DD834)) == dword(0x4DD834) &&
        all_of(CORRIDOR_CORPSES, i => entity_name_is(i, CORRIDOR_CORPSE_NAMES[i])) &&
        prev_corridor_heads_destroyed() == 6 && corridor_heads_destroyed() == 7
)


// Cold room 2 (level 1023): the captain "capitaine" is entity 4, a DeadBody (verified on Normal)
LEVEL_COLD_ROOM_2 = 1023
CAPTAIN = 4
CAPTAIN_NAME = "capitaine"

achievement(
    title = "I Am the Captain Now",
    description = "Headshot the captain in cold room 2",
    points = 5,
    id = 246356,
    badge = "273144",
    type = "missable",
    trigger = in_level(LEVEL_COLD_ROOM_2) &&
        in_game_guard() &&
        prev(dword(0x4DD834)) == dword(0x4DD834) &&
        entity_name_is(CAPTAIN, CAPTAIN_NAME) &&
        prev(head_state(CAPTAIN)) == 0 && head_state(CAPTAIN) == 1
)


// Kamsky's lab (level 3107): the zombie on the laser table "cocoto" is entity 18 (DeadBody),
// the enemy released afterwards "Exocel_Inside" is entity 13 (Exocel) (verified on Normal).
// Awarded on the frame the Exocel is released (leaves its dormant state 0x0C; the dormant handler
// only leaves it when the entity is activated by the script, not by proximity), provided the
// corpse's head has already been blown off by the laser (observed ~0.5 s before the release). Exocel states 6/7 are its tentacle/sting attacks and need
// the player within ~30 units, so they are deliberately not used. Same moment whether or not
// the corpse was shot beforehand (an already-dead corpse ignores the laser's electrocution, so
// the stimulus count at +0xB84 is deliberately not used either).
// Failsafe: leaving the lab through a door while the laser is still running (console light
// "blink" playing, Exocel still dormant) also awards it; otherwise the laser would be left in its
// finished state (corpse intact, Exocel dormant, laser unusable) on return.
LEVEL_KAMSKY_LAB = 3107
LASER_TABLE_ZOMBIE = 18
LAB_EXOCEL = 13
LAB_CONSOLE_BLINK = 19
EXOCEL_DORMANT = 0x0C

achievement(
    title = "Let the Intrusive Thoughts Win",
    description = "Split the zombie using the table laser in Dr. Kamsky's lab",
    points = 5,
    id = 246339,
    badge = "273127",
    type = "missable",
    trigger = in_level(LEVEL_KAMSKY_LAB) &&
        in_game_guard() &&
        prev(dword(0x4DD834)) == dword(0x4DD834) &&
        entity_name_is(LASER_TABLE_ZOMBIE, "cocoto") &&
        entity_name_is(LAB_EXOCEL, "Exocel_Inside") &&
        entity_name_is(LAB_CONSOLE_BLINK, "blink") &&
        (
            (head_state(LASER_TABLE_ZOMBIE) == 1 &&
             prev(entity_state(LAB_EXOCEL)) == EXOCEL_DORMANT && entity_state(LAB_EXOCEL) != EXOCEL_DORMANT) ||
            (entity_state(LAB_EXOCEL) == EXOCEL_DORMANT && fx_playing(LAB_CONSOLE_BLINK) == 1 &&
             prev(level_request()) == 0 && level_request() == 1 && next_level() != 0xFFFFFFFF)
        )
)


// Portside (level 1002, area WHALER_07): the floating corpse "Mercenary_dead_floating_01" is
// entity 2, a DeadBody (verified on Normal). Awarded when the key is picked up (one item added,
// newest item = E_KEY_1030) while the corpse's head is already destroyed.
LEVEL_PORTSIDE = 1002
FLOATING_CORPSE = 2

achievement(
    title = "Nice Try",
    description = "Headshot the floating corpse before picking up the key in portside cold rooms",
    points = 5,
    id = 246341,
    badge = "273129",
    type = "missable",
    trigger = in_level(LEVEL_PORTSIDE) &&
        in_game_guard() &&
        prev(dword(0x4DD834)) == dword(0x4DD834) &&
        entity_name_is(FLOATING_CORPSE, "Mercenary_dead_floating_01") &&
        head_state(FLOATING_CORPSE) == 1 &&
        item_count() - prev(item_count()) == 1 &&
        prev(newest_item_text()) != TEXT_E_KEY_1030 && newest_item_text() == TEXT_E_KEY_1030
)

// ---------------------------------------------------------------------------
// Rich Presence: mission names are the game's own English mission text (trailing period
// dropped). Mission key 0x196 was an objective ID; the "Find Kamsky's laptop" mission is 0x24B.
// ---------------------------------------------------------------------------

rich_presence_conditional_display(
    in_game(),
    "Difficulty ( {0} )  |  On Mission ( {1} )",
    rich_presence_lookup("Difficulty", difficulty(), {
        0x00: "Easy",
        0x01: "Normal",
        0x02: "Hard",
        0x03: "Extreme",
    }),
    rich_presence_lookup("Mission", word(0x4FD130), {
        0x24a: "Find the emergency radio code",
        0x289: "Find the radio room",
        0x2c8: "Find Yusupov",
        0x2fe: "Free Anna",
        0x32f: "Accompany Anna to the radio room",
        0x364: "Find the autopilot unlocking code",
        0x393: "Reach Anna in the look-out post",
        0x128: "Find the medicine cabinet",
        0x168: "Find Anischenko",
        0x19c: "Deactivate the magnetic field",
        0x1d7: "Find the antidote for Anna",
        0x216: "Administer the antidote to Anna",
        0x24b: "Find Kamsky's laptop",
        0x28a: "Find the room with the C4",
        0x2c9: "Get the C4 and place the charges in the right order",
        0x2ff: "Kill Kamsky",
    })
)
rich_presence_display("Playing Cold Fear")
