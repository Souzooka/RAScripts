// Time Crisis 3
// #ID = 20453

// ----------------------------------------------------------------------------------------------
// Utilities
// ----------------------------------------------------------------------------------------------

function if_else(cond, v1, v2)
{
    if cond == true
        return v1
    return v2
}

function dict_get(dict, key, default=false)
{
    if dictionary_contains_key(dict, key)
        return dict[key]
    return default
}

// Adds `cond` to the logic only when `enabled` is true
function optional(enabled, cond) => if_else(enabled, cond, always_true())

// ----------------------------------------------------------------------------------------------
// Memory
// ----------------------------------------------------------------------------------------------

// Crisis Mission menu selection (rich presence only)
g_cm_menu_mission = byte(0x43b34c)
g_cm_menu_day = word(0x43b350)

// Rescue Mission stage (updates on stage load)
g_rescue_stage = byte(0x43b2cc)

// Options
g_lives_option = byte(0x19a2e10)
g_rescue_lives_option = byte(0x19a2e14)
g_difficulty = byte(0x19a2e20)
g_rescue_difficulty = byte(0x19a2e24)

DIFFICULTY_MEDIUM = 2
DIFFICULTY_VERY_HARD = 4

// Bonus options (bit0-2: infinite handgun ammo / infinite sub weapon ammo / mirror mode for Arcade;
// bit3-5: same for Rescue Mission)
BONUS_OPTIONS_ADDR = 0x19a4af4
g_bonus_options = byte(BONUS_OPTIONS_ADDR)

// Per-player session records live at 0x19a6650 (stride 0x54). Entry 0 is always the primary
// player, regardless of which USB port their gun is connected to.
g_total_time = dword(0x19a6670)
PLAYER_FLAGS_ADDR = 0x19a6688    // 32-bit flags, see OutOfLives() below
g_score = dword(0x19a6698)
g_lives = byte(0x19a669c)
g_hits = dword(0x19a6718)
g_weapon = byte(0x19a67e0)
g_mg_ammo = byte(0x19a67e8)
g_sg_ammo = byte(0x19a67ec)
g_gl_ammo = byte(0x19a67f0)
g_shots = dword(0x19a6800)

// Pointer to the primary player's gun struct: 0x17e1940 when using the USB Port 1 gun,
// 0x17e1a08 when using the USB Port 2 gun (2 x 0xC8 byte structs). 0 after a session reset.
p_active_gun = dword(0x19a67c8)

GUN_MACHINE_GUN = 0
GUN_SHOTGUN = 1
GUN_GRENADE_LAUNCHER = 2
GUN_LEVEL_MAX = 4

// Sub weapon entries are 0x18 bytes each, starting at +0x48: EXP, level, max ammo, then a saved copy
function GunLevel(gun) => byte(p_active_gun + 0x4C + gun * 0x18)

// Stage / event progress
g_stage = byte(0x19a6860)
g_area = byte(0x19a6864)
g_event = byte(0x19a68fc)
g_stage_state = byte(0x19a68f2)    // no code note; values taken from the original logic

// Crisis Missions
g_cm_kills = byte(0x19a68b0)
g_cm_score = dword(0x19a68b4)
g_cm_combo = byte(0x19a68b8)
g_cm_ex_hits = byte(0x19a68bc)
g_cm_day = byte(0x19a68c0)
g_cm_mission = byte(0x19a68c4)
g_cm_result = byte(0x19a68e8)
g_cm_final_score = dword(0x1ef57a0)

// Mode
g_mode = byte(0x1f1ae14)
MODE_MENU = 0
MODE_ARCADE = 1
MODE_RESCUE = 2
MODE_RESCUE_TRIAL = 7

g_game_state = byte(0x1f1ae34)
GAME_STATE_MENU = 0
GAME_STATE_GAMEPLAY = 8

// No code notes for these; meanings inferred from the existing leaderboards / rich presence
g_story_selected = byte(0x1f1ae54)
g_arcade_story_selected = byte(0x1f1ae58)
g_arcade_trial_stage = byte(0x1f1ae59)    // 1, 2, 4 = Stage 1, 2, 3

// ----------------------------------------------------------------------------------------------
// Helpers
// ----------------------------------------------------------------------------------------------

function NoCheats() => unless(g_bonus_options != 0)

function LostLife() => g_lives < prev(g_lives)

// Accuracy >= 75%: hits * 100 - shots * 75 underflows to a huge value when below 75%
function Accuracy75() => g_hits * 100 - g_shots * 75 < 0x8000000

function ArcadeStoryComplete(event) => g_stage == 3 && g_area == 3 && g_event == event

function RescueStoryComplete() =>
    g_stage == 14 &&
    g_rescue_stage == 14 &&
    g_event >= 45 &&
    g_stage_state == 126

// Player flags bit 0x800 (bit3 of 0x19a6689): set the moment the last life is lost, stays set through
// the continue prompt (and game over), cleared once the player continues. Unaffected by which USB port
// the gun is on (that's bit 0x1000).
function OutOfLives() => bit3(PLAYER_FLAGS_ADDR + 1) == 1

function RanOutOfLives() => OutOfLives() && prev(bit3(PLAYER_FLAGS_ADDR + 1)) == 0

// Reset when running out of lives a 4th time (i.e. allowing 3 continues)
function ContinueLimit() => never(repeated(4, RanOutOfLives()))

function NeverUsedSubWeapons() =>
    never(g_mg_ammo < prev(g_mg_ammo)) &&
    never(g_sg_ammo < prev(g_sg_ammo)) &&
    never(g_gl_ammo < prev(g_gl_ammo))

// ----------------------------------------------------------------------------------------------
// Arcade
// ----------------------------------------------------------------------------------------------

