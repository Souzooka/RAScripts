// ~Demo~ Need for Speed: Most Wanted
// #ID = 19438
//
// Static-memory rewrite: every memory reference starts at an address inside the
// executable's .data/.bss and reaches heap objects through pointers only.
// No kernel-memory or fixed heap addresses are used.
//
// Two executables are supported. They are the same code (identical object layouts)
// linked at different addresses:
//   standalone  SLUS_291.55 (standalone demo disc, change 165598, 2005-07-27)
//   FRWL        NFS.ELF     (demo on "007: From Russia with Love", 2005-09-24)
// Each asset gets one alt group per build, gated on a read-only marker string.

// ============================================================================
// Builds: static anchors per executable
// ============================================================================

BUILDS = [
    {
        "check":       0x4AA790,   // "SLUS" of the "SLUS_21267" string in .rodata
        "fe_db":       0x5215BC,   // [32-bit] FEDatabase*
        "race_status": 0x522B54,   // [32-bit] GRaceStatus*
        "race_db":     0x522B6C,   // [32-bit] GRaceDatabase*
        "race_map":    0x522B70,   // std::map: +4 header node*, +8 element count
        "simables":    0x525BA8,   // +4 = begin of sorted vector<{ISimable*, handle}>
        "pursuit":     0x52DC6C,   // [32-bit] speech pursuit tracker*
        "sim_time":    0x556628,   // [Float] simulation time
    },
    {
        "check":       0x4AAD90,
        "fe_db":       0x521B3C,
        "race_status": 0x5230D4,
        "race_db":     0x5230EC,
        "race_map":    0x5230F0,
        "simables":    0x526078,
        "pursuit":     0x52E13C,
        "sim_time":    0x556AA8,
    },
]

function is_build(b) => ascii_string_equals(b["check"], "SLUS_21267")

// ============================================================================
// Static anchors
// ============================================================================

function race_status(b) => dword(b["race_status"])               // 0 when no world is loaded
function race_database(b) => dword(b["race_db"])
function race_map_header(b) => dword(b["race_map"] + 0x04)
function fe_database(b) => dword(b["fe_db"])
function simable_table(b) => dword(b["simables"] + 0x04)         // lowest handle (first entry) = player
function pursuit_tracker(b) => dword(b["pursuit"])
function sim_time(b) => float(b["sim_time"])

// ============================================================================
// Race status (player = racer slot 0, at GRaceStatus+0x30)
// ============================================================================

function race_status_stable(b) => race_status(b) != 0 && race_status(b) == prev(race_status(b))

function player_handle(b) => dword(race_status(b) + 0x30)
function player_position(b) => dword(race_status(b) + 0x40)
function player_progress(b) => float(race_status(b) + 0x44)       // 0.0 - 100.0
function player_finished(b) => dword(race_status(b) + 0x54)       // 1 = finished / post-race pursuit
function task_timer(b) => float(race_status(b) + 0x0C58)          // Lua SetTaskTime

// master race timer {start, accumulated, running} at GRaceStatus+0xC48
function race_timer_start(b) => float(race_status(b) + 0x0C48)
function race_timer_accumulated(b) => float(race_status(b) + 0x0C4C)
function race_timer_running(b) => dword(race_status(b) + 0x0C50)

function crossed_finish_line(b) => prev(player_progress(b)) < 100.0 && player_progress(b) == 100.0

// task timer has just counted down to zero
function task_timer_expired(b) =>
    prev(task_timer(b)) > 0.0 && task_timer(b) <= 0.0 && race_timer_accumulated(b) != 0.0

// ============================================================================
// Current event: low 32 bits of the event's race attribute key
// [[[[[GRaceDatabase]+0x2C startup race]+0x4 attrib]+0x4 custom collection]+0x10 parent]+0x20
// (persists through the post-race pursuit)
// ============================================================================

EVENT_TOLLBOOTH = 0x11B4832B   // Event 1 - Tollbooth Time Trial
EVENT_SPRINT    = 0x3FBB585E   // Event 2 - Sprint Race
EVENT_RIVAL     = 0x0AC9EB6E   // Event 3 - Blacklist #16 Rog

function event_key(b) =>
    dword(dword(dword(dword(dword(race_database(b) + 0x2C) + 0x04) + 0x04) + 0x10) + 0x20)

function in_event(b, key) => event_key(b) == key
function in_event_1_or_2(b) => in_event(b, EVENT_TOLLBOOTH) || in_event(b, EVENT_SPRINT)

// ============================================================================
// Player vehicle: low 32 bits of the vehicle attribute key
// [[[simable table]+0]+0x90 attrib collection]+0x20
// Stock cars (BMW, RX-8) use the model collection directly; the demo builds the
// Cayman as a derived car whose collection has a generated key and whose parent
// (+0x10) is the "caymans" model, so the model can be either key.
// ============================================================================

