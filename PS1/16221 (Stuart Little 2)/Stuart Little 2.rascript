// Stuart Little 2
// #ID = 16221
//
// PS1, NTSC-U SCUS-94669. Original set and rich presence by BrunoKiko; this script is the
// static-address rewrite described in AUDIT.md. Achievement IDs, titles, points and types are
// unchanged. No badges are given, so each achievement keeps its cached (published) badge.
//
// Every address below is static: EXE .data or BSS (cleared at boot, 0x0b8764-0x0d96f8), except the
// Falcon hit counter and defeat flag, which live in the LEVEL7 code overlay. The game loads each
// level's code overlay (*.BIN) at 0x0d9924. Those two are only read while the level ID says LEVEL7 is
// the current level.
//
// Changes from the published logic:
//   - "in level X" guards read the level ID instead of overlay code bytes (0x0e0db6 / 0x0e0dba)
//   - tutorial: level ID 0x0c instead of leftover opening-cinematic code at 0x0e0db6, and the final
//     message's ID instead of a hit latched on the text box's line counts
//   - Fight and Flight: level ID 0x0b instead of the heap value at 0x1202dc, and the defeat
//     sequence flag instead of hits
//   - save-load guards: "previous frame was not the front end" instead of the front end's
//     menu variable (0x0e0db6 == 0xFF, memory-card dialog)
//   - level collection achievements are single-frame checks: no hit counts or ResetIf
//   - values the game reads and writes as 16-bit are read as 16-bit (text box, Falcon hits, ammo)

// ============================================================================
// Utility
// ============================================================================

function if_else(cond, a, b)
{
    if cond
        return a
    return b
}

// ============================================================================
// Constants
// ============================================================================

// Level IDs (g_level, 0x0b7990) and the overlay each one loads. Not listed: 0x01 HUB, 0x02-0x04 attract
// demos (DEMO1-3), 0x0d LEVEL9 (credits), 0x0e LEVEL10 (opening cinematic).
// New Game runs 0x0e -> LEVEL_TUTORIAL -> LEVEL_DOWNSTAIRS.
LEVEL_FRONT_END = 0x00        // FRONTEND
LEVEL_HUB = 0x01
LEVEL_ATTRACT_1 = 0x02
LEVEL_ATTRACT_2 = 0x03
LEVEL_ATTRACT_3 = 0x04
LEVEL_DOWNSTAIRS = 0x05       // LEVEL1
LEVEL_CENTRAL_PARK = 0x06     // LEVEL2
LEVEL_UPSTAIRS = 0x07         // LEVEL3
LEVEL_SEWERS = 0x08           // LEVEL4
LEVEL_BACK_ALLEYS = 0x09      // LEVEL5
LEVEL_GARBAGE_BARGE = 0x0A    // LEVEL6
LEVEL_FALCON_BOSS = 0x0B      // LEVEL7
LEVEL_TUTORIAL = 0x0C         // LEVEL8
LEVEL_CREDITS = 0x0D
LEVEL_OPENING = 0x0E

// Levels with collectibles (Downstairs .. Garbage Barge)
LEVELS = range(LEVEL_DOWNSTAIRS, LEVEL_GARBAGE_BARGE)

// Message IDs (text bank << 10 | index)
MSG_TRAINING_COMPLETE = 0x301A    // "Well done Stuart! You have completed your training, ..."

// ============================================================================
// Memory: structs
// ============================================================================

// Dialogue text box (0x0c7700). The game reads and writes these fields as s16.
function TextBox(addr)
{
    obj = {
        "lines": word(addr + 0x06),    // line count of the current message + 1
        "scroll": word(addr + 0x08)    // first line shown; +1 per scroll
    }

    return obj
}