ARCADE_CLEARS = [
    {
        "id": 248452,
        "title": "Stage 1-1",
        "description": "Complete Stage 1-1 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 1,
        "area": 1,
        "event": 3,
        "story_check": true,
    },
    {
        "id": 248453,
        "title": "Stage 1-2",
        "description": "Complete Stage 1-2 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 1,
        "area": 2,
        "event": 6,
        "story_check": true,
    },
    {
        "id": 248454,
        "title": "Stage 1-3",
        "description": "Defeat Victor Zahn and complete Stage 1-3 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 1,
        "area": 3,
        "event": 8,
        "story_check": true,
    },
    {
        "id": 248455,
        "title": "Stage 2-1",
        "description": "Complete Stage 2-1 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 2,
        "area": 1,
        "event": 12,
        "story_check": false,
    },
    {
        "id": 248456,
        "title": "Stage 2-2",
        "description": "Complete Stage 2-2 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 2,
        "area": 2,
        "event": 14,
        "story_check": false,
    },
    {
        "id": 248457,
        "title": "Stage 2-3",
        "description": "Defeat Randy Garrett and complete Stage 2-3 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 2,
        "area": 3,
        "event": 17,
        "story_check": false,
    },
    {
        "id": 248458,
        "title": "Stage 3-1",
        "description": "Defeat Wild Dog and Wild Fang and complete Stage 3-1 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 3,
        "area": 1,
        "event": 22,
        "story_check": false,
    },
    {
        "id": 248459,
        "title": "Stage 3-2",
        "description": "Complete Stage 3-2 (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 3,
        "area": 2,
        "event": 24,
        "story_check": false,
    },
    {
        "id": 248460,
        "title": "Stage 3-3",
        "description": "Defeat Giorgio Zott and complete Stage 3-3 (Story Mode only)",
        "points": 5,
        "type": "progression",
        "stage": 3,
        "area": 3,
        "event": 26,
        "story_check": false,
    },
]

for p in ARCADE_CLEARS
{
    achievement(
        id=p["id"],
        title=p["title"],
        description=p["description"],
        points=p["points"],
        type=dict_get(p, "type", ""),
        trigger=
            g_stage == p["stage"] &&
            g_area == p["area"] &&
            g_event == p["event"] &&
            optional(p["story_check"], g_mode == MODE_ARCADE) &&
            NoCheats()
    )
}

// "events" pairs the event value at the start of the stage with the one at the end of it,
// for Story Mode and One Stage Trial respectively
ARCADE_NO_DEATH = [
    {
        "id": 248461,
        "title": "Five...no, maybe Seven",
        "description": "Complete Stage 1-1 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 3,
        "stage": 1,
        "area": 1,
        "events": [{"start": 1, "end": 3}],
    },
    {
        "id": 248462,
        "title": "Gentlemen, it's been an honor...",
        "description": "Complete Stage 1-2 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 3,
        "stage": 1,
        "area": 2,
        "events": [{"start": 3, "end": 6}],
    },
    {
        "id": 248463,
        "title": "Like Sheep to the Slaughter",
        "description": "Complete Stage 1-3 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 3,
        "stage": 1,
        "area": 3,
        "events": [{"start": 6, "end": 8}],
    },
    {
        "id": 248464,
        "title": "Got a Train to Catch!",
        "description": "Complete Stage 2-1 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 2,
        "area": 1,
        "events": [{"start": 8, "end": 12}, {"start": 1, "end": 3}],
    },
    {
        "id": 248465,
        "title": "Taking the Scenic Route",
        "description": "Complete Stage 2-2 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 2,
        "area": 2,
        "events": [{"start": 12, "end": 14}, {"start": 3, "end": 5}],
    },
    {
        "id": 248466,
        "title": "This isn't a Final Destination movie!",
        "description": "Complete Stage 2-3 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 2,
        "area": 3,
        "events": [{"start": 14, "end": 17}, {"start": 5, "end": 8}],
    },
    {
        "id": 248467,
        "title": "Beaten by a couple of Young Punks...",
        "description": "Complete Stage 3-1 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 3,
        "area": 1,
        "events": [{"start": 17, "end": 22}, {"start": 1, "end": 4}],
    },
    {
        "id": 248468,
        "title": "Through Fire and Flames",
        "description": "Complete Stage 3-2 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 3,
        "area": 2,
        "events": [{"start": 22, "end": 24}, {"start": 4, "end": 6}],
    },
    {
        "id": 248469,
        "title": "It's Never Too Late",
        "description": "Complete Stage 3-3 without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 3,
        "area": 3,
        "events": [{"start": 24, "end": 26}, {"start": 6, "end": 8}],
    },
]

for p in ARCADE_NO_DEATH
{
    events = p["events"]
    stage = g_stage == p["stage"] && g_area == p["area"]
    rules =
        g_mode == MODE_ARCADE &&
        NoCheats() &&
        g_difficulty >= DIFFICULTY_MEDIUM

    if length(events) == 1
    {
        trigger =
            stage &&
            g_event == events[0]["end"] &&
            rules &&
            once(g_event == events[0]["start"]) &&
            never(LostLife())
    }
    else
    {
        trigger =
            stage &&
            rules &&
            never(LostLife()) &&
            any_of(events, e => g_event == e["end"] && once(g_event == e["start"]))
    }

    achievement(
        id=p["id"],
        title=p["title"],
        description=p["description"],
        points=p["points"],
        trigger=trigger
    )
}

achievement(
    id=248470,
    title="We always train 'em to be fast and accurate",
    description="Complete Arcade Story Mode with at least 75% accuracy",
    points=10,
    trigger=
        ArcadeStoryComplete(29) &&
        NoCheats() &&
        Accuracy75()
)

achievement(
    id=248471,
    title="Time Crises, VSSE's Speciality",
    description="Complete Arcade Story Mode within 30 minutes",
    points=10,
    trigger=
        ArcadeStoryComplete(26) &&
        NoCheats() &&
        g_total_time <= 540002
)

achievement(
    id=248472,
    title="VSSE's Top Agents",
    description="Complete Arcade Story Mode with at least 1,200,000 points",
    points=10,
    trigger=
        ArcadeStoryComplete(26) &&
        g_score >= 1200000 &&
        NoCheats()
)

// FIX: continues detected via the out of lives flag bit (comparing the whole flags value broke on USB Port 2)
achievement(
    id=248473,
    title="Make Keith and Robert Proud",
    description="Complete Arcade Story Mode using only the Handgun, without continuing more than 3 times (4 Lives, Medium Difficulty or higher)",
    points=50,
    trigger=
        ArcadeStoryComplete(26) &&
        NoCheats() &&
        g_difficulty >= DIFFICULTY_MEDIUM &&
        g_lives_option == 4 &&
        once(g_event == 1) &&
        NeverUsedSubWeapons() &&
        ContinueLimit()
)