CAR_BMW_M3_GTR = 0x17467366    // "bmwm3gtre46"
CAR_RX8        = 0x2FF0DC1F    // "rx8"
CAR_CAYMAN_S   = 0xC8117054    // "caymans"

function vehicle_collection(b) => dword(dword(simable_table(b)) + 0x90)
function vehicle_key(b) => dword(vehicle_collection(b) + 0x20)
function vehicle_parent_key(b) => dword(dword(vehicle_collection(b) + 0x10) + 0x20)
function is_car(b, car) => __ornext(vehicle_key(b) == car || vehicle_parent_key(b) == car)

// ============================================================================
// FE race tracking map: with exactly three keys the tree shape is fixed
//   Event 1 (0x9F5F1163) = rightmost, Event 2 (0x067811C2) = leftmost,
//   Event 3 (0x6AB71780) = root
// node: +0x10 event hash, +0x14 completed, +0x18 best time, +0x1C bounty
// ============================================================================

race_node_offset = { 1: 0x0C, 2: 0x08, 3: 0x04 }
race_hash        = { 1: 0x9F5F1163, 2: 0x067811C2, 3: 0x6AB71780 }

function race_node(b, n) => dword(race_map_header(b) + race_node_offset[n])
function race_node_hash(b, n) => dword(race_node(b, n) + 0x10)
function race_node_completed(b, n) => dword(race_node(b, n) + 0x14)
function race_node_bounty(b, n) => dword(race_node(b, n) + 0x1C)

function event_completed(b, n) =>
    //race_node_hash(b, n) == race_hash[n] && prev(race_node_hash(b, n)) == race_node_hash(b, n) &&
    prev(race_node_completed(b, n)) == 0 && race_node_completed(b, n) == 1

function total_bounty(b) => race_node_bounty(b, 1) + race_node_bounty(b, 2) + race_node_bounty(b, 3)
function prev_total_bounty(b) =>
    prev(race_node_bounty(b, 1)) + prev(race_node_bounty(b, 2)) + prev(race_node_bounty(b, 3))

// ============================================================================
// Misc
// ============================================================================

function transmission(b) => byte(fe_database(b) + 0xCD)            // 0 = automatic, 1 = manual
function pursuits_engaged(b) => dword(pursuit_tracker(b) + 0x1BC)  // increments when spotted

// ============================================================================
// Achievements
// ============================================================================

achievement(
    id=223949,
    title="Tollbooth Time Trial",
    description="Complete the first event and escape the pursuit.",
    type="progression",
    points=1,
    trigger=any_of(BUILDS, 
        b => is_build(b) &&
        event_completed(b, 1)
    )
)

achievement(
    id = 223950,
    title="Sprint Race",
    description="Complete the second event and escape the pursuit.",
    points=2,
    type="progression", 
    trigger=any_of(BUILDS, 
        b => is_build(b) &&
        event_completed(b, 2)
    )
)

achievement(
    id=223951,
    title="See You in November!",
    description="Complete the third event versus Blacklist #16 Rog and escape the pursuit.",
    type="win_condition",
    points=3,
    trigger=any_of(BUILDS, 
        b => is_build(b) &&
        event_completed(b, 3)
    )
)

function escaped_in_car(b, car) => 
    race_status_stable(b) &&
    is_car(b, car) &&
    player_position(b) <= 4 &&
    task_timer_expired(b)

achievement(
    id=223952,
    title="Hero's Journey",
    description="Complete any event and escape the cops in the BMW M3 GTR.",
    points=1,
    trigger=any_of(BUILDS,
        b => is_build(b) &&
        escaped_in_car(b, CAR_BMW_M3_GTR)
    )
)

achievement(
    id=223953,
    title="Damsel Not in Distress",
    description="Complete any event and escape the cops in the Mazda RX-8.",
    points=1, 
    trigger=any_of(BUILDS,
        b => is_build(b) &&
        escaped_in_car(b, CAR_RX8)
    )
)

achievement(
    id=223954,
    title="Super Secret Achievement",
    description="Complete any event and escape the cops in the ???.",
    points = 2, 
    trigger=any_of(BUILDS,
        b => is_build(b) &&
        escaped_in_car(b, CAR_CAYMAN_S)
    )
)

achievement(
    id=223955,
    title="Most Wanted",
    description = "Have a total of over 200k Bounty.",
    points=10, 
    trigger=any_of(BUILDS, b =>
        is_build(b) &&
        measured(total_bounty(b) >= 200000, when=is_build(b)) &&
        prev_total_bounty(b) < 200000
    )
)