// Per-level save record (4 bytes). The flags are a u16, but every bit in use is in the low byte.
function LevelStats(addr)
{
    obj = {
        "key": bit0(addr),                                  // Golden Key
        "rings": [bit2(addr), bit3(addr), bit4(addr),       // the six Jeweled Rings
                  bit5(addr), bit6(addr), bit7(addr)],
        "blocks": byte(addr + 2),                           // Face Blocks, 0-6
        "biscuits": byte(addr + 3)                          // Cat Biscuits, 0-80
    }

    return obj
}

// Live save data (0x0c7718, 0x50 bytes). Collectibles only change during gameplay; New Game and
// the attract demos zero it; a memory-card load copies a whole save in one frame (front end only).
function SaveData(addr)
{
    clapper_flags = addr + 0x12    // u16: bit0-5 = Clapper Board of levels 5-10, bit6 = Falcon defeated

    levels = {}
    clappers = {}
    for lvl in LEVELS
    {
        levels[lvl] = LevelStats(addr + 0x10 + 4 * lvl)
        clappers[lvl] = bit(lvl - LEVEL_DOWNSTAIRS, clapper_flags)
    }

    obj = {
        "ammo": word(addr + 0x10),                  // ammo / throwables, 0-99 ("fruits")
        "clappers": clappers,
        "falcon_defeated": bit6(clapper_flags),
        "levels": levels
    }

    return obj
}

// Player stats (0x0ca088, 0x1c bytes)
function PlayerStats(addr)
{
    obj = {
        "lives": byte(addr + 0x11),
        "health": byte(addr + 0x12),
        "max_health": byte(addr + 0x13)
    }

    return obj
}

// ============================================================================
// Memory: game variables
// ============================================================================

// [32-bit] current level ID; only written by SetLevel (0x8005873c).
// Loading a save changes it from 0 to the saved level (0x01 or 0x05-0x0b) on the same frame the
// save is copied into g_save, so prev(g_level) == LEVEL_FRONT_END marks that frame.
g_level = dword(0x0B7990)

// [16-bit] Falcon hits taken, 0-5 (5 = defeated). LEVEL7 overlay: only meaningful while
// g_level == LEVEL_FALCON_BOSS.
g_falcon_hits = word(0x0E4DF6)

// [8-bit] Falcon defeat sequence started. LEVEL7 overlay: 0 when the level loads, set to 1 once, on the
// same frame as the "Falcon defeated" Clapper bit, shortly after the fifth hit.
g_falcon_defeat_started = byte(0x0E4DE9)

// [16-bit] current dialogue message ID; only written by FUN_80055c70 when a message is queued,
// on the same frame the text box opens (and resets its scroll position to 0)
g_message = word(0x0B8D9C)

g_text_box = TextBox(0x0C7700)
g_save = SaveData(0x0C7718)
g_player = PlayerStats(0x0CA088)

// ============================================================================
// Shared conditions
// ============================================================================

// Not the frame on which a memory-card load arrives from the front end. Level ID 0 is only ever
// the front end, and a load sets the saved level on the same frame it copies the save data.
function not_load_frame() => prev(g_level) != LEVEL_FRONT_END

// In the level, and not the load frame. Collectibles only change in gameplay, so a one-frame
// check needs no hit counts or resets.
function in_level(lvl) => g_level == lvl && not_load_frame()

function ring_count(stats) => sum_of(stats["rings"], r => r)

function total_rings(levels) => sum_of(levels, l => ring_count(g_save["levels"][l]))

function level_complete(lvl)
{
    stats = g_save["levels"][lvl]
    return stats["biscuits"] == 80 && stats["blocks"] == 6 && g_save["clappers"][lvl] == 1 &&
           stats["key"] == 1 && all_of(stats["rings"], r => r == 1)
}

function levels_through(lvl)
{
    result = []
    for l in LEVELS
    {
        if (l <= lvl)
        {
            array_push(result, l)
        }
    }

    return result
}

// ============================================================================
// Tutorial
// ============================================================================