achievement(
    id=248474,
    title="One for the VSSE Hall of Fame",
    description="Complete Arcade Story Mode on Very Hard without continuing (4 Lives)",
    points=50,
    trigger=
        ArcadeStoryComplete(26) &&
        NoCheats() &&
        g_difficulty == DIFFICULTY_VERY_HARD &&
        once(g_event == 1) &&
        never(g_lives == 0)
)

achievement(
    id=248475,
    title="It's like a brand new dimension...",
    description="Complete Arcade Story Mode in Mirror Mode",
    points=5,
    trigger=
        ArcadeStoryComplete(26) &&
        bit2(BONUS_OPTIONS_ADDR) == 1 &&
        unless(bit0(BONUS_OPTIONS_ADDR) == 1) &&
        unless(bit1(BONUS_OPTIONS_ADDR) == 1)
)

// ----------------------------------------------------------------------------------------------
// Rescue Mission
// ----------------------------------------------------------------------------------------------

RESCUE_CLEARS = [
    {
        "id": 248476,
        "title": "Rescue Mission Stage 1",
        "description": "Complete Stage 1 of Rescue Mission (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 1,
        "event": 2,
        "story_check": true,
        "clear_states": [108, 126],
    },
    {
        "id": 248477,
        "title": "Rescue Mission Stage 2",
        "description": "Complete Stage 2 of Rescue Mission (Story Mode only)",
        "points": 2,
        "type": "progression",
        "stage": 2,
        "event": 5,
        "story_check": true,
        "clear_states": [126, 108],
    },
    {
        "id": 248478,
        "title": "Rescue Mission Stage 3",
        "description": "Complete Stage 3 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 3,
        "event": 8,
        "story_check": true,
        "clear_states": [126, 108],
    },
    {
        "id": 248479,
        "title": "Rescue Mission Stage 4",
        "description": "Defeat Victor Zahn (again) and complete Stage 4 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 4,
        "event": 11,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248480,
        "title": "Rescue Mission Stage 5",
        "description": "Complete Stage 5 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 5,
        "event": 15,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248481,
        "title": "Rescue Mission Stage 6",
        "description": "Complete Stage 6 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 6,
        "event": 18,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248482,
        "title": "Rescue Mission Stage 7",
        "description": "Defeat Jake Hernandez and complete Stage 7 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 7,
        "event": 21,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248483,
        "title": "Rescue Mission Stage 8",
        "description": "Complete Stage 8 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 8,
        "event": 24,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248484,
        "title": "Rescue Mission Stage 9",
        "description": "Complete Stage 9 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 9,
        "event": 27,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248485,
        "title": "Rescue Mission Stage 10",
        "description": "Complete Stage 10 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 10,
        "event": 32,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248486,
        "title": "Rescue Mission Stage 11",
        "description": "Complete Stage 11 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 11,
        "event": 35,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248487,
        "title": "Rescue Mission Stage 12",
        "description": "Complete Stage 12 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 12,
        "event": 39,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248488,
        "title": "Rescue Mission Stage 13",
        "description": "Defeat Jake Hernandez (again) and complete Stage 13 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 13,
        "event": 42,
        "story_check": false,
        "clear_states": [126, 108],
    },
    {
        "id": 248489,
        "title": "Rescue Mission Stage 14",
        "description": "Complete Stage 14 of Rescue Mission (Story Mode only)",
        "points": 3,
        "type": "progression",
        "stage": 14,
        "event": 45,
        "story_check": false,
        "clear_states": [126, 108],
    },
]

for p in RESCUE_CLEARS
{
    achievement(
        id=p["id"],
        title=p["title"],
        description=p["description"],
        points=p["points"],
        type=dict_get(p, "type", ""),
        trigger=
            g_stage == p["stage"] &&
            g_rescue_stage == p["stage"] &&
            optional(p["story_check"], g_mode == MODE_RESCUE) &&
            g_event >= p["event"] &&
            NoCheats() &&
            any_of(p["clear_states"], s => g_stage_state == s)
    )
}