// The other build's group is paused so its ResetIf / hit counts never act on unrelated memory.
achievement(
    id=223956,
    title="Metal Gearbox",
    description="In Event 1 or Event 2, complete 90% of the race without being spotted by police.",
    points=10, 
    trigger=any_of(BUILDS, b =>
        unless(!is_build(b)) &&
        race_status_stable(b) &&
        never(pursuits_engaged(b) != prev(pursuits_engaged(b))) &&
        once(in_event_1_or_2(b) && player_progress(b) >= 0.0 && player_progress(b) <= 1.0) &&
        in_event_1_or_2(b) &&
        trigger_when(player_progress(b) >= 90.0 && prev(player_progress(b)) < 90.0)
    )
)

achievement(
    id=223957,
    title="Like A Real Racing Game",
    description="Complete Event 1 or Event 2 and escape the pursuit using only Manual Gear.",
    points=10, 
    trigger=any_of(BUILDS, b =>
        unless(!is_build(b)) &&
        race_status_stable(b) &&
        transmission(b) == 1 &&
        trigger_when(task_timer_expired(b)) &&
        in_event_1_or_2(b) &&
        player_finished(b) == 1
    )
)

// ============================================================================
// Leaderboards
// ============================================================================

function all_bounties_set(b) =>
    race_node_bounty(b, 1) != 0 && race_node_bounty(b, 2) != 0 && race_node_bounty(b, 3) != 0
function any_bounty_increased(b) =>
    race_node_bounty(b, 1) > prev(race_node_bounty(b, 1)) ||
    race_node_bounty(b, 2) > prev(race_node_bounty(b, 2)) ||
    race_node_bounty(b, 3) > prev(race_node_bounty(b, 3))
function bounty_changed(b) =>
    is_build(b) && all_bounties_set(b) && any_bounty_increased(b)

leaderboard(
    title = "Most Wanted", description = "Total Bounty across all 3 Pursuits", id = 45719,
    start = any_of(BUILDS, b => bounty_changed(b)),
    cancel = always_false(),
    submit = always_true(),
    value = max_of(
        measured(total_bounty(BUILDS[0]), when=is_build(BUILDS[0])),
        measured(total_bounty(BUILDS[1]), when=is_build(BUILDS[1]))
    ),
    format = "VALUE", lower_is_better = false
)

function race_time_cs() => max_of(
    measured(race_timer_accumulated(BUILDS[0]) * 100.0, when = is_build(BUILDS[0])),
    measured(race_timer_accumulated(BUILDS[1]) * 100.0, when = is_build(BUILDS[1]))
)

function time_leaderboard(id, title, description, key, check_rival)
{
    leaderboard(
        id=id,
        title=title,
        description=description, 
        format="MILLISECS",
        lower_is_better=true,
        start=any_of(BUILDS, b =>
            is_build(b) && race_status_stable(b) && crossed_finish_line(b) && in_event(b, key) &&
            (check_rival == false || prev(player_finished(b)) == 0)
        ),
        cancel=always_false(),
        submit=always_true(),
        value=race_time_cs()
    )
}

time_leaderboard(45720, "Tollbooth Time Trial", "Fastest Time on Event 1", EVENT_TOLLBOOTH, false)
time_leaderboard(45721, "Sprint Race", "Fastest Time on Event 2", EVENT_SPRINT, false)
time_leaderboard(45722, "Blacklist Rival", "Fastest Time on Event 3", EVENT_RIVAL, true)

// ============================================================================
// Rich Presence
// ============================================================================

// Two adjacent lookups: the vehicle's own key, then its parent's key. Only one of them
// names a car (a stock car's parent is the generic base collection; a derived car's own
// key is generated), so the other renders as an empty string.
CarLookup = {
    0x2FF0DC1F: "Mazda RX-8",
    0x17467366: "BMW M3 GTR",
    0xC8117054: "Porsche Cayman S",
}

event_names = [
    [EVENT_TOLLBOOTH, "Completing a Tollbooth Time Trial"],
    [EVENT_SPRINT, "Completing a Sprint Race"],
    [EVENT_RIVAL, "Completing a Drag Race"],
]

for b in BUILDS
{
    rich_presence_conditional_display(is_build(b) && race_status(b) == 0, "In the safe house")

    for e in event_names
    {
        rich_presence_conditional_display(is_build(b) && player_finished(b) == 0 && in_event(b, e[0]),
            e[1] + " in the {0}{1}",
            rich_presence_lookup("Car", vehicle_key(b), CarLookup, fallback = ""),
            rich_presence_lookup("CarModel", vehicle_parent_key(b), CarLookup, fallback = ""))
        rich_presence_conditional_display(is_build(b) && player_finished(b) == 1 && in_event(b, e[0]),
            "Escaping the cops in the {0}{1}",
            rich_presence_lookup("Car", vehicle_key(b), CarLookup, fallback = ""),
            rich_presence_lookup("CarModel", vehicle_parent_key(b), CarLookup, fallback = ""))
    }
}

rich_presence_display("In the safe house")