// Margalo's final tutorial message, scrolled once. "Quit Training" never shows it.
achievement(
    id=108070,
    title="I'm Margalo. Just Margalo.",
    description="Finish the tutorial",
    type="progression",
    points=5,  
    trigger=
        prev(g_level) == LEVEL_TUTORIAL &&
        g_level == LEVEL_DOWNSTAIRS &&
        g_message == MSG_TRAINING_COMPLETE
)

// ============================================================================
// Levels
// ============================================================================

// "progression": the ring-total achievement that unlocks the next level. Rings are counted over the
// levels open at that point, matching the published logic.
LEVEL_PARAMS = [
    {
        "level": LEVEL_DOWNSTAIRS,
        "name": "Downstairs",
        "biscuits": {
            "id": 108071,
            "title": "We've Got Fish at Home"
        },
        "blocks": {
            "id": 108072,
            "title": "Home Is Where the Hearth Is"
        },
        "key": {
            "id": 108073,
            "title": "Aureate Access"
        },
        "rings": {
            "id": 108074,
            "title": "Yo Ho Ho and a Bottle of Milk"
        },
        "clapper": {
            "id": 108076,
            "title": "Just Walking Out That Door Is an Adventure"
        },
        "progression": {
            "id": 108075,
            "title": "This Is Cool. All My Brother Does Is Jam Crayons up His Nose!",
            "rings": 2,
            "unlocks": "Central Park"
        },
        "full": {
            "id": 108077,
            "title": "Housekeeping Duties",
        }
    },
    {
        "level": LEVEL_CENTRAL_PARK,
        "name": "Central Park",
        "biscuits": {
            "id": 108082,
            "title": "One Fish in the Hand and Two in the Lake"
        },
        "blocks": {
            "id": 108081,
            "title": "Faceless Fountain"
        },
        "key": {
            "id": 108080,
            "title": "Playground Portal"
        },
        "rings": {
            "id": 108079,
            "title": "Flowerbed Freebooter"
        },
        "clapper": {
            "id": 108083,
            "title": "Pass Me the Ball, Lame-O! Come On!"
        },
        "progression": {
            "id": 108078,
            "title": "I Caught a Cold While Sleeping",
            "rings": 6,
            "unlocks": "Upstairs"
        },
        "full": {
            "id": 108084,
            "title": "Community Service",
        }
    },
    {
        "level": LEVEL_UPSTAIRS,
        "name": "Upstairs",
        "biscuits": {
            "id": 108089,
            "title": "House Catfish"
        },
        "blocks": {
            "id": 108088,
            "title": "Grandface Block"
        },
        "key": {
            "id": 108087,
            "title": "Library Locket"
        },
        "rings": {
            "id": 108086,
            "title": "Bookshelf Buccaneer"
        },
        "clapper": {
            "id": 108090,
            "title": "When You're Friends with Stuart Little, You're Friends for Life"
        },
        "progression": {
            "id": 108085,
            "title": "Someone That You and I Love Has Volunteered to Go Down the Drain",
            "rings": 10,
            "unlocks": "Sewers"
        },
        "full": {
            "id": 108091,
            "title": "Pajama Party",
        }
    },
    {
        "level": LEVEL_SEWERS,
        "name": "Sewers",
        "biscuits": {
            "id": 108096,
            "title": "Finding Snowbell"
        },
        "blocks": {
            "id": 108095,
            "title": "Facing My Fears"
        },
        "key": {
            "id": 108094,
            "title": "Quelaag's Domain"
        },
        "rings": {
            "id": 108093,
            "title": "Sewer Looter"
        },
        "clapper": {
            "id": 108097,
            "title": "You Let Our Son Go Down the Kitchen Drain?!"
        },
        "progression": {
            "id": 108092,
            "title": "Eat My Feathers, You Vile Buzzard!",
            "rings": 16,
            "unlocks": "Back Alleys"
        },
        "full": {
            "id": 108098,
            "title": "Sanitation Superhero",
        }
    },
    {
        "level": LEVEL_BACK_ALLEYS,
        "name": "Back Alleys",
        "biscuits": {
            "id": 108110,
            "title": "Cat Got Your Sushi"
        },
        "blocks": {
            "id": 108109,
            "title": "Warehouse Blockade"
        },
        "key": {
            "id": 108108,
            "title": "Trashcan Treasure"
        },
        "rings": {
            "id": 108107,
            "title": "Plundering the Hidden Stash"
        },
        "clapper": {
            "id": 108111,
            "title": "Where Are You? How Are You? Did You Find Her? Are You All Right?"
        },
        "progression": {
            "id": 108099,
            "title": "You've Got Guts, Spunk and Moxie!",
            "rings": 22,
            "unlocks": "Garbage Barge"
        },
        "full": {
            "id": 108112,
            "title": "Backstreet Mouse",
        }
    },
    {
        "level": LEVEL_GARBAGE_BARGE,
        "name": "Garbage Barge",
        "biscuits": {
            "id": 108103,
            "title": "No Fish Goes to Waste"
        },
        "blocks": {
            "id": 108102,
            "title": "Face Hunting Excellence"
        },
        "key": {
            "id": 108101,
            "title": "Captain's Keepsake"
        },
        "rings": {
            "id": 108100,
            "title": "Rubbish Raider"
        },
        "clapper": {
            "id": 108104,
            "title": "Little Tony Falcon"
        },
        "progression": {
            "id": 108106,
            "title": "If We Get Out of This, I'm Sticking to Painting and Dancing",
            "rings": 30,
            "unlocks": "Falcon Boss"
        },
        "full": {
            "id": 108105,
            "title": "Garbarge 4000",
        }
    }
]