RESCUE_NO_DEATH = [
    {
        "id": 248490,
        "title": "Another Side, Another Story",
        "description": "Complete Stage 1 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 1,
        "clear_state": 108,
        "start_state": 27,
        "trial_check": true,
    },
    {
        "id": 248491,
        "title": "Sniper Ghost Warrior",
        "description": "Complete Stage 2 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 2,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": true,
    },
    {
        "id": 248492,
        "title": "Watch Out! Civilians in the Crossfire!",
        "description": "Complete Stage 3 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 3,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": true,
    },
    {
        "id": 248493,
        "title": "Now he's OFF our tail!",
        "description": "Complete Stage 4 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 4,
        "clear_state": 126,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248494,
        "title": "The Split Up",
        "description": "Complete Stage 5 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 5,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248495,
        "title": "Silent Scope",
        "description": "Complete Stage 6 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 6,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248496,
        "title": "Civilians as Human Shields!? That's Low...",
        "description": "Complete Stage 7 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 7,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248497,
        "title": "I've got your back, guys!",
        "description": "Complete Stage 8 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 8,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248498,
        "title": "Sniper Elite",
        "description": "Complete Stage 9 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 9,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248499,
        "title": "I'm coming, Daniel!",
        "description": "Complete Stage 10 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 10,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248500,
        "title": "Vive la Liberte!",
        "description": "Complete Stage 12 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 12,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
    {
        "id": 248501,
        "title": "That Double-Crossing Bastard...",
        "description": "Complete Stage 13 of Rescue Mission without losing a life (Story Mode or One Stage Trial, Medium Difficulty or higher)",
        "points": 5,
        "stage": 13,
        "clear_state": 108,
        "start_state": 91,
        "trial_check": false,
    },
]

for p in RESCUE_NO_DEATH
{
    achievement(
        id=p["id"],
        title=p["title"],
        description=p["description"],
        points=p["points"],
        trigger=
            g_stage == p["stage"] &&
            g_rescue_stage == p["stage"] &&
            g_stage_state == p["clear_state"] &&
            optional(p["trial_check"], __ornext(g_mode == MODE_RESCUE || g_mode == MODE_RESCUE_TRIAL)) &&
            NoCheats() &&
            g_rescue_difficulty >= DIFFICULTY_MEDIUM &&
            never(LostLife()) &&
            (once(g_stage_state == p["start_state"]) || once(g_stage_state == 4))
    )
}

// FIX: read the upgrade level through the active gun pointer, so it works with either USB port
UPGRADES = [
    {"id": 248502, "title": "Spray N' Pray", "gun": GUN_MACHINE_GUN, "name": "Machine Gun"},
    {"id": 248503, "title": "Shell Em Out", "gun": GUN_SHOTGUN, "name": "Shotgun"},
    {"id": 248504, "title": "Tactical Nuke", "gun": GUN_GRENADE_LAUNCHER, "name": "Grenade Launcher"},
]

for p in UPGRADES
{
    achievement(
        id=p["id"],
        title=p["title"],
        description=format("In Rescue Mission, fully upgrade the {0} (Story Mode only)", p["name"]),
        points=5,
        trigger=
            p_active_gun != 0 &&
            GunLevel(p["gun"]) == GUN_LEVEL_MAX &&
            g_mode == MODE_RESCUE &&
            NoCheats()
    )
}

achievement(
    id=248505,
    title="One Bullet to Change History",
    description="Complete Rescue Mission Story Mode with at least 75% accuracy",
    points=10,
    trigger=
        RescueStoryComplete() &&
        NoCheats() &&
        Accuracy75()
)

achievement(
    id=248506,
    title="Rescued in the Nick of Time",
    description="Complete Rescue Mission Story Mode within 25 minutes",
    points=10,
    trigger=
        RescueStoryComplete() &&
        g_total_time <= 450002 &&
        NoCheats()
)

achievement(
    id=248507,
    title="Leader of the Lukano Liberation Army",
    description="Complete Rescue Mission Story Mode with at least 1,600,000 points",
    points=10,
    trigger=
        RescueStoryComplete() &&
        g_score >= 1600000 &&
        NoCheats()
)

// FIX: continues detected via the out of lives flag bit (comparing the whole flags value broke on USB Port 2)
achievement(
    id=248508,
    title="Make Richard Proud",
    description="Complete Rescue Mission using only the Handgun (and Sniper Rifle), without continuing more than 3 times (4 Lives, Medium Difficulty or higher)",
    points=50,
    trigger=
        RescueStoryComplete() &&
        NoCheats() &&
        g_rescue_difficulty >= DIFFICULTY_MEDIUM &&
        g_rescue_lives_option == 4 &&
        once(g_event == 24) &&
        NeverUsedSubWeapons() &&
        ContinueLimit()
)

// FIX: continues detected via the out of lives flag bit (comparing the whole flags value broke on USB Port 2)
achievement(
    id=248509,
    title="A Legend in Lukano's History Books",
    description="Complete Rescue Mission on Very Hard Difficulty without continuing (4 Lives)",
    points=50,
    trigger=
        RescueStoryComplete() &&
        NoCheats() &&
        g_rescue_difficulty == DIFFICULTY_VERY_HARD &&
        once(g_event == 0) &&
        never(OutOfLives())
)

// ----------------------------------------------------------------------------------------------
// Crisis Missions
// ----------------------------------------------------------------------------------------------

CRISIS_MISSIONS = [
    {
        "id": 248510,
        "title": "Crisis Mission 1-1",
        "description": "Complete Day 1, Mission 1 in Crisis Mission Mode",
        "points": 2,
        "day": 1,
        "mission": 1,
        "goal": g_cm_kills == 30,
        "check_lives": false,
        "gold_id": 274825,
        "gold_title": "Crisis Mission 1-1: Gold",
        "gold_description": "Complete Day 1, Mission 1 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 66000,
    },
    {
        "id": 248511,
        "title": "Crisis Mission 1-2",
        "description": "Complete Day 1, Mission 2 in Crisis Mission Mode",
        "points": 2,
        "day": 1,
        "mission": 2,
        "goal": g_cm_kills >= 28,
        "check_lives": true,
        "gold_id": 274826,
        "gold_title": "Crisis Mission 1-2: Gold",
        "gold_description": "Complete Day 1, Mission 2 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 54000,
    },
    {
        "id": 248512,
        "title": "Crisis Mission 1-3",
        "description": "Complete Day 1, Mission 3 in Crisis Mission Mode",
        "points": 3,
        "day": 1,
        "mission": 3,
        "goal": g_cm_kills == 1,
        "check_lives": false,
        "gold_id": 274827,
        "gold_title": "Crisis Mission 1-3: Gold",
        "gold_description": "Complete Day 1, Mission 3 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 13000,
    },
    {
        "id": 248513,
        "title": "Crisis Mission 1-4",
        "description": "Complete Day 1, Mission 4 in Crisis Mission Mode",
        "points": 3,
        "day": 1,
        "mission": 4,
        "goal": g_cm_score >= 25000,
        "check_lives": true,
        "gold_id": 274828,
        "gold_title": "Crisis Mission 1-4: Gold",
        "gold_description": "Complete Day 1, Mission 4 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 45000,
    },
    {
        "id": 248514,
        "title": "Crisis Mission 1-5",
        "description": "Complete Day 1, Mission 5 in Crisis Mission Mode",
        "points": 3,
        "day": 1,
        "mission": 5,
        "goal": g_cm_kills == 9,
        "check_lives": false,
        "gold_id": 274829,
        "gold_title": "Crisis Mission 1-5: Gold",
        "gold_description": "Complete Day 1, Mission 5 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 58000,
    },
    {
        "id": 248515,
        "title": "Crisis Mission 1-6",
        "description": "Complete Day 1, Mission 6 in Crisis Mission Mode",
        "points": 3,
        "day": 1,
        "mission": 6,
        "goal": g_cm_kills == 25,
        "check_lives": false,
        "gold_id": 274830,
        "gold_title": "Crisis Mission 1-6: Gold",
        "gold_description": "Complete Day 1, Mission 6 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 69000,
    },
    {
        "id": 248516,
        "title": "Crisis Mission 1-7",
        "description": "Complete Day 1, Mission 7 in Crisis Mission Mode",
        "points": 4,
        "day": 1,
        "mission": 7,
        "goal": g_cm_kills == 5,
        "check_lives": false,
        "gold_id": 274831,
        "gold_title": "Crisis Mission 1-7: Gold",
        "gold_description": "Complete Day 1, Mission 7 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 7000,
    },
    {
        "id": 248517,
        "title": "Crisis Mission 1-EX",
        "description": "Complete Day 1, Mission EX in Crisis Mission Mode",
        "points": 5,
        "day": 1,
        "mission": 8,
        "goal": g_cm_combo >= 65,
        "check_lives": false,
        "gold_id": 274832,
        "gold_title": "Crisis Mission 1-EX: Gold",
        "gold_description": "Complete Day 1, Mission EX in Crisis Mission Mode with a Gold Medal",
        "gold_points": 10,
        "gold_score": 99000,
    },
    {
        "id": 248518,
        "title": "Crisis Mission 2-1",
        "description": "Complete Day 2, Mission 1 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 1,
        "goal": g_cm_kills == 31,
        "check_lives": false,
        "gold_id": 274833,
        "gold_title": "Crisis Mission 2-1: Gold",
        "gold_description": "Complete Day 2, Mission 1 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 57000,
    },
    {
        "id": 248519,
        "title": "Crisis Mission 2-2",
        "description": "Complete Day 2, Mission 2 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 2,
        "goal": g_cm_kills == 1,
        "check_lives": false,
        "gold_id": 274834,
        "gold_title": "Crisis Mission 2-2: Gold",
        "gold_description": "Complete Day 2, Mission 2 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 26000,
    },
    {
        "id": 248520,
        "title": "Crisis Mission 2-3",
        "description": "Complete Day 2, Mission 3 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 3,
        "goal": g_cm_score >= 30000,
        "check_lives": true,
        "gold_id": 274835,
        "gold_title": "Crisis Mission 2-3: Gold",
        "gold_description": "Complete Day 2, Mission 3 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 90000,
    },
    {
        "id": 248521,
        "title": "Crisis Mission 2-4",
        "description": "Complete Day 2, Mission 4 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 4,
        "goal": g_cm_kills == 25,
        "check_lives": true,
        "gold_id": 274836,
        "gold_title": "Crisis Mission 2-4: Gold",
        "gold_description": "Complete Day 2, Mission 4 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 81000,
    },
    {
        "id": 248522,
        "title": "Crisis Mission 2-5",
        "description": "Complete Day 2, Mission 5 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 5,
        "goal": g_cm_kills == 1,
        "check_lives": false,
        "gold_id": 274837,
        "gold_title": "Crisis Mission 2-5: Gold",
        "gold_description": "Complete Day 2, Mission 5 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 18000,
    },
    {
        "id": 248523,
        "title": "Crisis Mission 2-6",
        "description": "Complete Day 2, Mission 6 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 6,
        "goal": g_cm_kills >= 31,
        "check_lives": true,
        "gold_id": 274838,
        "gold_title": "Crisis Mission 2-6: Gold",
        "gold_description": "Complete Day 2, Mission 6 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 69000,
    },
    {
        "id": 248524,
        "title": "Crisis Mission 2-7",
        "description": "Complete Day 2, Mission 7 in Crisis Mission Mode",
        "points": 5,
        "day": 2,
        "mission": 7,
        "goal": g_cm_kills == 6,
        "check_lives": false,
        "gold_id": 274839,
        "gold_title": "Crisis Mission 2-7: Gold",
        "gold_description": "Complete Day 2, Mission 7 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 19000,
    },
    {
        "id": 248525,
        "title": "Crisis Mission 2-EX",
        "description": "Complete Day 2, Mission EX in Crisis Mission Mode",
        "points": 10,
        "day": 2,
        "mission": 8,
        "goal": g_cm_kills >= 48,
        "check_lives": true,
        "gold_id": 274840,
        "gold_title": "Crisis Mission 2-EX: Gold",
        "gold_description": "Complete Day 2, Mission EX in Crisis Mission Mode with a Gold Medal",
        "gold_points": 10,
        "gold_score": 85000,
    },
    {
        "id": 248526,
        "title": "Crisis Mission 3-1",
        "description": "Complete Day 3, Mission 1 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 1,
        "goal": g_cm_kills == 44,
        "check_lives": false,
        "gold_id": 274841,
        "gold_title": "Crisis Mission 3-1: Gold",
        "gold_description": "Complete Day 3, Mission 1 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 69000,
    },
    {
        "id": 248527,
        "title": "Crisis Mission 3-2",
        "description": "Complete Day 3, Mission 2 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 2,
        "goal": g_cm_kills == 10,
        "check_lives": false,
        "gold_id": 274842,
        "gold_title": "Crisis Mission 3-2: Gold",
        "gold_description": "Complete Day 3, Mission 2 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 19000,
    },
    {
        "id": 248528,
        "title": "Crisis Mission 3-3",
        "description": "Complete Day 3, Mission 3 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 3,
        "goal": g_cm_kills == 1,
        "check_lives": false,
        "gold_id": 274843,
        "gold_title": "Crisis Mission 3-3: Gold",
        "gold_description": "Complete Day 3, Mission 3 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 74000,
    },
    {
        "id": 248529,
        "title": "Crisis Mission 3-4",
        "description": "Complete Day 3, Mission 4 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 4,
        "goal": g_cm_kills == 20,
        "check_lives": true,
        "gold_id": 274844,
        "gold_title": "Crisis Mission 3-4: Gold",
        "gold_description": "Complete Day 3, Mission 4 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 56000,
    },
    {
        "id": 248530,
        "title": "Crisis Mission 3-5",
        "description": "Complete Day 3, Mission 5 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 5,
        "goal": g_cm_kills == 17,
        "check_lives": false,
        "gold_id": 274845,
        "gold_title": "Crisis Mission 3-5: Gold",
        "gold_description": "Complete Day 3, Mission 5 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 53000,
    },
    {
        "id": 248531,
        "title": "Crisis Mission 3-6",
        "description": "Complete Day 3, Mission 6 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 6,
        "goal": g_cm_kills == 41,
        "check_lives": false,
        "gold_id": 274846,
        "gold_title": "Crisis Mission 3-6: Gold",
        "gold_description": "Complete Day 3, Mission 6 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 117000,
    },
    {
        "id": 248532,
        "title": "Crisis Mission 3-7",
        "description": "Complete Day 3, Mission 7 in Crisis Mission Mode",
        "points": 5,
        "day": 3,
        "mission": 7,
        "goal": g_cm_kills == 56,
        "check_lives": false,
        "gold_id": 274847,
        "gold_title": "Crisis Mission 3-7: Gold",
        "gold_description": "Complete Day 3, Mission 7 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 112000,
    },
    {
        "id": 248533,
        "title": "Crisis Mission 3-EX",
        "description": "Complete Day 3, Mission EX in Crisis Mission Mode",
        "points": 10,
        "day": 3,
        "mission": 8,
        "goal": g_cm_kills >= 64,
        "check_lives": true,
        "gold_id": 274848,
        "gold_title": "Crisis Mission 3-EX: Gold",
        "gold_description": "Complete Day 3, Mission EX in Crisis Mission Mode with a Gold Medal",
        "gold_points": 10,
        "gold_score": 165000,
    },
    {
        "id": 248534,
        "title": "Crisis Mission 4-1",
        "description": "Complete Day 4, Mission 1 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 1,
        "goal": g_cm_kills >= 50,
        "check_lives": true,
        "gold_id": 274849,
        "gold_title": "Crisis Mission 4-1: Gold",
        "gold_description": "Complete Day 4, Mission 1 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 79000,
    },
    {
        "id": 248535,
        "title": "Crisis Mission 4-2",
        "description": "Complete Day 4, Mission 2 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 2,
        "goal": g_cm_kills == 42,
        "check_lives": false,
        "gold_id": 274850,
        "gold_title": "Crisis Mission 4-2: Gold",
        "gold_description": "Complete Day 4, Mission 2 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 93000,
    },
    {
        "id": 248536,
        "title": "Crisis Mission 4-3",
        "description": "Complete Day 4, Mission 3 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 3,
        "goal": g_cm_kills == 13,
        "check_lives": false,
        "gold_id": 274851,
        "gold_title": "Crisis Mission 4-3: Gold",
        "gold_description": "Complete Day 4, Mission 3 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 44000,
    },
    {
        "id": 248537,
        "title": "Crisis Mission 4-4",
        "description": "Complete Day 4, Mission 4 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 4,
        "goal": g_cm_kills >= 46,
        "check_lives": true,
        "gold_id": 274852,
        "gold_title": "Crisis Mission 4-4: Gold",
        "gold_description": "Complete Day 4, Mission 4 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 99000,
    },
    {
        "id": 248538,
        "title": "Crisis Mission 4-5",
        "description": "Complete Day 4, Mission 5 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 5,
        "goal": g_cm_score >= 53000,
        "check_lives": true,
        "gold_id": 274853,
        "gold_title": "Crisis Mission 4-5: Gold",
        "gold_description": "Complete Day 4, Mission 5 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 91000,
    },
    {
        "id": 248539,
        "title": "Crisis Mission 4-6",
        "description": "Complete Day 4, Mission 6 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 6,
        "goal": g_cm_kills == 38,
        "check_lives": false,
        "gold_id": 274854,
        "gold_title": "Crisis Mission 4-6: Gold",
        "gold_description": "Complete Day 4, Mission 6 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 103000,
    },
    {
        "id": 248540,
        "title": "Crisis Mission 4-7",
        "description": "Complete Day 4, Mission 7 in Crisis Mission Mode",
        "points": 5,
        "day": 4,
        "mission": 7,
        "goal": g_cm_kills == 1,
        "check_lives": false,
        "gold_id": 274855,
        "gold_title": "Crisis Mission 4-7: Gold",
        "gold_description": "Complete Day 4, Mission 7 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 42000,
    },
    {
        "id": 248541,
        "title": "Crisis Mission 4-EX",
        "description": "Complete Day 4, Mission EX in Crisis Mission Mode",
        "points": 10,
        "day": 4,
        "mission": 8,
        "goal": g_cm_kills == 28,
        "check_lives": false,
        "gold_id": 274856,
        "gold_title": "Crisis Mission 4-EX: Gold",
        "gold_description": "Complete Day 4, Mission EX in Crisis Mission Mode with a Gold Medal",
        "gold_points": 10,
        "gold_score": 85000,
    },
    {
        "id": 248542,
        "title": "Crisis Mission 5-1",
        "description": "Complete Day 5, Mission 1 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 1,
        "goal": g_cm_kills == 62,
        "check_lives": false,
        "gold_id": 274857,
        "gold_title": "Crisis Mission 5-1: Gold",
        "gold_description": "Complete Day 5, Mission 1 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 96000,
    },
    {
        "id": 248543,
        "title": "Crisis Mission 5-2",
        "description": "Complete Day 5, Mission 2 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 2,
        "goal": g_cm_score >= 65000,
        "check_lives": true,
        "gold_id": 274858,
        "gold_title": "Crisis Mission 5-2: Gold",
        "gold_description": "Complete Day 5, Mission 2 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 80000,
    },
    {
        "id": 248544,
        "title": "Crisis Mission 5-3",
        "description": "Complete Day 5, Mission 3 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 3,
        "goal": g_cm_kills == 38,
        "check_lives": false,
        "gold_id": 274859,
        "gold_title": "Crisis Mission 5-3: Gold",
        "gold_description": "Complete Day 5, Mission 3 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 108000,
    },
    {
        "id": 248545,
        "title": "Crisis Mission 5-4",
        "description": "Complete Day 5, Mission 4 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 4,
        "goal": g_cm_kills == 23,
        "check_lives": false,
        "gold_id": 274860,
        "gold_title": "Crisis Mission 5-4: Gold",
        "gold_description": "Complete Day 5, Mission 4 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 65000,
    },
    {
        "id": 248546,
        "title": "Crisis Mission 5-5",
        "description": "Complete Day 5, Mission 5 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 5,
        "goal": g_cm_kills == 54,
        "check_lives": false,
        "gold_id": 274861,
        "gold_title": "Crisis Mission 5-5: Gold",
        "gold_description": "Complete Day 5, Mission 5 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 115000,
    },
    {
        "id": 248547,
        "title": "Crisis Mission 5-6",
        "description": "Complete Day 5, Mission 6 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 6,
        "goal": g_cm_kills >= 20,
        "check_lives": true,
        "gold_id": 274862,
        "gold_title": "Crisis Mission 5-6: Gold",
        "gold_description": "Complete Day 5, Mission 6 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 32000,
    },
    {
        "id": 248548,
        "title": "Crisis Mission 5-7",
        "description": "Complete Day 5, Mission 7 in Crisis Mission Mode",
        "points": 5,
        "day": 5,
        "mission": 7,
        "goal": g_cm_score >= 110000,
        "check_lives": true,
        "gold_id": 274863,
        "gold_title": "Crisis Mission 5-7: Gold",
        "gold_description": "Complete Day 5, Mission 7 in Crisis Mission Mode with a Gold Medal",
        "gold_points": 5,
        "gold_score": 153000,
    },
    {
        "id": 248549,
        "title": "Crisis Mission 5-EX",
        "description": "Complete Day 5, Mission EX in Crisis Mission Mode",
        "points": 10,
        "day": 5,
        "mission": 8,
        "goal": g_cm_ex_hits >= 50,
        "check_lives": true,
        "gold_id": 274864,
        "gold_title": "Crisis Mission 5-EX: Gold",
        "gold_description": "Complete Day 5, Mission EX in Crisis Mission Mode with a Gold Medal",
        "gold_points": 10,
        "gold_score": 51000,
    },
    {
        "id": 248550,
        "title": "Your Greatest Enemy...is yourself",
        "description": "Defeat Alan Dunaway and Wesley Lambert in Crisis Mission Mode",
        "points": 25,
        "day": 6,
        "mission": 1,
        "goal": g_cm_kills == 2,
        "check_lives": false,
        "gold_id": 274865,
        "gold_title": "Not Five. Or Seven. One...",
        "gold_description": "Defeat Alan Dunaway and Wesley Lambert in Crisis Mission mode and obtain a Gold Medal",
        "gold_points": 25,
        "gold_score": 198000,
    },
    {
        "id": 248551,
        "title": "Complete Liberation",
        "description": "Destroy the Missiles and complete Crisis Mission mode",
        "points": 25,
        "day": 6,
        "mission": 2,
        "goal": g_cm_kills == 6,
        "check_lives": false,
        "gold_id": 274866,
        "gold_title": "Complete Disarmament",
        "gold_description": "Destroy the Missiles in Crisis Mission mode and obtain a Gold Medal",
        "gold_points": 25,
        "gold_score": 41000,
    },
]

function CrisisMissionComplete(p) =>
    g_cm_day == p["day"] &&
    g_cm_mission == p["mission"] &&
    p["goal"] &&
    g_cm_result >= 1 &&
    optional(p["check_lives"], g_lives == 1)

for p in CRISIS_MISSIONS
{
    achievement(
        id=p["id"],
        title=p["title"],
        description=p["description"],
        points=p["points"],
        trigger=CrisisMissionComplete(p)
    )
}

for p in CRISIS_MISSIONS
{
    achievement(
        id=p["gold_id"],
        title=p["gold_title"],
        description=p["gold_description"],
        points=p["gold_points"],
        trigger=
            CrisisMissionComplete(p) &&
            g_cm_final_score >= p["gold_score"] &&
            once(prior(g_cm_final_score) != prev(g_cm_final_score)) &&
            never(g_cm_result == 0)
    )
}

// ----------------------------------------------------------------------------------------------
// Leaderboards
// ----------------------------------------------------------------------------------------------

leaderboard(
    id=44015,
    title="Arcade Story Mode High Score",
    description="Get the highest possible score in Arcade Story Mode",
    start=
        g_stage == 1 &&
        g_area == 1 &&
        g_event == 2 &&
        g_mode == MODE_ARCADE &&
        g_arcade_story_selected == 1 &&
        g_game_state == GAME_STATE_GAMEPLAY &&
        NoCheats(),
    cancel=g_game_state == GAME_STATE_MENU,
    submit=
        ArcadeStoryComplete(26) &&
        g_mode == MODE_ARCADE &&
        NoCheats(),
    value=g_score,
    format="VALUE"
)

ARCADE_TRIAL_LEADERBOARDS = [
    {"id": 44700, "stage": 1, "trial_stage": 1},
    {"id": 44704, "stage": 2, "trial_stage": 2},
    {"id": 44707, "stage": 3, "trial_stage": 4},
]

for p in ARCADE_TRIAL_LEADERBOARDS
{
    leaderboard(
        id=p["id"],
        title=format("Arcade Stage {0} High Score", p["stage"]),
        description=format("Get the highest possible score in Stage {0} of Arcade through One Stage Trial", p["stage"]),
        start=
            g_stage == p["stage"] &&
            g_area == 1 &&
            g_event == 2 &&
            g_mode == MODE_ARCADE &&
            g_story_selected == 1 &&
            g_arcade_trial_stage == p["trial_stage"] &&
            g_game_state == GAME_STATE_GAMEPLAY &&
            NoCheats(),
        cancel=g_game_state == GAME_STATE_MENU,
        submit=
            g_stage == p["stage"] &&
            g_area == 3 &&
            g_event == 8 &&
            g_mode == MODE_ARCADE &&
            g_arcade_trial_stage == p["trial_stage"] &&
            NoCheats(),
        value=g_score,
        format="VALUE"
    )
}

leaderboard(
    id=44712,
    title="Rescue Mission Story Mode High Score",
    description="Get the highest possible score in Rescue Mission Story Mode",
    start=
        g_stage == 1 &&
        g_rescue_stage == 1 &&
        g_mode == MODE_RESCUE &&
        g_event == 1 &&
        g_game_state == GAME_STATE_GAMEPLAY &&
        NoCheats(),
    cancel=g_game_state == GAME_STATE_MENU,
    submit=
        RescueStoryComplete() &&
        NoCheats(),
    value=g_score,
    format="VALUE"
)

RESCUE_TRIAL_LEADERBOARD_IDS = [44717, 44721, 44735, 44739, 44743, 44748, 44753, 44757, 44761, 44765, 44768, 44772, 44776, 44783]

for i in range(0, length(RESCUE_TRIAL_LEADERBOARD_IDS) - 1)
{
    stage = i + 1
    leaderboard(
        id=RESCUE_TRIAL_LEADERBOARD_IDS[i],
        title=format("Rescue Mission Stage {0} High Score", stage),
        description=format("Get the highest possible score in Stage {0} of Rescue Mission through One Stage Trial", stage),
        start=
            g_stage == stage &&
            g_rescue_stage == stage &&
            g_mode == MODE_RESCUE_TRIAL &&
            g_event == 2 &&
            g_game_state == GAME_STATE_GAMEPLAY &&
            NoCheats(),
        cancel=g_game_state == GAME_STATE_MENU,
        submit=
            g_stage == stage &&
            g_rescue_stage == stage &&
            g_event >= 3 &&
            g_mode == MODE_RESCUE_TRIAL &&
            g_stage_state == if_else(stage == 12 || stage == 14, 126, 108) &&
            NoCheats(),
        value=g_score,
        format="VALUE"
    )
}

// ----------------------------------------------------------------------------------------------
// Rich Presence
// ----------------------------------------------------------------------------------------------

rp_level = {
    0x00: "the menus",
    0x01: "Stage 1",
    0x02: "Stage 2",
    0x03: "Stage 3",
}

rp_area = {
    0x00: "ready to start their mission!",
    0x01: "Area 1",
    0x02: "Area 2",
    0x03: "Area 3",
}

rp_rescue = {
    0x00: "the menus, ready to start her mission!",
    0x01: "Rescue Mission Stage 1",
    0x02: "Rescue Mission Stage 2",
    0x03: "Rescue Mission Stage 3",
    0x04: "Rescue Mission Stage 4",
    0x05: "Rescue Mission Stage 5",
    0x06: "Rescue Mission Stage 6",
    0x07: "Rescue Mission Stage 7",
    0x08: "Rescue Mission Stage 8",
    0x09: "Rescue Mission Stage 9",
    0x0a: "Rescue Mission Stage 10",
    0x0b: "Rescue Mission Stage 11",
    0x0c: "Rescue Mission Stage 12",
    0x0d: "Rescue Mission Stage 13",
    0x0e: "Rescue Mission Stage 14",
}

rp_day = {
    0x00: "Selecting a Day",
    0x01: "Day 1",
    0x02: "Day 2",
    0x03: "Day 3",
    0x04: "Day 4",
    0x05: "Day 5",
    0x06: "Final Day",
}

rp_stage = {
    0x00: "Selecting a Mission",
    0x01: "Mission 1",
    0x02: "Mission 2",
    0x03: "Mission 3",
    0x04: "Mission 4",
    0x05: "Mission 5",
    0x06: "Mission 6",
    0x07: "Mission 7",
    0x08: "Mission EX",
}

rp_weapon = {
    0x00: "Handgun",
    0x01: "Machine Gun",
    0x02: "Shotgun",
    0x03: "Grenade Launcher",
    0x04: "Sniper Rifle",
}

rp_difficulty = {
    0x00: "Very Easy",
    0x01: "Easy",
    0x02: "Medium",
    0x03: "Hard",
    0x04: "Very Hard",
}

// The existing rich presence reads these mode values as 16-bit
function RPMode(addr, value) => word(addr) == value

rich_presence_conditional_display(
    RPMode(0x1f1ae14, 1) && RPMode(0x1f1ae54, 1),
    "Alan and Wesley are in {0}, {1} |Mode: Story| |Weapon Selected: {2}| |Difficulty: {3}| |Lives: {4}| |Score: {5}|",
    rich_presence_lookup("Level", g_stage, rp_level),
    rich_presence_lookup("Area", g_area, rp_area),
    rich_presence_lookup("Weapon", g_weapon, rp_weapon),
    rich_presence_lookup("Difficulty", g_difficulty, rp_difficulty),
    rich_presence_value("Value", g_lives),
    rich_presence_value("Value", g_score)
)

rich_presence_conditional_display(
    RPMode(0x1f1ae14, 1) && RPMode(0x1f1ae59, 1),
    "Alan and Wesley are in {0}, {1} |Mode: One Stage Trial| |Weapon Selected: {2}| |Difficulty: {3}| |Lives: {4}| |Score: {5}|",
    rich_presence_lookup("Level", g_stage, rp_level),
    rich_presence_lookup("Area", g_area, rp_area),
    rich_presence_lookup("Weapon", g_weapon, rp_weapon),
    rich_presence_lookup("Difficulty", g_difficulty, rp_difficulty),
    rich_presence_value("Value", g_lives),
    rich_presence_value("Value", g_score)
)

rich_presence_conditional_display(
    RPMode(0x1f1ae14, 2) && RPMode(0x1f1ae54, 1),
    "Alicia is in {0} |Mode: Story| |Weapon Selected: {1}| |Difficulty: {2}| |Lives: {3}| |Score: {4}|",
    rich_presence_lookup("Rescue", g_stage, rp_rescue),
    rich_presence_lookup("Weapon", g_weapon, rp_weapon),
    rich_presence_lookup("Difficulty", g_rescue_difficulty, rp_difficulty),
    rich_presence_value("Value", g_lives),
    rich_presence_value("Value", g_score)
)

rich_presence_conditional_display(
    RPMode(0x1f1ae14, 7) && RPMode(0x1f1ae55, 1),
    "Alicia is in {0} |Mode: One Stage Trial| |Weapon Selected: {1}| |Difficulty: {2}| |Lives: {3}| |Score: {4}|",
    rich_presence_lookup("Rescue", g_stage, rp_rescue),
    rich_presence_lookup("Weapon", g_weapon, rp_weapon),
    rich_presence_lookup("Difficulty", g_rescue_difficulty, rp_difficulty),
    rich_presence_value("Value", g_lives),
    rich_presence_value("Value", g_score)
)

rich_presence_conditional_display(
    RPMode(0x1f1ae30, 5),
    "The VSSE Trainee is completing their training in Crisis Mission mode! |{0}| |{1}|",
    rich_presence_lookup("Day", g_cm_menu_day, rp_day),
    rich_presence_lookup("Stage", g_cm_menu_mission, rp_stage)
)

rich_presence_display("In the menus")