for level_param in LEVEL_PARAMS
{
    lvl = level_param["level"]
    name = level_param["name"]
    stats = g_save["levels"][lvl]
    clapper = g_save["clappers"][lvl]

    // Collect all biscuits
    MAX_BISCUITS = 80
    params = level_param["biscuits"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Collect every Cat Biscuit in {0}", name),
        points=5, 
        trigger=
            in_level(lvl) &&
            prev(stats["biscuits"]) == MAX_BISCUITS - 1 &&
            stats["biscuits"] == MAX_BISCUITS
    )

    // Collect all blocks
    MAX_BLOCKS = 6
    params = level_param["blocks"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Gather every Face Block in {0}", name),
        points=5, 
        trigger=
            in_level(lvl) &&
            prev(stats["blocks"]) == MAX_BLOCKS - 1 &&
            stats["blocks"] == MAX_BLOCKS
    )

    // Collect the key
    params = level_param["key"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Find the Golden Key in {0}", name),
        points=5, 
        trigger=
            in_level(lvl) &&
            prev(stats["key"]) < stats["key"]
    )

    // Collect all rings
    params = level_param["rings"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Round up all 6 Jeweled Rings in {0}", name),
        points=5,
        trigger=
            in_level(lvl) &&
            sum_of(stats["rings"], prev) == length(stats["rings"]) - 1 &&
            all_of(stats["rings"], r => r == 1)
    )

    // Collect the clapper
    params = level_param["clapper"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Find the Clapper Board in {0}", name),
        points=5,
        trigger=
            in_level(lvl) &&
            prev(clapper) < clapper
    )

    // Unlock the next level
    params = level_param["progression"]
    description = format("Obtain {0} Jeweled Rings in total and unlock {1}", params["rings"], params["unlocks"])
    counted = levels_through(lvl)
    achievement(
        id=params["id"],
        title=params["title"],
        description=description,
        type="progression", 
        points=5, 
        trigger=
            not_load_frame() &&
            prev(total_rings(counted)) == params["rings"] - 1 &&
            total_rings(counted) == params["rings"]
    )

    // Full completion in level
    params = level_param["full"]
    achievement(
        id=params["id"],
        title=params["title"],
        description=format("Achieve 100% completion in {0}", level_param["name"]),
        points=10, 
        trigger=
            in_level(lvl) &&
            __ornext(!prev(level_complete(lvl))) &&
            level_complete(lvl)
    )
}

// ============================================================================
// Falcon Boss and 100%
// ============================================================================

// The frame the defeat sequence starts (after the fifth hit). Unlike the "Falcon defeated" Clapper bit,
// this flag starts at 0 every time LEVEL7 loads, so a replay of the fight can still award it.
achievement(
    title = "Fight and Flight", description = "Save Margalo from the villainous Falcon",
    points = 10, type = "win_condition", id = 108113,
    trigger = g_level == LEVEL_FALCON_BOSS && g_falcon_hits == 5 &&
              prev(g_falcon_defeat_started) == 0 && g_falcon_defeat_started == 1
)

// 100 points: 6 Clapper Boards, Falcon defeated (10), 6 x all biscuits, 6 x (key + 6 rings),
// 6 x face blocks (0-6 each). Same total the game computes (FUN_80070834).
function completion() =>
    sum_of(LEVELS, l => g_save["clappers"][l]) + g_save["falcon_defeated"] * 10 +
    sum_of(LEVELS, l => g_save["levels"][l]["biscuits"] / 80) +
    sum_of(LEVELS, l => g_save["levels"][l]["key"] + ring_count(g_save["levels"][l])) +
    sum_of(LEVELS, l => g_save["levels"][l]["blocks"])

achievement(
    id = 108114,
    title = "You're as Big as You Feel!",
    description = "Get every collectible in the game and defeat the villainous falcon",
    points = 25, 
    trigger=
        measured(completion() == 100, when = not_load_frame(), format = "percent") &&
        prev(completion()) < 100
)

// ============================================================================
// Rich presence (original by BrunoKiko 08/10/2021)
// ============================================================================

rp_level_lookup = {
    LEVEL_DOWNSTAIRS: "Downstairs",
    LEVEL_CENTRAL_PARK: "Central Park",
    LEVEL_UPSTAIRS: "Upstairs",
    LEVEL_SEWERS: "the Sewers",
    LEVEL_BACK_ALLEYS: "the Back Alleys",
    LEVEL_GARBAGE_BARGE: "the Garbage Barge",
    LEVEL_TUTORIAL: "the Garden",
}


rich_presence_conditional_display(
    g_level == LEVEL_FRONT_END,
    "Driving around in the main menu"
)
rich_presence_conditional_display(
    g_level == LEVEL_HUB,
    "Visiting Snowball"
)
rich_presence_conditional_display(
    g_level >= LEVEL_ATTRACT_1 && g_level <= LEVEL_ATTRACT_3,
    "Dreaming of what Stuart could be"
)
rich_presence_conditional_display(
    g_level >= LEVEL_DOWNSTAIRS && g_level <= LEVEL_GARBAGE_BARGE || g_level == LEVEL_TUTORIAL,
    "Exploring {0} [🐭 {1}] [❤️ {2}/{3}]",
    rich_presence_lookup("Level", g_level, rp_level_lookup, "the Grey"),
    rich_presence_value("Lives", g_player["lives"]),
    rich_presence_value("HP", g_player["health"]),
    rich_presence_value("MaxHP", g_player["max_health"])
)
rich_presence_conditional_display(
    g_level == LEVEL_FALCON_BOSS,
    "Fighting the Falcon! [🐭 {0}] [❤️ {1}/{2}]",
    rich_presence_value("Lives", g_player["lives"]),
    rich_presence_value("HP", g_player["health"]),
    rich_presence_value("MaxHP", g_player["max_health"])
)
rich_presence_conditional_display(
    g_level == LEVEL_CREDITS,
    "Stuart has saved Margalo!"
)
rich_presence_conditional_display(
    g_level == LEVEL_OPENING,
    "Waking up"
)
rich_presence_display(
    "Playing Stuart Little 2"
)