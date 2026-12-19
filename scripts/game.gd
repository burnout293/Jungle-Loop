class_name Game
extends RefCounted
## Game rules: player physics, spawning, collisions. No drawing here (port of js/game.js, 0.26.0).
## World x grows to the right; the camera (run.cam) follows the player once he has left the temple.
## y grows downward: 0 is the top of the play area, GROUND the floor.
## All values are in "logical" units; the renderer divides them by PIXEL to get art pixels.

const VIEW_H := 720.0          # height of the play area shown on screen
const GROUND := 630.0          # floor line
const PX := 200.0              # player's screen x once the camera follows him
const CEIL := 24.0             # flight ceiling
const PPM := 40.0              # logical units per metre
const PIXEL := 2.25            # logical units per art pixel (720 units = 320 art pixels)
const BIOME_COUNT := 4
# The order of the sceneries (index in Render.BIOMES: jungle, heights, city, dungeon): forest, heights,
# dungeon, city, and back to the forest.
const NEXT_BIOME := [1, 3, 0, 2]
# 0.53: the misty heights (« Les pitons brumeux ») took the ruins' place: no floor, only mist. The Vol is
# always on there; falling into the mist costs a heart and he is lifted back up. In Histoire they come after
# Vorace (her crown gives the Vol); in the Run illimitée only if the Vol is worn (Run.sky_ok), never first.
const SKY := 1
static var MIST_SINK := 18.0         # (0.54) how far under the floor line he sinks into the mist before it bounces him
static var MIST_BOUNCE := 620.0      # ... and how fast it sends him back up (no harm: the mist holds him)
static var PIN_HS := [150.0, 230.0, 310.0]   # a pinnacle's top over the floor line
# 0.54: the heights' figures. Pinnacles in a row PIN_TIME s apart (PIN_GAP units at least); a glider over a
# pinnacle THREAD_GAP above its top (bobbing THREAD_AMP); gliders in a slant at STAIR_HS, GLIDE_STEP apart at
# least; the first SKY_EASY metres of the heights only pinnacles.
static var PIN_TIME := 0.95
const PIN_GAP := 560.0
static var THREAD_GAP := 250.0
const THREAD_AMP := 22.0
const STAIR_HS := [190.0, 300.0, 410.0]
const GLIDE_STEP := 300.0
static var SKY_EASY := 150.0
static var SKY_SERIES := 3           # (0.59) the heights in waves: this many figures, then a breath (coins only)
static var SKY_BREATH := 700.0       # ... this much more room
# 0.54: the cliff between the forest and the heights. The forest's floor climbs CLIFF_H over CLIFF_RISE, runs
# flat CLIFF_TOP (its edge, where the heights begin: render.gd draws the cliff there), then drops into the mist
# CLIFF_LIP further on (the moss hanging over). Off it he leaps (CLIFF_LEAP) and falls CLIFF_FALL s before the
# Vol takes him (the relic's power: in Histoire, his new one); CLIFF_CALM after it, nothing but coins. Histoire,
# alone: the guards are after him again before it (« falaise » in dialogues.txt), then follow him on leaf gliders
# (« envol ») GLIDE_ESCORT s once they are done talking, and fall behind.
const CLIFF_H := 198.0
const CLIFF_RISE := 560.0
const CLIFF_TOP := 560.0
const CLIFF_LIP := 58.0
const CLIFF_LEAP := 330.0
static var CLIFF_FALL := 0.5
const CLIFF_CALM := 1700.0
static var GLIDE_ESCORT := 4.0
const GLIDE_SHIFT := 0.24          # (meanwhile he is this much of the screen further right, eased at GLIDE_PAN a second)
const GLIDE_PAN := 170.0
const CLIFF_TALK := -2.0           # (the talks' places in TALKS: -1 the temple, -2 the cliff, -3 the flight)
const FLIGHT_TALK := -3.0
const PIN_W := 56.0 * 2.25           # its rock, as wide as 56 art pixels (its picture: render.gd)
# The scenery changes after the boss (the ruins), then while there is no other boss every ZONE metres.
# Most of the numbers below are static vars, not consts: reglages/equilibrage.txt sets them at launch
# (tune.gd), in metres, seconds and m/s; these are the game's own when a line is missing there.
static var ZONE := 2000.0
static var ZONE_ENDLESS := 800.0    # Run illimitée: a new scenery every 800 m
# Histoire: each scenery starts from its own speed (forest 9, ruins 10, dungeon 11, city 12 m/s, Sprint
# added) and the speed grows by STORY_GAIN (0.18 m/s every second; the Run illimitée: SPEED_GAIN).
static var ZONE_SPEED := {1: 400.0, 3: 440.0, 2: 480.0}   # (the forest: SPEED_BASE)
static var STORY_GAIN := 7.2
# Vorace stands this far right of where she used to (part of her off the screen): her balls are seen
# sooner, and take their height within BALL_SETTLE of leaving her mouth.
static var BOSS_BACK := 140.0
static var BALL_SETTLE := 12.0
static var HEARTS := 1              # one life: the first blow ends the run (Vitalité adds up to three)
# 0.49: Histoire gives its own kit, whatever was bought or worn: STORY_HEARTS hearts, and the powers of the
# relic's pieces won from the bosses (RELIC_POWERS, in the order the bosses come: Vorace's jade first). The
# piece Pépito stole in the temple gives none (0.53: the jaw; Vorace's crown, the jade, gives the Vol). main.gd sets STORY_TRY (the attempt, counted from
# the last piece won) and STORY_CHAP (the pieces held) before a run alone: what the guards say depends on them.
static var STORY_HEARTS := 2
const RELIC_PIECES := ["jade", "ambre", "braise"]           # (0.53: the jaw, "lune", is the piece stolen)
const RELIC_POWERS := ["flight", "sphere", "slow"]        # (0.60: the amber head, the eagle's, gives the Sphère)
const RELIC_POWER_NAMES := ["Vol", "Sphère", "Sablier"]
const RELIC_PIECE_NAMES := ["La couronne de Vorace", "La tête d'ambre", "La tête de braise"]
static var STORY_TRY := 1
static var STORY_CHAP := 0
static var HURT_INV := 1.6          # invincible this long after a blow
static var STOP_HIT := 0.07         # (0.89) the world stops this long at a blow (main.gd: alone, never for two or in a race)
static var STOP_KO := 0.14          # (0.89) and at the blow that ends the run
static var LAND_SOUND_V := 250.0     # (0.89) coming down at least this fast (units a second): a soft thud
static var END_FAST := 5.0           # (0.89) knocked out, no chance left: a press hurries the end this many times (1: never)
static var RESUME_WAIT := 1.2       # (0.89) back from the pause: 3, 2, 1 this long, the world still (alone; 0: none)
# (12/12) « Frôlé ! »: a danger gone by him untouched, its box (as the blows test it) this near his at the closest, is a
# near miss: a word over him, a ping, a little gold. Several in a row (each within GRAZE_CHAIN of the last) climb a scale.
static var GRAZE_MAX := 28.0         # game units between the two boxes at the closest (the pictures' edges: about 6 art px)
static var GRAZE_CHAIN := 3.5        # seconds: a near miss this soon after the last one carries on the series
static var GRAZE_MOVE := 0.2         # seconds: ... only if he has been in the air this lately (0: running on under it is enough)
static var GRAZE_GOLD := 1           # coins of gold for one, and one more each step of a series, up to GRAZE_GOLD_MAX
static var GRAZE_GOLD_MAX := 4
static var POP_LIFE := 0.85          # seconds a word stays over him (it rises, then fades its last third)
# (19/12) « Sans faute ! »: a section of the forest crossed without a blow gives gold and a leaf turning round him; with
# LEAF_FULL of them they close into a shield that takes the next blow. A blow before that scatters them.
static var LEAF_FULL := 3
static var LEAF_GOLD := 3            # gold for one, times the section's level; twice that once the shield is there
static var LAVA_KICK := 620.0       # (0.84) Sol de lave: thrown up out of the lava this fast
static var LAVA_FROM := 6.0         # (0.84) ... from this many metres (the temple's doorstep is stone)

# 0.49: the hero, the dangers, the coins and the things to pick up are SIZE bigger, drawn (render.gd) and
# touched alike (their boxes below). The scenery, the mounts and the bosses keep their size.
const SIZE := 1.15
const HERO_H := 80.0 * SIZE
const HERO_HALF := 14.0 * SIZE # hitbox, smaller than the sprite: forgiving
const SPIKY_W := 68.0 * SIZE
const SPIKY_H := 54.0 * SIZE
const PLAT_W := 254.0

# Raised ways: a stone slab on pillars (a cave underneath) and a hollow log (a tunnel inside).
const SLAB_H := 100.0
const SLAB_T := 50.0
const LOG_H := 106.0
const LOG_T := 48.0
const LOG_W := 520.0
const TOUCH_H := 130.0         # scenery only reacts to a hero running past, not flying far above
const MONKEY_H := 230.0        # how high the hero must be to greet a monkey

# Esquive (the "dash" of old saves): DODGE_SPEED more for DODGE_TIME (200 m/s for 0.2 s: 40 m), breaking
# whatever can be broken on the way and passing through the rest; then DODGE_INV of safety.
static var DASH_CD := [0.0, 14.0, 10.0, 7.0]
static var DODGE_SPEED := 8000.0
static var DODGE_TIME := 0.2
static var DODGE_INV := 0.3
static var SLOW_TIME := [0.0, 3.0, 4.5]
static var MONSTER_TIME := [0.0, 5.0, 10.0, 20.0]   # RedMonster: seconds at twice his speed, by level
static var MONSTER_CD := [0.0, 30.0, 35.0, 45.0]    # seconds before the next can, from the first sip
static var MONSTER_MUL := 2.0                       # his speed while it lasts
const MONSTER_RAMP := 1800.0                        # units/s² to get there: a kick, not a slow climb
static var SLOW_CD := 20.0
static var SLOW_PACE := 0.45            # the Sablier: the world at 45 % of its pace
# The Sablier's end is announced: the last SLOW_WARN seconds tick and blink, then the world eases back.
const SLOW_WARN := 2.0
const SLOW_TICKS := [2.0, 1.5, 1.0, 0.65, 0.4, 0.2]
const SLOW_EASE := 0.35
static var MAGNET := [0.0, 110.0, 170.0, 240.0]
static var DRUNK := [0.0, 0.06, 0.1, 0.15]   # Relique altérée: share of the creatures that are harmless
# Relique altérée also stops the sceneries from changing: where one would begin, a strip of the next
# one RELIC_STRIP long goes by, and the scenery comes back.
static var RELIC_STRIP := 1600.0          # (0.83: was 480; between its two banks of mist it must be seen)
static var SPRING_K := 0.1              # Ressort: this much more push per level
# The Vol: how fast the leaf rotor climbs, by level (12, 13.5, 15 m/s); once released the climb stops
# (VOL_STOP: 1 at once, 0 not at all) and gravity is VOL_DROP times stronger until he lands.
static var FLAP_LV := [0.0, 480.0, 540.0, 600.0]
static var VOL_DROP := 1.2
static var VOL_STOP := 1.0
# Bottes de métal: he falls BOOTS_FALL times faster; the button dives him down at BOOTS_DIVE (on the
# floor: at once) and the quake breaks the crates and kills the creatures within BOOTS_RANGE of him.
static var BOOTS_FALL := 1.25
static var BOOTS_DIVE := 1500.0
static var BOOTS_RANGE := [0.0, 120.0, 180.0]
static var BOOTS_CD := [0.0, 8.0, 5.0]
# Fana de TNT: the button throws a stick that lands TNT_FLIGHT later and blows up everything ahead of him
# up to the right edge (not the bosses, nor their acid).
static var TNT_CD := [0.0, 25.0, 18.0, 12.0]
static var TNT_FLIGHT := 0.55
# (the debug menu may change these too, see debug.gd)
static var SPEED_BASE := 360.0
static var SPEED_GAIN := 5.0
static var SPEED_SPRINT := 160.0
const RAMP := 70.0
static var JUMP_V := 760.0
static var COYOTE := 0.1                # (0.89) a press a moment after he ran off an edge still jumps, as from the floor
static var JUMP_BUF := 0.12             # a press a moment before he lands: remembered, the jump comes as he lands
static var JUMP_DOUBLE := 700.0
static var JUMP_GRAVITY := 2400.0
static var JUMP_HELD := 1500.0
# (0.67) The dungeon in two: a deck of stone slabs DECK_H over the floor runs all along it (the lower part's roof,
# the upper part's floor), each part two lines high (the floor or the deck, and a jump). (0.69) The deck never
# breaks. Every SPLIT_CYCLE metres two pipes cross in an X, in the scenery behind: one from the floor up to the
# deck, one from the deck down to the floor (TUBE_W long, in one of TUBE_SHAPES); rolled up (the Sphère's mode),
# rolling over a mouth takes the pipe (jumping over it does not). Dangers in both parts, even at the same place,
# but never two in one part at once (one of its lines always free). As the dungeon begins, one part is drawn the
# hard one (dangers SPLIT_HARD apart, many coins), the other the calm one (SPLIT_CALM, few coins).
static var SPLIT_ON := true
static var DECK_H := 350.0
static var SPLIT_CYCLE := 40.0
static var SPLIT_LAUNCH := 1420.0     # (0.67: the old shaft's throw; kept for old tests' sake)
static var TUBE_W := 460.0
const TUBE_SHAPES := ["rampe", "looping", "serpent", "escalier"]
static var TUBE_FORCE := ""           # (the bench's --shape=: every pipe of that shape)
static var SPLIT_HARD := 0.75         # × max(the spiders' gap, 1 s of running)... (the hard part)
static var SPLIT_CALM := 2.4          # ... × that again (the calm part)
# (0.87) Level 3, his wish of 07/12 (« le gameplay du lvl 3 me convient pas du tout [...] 2 idées de gameplay
# original qui nécessite le pouvoir de sphère »). With the Sphère (alone), the dungeon is a corridor under a stone
# vault (the deck of the dungeon in two, a roof only: no Vol under it), laid in one of two ways (DUNGEON_PLAY; for
# two, or without the Sphère: in two, as before):
#  1 « Brèches »: cracked walls from the floor to the vault, which only the ball breaks (on foot: a blow), and beds
#    of spikes on the floor, which only a jump on foot clears (rolled up, the ball hardly leaves the floor:
#    BREACH_HOP). Rolled up, unrolled, in rhythm; the order of the two and their gaps make the difficulty.
#  2 « Voûte »: an iron rail under the vault; rolled up, a jump sends the ball up against it (P.I.F.'s magnets),
#    another brings it down. Strips of spikes along the floor and under the vault, too long to jump, never on both
#    sides at once; spiders in the middle, to pass before or after (the ball crosses in VAULT_CROSS). (08/12: « faut
#    rajouter des murs/obstacles qui obligent en plus des pics à switch rapidement de sens ») Portcullises too: iron
#    grates from the vault down or out of the floor, all but a slit on the other side; the first alone, then two to
#    four in a slalom, one side then the other, close together: up, down, up, quickly.
static var DUNGEON_PLAY := 1
const DUNGEON_PLAYS := ["deux", "breches", "voute"]
static var BREACH_HOP := 0.4          # the ball's jump in the Brèches, × its usual (it never clears the spikes)
static var BREACH_BED := [0.3, 0.42]  # a bed of spikes: seconds of running on foot, from the first to the hardest
static var BREACH_GAP := [1.0, 0.55]  # from one thing to the next when the form must change: seconds (first, hardest)
static var BREACH_SAME := [0.8, 0.42] # ... when it stays (a wall after a wall, a bed after a bed)
static var VAULT_PUSH := 300.0        # the ball sent to the vault or back: this fast at once, then its gravity
static var VAULT_RUN := [1.3, 1.9]    # a strip of spikes: seconds of running (no jump clears it), first to hardest
static var VAULT_GAP := [0.9, 0.55]    # between a strip on one side and the next on the other: seconds, first to hardest
static var HERSE_GAP := [0.8, 0.55]   # (08/12) between two portcullises of a slalom: seconds at the ball's speed, first to hardest
static var HERSE_ODDS := 0.55         # ... once the first is known, how often the next thing is a slalom (else a strip)
static var DG_RESUME := 4000.0        # a break shorter than this (a Pano's place, a swarm) and the stretch goes on
static var DG_RAMP := 16.0            # things laid in one stretch of corridor to go from the first numbers to the hardest
const VAULT_CROSS := 0.36             # the ball from the floor to the vault (or back): about this many seconds
const VAULT_TAIL := 0.4               # the vault goes on this long (s) past a strip: a ball up there comes down clear
const VAULT_SHORT := 1.25             # a strip shortened to fit is never shorter (s at the ball's speed): no jump clears it
const SPIKE_H := 49.5                 # a bed (a strip) of spikes: 22 art pixels high, bar and points
const WALL_W := 72.0                  # a cracked wall: 32 art pixels wide
const HERSE_W := 56.25                # (08/12) a portcullis: 25 art pixels wide
const HERSE_SLIT := 74.0              # ... the slit it leaves on the other side: the ball's height and a little
static var SKY_RACE_AT := 150.0   # (0.65) Affrontement « Pièces »: the cliff to the heights this many metres in
static var BALL_PLUS := 4.0      # (0.65) m/s more while rolled up (the Sphère's mode)
static var GRAV_UP := 1.2        # (0.65) Gravité augmentée: gravity times this (jumps 1/1.2 as high, back down sooner)
static var GRAV_DOWN := 0.82     # (0.65) Gravité réduite: gravity times this (jumps higher, floats down)
# The flyer: a "!" at the right edge shows its height DART_WARN seconds before it crosses the screen; while it
# shows, it drifts lazily towards his height (late: DART_LAG, never faster than DART_TRACK units a second), and
# (0.54) stops following him DART_FREEZE seconds before it goes: the height it will cross at is known by then.
# 0.55: only those aimed at him (the Vol) follow his height; on foot each keeps the height it was laid at, never
# the one the flyer before it had (dart_alt). An aimed one that would cross where the last one did (within
# DART_SPREAD) is moved 1.6 DART_SPREAD up or down as it stops: never twice in a row at the same height.
# On foot, the flyers of a wave are DART_FOOT_GAP seconds apart at least: each one can be jumped.
const DART_W := 64.0 * SIZE
const DART_H := 40.0 * SIZE
static var DART_WARN := 2.0
static var DART_TRACK := 160.0
static var DART_FREEZE := 1.0
const DART_SPREAD := 80.0
const DART_FAIR := 300.0          # (0.55) on foot: what is checked round where a flyer meets him (_dart_lane)
const DART_LOW_MAX := 100.0       # ... a flyer lower than this is jumped; up to DART_HIGH_MAX, stayed under
const DART_HIGH_MAX := 230.0
const JUMP_TOP := 200.0           # ... the height a jump reaches (held), over the floor
const DART_LAG := 1.6
const DART_FOOT_GAP := 0.85
static var DART_SPEED := 800.0
static var GAP_DIST := 300.0      # (0.86: 7.5 m, was 10.5: « vraiment trop vide »)
static var GAP_TIME := 0.6         # (0.86: was 0.72; a tapped jump is 0.63 s in the air, landing included)
const GAP_MARGIN := 110.0
# Spiders in a row: SPIDER_GAP_TIME seconds apart at the speed the road is laid for, never closer than
# SPIDER_GAP_MIN (and as much room after the row). How often a row of spiders, a wave of flyers (the
# missiles in the city) come: their weights among the patterns.
static var SPIDER_GAP_TIME := 1.15
static var SPIDER_GAP_MIN := 440.0
static var CHAIN_SPIDERS := 5
static var CHAIN_WAVES := 3
# A nest of spiders (0.44): 4 or 5 at once, 200 units apart, as many as in the dragonfly's sky. One low (jump
# it); over his jump only spiders out of reach; elsewhere spiders above his head, maybe one at head height.
static var CHAIN_NESTS := 6
const NEST_STEP := 200.0
# The swarm: its creatures and their red band take this share of a lane's height (the lanes stay where
# they are): more room in the free one.
static var FM_THICK := 0.65
# A crate broken: its coins burst out ahead of him, fall, bounce and wait on the floor.
static var CRATE_COINS := 50
# The last heart lost (alone): thrown ahead, he lands head first in the ground, legs kicking, PLANT_TIME
# seconds; then the end.
const PLANT_KICK := 1.5
const PLANT_UP := 760.0
const PLANT_TIME := 1.4
# Histoire: out of the temple he runs on, the camera still, to EXIT_LEAD of the screen past his place; then it
# catches him up in EXIT_CATCH seconds (eased in and out), and the run starts. The guards come out of the
# doorway GUARD_OUT s after the blast (the second GUARD_NEXT s later), keep his pace while the camera has not
# caught him up, then close in fast (GUARD_CLOSE of the gap a second, at most GUARD_RUSH more than him) to
# GUARD_GAP behind him (the second GUARD_STEP further), never touching him. Only to be looked at.
const EXIT_LEAD := 0.24
const EXIT_CATCH := 1.0
# (0.83, his wish of 05/12) The run starting while the rhino chases a pygmy to the right: they run off the screen;
# the pygmy is found head first in the ground CHASE_PLANT_M on; then, one time in four (CHASE_RHINO[0]), the rhino
# waits on the road within CHASE_RHINO[1] metres after him (if the rhino is not turned off in Montures).
const CHASE_PLANT_M := 200.0
const CHASE_RHINO := [0.25, 300.0]
const DOOR_X := 108.0              # the temple's doorway, in the world (render: TEMPLE_X + 233 art pixels)
const TEMPLE_PAN := 416.0          # 0.52: how far left the camera stands at the start, on the whole temple (render
                                   # TEMPLE_X, in world pixels); it slides to the doorway while the temple rumbles
const GUARD_OUT := 0.7
const GUARD_NEXT := 0.4
const GUARD_GAP := 200.0            # (0.83: 150 before, his line of 05/12: the spear tip never past it; 0.82: 117) ...
const GUARD_STEP := 80.0
const GUARD_SHIFT := 0.12           # (0.82) ... and while they are after him he runs this much of the screen further
                                    # right (room behind him for them, both seen)
# (0.82) The heights: the pygmies on their gliders keep GLIDE_BACK behind him (the second GLIDE_BACK_STEP more), one
# above, one below (GLIDE_DY each way of his middle; at the ceiling or the mist, on his other side): never over him.
const GLIDE_BACK := 300.0
const GLIDE_BACK_STEP := 150.0
const GLIDE_DY := 170.0
const GLIDE_TRAIL_SHIFT := 0.08     # (0.82) ... and he runs this much of the screen further right while they trail him
const GLIDE_SEEN := 100.0           # (0.82) ... but never further left than this on the screen (the second; the first
const GLIDE_SEEN_STEP := 100.0      # this much more): seen whole, so that their flight from the eagle is seen (filmed:
                                    # at the screen's edge, they were gone in half a second)
# (0.82) The eagle there: they flee, panicking, one up out of the sky, the other down into the mist, tilting and
# speeding up (FLEE_UP, FLEE_DOWN a second, a second), each with a « ! » (render.gd).
const FLEE_UP := 460.0              # (0.82: 600 and 750 before; filmed, a little too quick to read)
const FLEE_DOWN := 560.0
const FLEE_DRIFT := 40.0            # ... drifting back on the screen this fast meanwhile
const GUARD_CLOSE := 3.0
const GUARD_RUSH := 900.0
const GUARD_FLEE := 420.0          # turned back: off to the left at this pace (world), soon
# ... planted with them at his heels (alone): they leap on him (CATCH_LEAP s), a cloud of dust and blows until
# CATCH_FIGHT, then he is carried off on a spit back to the temple (CATCH_WALK units a second); the run ends
# once they are off the screen (CATCH_END at most).
const CATCH_LEAP := 0.4            # (0.85, « la capture se fait encore trop tard »: 0.6 before)
const CATCH_FIGHT := 2.5
const CATCH_WALK := 240.0
const CATCH_END := 7.5
const CATCH_SHIFT := 0.2           # (meanwhile the camera steps back this much of the screen: the scene in the middle)
# 0.47: the pygmies come back for him wherever he falls (alone, no boss): from off the screen they run in first
# (CATCH_COME). Tied to the spit, the Couteau suisse is offered ESC_OFFER s (the spit going on slowly, CATCH_SLOW);
# used: the escape, a cursor and a zone going to and fro on a bar; a touch with the cursor in the zone cuts a
# rope (ESC_ROPE, one more per escape already made this run), out of it costs ESC_MISS s of ESC_TIME. The zone:
# ESC_ZONE of the bar, ESC_LANTERN more per lantern lit (ESC_ZONE_MAX at most), 15 % less per escape made; the
# cursor ESC_CURSOR bars a second, the zone drifting ESC_DRIFT, both ESC_HARDER faster per escape made.
const CATCH_COME := 0.8
const CATCH_FROM := [60.0, 150.0]   # (0.85) where they run in from, behind the screen's left edge (120/220 before)
const CATCH_SLOW := 40.0
static var ESC_OFFER := 5.0
static var ESC_TIME := 6.0
static var ESC_MISS := 1.2
static var ESC_ROPE := 3
static var ESC_ZONE := 0.16
static var ESC_LANTERN := 0.01
static var ESC_ZONE_MAX := 0.4
static var ESC_CURSOR := 1.1
static var ESC_DRIFT := 0.3
static var ESC_HARDER := 0.25
# 0.54: the Couteau suisse to equip (« swiss »): SWISS_FREE[level] escapes a run without taking one from the
# stock (level 1: one, level 3: two); from level 2, every escape is easier: its zone SWISS_ZONE times wider,
# the cursor and the zone SWISS_SLOW times as fast.
const SWISS_FREE := [0, 1, 1, 2]
static var SWISS_ZONE := 1.4
static var SWISS_SLOW := 0.75
const GAP_FILL := 640.0
const DECOR_RATE := 0.12
const HOVER_W := 60.0 * SIZE
const HOVER_H := 56.0 * SIZE
# Not before this many metres: the hanging dangers, low then at head height.
static var FROM_LOW := 150.0
static var FROM_MID := 1500.0
# 0.49: the dangers come one kind at a time: the spiders from FROM_LOW, the swarms from FM_FIRST (300 m), the
# flyers (fonceurs, their waves) from FROM_DARTS, the nests of spiders from FROM_NESTS.
static var FROM_DARTS := 400.0
static var FROM_NESTS := 900.0
# 0.49: the speed stops growing at SPEED_CAP (Run illimitée) or STORY_CAP (Histoire); the road gets harder by
# its layout instead, more and more from PRESS_FROM metres to PRESS_FULL (Histoire: PRESS_STORY of it at
# most): the gaps between patterns up to PRESS_GAP shorter (never shorter than what a jump needs to land),
# the rows of spiders, the nests and the waves up to PRESS_CHAINS more often, rows of spiders up to four.
static var SPEED_CAP := 1200.0
static var STORY_CAP := 1040.0
# (19/12) Histoire, level 1 (the first forest): its own ceiling, so that he always sees the next choice coming (the hero
# stands 1080 units from the right edge: 1.4 s at 780, against 1.04 s at STORY_CAP).
static var FOREST_CAP := 780.0
static var PRESS_FROM := 300.0
static var PRESS_FULL := 3300.0
static var PRESS_STORY := 0.6
static var PRESS_GAP := 0.25
static var PRESS_CHAINS := 1.0
# (0.86) A fuller road (« faut augmenter le nombre d'obstacles de base et qu'il augmente au cours de la run »): of
# the patterns with no danger (coins only, a mound, a platform, steps), CALM_CUT[0] are left out at the start and
# CALM_CUT[1] at full pressure; a wide gap gets a danger at head height (or a fonceur) FILL[0] of the time at the
# start, FILL[1] at full pressure (it asks no jump: the gaps widen with the speed, and stay full).
static var CALM_CUT := [0.35, 0.7]
static var FILL := [0.5, 0.9]
const CALM_KINDS := ["coins", "plat", "hills", "stairs", "shape", "skyshape", "ledge"]
# (0.86) Under the pads of these patterns, a hedgehog this often (from the start to full pressure).
const UNDER_KINDS := ["plat", "padchain", "padzig", "stairs", "hills", "steps"]
static var UNDER := [0.45, 0.8]
# (0.86) This many more times two hedgehogs, a row of three, a hedgehog under coins among the patterns.
static var MORE_GROUND := 2.0
static var PRESS_NEED := 0.12       # (the time a landing is given, this much shorter at full pressure: the benches say how far)
static var PRESS_FILL := 0.0        # (a wide gap gets a flyer that much more often at full pressure: 0, a flyer
                                    # more there made a spot no one gets through for two, fair_bfs_coop, seed 701)

# Mounts. `half` and `tall`: the hitbox with the hero on its back; `base` and `gain`: its pace;
# `ahead`: how fast it moves on while waiting, as a share of the hero's speed.
static var MOUNTS := {
	"gorilla": {"name": "Gorille", "jump": -820.0, "half": 50.0, "tall": 236.0, "base": 300.0, "gain": 24.0, "ahead": 0.45, "slam": 260.0},   # (0.86: two of its lanes tall, GORILLA_LANES)
	"rhino": {"name": "Rhino", "jump": -560.0, "half": 34.0, "tall": 104.0, "smash": true, "tough": true, "time": 8.0, "grab_w": 78.0, "grab_h": 150.0, "mul": 2.0, "ramp": 420.0, "ahead": 0.0},   # mul: twice the hero's own speed, reached within a second or two (ramp)
	"dragonfly": {"name": "Libellule", "fly": true, "half": 28.0, "tall": 92.0, "base": 320.0, "gain": 56.0, "ahead": 0.5},   # gain: twice the acceleration it had
}
const MOUNT_KINDS := ["gorilla", "rhino", "dragonfly"]
# (0.86, his design of 07/12) The gorilla is two lanes tall: on the floor it fills the two lowest, hanging from the
# vines the two highest (GORILLA_HANG: its body there, the raised arm left out). Its road has nothing but waves of
# missiles, each leaving free the two lanes of one level, crates it breaks as it lands, and coins.
const GORILLA_LANES := [66.0, 198.0, 330.0, 463.0]   # the lanes' middles over the floor
const GORILLA_HANG := [100.0, 389.0]                 # hanging: its box's top and bottom (world y)
static var GORILLA_SWITCH := 1.6                     # s between two waves of a volley
static var MOUNT_FIRST := [700.0, 1000.0]   # metres: the first one, then the next ones after the last
static var MOUNT_NEXT := [1300.0, 1800.0]
static var FRIEND_K := 0.25                 # Ami de la nature: that much sooner per level
# Each mount has its own two upgrades, "<kind>Tamed" and "<kind>Magnet" (bought and switched apart).
# Dompté: caught from TAME_REACH away, waiting TAME_SLOW less fast per level, the gorilla and the
# dragonfly TAME_UP further from their height per level, the rhino TAME_RHINO above it (even jumping).
static var TAME_REACH := [70.0, 115.0, 160.0]
static var TAME_SLOW := 0.3
static var TAME_UP := 40.0
static var TAME_RHINO := 70.0
static var MOUNT_MAGNET := [0.0, 170.0, 240.0]

# Vorace's end, slowed down to be seen: the run drops to DEATH_PACE of the fight's speed while she goes
# down (DEATH_TIME seconds), then DEATH_CALM units of coins only and DEATH_EASY of a gentle road.
const DEATH_PACE := 0.3
const DEATH_TIME := 2.9
const DEATH_CALM := 900.0
const DEATH_EASY := 2600.0
static var BOSS_AT := 1500.0
static var BOSS_SPEED := 560.0
static var BOSS_FIGHT := 26.0
const BOSS_ENTER := 1.6        # seconds she takes to slide in before the fight
# Histoire for two: Vorace is laid on the road, not on the screen (coop_run). She shows when the heroes
# reach coop_xb, falls once they reach coop_xf; the road is laid as if seen on a COOP_VIEW screen: coins
# from COOP_CALM before her until a screen past coop_xb, then her lily pads until a screen past coop_xf,
# then her blue gems at coop_xg (COOP_GEMS past coop_xf), then nothing until COOP_GAP past the pads' end.
const COOP_VIEW := 1280.0
const COOP_CALM := 400.0
const COOP_GEMS := 1770.0
const COOP_GAP := 2400.0
const COOP_AHEAD := 1480.0     # a new scenery is laid this far past the mark where the speed starts again
const BOSS_W := 446.0
const BOSS_MOUTH_X := 50.0
const BOSS_MOUTH_Y := 223.0
const LANE := {"low": 28.0, "mid": 115.0, "high": 250.0, "vine": 470.0}
# The platforms: Vorace's flying lily pads bob (PAD_BOB units, PAD_SPEED radians a second).
const PAD_BOB := 8.0
const PAD_SPEED := 1.8
const ISLE_W := [240.0, 240.0, 300.0]       # (0.49: the forest's two drawn platforms: 107 and 133 art pixels to walk on)
# 0.50 (reglages/equilibrage.txt [plateformes]): the forest's platforms of the "hills" stretch may slope (fixed).
# ISLE_FLAT of them stay flat; the others' right end stands higher by one of ISLE_UP. Only the last one of the
# stretch may go down (ISLE_DOWN): one going down, the next would be out of reach of a jump.
static var ISLE_FLAT := 0.5
static var ISLE_UP := [27.0, 45.0]
static var ISLE_DOWN := [27.0, 45.0]
const CRUISE_H := 150.0
const CRUISE_TIME := 4.0
const DART_ALTS := [[46.0, 170.0], [46.0, 170.0, 290.0], [46.0, 170.0, 290.0, 400.0, 510.0]]
# With the Vol, no height is safe for long. The hanging spiders come at every height (CURTAIN: a column
# of them with one gap two places tall, at most CURTAIN_SHIFT places from the last column's gap, so it
# can be reached in time); a flyer aims at his height when its "!" shows; and staying within CAMP_BAND
# of one height for CAMP_TIME brings one (sooner again, CAMP_AGAIN, if he stays). On foot, without the
# Vol, the ground is where he belongs: fewer flyers there, more hedgehogs and low spiders.
const CURTAIN := [128.0, 232.0, 336.0, 440.0]   # red spiders moving together: from the floor to the ceiling
const CURTAIN_SHIFT := 2
const CURTAIN_LEAD := 360.0
const SKY_HOVERS := [272.0, 376.0, 466.0]
# Never more than SPIDER_COLUMN spiders one above the other (a column): a third is not laid.
static var SPIDER_COLUMN := 2
# The spiders: the yellow ones (low, LOW) keep still; the red ones (any higher) go up and down SPIDER_AMP
# each way of their height (5 m in all) in SPIDER_PERIOD seconds, never past the floor or the ceiling.
static var SPIDER_AMP := 100.0
static var SPIDER_PERIOD := 2.4
static var SPIDER_STILL_M := 10.0  # (0.63) a red spider is still at its height this many metres before him
static var SPIDER_RUN_M := 12.0    # (0.63) ... after going there, one way, over this many metres
const SPIDER_TOP := 566.0       # the highest a spider's middle goes: its back under the ceiling
# Waves of flyers: 2 at 9 m/s up to 10 at 30 m/s, 0.9 s apart down to 0.3 s. On foot they come at head
# height (stay down) or just over his head (Double saut); a low one (jump it) only with WAVE_JUMP seconds
# before the next. With the Vol each one aims at his height. Nothing else on the road while they pass.
static var WAVE_N := [2, 10]
static var WAVE_GAP := [0.9, 0.3]
const WAVE_JUMP := 0.8
# Rare floating things, zigzagging a little within reach of a jump: a life, or an hourglass (a brake: 20 %
# of his speed off, for the rest of the run, or of the scenery in Histoire). The hourglass, once on the
# screen, goes on ahead at BRAKE_PACE of his speed: it stays in sight a long time.
static var BONUS_EVERY := [1400.0, 2400.0]   # metres between two
# 0.47: what floats there, alone (for two: nothing, their bubble is their second chance). BONUS_SHARE: the
# hourglass's share, then what was the feather's (0.55: an hourglass too); the rest an urn, once a run at most,
# from URN_FROM metres.
static var BONUS_SHARE := [0.4, 0.45]
static var URN_FROM := 600.0          # (unused since 0.65)
static var URN_EVERY := 25000.0       # (0.65) a flying urn: extremely rare, one every this many metres, never in Histoire
# 0.55, equipped (Run illimitée only): the Idole dorée adds IDOL_MUL[level] to every coin picked up; the Corne
# de brousse: out of the temple on the rhino, for HORN_M[level] metres.
const IDOL_MUL := [0.0, 0.25, 0.5, 0.75, 1.0]   # (0.84: level 4, « ×2 », only a Course du jour imposes it)
# (0.84) The rule items (reglages/plan-objets-combines.md), only in a Course du jour:
const PURSE_COST := 500                 # Bourse de vie: what a blow costs (no hearts; fewer coins: KO)
const SPEEDO_HIT := 4.0 * PPM           # Compteur: the speed a blow takes off (no hearts) ...
const SPEEDO_MIN := 5.0 * PPM           # ... under this, KO
const SPEEDO_COIN := 0.1 * PPM          # ... with the Turbine, the speed a coin gives back
const TURBINE_STEP := 100               # Turbine à pièces: +1 m/s every this many coins carried ...
const TURBINE_MAX := 8                  # ... up to +8 m/s
const BATTERY_SPEED := 1.2              # Pile survoltée: faster from the start ...
const BATTERY_GRAV := 1.4               # ... falls harder ...
const BATTERY_JUMP := 1.12              # ... jumps quicker (lower: 1.12² / 1.4) ...
const BATTERY_GAP := 0.5                # ... and twice the dangers (the gaps halved, never under what a landing needs)
const REPRIEVE_S := [0.0, 3.0, 6.0, 10.0]   # Sursis: the last sprint's seconds a level ...
const REPRIEVE_MUL := 1.6               # ... at this times his speed
const SPRINT_K := [0.0, 1.0, 1.7, 2.25] # (0.84) Sprint: SPEED_SPRINT times this a level (2 and 3: a Course du jour)
const HORN_M := [0.0, 300.0, 500.0, 800.0]
const BONUS_LOW := 60.0                 # (0.44: a much wider zigzag, BONUS_ZIG seconds each way)
const BONUS_HIGH := 290.0
const BONUS_ZIG := 0.7
static var BRAKE_SHARE := 0.2
static var BRAKE_PACE := 0.75
const DART_TOP := 560.0                  # the highest a flyer can come: the hero's middle just under the ceiling
const CAMP_BAND := 70.0
static var CAMP_TIME := 2.6
static var CAMP_AGAIN := 1.6
# The swarms: the first one between FM_FIRST metres, the next ones FM_NEXT after the last.
static var FM_FIRST := [300.0, 380.0]
static var FM_NEXT := [170.0, 300.0]
# Dernier élan: knocked out on the last heart, he is thrown ahead (LEAP_KICK x his speed, more per
# level) and up (more the faster he ran), slows down gently and bounces once per level.
const LEAP_KICK := 1.3
const LEAP_KICK_LVL := 0.15
const LEAP_UP := 820.0
const LEAP_UP_SPEED := 0.25
const LEAP_UP_MAX := 1150.0
const LEAP_DRAG := 0.12
const LEAP_BOUNCE := 0.8
const ACID_BALL := 36.0
const ACID_PUDDLE := 120.0
const ACID_CLOSING := 650.0
const PERCH := 400.0
const ZIG_LOW := 70.0
const ZIG_HIGH := 230.0
const ZIG_PERIOD := 1.6
const HANG_Y := 190.0

# (0.59) The dungeon's pipes: thrown up this fast out of a « pipeup » (its coins at PIPE_PEAK), down a mouth's
# slope over PIPE_SLOPE; a swarm of will-o'-the-wisps is a wall over a pipe WISP_WALL of the time (past 450 m).
const PIPE_LAUNCH := 1150.0
const PIPE_PEAK := 380.0
const PIPE_SLOPE := 170.0
static var WISP_WALL := 0.35
# ---------- 0.60: the eagle, the heights' guardian (Histoire, alone) ----------
# In the heights (EAGLE_AT metres in), alone, the scenery held until it is beaten. Three lines (low, middle,
# high: EAGLE_LANES, their middles over the floor; EAGLE_BAND tall, the hero is 92: in another line, he is
# clear). Phase 1, a clear sky: it flies off and rushes along one line from the right, the line flashing
# EAGLE_WARN s before (EAGLE_RUSHES times, never the same line twice in a row). Phase 2, dark clouds: it hovers
# by him and slams its wings shut over two lines, the middle and one more, raised EAGLE_RAISE s first
# (EAGLE_SLAMS times). Phase 3, the storm: it roars and does not attack; hail falls slowly, to slip between
# (EAGLE_STORM s). The end: lightning roasts it, it crashes into a column; he lands on the column, where the
# yellow piece of the relic (the amber head: the Sphère) waits; then on to the dungeon.
class Eagle:
	var phase := "enter"     # enter, rush, wings, storm, strike, crash, relic, land
	var t := 0.0             # time in the phase
	var step := ""           # rush: out, warn, go, pause; wings: raise, slam, rest
	var st := 0.0            # time in the step
	var sx := 0.0            # where it is on the screen (game units from the camera's left)
	var y := 0.0             # its middle (world y)
	var n := 0               # attacks done in this phase
	var lane := -1           # rush: its line; wings: the line left free
	var last := -1
	var obs: Array = []      # the boxes that hurt now
	var hail_t := 0.0
	var hail_hi := false
	var pillar_x := 0.0      # the end: the column (world x)
	var fall_x := 0.0
	var fall_y := 0.0
	var vmax := -1.0         # the end: how fast he may still go (he stops on the column); -1 no limit
	var dark := 0.0          # 0 a clear sky, 1 dark clouds, 2 the storm (render.gd eases to it)
	var bolt := -1.0         # a flash of lightning: how long ago (-1 none)

static var EAGLE_AT := 700.0
const EAGLE_LANES := [150.0, 300.0, 450.0]
const EAGLE_BAND := 116.0
const EAGLE_RUSHES := 6
const EAGLE_WARN := 1.1
const EAGLE_RUSH := 1500.0
const EAGLE_W := 230.0
const EAGLE_SLAMS := 6
const EAGLE_RAISE := 1.0
const EAGLE_SLAM := 0.35
const EAGLE_REST := 0.7
const EAGLE_STORM := 14.0
const EAGLE_HAIL := 0.42
const HAIL_V := 170.0
const HAIL_R := 30.0
const PILLAR_TOP := 330.0

## The eagle's turn: it comes, then its phases, then the end (see above). Alone, in Histoire only.
static func eagle(run: Run, d: float) -> void:
	if run.eagle == null:
		if run.eagle_done or run.mode != "story" or run.coop or run.dead or run.leap != null or run.boss != null:
			return
		if not run.sky or biome_at(run, run.cam + run.sx) != SKY:
			return
		if run.sky_dist0 < 0:
			run.sky_dist0 = run.dist
		if run.dist < run.sky_dist0 + EAGLE_AT:
			return
		var ne = Eagle.new()
		ne.sx = run.view_w + 260
		ne.y = GROUND - EAGLE_LANES[2]
		run.eagle = ne
		run.next_biome_at = INF                      # (the dungeon waits until it is beaten)
		run.fm = null
		run.fm_due = false
		run.next_fm = INF
		run.cues.clear()
		for o in run.obs:                            # the heights' road ahead: gone, the eagle alone
			if not o.gone and o.x + o.w > run.cam + run.sx + 40:
				o.gone = true
		run.relic = 1
		run.events.append("eagle")
		return
	var e: Eagle = run.eagle
	var p = run.p
	var px = run.cam + run.sx
	e.t += d
	e.st += d
	if e.bolt >= 0:
		e.bolt += d
	e.vmax = -1.0
	match e.phase:
		"enter":                                     # it flies in and hovers, high on the right
			e.sx += (run.view_w * 0.74 - e.sx) * minf(1, d * 2.2)
			e.y += (GROUND - EAGLE_LANES[1] - e.y) * minf(1, d * 2.0)
			if e.t > 2.0:
				_eagle_phase(run, e, "rush")
				e.step = "out"
		"rush":
			match e.step:
				"out":                               # up and off the screen
					e.sx += 700 * d
					e.y -= 600 * d
					if e.st > 0.5:
						_eagle_lane(e, W.randi() % 3)
						e.step = "warn"
						e.st = 0
						run.events.append("screech")
				"warn":                              # its line flashes at the right edge
					e.sx = run.view_w + 200
					e.y = GROUND - EAGLE_LANES[e.lane]
					if e.st >= EAGLE_WARN:
						var o = add_obs(run, px + run.view_w - run.sx + 40, e.y - EAGLE_BAND / 2, EAGLE_W, EAGLE_BAND, "eagle", false)
						o.ghost = false
						o.vx = run.speed - EAGLE_RUSH
						e.obs = [o]
						e.step = "go"
						e.st = 0
						run.events.append("rush")
				"go":                                # across the screen along its line
					e.sx -= EAGLE_RUSH * d                # (with its box: the same pace across the screen)
					if e.sx < -EAGLE_W:
						for o in e.obs:
							o.gone = true
						e.obs = []
						e.n += 1
						e.step = "pause"
						e.st = 0
				"pause":
					if e.st > 0.35:
						if e.n >= EAGLE_RUSHES:
							_eagle_phase(run, e, "wings")
							e.sx = run.view_w + 200
						else:
							_eagle_lane(e, W.randi() % 3)
							e.step = "warn"
							e.st = 0
							run.events.append("screech")
		"wings":                                     # dark clouds: by him, its wings over two lines
			e.dark = 1.0
			e.sx += (run.sx + 230 - e.sx) * minf(1, d * 3)
			e.y += (GROUND - EAGLE_LANES[1] - e.y) * minf(1, d * 3)
			match e.step:
				"", "rest":
					if e.st >= (0.8 if e.step == "" else EAGLE_REST):
						for o in e.obs:
							o.gone = true
						e.obs = []
						if e.n >= EAGLE_SLAMS:
							_eagle_phase(run, e, "storm")
						else:
							e.lane = 0 if W.randf() < 0.5 else 2   # the line left free: low or high
							if e.lane == e.last and W.randf() < 0.6:
								e.lane = 2 - e.lane
							e.last = e.lane
							e.step = "raise"
							e.st = 0
							run.events.append("screech")
				"raise":
					if e.st >= EAGLE_RAISE:            # they slam shut: the middle line and the other one
						var x0 = px - 140
						var w_ = 140 + run.speed * EAGLE_SLAM + 260
						for k in 3:
							if k == e.lane:
								continue
							var o = add_obs(run, x0, GROUND - EAGLE_LANES[k] - EAGLE_BAND / 2, w_, EAGLE_BAND, "eagle", false)
							o.ghost = false
							e.obs.append(o)
						e.step = "slam"
						e.st = 0
						run.shake = maxf(run.shake, 0.35)
						run.events.append("slam")
				"slam":
					if e.st >= EAGLE_SLAM:
						for o in e.obs:
							o.gone = true
						e.obs = []
						e.n += 1
						e.step = "rest"
						e.st = 0
		"storm":                                     # the storm: it roars, the hail falls
			e.dark = 2.0
			e.sx += (run.view_w * 0.8 - e.sx) * minf(1, d * 2)
			e.y += (GROUND - EAGLE_LANES[2] - 40 - e.y) * minf(1, d * 2)
			if floori(e.t / 2.6) > floori((e.t - d) / 2.6):
				run.events.append("roar")
			e.hail_t -= d
			if e.hail_t <= 0 and e.t < EAGLE_STORM - 1.5:
				e.hail_t = EAGLE_HAIL
				e.hail_hi = not e.hail_hi            # (one high, one low: never two in one column)
				var hy = rnd(60, 300) if e.hail_hi else rnd(300, GROUND - 160)
				var o = add_obs(run, px - run.sx + run.view_w + rnd(40, 260), hy, HAIL_R, HAIL_R, "hail", false)
				o.ghost = false
				o.vy = HAIL_V * rnd(0.8, 1.2)
			if e.t >= EAGLE_STORM:
				_eagle_phase(run, e, "strike")
				e.bolt = 0.0
				e.pillar_x = px + run.view_w * 0.95
				run.events.append("thunder")
				run.flash = 1.0
				run.shake = 1.0
		"strike":                                    # roasted by the lightning
			if e.t >= 0.7:
				_eagle_phase(run, e, "crash")
				e.fall_x = run.cam + e.sx
				e.fall_y = e.y
		"crash":                                     # it falls into the column, then down into the mist
			var k = clampf(e.t / 0.9, 0, 1)
			var wx = lerpf(e.fall_x, e.pillar_x, k)
			var wy = lerpf(e.fall_y, GROUND - PILLAR_TOP + 40, k * k)
			if e.t > 0.9:
				wx = e.pillar_x + 30
				wy = GROUND - PILLAR_TOP + 40 + 900 * (e.t - 0.9) * (e.t - 0.9)
			if e.t - d < 0.9 and e.t >= 0.9:
				run.events.append("eaglefall")
				run.shake = 1.0
			e.sx = wx - run.cam
			e.y = wy
			if e.t > 1.8:
				_eagle_phase(run, e, "relic")
		"relic":                                     # to the column's top, where the piece waits
			var r = e.pillar_x - px
			e.vmax = sqrt(2 * 700 * maxf(0, r))      # (he slows down to stop on it)
			var top = GROUND - PILLAR_TOP
			p.y = move_toward(p.y, top, 700 * d)
			p.vy = 0
			p.flying = false
			p.rotor = false
			if r <= 4:
				p.y = top
				p.ground = true
				_eagle_phase(run, e, "land")
				if run.chap < 2:                     # Histoire: the amber head, its power at once (the Sphère)
					run.won = 1
					grant(run, RELIC_POWERS[1])
				run.events.append("relic")
				run.events.append("eaglewon")
		"land":                                      # on the column, the piece held up
			e.vmax = 0.0
			p.y = GROUND - PILLAR_TOP
			p.vy = 0
			p.ground = true
			if e.t > 2.2:
				for o in e.obs:
					o.gone = true
				run.eagle = null
				run.eagle_done = true
				run.urns += 1                        # (an urn for it, as for Vorace)
				run.urn_why.append("L'Oiseau Tempête vaincu")
				run.events.append("urn")
				run.next_biome_at = run.dist         # on to the dungeon
				p.ground = false
				p.vy = -300

static func _eagle_phase(run: Run, e: Eagle, ph: String) -> void:
	e.phase = ph
	e.t = 0.0
	e.step = ""
	e.st = 0.0
	e.n = 0
	for o in e.obs:
		o.gone = true
	e.obs = []

## A line for the next rush: never the same twice in a row.
static func _eagle_lane(e: Eagle, k: int) -> void:
	if k == e.last:
		k = (k + 1 + W.randi() % 2) % 3
	e.lane = k
	e.last = k

# Follower monsters: FM_LANES lanes of FM_STEP each above the floor.
const FM_W := 90.0 * SIZE
const FM_H := 64.0 * SIZE
const FM_RUSH := 1150.0
const FM_LANES := 5
const FM_STEP := 110.0
# (0.74) Up high with the Vol he was out of every lane (the top one's middle 135 units down, the ceiling at 24):
# camping under the ceiling dodged every swarm; a sixth lane came, right under the ceiling.
# (0.80, his wish of 01/12) No sixth lane: when he can fly (the Vol, or the heights) the five are spread a little
# wider, from FM_WIDE_LOW to FM_WIDE_HIGH (their middles). The lowest always strikes him on the floor, curled up
# in the Sphère too (its band, 18 units each way of its middle once its edges are forgiven, meets the Sphère's
# box: 586 to 628, 604 to 646 on the heights' mist); the highest always strikes him flying with his head against
# the ceiling (his box 30 to 114).
const FM_WIDE_LOW := 600.0
const FM_WIDE_HIGH := 95.0

## (0.74) The middle of a swarm's lane k; (0.80) `wide`: when he can fly, the five up to the ceiling.
static func fm_y(k: int, wide: bool = false) -> float:
	if wide:
		return FM_WIDE_LOW - k * (FM_WIDE_LOW - FM_WIDE_HIGH) / (FM_LANES - 1)
	return GROUND - (k + 0.5) * FM_STEP

## (0.80) He can fly here (the Vol, or the heights): the swarm's lanes go up to the ceiling.
static func fm_wide(run: Run) -> bool:
	return tier_of(run) == 2 or run.sky

## How many lanes a swarm has: five (0.74 to 0.79: a sixth one under the ceiling when he could fly).
static func fm_lanes(_run: Run) -> int:
	return FM_LANES

## (0.74) The lane his body is in (the nearest middle).
static func fm_lane_of(run: Run, n: int) -> int:
	var mid = run.p.y - HERO_H / 2
	var wide = fm_wide(run)
	var best = 0
	for k in n:
		if absf(fm_y(k, wide) - mid) < absf(fm_y(best, wide) - mid):
			best = k
	return best

## (0.74) A swarm is about to strike where he is: one of its lanes crosses him as it aims or charges (render.gd
## shows a red « ! » over him, his lane's band brighter).
static func fm_threat(run: Run) -> bool:
	var f = run.fm
	if f == null or f.ghost or f.hit or run.dead or run.leap != null:
		return false
	if not (f.phase == "aim" or (f.phase == "fire" and f.t < LASER_ON)):
		return false
	var tall = BALL_TALL if run.ball_on else HERO_H
	var top = run.p.y - tall + 6
	var bot = run.p.y - 2
	var half = (LASER_H if f.biome == 2 else FM_H * FM_THICK) / 2
	for k in f.act.size():
		if f.act[k] and fm_y(k, f.wide) - half + 6 < bot and fm_y(k, f.wide) + half - 6 > top:
			return true
	return false
# The city's drones (0.56): once there they charge LASER_ON s, then the beam burns LASER_LIVE s only (it was
# 0.45 s) and fades by LASER_END. Before it, a beep LASER_TICKS seconds before it burns (a ring closing on each
# drone, render.gd), and « SAUTE ! » over him from the third one when a lane aimed at crosses him standing: a
# jump from then to 0.1 s before the beam gets him over it.
const LASER_ON := 0.3
const LASER_LIVE := 0.15
const LASER_OFF := LASER_ON + LASER_LIVE
const LASER_END := LASER_OFF + 0.15
const LASER_TICKS := [0.9, 0.6, 0.3]
const LASER_H := 40.0

static var GEMS := {"y": 5, "r": 10, "b": 20}
static var SCATTER := [0.0, 0.012, 0.022, 0.035]
const HEART_GOLD := 25
# Picking up: one box, COIN_HALF to each side of him, from just under his feet to COIN_TOP above his head
# (the leaves on his head reach well above his hitbox). Rolled into a ball, as high as the ball (BALL_REACH).
# (It used to be that box and a circle round his middle: the box now has the circle's width.)
const COIN_HALF := 44.0 * SIZE
const COIN_TOP := 30.0 * SIZE
const COIN_UNDER := 4.0
const BALL_REACH := 64.0 * SIZE
const BALL_UNDER := 20.0
# (0.68) Rolled up in the Sphère's mode, he is the ball: its hitbox (the leaves' ball, 57 units across, forgiving
# as his own is).
const BALL_TALL := 50.0
const BALL_HALF := 20.0
const BLAST_COINS := 30
const CELL := 44.0
const REACH := [230.0, 400.0, 600.0]
const GALLERY := 58.0
const STEP := 135.0
const HOLLOW := 66.0
const PROP_CELL := 150.0 * PIXEL
const PROP_KINDS := 9
const PROP_FERN := 3
const PROP_FLOWER := 4
const PROP_SHROOM := 5
const PROP_LANTERN := 6
const PROP_GONE := [0, 2]                # the forest's big tree and its signpost: no longer stood behind the path
const LOW := 64.0
const HEAD := 165.0
const DECOR_W := 70.0
# (0.73) What is behind him is kept (and drawn) until this far off the screen's left edge, whatever it is: nothing
# that can still be seen goes away (and a wider screen, later, will see more of what is behind).
const UNLOAD := 700.0
# (19/12) The forest's road, drawn as text in reglages/foret.txt: sections of floors, dangers and coins.
static var FOREST_ON := true
static var FOREST_FROM := 70.0         # metres: the warm-up's end
static var FLOOR_H := 158.0            # one floor up: a full press climbs it, a tap (under 0.15 s) never does
const FOREST_CELL := 0.1               # seconds: one column of a drawing
const FOREST_SHORT := 5.6              # seconds: less room than that, no section is begun (the shortest fits)
const FOREST_CHUNK := 8                # columns laid at a time
const BRAMBLE_H := 58.0               # the brambles on the ground (their thorns a little higher)
const SHROOM_W := 94.5                 # the bouncing mushroom: its cap (42 px), how high it stands out of the grass
const SHROOM_H := 58.0
static var SHROOM_V := 1336.0          # ... its throw: the walkway of the second floor, with a little to spare
static var ARROW_WARN := 1.25          # a flyer sent along a floor: its "!" shows that long before it goes
const FOREST_SKIM := 132.0             # a spider that stops just over his hair (its middle over the floor)
const FOREST_LOW_CEIL := 290.0         # ... just under a tap's height: a full press hits it
static var FOREST_REST := [0.5, 1.4]   # seconds of calm after a section, and after a wave of them
static var FOREST_WAVE := 3            # sections in a wave
static var FOREST_TALE := 2            # the usual patterns laid between two waves (only those that change the ground)
const FOREST_TALES := ["hollow", "hills", "ledge", "stairs", "perch", "hop", "row", "nest", "spiders", "wave", "padchain", "padzig", "log", "gallery"]
static var FOREST_STEP := 330.0        # metres between two steps of difficulty
static var forest = null               # the sections read (null: not read yet)
static var forest_only := ""           # tools/road_lab: that section again and again
static var forced_seed := -1           # the bench: --seed

const PLAT_KIND := ["isle", "isle", "hover", "walk"]

# Groups of coins drawn as text in reglages/patterns.txt.
static var shapes: Array = []

# ---------- the things in a run ----------

class Player:
	var bdx := 0.0                 # (0.69) in a pipe of the dungeon: where the ball is drawn, ahead (+) or behind
	var y := 630.0
	var vy := 0.0
	var ground := true
	var plat = null
	var cruise := 0.0
	var jumps := 0
	var buf := 0.0
	var coyote := 0.0        # (11/12) off an edge without jumping, a moment ago: a press is still a jump from the floor
	var phase := 0.0
	var flying := false
	var rotor := false
	var flew := false        # the rotor was used since he left the ground: he drops faster (VOL_DROP)
	var spin := 0.0
	var roll := 0.0
	var inv := 0.0
	var squash := 0.0
	var hang := false
	var vine_leap := false
	var sprung := false         # (19/12) thrown up by a bouncing mushroom: the same height, the button held or not
	var ball = null
	var balled := 0.0
	var diving := false     # Bottes de métal: plunging down, the quake when he lands

class Obs:
	var own := false              # sent at him alone (anti-camping), not part of the road
	var x := 0.0
	var y := 0.0
	var w := 0.0
	var h := 0.0
	var kind := ""
	var fragile := false
	var ghost := false
	var gone := false
	var passed := false
	var dodged := false         # a missile gone past him untouched (counted once, for the objectives)
	var air := false            # (0.82) he was off the ground while it crossed (« Pas passé loin, celui-là »)
	var ride := false
	var biome := 0
	var ph := 0.0
	var mid := false
	var state := ""
	var t := 0.0
	var ball := false
	var lob := false
	var land := 0.0          # a blob in the air: where it will land (Vorace's fairness check)
	var drop := false
	var aim := false         # a flyer that takes his height when its "!" shows (the Vol)
	var alt := 0.0           # a flyer gone across: its height over the floor, kept all the way
	var meet := 0.0          # (0.55) on foot: where it will meet him (worked out as it stops)
	var y0 := 0.0            # a red spider: the middle of its course, and how far it goes each way
	var amp := 0.0
	var osc := 0.0           # (0.74) a red lily pad of the heights: it swings from y0 this far (odir: up -1, down 1),
	var odir := 1.0          # all the time, never into the corridor (Game._lily_field)
	var big := false         # (0.74) a big lily pad (LILY_BIG_W wide)
	var lane_y := -1.0       # (0.61) a red spider: the line it stops on before he gets there, and how fast it goes
	var lane_v := 0.0
	var puddle := false
	var lane := 0.0
	var vx := 0.0
	var vy := 0.0
	var g := 0.0
	var up := false          # (0.87) spikes hanging under the vault, points down
	var lead := 0.0          # (19/12) a flyer sent along a floor (reglages/foret.txt, D): its own warning time, its height kept
	var squash := 0.0        # (19/12) a bouncing mushroom, pressed down: 1 as he leaves it, back to 0
	var plant := false       # (19/12) a "spiky" rooted in the forest's ground: a carnivorous plant, snapping shut...
	var snap_t := -99.0      # ... at this time of the run, as he goes over it
	var tuft := false        # (19/12) a "hover" hanging under a walkway: a tuft of brambles, no spider
	var near := INF          # (12/12) « Frôlé ! »: the nearest he went by it so far (box to box, game units)
	var touch := false       # ... he touched it (a blow, or let through): never a near miss then
	var near_done := false   # ... it is behind him: judged once

class Coin:
	var x := 0.0
	var y := 0.0
	var gem := ""
	var heart := false
	var tight := ""
	var toss := false
	var tvx := 0.0
	var tvy := 0.0
	var loot := -1.0
	var vx := 0.0
	var vy := 0.0
	var gone := false
	var blast := false       # thrown out of the temple: it follows the floor once it rests
	func _init(px: float, py: float) -> void:
		x = px
		y = py

class Plat:
	var x := 0.0
	var y := 0.0                   # its top at its left end
	var w := 254.0
	var slope := 0.0               # 0.50: how much lower its right end stands (negative: higher), fixed: top_at
	var kind := ""
	var t := 0.0
	var bobbing := false
	var y0 := 0.0
	var ph := 0.0
	var bob := 0.0
	var size := 1
	var vault := 0                 # (0.87) the vault of level 3's corridor: 1 the Brèches', 2 the Voûte's (its rail)
	var row := NAN                 # (08/12) a deck's slab: where the drawing of its row begins (render.gd, no seam)

## (19/12) One section of the forest's road (reglages/foret.txt).
class Section:
	var name := ""
	var level := 1
	var from := 0.0                # metres: not before
	var cols := 0
	var rows: Array = []           # [floor, "=" or ".", its text]

class Part:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var life := 0.0
	var span := 1.0
	var c := Color.WHITE
	var s := 4.0
	var g := 0.0
	var shard := -1
	var biome := 0
	var rot := 0.0
	var vr := 0.0

class Item:
	var x := 0.0
	var kind := ""
	var ph := 0.0
	var y := 0.0
	var gone := false

class Hill:
	var x := 0.0
	var w := 0.0
	var h := 0.0
	var biome := 0
	var seed := 0
	var isles := false             # 0.49: platforms stand in front of it (the forest: the mound they come from)

class Decor:
	var x := 0.0
	var biome := 0
	var broken := false

class Zone:
	var x := 0.0
	var w := 0.0
	var kind := ""
	var im = null          # the burrow's picture, made by the renderer
	var of := -1
	var open := false      # (0.59) a pipe of the dungeon: anyone gets in (curled up), not only with the Sphère
	var launch := false    # ... out of it thrown up high
	var launch_v := 0.0    # (0.67) ... this fast (0: PIPE_LAUNCH)
	var mouth := -1.0      # ... its mouth in the air, this high over the floor (in as he passes it), out by the floor
	var wall := false      # ... the way under a wall of will-o'-the-wisps: in anywhere along it
	var tube := 0          # (0.69) the dungeon in two: +1 going up, -1 going down
	var from_line := 0     # (0.70) ... from which line to which: 0 the floor, 1 a jump over it, 2 the deck, 3 a jump over it
	var to_line := 2
	var shape := ""        # ... its way (TUBE_SHAPES)
	var path := PackedVector2Array()    # ... the ball's middle along it (world), from its mouth to its way out
	var lens := PackedFloat32Array()    # ... the length run at each point

class Monkey:
	var x := 0.0
	var ph := 0.0
	var seen := -1.0

class Pit:
	var x0 := 0.0
	var x1 := 0.0

class Gone:
	var kind := ""
	var hang := false
	var x := 0.0
	var y := 0.0
	var t := 0.0

class Mount:
	var kind := ""
	var t := 0.0
	var until := 0.0         # (0.55) the Corne de brousse's rhino: the distance it goes to (0: its own time)

class Boss:
	var phase := "enter"
	var t := 0.0
	var sx := 0.0
	var next := 1.2
	var wind := 0.0
	var attack := ""
	var open := 0.0
	var wx := 0.0
	var crushed := false
	var last_step := -1
	var ahead := 0.0         # the next puddle's distance ahead of the hero, chosen with the attack
	var pair_lane := 0.0     # the second ball of the next "pair"
	var last_gap := -1       # the free lanes of the last fan (the next stays within reach)

class Swarm:
	var wall := false          # (0.59) the dungeon: its first wave fills every lane, a pipe under it (Zone.wall)
	var walled := false
	var biome := 0
	var waves := 1
	var aim := 1.7
	var act: Array = []
	var level := 0
	var phase := "aim"
	var t := 0.0
	var sx := 0.0
	var hit := false
	var ghost := false
	var wide := false          # (0.80) when he can fly: its five lanes from the floor up to the ceiling (fm_y)

class Active:
	var t := 0.0
	var cd := 0.0
	var full := 0.0

class Leap:
	var n := 0
	var v := 0.0
	var planted := false      # head first in the ground: legs kicking until the end
	var pt := 0.0
	var still := false        # (0.74) the heights' long fall: knocked out cold, limp all the way (no kicking)
	var come := -1.0          # (0.85) run.t of the blow when the pygmies set off at once (they run in while he flies)

## A stick of TNT in the air (Fana de TNT): it blows up when its time is out.
class Shot:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var t := 0.0
	var spin := 0.0

class Box:
	var l := 0.0
	var r := 0.0
	var t := 0.0
	var b := 0.0

## What the player does this frame (main.gd fills it).
class Controls:
	var pressed := false
	var hold := false
	var dash := false
	var slow := false
	var stomp := false       # Bottes de métal
	var tnt := false         # Fana de TNT
	var monster := false     # RedMonster
	var ball := false        # (0.65) the Sphère's button: Normal / Sphère

class Shape:
	var name := ""
	var base := 0
	var rows: Array = []
	var cols := 0
	var top := 0.0

class Run:
	var mode := "story"
	var up: Dictionary = {}
	var view_w := 960.0
	var t := 0.0
	var cam := 0.0
	var sx := 10.0
	var base := 280.0
	var speed := 280.0
	var road_speed := 280.0           # the speed without the hourglasses: the road's spacing (the same seed, the same road)
	var dist := 0.0
	var gold := 0
	var gems := 0
	var hearts := 1
	var max_hearts := 1
	var p := Player.new()
	var obs: Array = []
	var coins: Array = []
	var plats: Array = []
	var parts: Array = []
	var events: Array = []
	var next_x := 1500.0
	var biome := 0
	var prev_biome := 0
	var blend := 1.0
	var next_biome_at := INF       # the first change comes once Vorace is beaten
	var by_mark := false
	var glitch := 0.0
	var calm_until := 0.0          # after the boss: only coins, then a gentle road (world x)
	var trans_calm := Vector2(INF, -INF)   # (0.83) around where two sceneries meet: only coins (world x, from .x to .y)
	var panos := {}                # (0.86) the free Panos decided (render.gd _pano_at): place -> {p, x} or null
	var pano_end := -INF           # (0.86) the right side of the farthest one (world x): the next scenery begins past it
	var split_end := -INF          # (0.69) the dungeon in two: where its last cycle ended (a new stretch past it)
	var split_hard := 0            # ... which part is the hard one in this stretch: 0 below, 1 above
	var split_next := [0.0, 0.0]   # ... where each part's next danger may stand (kept from one cycle to the next)
	var split_starts: Array = []   # (0.70) where each stretch began (its banners taken away in 0.83, his wish)
	var dplay := 0                 # (0.87) level 3's way with the Sphère (DUNGEON_PLAY when the run is made)
	var dg_end := -INF             # ... where the corridor's last cycle ended (a new stretch past it)
	var dg_next := 0.0             # ... where its next thing may stand (kept from one cycle to the next)
	var dg_n := 0                  # ... things laid since the stretch began (DG_RAMP)
	var dg_form := 0               # ... the Brèches: the form the last thing wanted (0 on foot, 1 rolled up)
	var dg_side := 0               # ... the Voûte: the side of the last strip (0 the floor, 1 the vault)
	var dg_h := 0                  # ... the Voûte: slaloms of portcullises laid in this stretch (the first: one alone)
	var dg_starts: Array = []      # ... where each stretch began (its sign)
	var flip := false              # ... the Voûte: the ball going up to the vault, or stuck under it
	var easy_until := 0.0
	var dash := Active.new()
	var slow := Active.new()
	var boots := Active.new()
	var tnt := Active.new()
	var monster := Active.new()      # RedMonster: t = the seconds at twice the speed left
	var shots: Array = []          # the sticks of TNT in the air
	var rewind_left := 0
	var dead := false
	var shake := 0.0
	var flash := 0.0
	var wait := 0.0
	var wait_max := 0.0                # (0.52) the longest the wait has been: how far the camera has slid
	var exploded := false
	var boom := 0.0
	var biome_x := -1e9             # world x where the current scenery begins
	var coop_biome_x := INF         # for two: the road's next mark, where spawn_pattern changes the scenery
	var coop_xb := INF              # Histoire for two: where Vorace shows (the hero's x), see COOP_VIEW
	var coop_xf := INF              # ... where she falls
	var coop_xg := INF              # ... where her blue gems are laid
	var coop_gems := false          # ... laid already
	var coop_zone_at := INF         # ... where the next place's speed starts (the hero's x)
	var boss_rng := RandomNumberGenerator.new()   # for two: Vorace's own dice (she aims at each hero apart)
	var touched := {}              # scenery that reacted: cell -> when
	var monkeys: Array = []
	var terrain: Array = [Vector2(-1e9, 630.0)]   # the floor's outline, see floor_at
	var zones: Array = []
	var items: Array = []
	var mount = null
	var gone = null
	var vine := 0.0
	var next_mount := 0.0
	var fm = null
	var fm_due := false
	var next_fm := 0.0
	var block_end := 0.0
	var sec = null                 # (19/12) the forest's section being laid: {"s": Section, "c": column, "k": difficulty}
	var sec_n := 0                 # ... how many laid so far
	var sec_last: Array = []       # ... the last ones' names (not again at once)
	var sec_tale := 0              # usual patterns still to come before the next wave
	var secs: Array = []           # ... where each one lies: {"x0", "x1", "name", "k"}
	var leap = null
	var decor: Array = []
	var hills: Array = []
	var boss = null
	var boss_done := false
	var pits: Array = []
	var boss_at := 2000.0
	var relic := 0.0
	var own := 0.0
	var h := 0.0
	var max_h := 0.0
	var god := false
	var banked := false
	var debug := false             # started with something changed in the debug menu: no record
	var seed := 0                  # the road's seed (the same seed, the same road)
	var rng := RandomNumberGenerator.new()
	var zone_t := 0.0              # Histoire: when the current scenery began (pace_t; the speed starts again)
	var pace_t := 0.0              # 0.49: the speed's clock: t, except while the guards talk (alone)
	var talks: Array = []          # 0.49: what the guards say on this run (talks_for)
	var chap := 0                  # 0.49: Histoire: the relic's pieces held at the start
	var won := -1                  # 0.49: the piece won on this run (its index), -1: none
	var zone_k := 1.0              # (unused)
	var mounts: Array = ["gorilla", "rhino", "dragonfly"]   # the animals that may wait on the road (Montures: on / off)
	var brake := 0.0               # what the brakes picked up take off his speed, for good
	var speedo_loss := 0.0         # (0.84) Compteur: the speed the blows took (coins and lives give it back)
	var speedo_v := 0.0            # ... his own speed now, before any floor: what a blow is checked against
	var reprieve_t := 0.0          # (0.84) Sursis: the last sprint's seconds left
	var reprieved := false         # ... used (once a run)
	var battery_on := false        # (0.84) the Pile survoltée's speed given (rules_setup, once)
	var bonuses: Array = []        # the rare floating things (Item: kind "brake" or "urn")
	var urn_laid := false          # an urn floated this run
	var home_scene := -1           # (0.66) the temple's little scene (render.gd draw_home_scene): 0 the campfire, 1 the
	                               # ledges, 2 the rhino; -1 none (Histoire, races, for two)
	var chase_fled := false        # (0.83) the rhino and its pygmy ran off the screen to the right as the run began
	                               # (render.gd _scene_chase says so): the pygmy is found head first CHASE_PLANT_M on
	var chase_due := -2.0          # ... then the rhino's chance: -2 not drawn yet, -1 none, else the metre it waits at
	var no_coins := false          # (0.65) Affrontement « Trésor », its last race: no coins
	var sky_only := false          # (0.65) Affrontement « Pièces »: the misty heights, early and for good
	var ball_on := false           # (0.65) the Sphère's mode: rolled up for good, until pressed again
	var urn_n := 0                 # (0.65) urns laid so far (one every URN_EVERY m)
	var urns := 0                  # picked up this run
	var urn_why: Array = []        # (0.76) ... and why each came (the panel « Urne gagnée ! » says it)
	var lanterns := 0              # the forest's lanterns lit as he ran past (0.47: the escape's zone grows)
	var idol := 0.0                # the Idole dorée equipped: the share it adds (and what it has added so far)
	var idol_acc := 0.0
	var knives := 0                # (0.47-0.54: the Couteaux suisses in stock; none since), the escapes made this run
	var free_knives := 0           # (0.54) the escapes the Couteau suisse equipped still gives this run
	var escapes := 0
	var next_bonus := 0.0          # metres
	var camp_y := 0.0              # the height he has kept (the Vol), and for how long
	var camp_t := 0.0
	var last_gap := -1             # the gap of the last column of spiders
	var last_alt := -1.0           # (0.55) the height of the last flyer laid on foot, and of the last aimed one gone
	var last_aim := -999.0
	var fatal := false             # the blow that ends the run has been dealt ("fatal" event: the photo)
	var spider_xs: Array = []         # where the road laid its spiders (the columns, see add_hover)
	# Coop (coop.gd): two phones, two heroes, one road. No mount nor hourglass then (they change a
	# player's speed, so his road), and the road is laid for road_tier, the lesser of the two players'.
	var coop := false
	var home := 200.0                  # where on screen he runs (PX; in coop the guest a little behind the host)
	var road_tier := -1                # what the road may ask of him (-1: what his own upgrades allow)
	var mate = null                    # the partner's last state: {at, x, y, vy, v, g, f, ph, b, d}, world units
	var mate_view = null               # where he is drawn: his state a few hundredths ago, smoothed (Coop.view)
	var acts: Array = []               # for two: the actives he started this step (dash, slow, monster), told to the partner
	var act_in: Array = []             # for two: those the partner started, to start here next step (remote_act)
	var bubble := false                # fallen: he floats after the partner until rescued
	# The race for four (0.48, race.gd): the road as for two (coop is true), but whoever falls is out.
	var race := false
	var rivals: Array = []             # the others where they are drawn: [{k, name, x, y, ph, g, f, out}] (render.gd)
	var signs: Array = []              # boards along the road at friends' records: [{d (metres), name, own, x}]
	var board: Array = []              # the race's places, as main.gd last had them (Race.board)
	var saying := ""                   # Histoire: a line of the guards being said (main.gd shows it)
	var say_age := 0.0                 # ... since when (typed out SAY_RATE letters a second)
	var held := 0.0                    # ... how far he ran while they talked: not counted in the distance
	var blast_t := -1.0                # ... when the doorway blew out: the guards come out after him (render)
	var guards_off := -1.0             # ... when they turned back (their first line on the way: « DEMI-TOUR !! »)
	var cliff_due := false             # (0.54) the heights next after the forest: their cliff at the next pattern
	var cliff_x := -INF                # ... the cliff's edge (where the heights begin)
	var soar := 0.0                    # ... off it: falling, whatever is pressed, until the Vol takes him
	var escort := 0.0                  # ... Histoire: the guards on their gliders behind him (seconds left)
	var spectating := false            # (0.55) fallen in an Affrontement: he watches the others (spectate)
	var daily := false                 # (0.57) the Course du jour (daily.gd): its rule, its tiers
	var gain_mul := 1.0                # (0.57) ... how much faster the speed grows (its rule « Pressé »)
	var drop_kinds: Array = []         # (0.58) ... the dangers it leaves out (« obstacles | araignees »)
	var emote_me := {}                 # (0.58) for two: the words I just said ({text, t: the run's time then})
	var revives := {}                  # (0.59) Histoire: the levels whose one way back is used (level -> true)
	var skyfall = null                 # (0.59) Histoire, the heights: his long fall to the forest's floor ({t, ph, cut, at, x})
	var slimes: Array = []             # (0.59) Histoire, the dungeon: the slimes after him ({x, ph})
	var sky_n := 0                     # (0.59) the heights: figures laid since the last breath
	var cues: Array = []               # ... where the way through the next figure is ({x, y}: render.gd's arrows)
	var eagle = null                   # (0.60) Histoire, the heights: the eagle (Eagle), fighting
	var eagle_done := false
	var sky_dist0 := -1.0              # ... where the heights began (its distance)
	var emote_mate := {}               # ... and those my partner said
	var glide_go := false              # ... and off the cliff they have jumped (a line said « deltaplanes »)
	var say_queue: Array = []          # ... the lines still to say
	var talk_zones: Array = []         # ... where they talk: {at, x0, x1, lines, on, wait, done}
	var intro := false                 # ... the temple's scene: the camera still while they talk, then the blast
	var intro_len := 0.0               # ... how long it lasts (a touch skips it, once it has run a moment)
	var who := ""                      # ... who says the line being said (« Pépito », « Chef Massue »...)
	var say_face := ""                 # (0.78) ... and the face he makes saying it (« Pépito (rieur) »: render.gd)
	var dir_queue: Array = []          # (0.82) Histoire: P.I.F. and Pépito talking on the way (« route » in
	var dir_line := {}                 #   dialogues.txt): the lines to come, the one shown {who, face, text, dur, age}
	var dir_gap := 0.0                 #   a breath between two lines
	var dir_cd := {}                   #   each situation: when it was last commented (run.t)
	var dir_idle := 0.0                #   seconds without a touch
	var dir_saute := 0                 #   how many times P.I.F. shouted « SAUTE !!! »
	var dir_saute_t := -1.0            #   since its last shout, waiting for a jump (-1: not waiting)
	var dir_marks: Array = []          #   places to comment once passed: [{kind, x}] (a nest's end)
	var dir_tnt := false               #   the throw was commented: the blast's outcome next
	var dir_started := false           #   the first exchange, out of the temple
	var out := 0                       # out of the temple: 0 running out (Histoire: the camera still), 1 the camera
	var catch_from := 0.0              #   catching him up (from where he was on screen, since when), 2 following
	var catch_t := 0.0
	var guards: Array = []             # Histoire: the guards after him, [{x (world), v, on}] (render draws them)
	var caught = null                  # ... alone, planted with them at his heels: {t, x (the spit, world), gx}
	var fast := false                  # (0.89) the end hurried by a press (skip_end): END_FAST times as fast
	var bubble_pos := Vector2.ZERO     # where his bubble is (world)
	var mate_bubble := Vector2.ZERO    # where the partner's bubble is, following him (world)
	var strip_biome := -1          # Relique altérée: a short strip of another scenery, from strip_x0 to strip_x1
	var strip_x0 := 0.0
	var strip_x1 := 0.0
	var sky := false               # 0.53: he is in the misty heights now (the Vol on, the mist under him)
	var sky_ok := false            # ... and the heights may come on this run (Histoire, or the Vol worn: new_run)
	var pops: Array = []           # (12/12) words rising over him a moment ({text, col, t, life, dy, size})
	var graze_n := 0               # ... near misses in a row (each within GRAZE_CHAIN of the last)
	var graze_t := -99.0           # ... the run's time of the last one
	var leaves := 0                # (19/12) « Sans faute ! »: the leaves round him (LEAF_FULL: a shield)
	var leaf_t := -99.0            # ... the run's time the last one came
	var leaf_off := -99.0          # ... the run's time they were last scattered
	var leaf_lost := 0             # ... how many, then
	var cleans := 0                # ... sections without a blow, all of this run's
	var grazes := 0                # ... all of this run's
	var air_t := -99.0             # ... the run's time he was last in the air: a danger he did nothing about is no exploit

	## (0.65) The gravity powers: Gravité augmentée (lower, quicker jumps), Gravité réduite (higher, slower).
	func grav() -> float:
		return (Game.GRAV_UP if int(up.get("gravUp", 0)) > 0 else 1.0) * (Game.GRAV_DOWN if int(up.get("gravDown", 0)) > 0 else 1.0) \
			* (Game.BATTERY_GRAV if int(up.get("battery", 0)) > 0 else 1.0)

	func lvl(id: String) -> int:
		if sky and id == "flight":               # (0.53) the heights: the Vol always on
			return maxi(1, int(up.get(id, 0)))
		return int(up.get(id, 0))

# ---------- helpers ----------

# The world's own dice. What is laid on the road (patterns, floor, waiting animals, monsters, the boss's
# attacks, the temple's gold) draws only from these, never the sparks nor a player's own bonuses (Trèfle,
# Faune alcoolisée, Brouilleur...), which use rnd / pick. So a seed gives every player the same road:
# the coop, a friend's challenge. Each run keeps its own (run.rng, seeded by new_run); update() and
# new_run() make it the current one.
static var W := RandomNumberGenerator.new()
static var lay_log = null                # (0.86) an Array to fill with [x, kind, extent, gap] for each pattern, or null

static func wrnd(a: float, b: float) -> float:
	return a + W.randf() * (b - a)

static func wpick(arr: Array):
	return arr[W.randi() % arr.size()]

static func wshuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j = W.randi() % (i + 1)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t

static func rnd(a: float, b: float) -> float:
	return a + randf() * (b - a)

static func pick(arr: Array):
	return arr[randi() % arr.size()]

static func colour_of(names: Array) -> Color:
	return Color(pick(names))

static func h01(i: float, s: float) -> float:
	var x = sin(i * 127.1 + s * 311.7) * 43758.5453
	return x - floor(x)

## The speed the road is laid for at x (the gaps, a wave of flyers, spiders in a row). Alone: the speed now
## (the road is laid a screen ahead, about when he gets there). For two: the speed the Run illimitée's law
## gives at x, the same on both phones whatever their frame rate, screen width or place on the screen.
static func lay_speed(run: Run, x: float) -> float:
	if not run.coop:
		return run.road_speed
	if run.mode != "story":                          # (run.base: Sprint included, worn by both: the host's kit)
		return minf(SPEED_CAP, sqrt(run.base * run.base + 2.0 * SPEED_GAIN * maxf(0.0, x)))
	if x < run.coop_xb:                              # Histoire: the forest's speed, then Vorace's, then each place's
		return minf(FOREST_CAP, sqrt(run.base * run.base + 2.0 * STORY_GAIN * maxf(0.0, x)))
	if x < run.coop_xf + COOP_VIEW:
		return BOSS_SPEED
	var m = run.coop_xg + 16 * 48                    # the first new place (never coop_zone_at: it moves on
	if x < m:                                        # with the hero) / (the speed coming back after her fall)
		var v0 = BOSS_SPEED * DEATH_PACE
		return sqrt(v0 * v0 + 2.0 * RAMP * (x - run.coop_xf))
	var biome = next_biome(run, 0)
	for i in 64:
		var nm = coop_next_mark(m)
		if x < nm:
			break
		m = nm
		biome = next_biome(run, biome)
	var z = ZONE_SPEED.get(biome, SPEED_BASE) + run.base - SPEED_BASE
	return minf(STORY_CAP, sqrt(z * z + 2.0 * STORY_GAIN * (x - m)))

## Histoire for two: the mark after `m` where a new place begins (its speed starts again there).
static func coop_next_mark(m: float) -> float:
	return maxf(2.0 * ZONE * PPM, (floorf(m / (ZONE * PPM)) + 1) * ZONE * PPM)

## Whether the road laid at x is Vorace's (her lily pads, nothing else). Alone: while she is there. For two:
## from a screen past where she shows to a screen past where she falls, the same on both phones.
static func boss_road(run: Run, x: float) -> bool:
	if run.coop:
		return x >= run.coop_xb + COOP_VIEW and x < run.coop_xf + COOP_VIEW
	return run.boss != null

## Trèfle's level as the road sees it: for two, none (its extra gems would be laid for one player only).
static func road_luck(run: Run) -> int:
	return 0 if run.coop else run.lvl("lucky")

## A run for two (main.gd): the same road on both phones, whatever their frame rate, screen or place on the
## screen; both wear the host's items and powers. What changes the pace is shared: Sprint (worn by both),
## Esquive, Sablier and RedMonster (started by one, they start for both: remote_act). Left out: what would
## change one player's pace alone (a mount, the hourglass picked up) or bend the road for him alone
## (Relique altérée, Trèfle's gems, the swarms that follow him). `mode`: "endless" or "story" (Vorace then
## laid on the road: see COOP_VIEW).
static func coop_run(upgrades: Dictionary, seed_: int, tier: int, guest: bool, mode: String = "endless", sky_only: bool = false) -> Run:
	var up = upgrades.duplicate()
	up.erase("drunk")
	var keep = [STORY_TRY, STORY_CHAP]               # (for two: the first talks, the same on both phones)
	STORY_TRY = 1
	STORY_CHAP = 0
	var run = new_run(up, mode, seed_)
	STORY_TRY = keep[0]
	STORY_CHAP = keep[1]
	run.coop = true
	run.road_tier = tier
	run.mounts = []
	run.next_mount = INF
	run.next_fm = INF
	run.boss_rng.seed = seed_ * 7919 + 13
	if mode == "story":
		run.coop_xb = run.boss_at * PPM + PX
		run.coop_xf = run.coop_xb + BOSS_SPEED * (BOSS_ENTER + BOSS_FIGHT) + 200
		run.coop_xg = run.coop_xf + COOP_GEMS
		run.coop_zone_at = run.coop_xg + 16 * 48     # past her gems: the first new place
		run.coop_biome_x = run.coop_zone_at + COOP_AHEAD
	else:
		run.coop_biome_x = ZONE_ENDLESS * PPM
	if sky_only:                                     # (0.65) Affrontement « Pièces »: off the forest's cliff early, then
		run.sky_only = true                          # the misty heights for good
		run.sky_ok = true
		run.coop_biome_x = SKY_RACE_AT * PPM
	if guest:
		run.home = PX - 70                       # just behind the host, on both screens: both are seen
	return run

## For two: the partner started an active that changes the pace (Esquive, Sablier, RedMonster). It starts
## here too at the next step, at the very point of the step where his own started, for its full length:
## both cover the same extra ground (a few hundredths apart, the time his word took), and both wait for
## the same recharge. (Already going here, both pressed at once: one only.)
static func remote_act(run: Run, k: String) -> void:
	if not run.dead and k in ["dash", "slow", "monster"]:
		run.act_in.append(k)

static func friend(run: Run) -> float:          # Ami de la nature: mounts come that much sooner
	return 1.0 + FRIEND_K * run.lvl("nature")

## The Vol's climb at the level owned.
static func flap(run: Run) -> float:
	return FLAP_LV[clampi(run.lvl("flight"), 1, FLAP_LV.size() - 1)]

static func gem_kind() -> String:
	return pick(["y", "y", "y", "y", "y", "y", "r", "r", "r", "b"])

# Gems only turn up for whoever wears Gemmes dispersées (and as the boss's prize): elsewhere, a coin.
static func gem(run: Run) -> String:
	return gem_kind() if run.lvl("scatter") > 0 else ""

static func part(run: Run, x: float, y: float, vx: float, vy: float, mx: float, c: Color, s: float, g: float) -> Part:
	var q = Part.new()
	q.x = x
	q.y = y
	q.vx = vx
	q.vy = vy
	q.span = mx
	q.c = c
	q.s = s
	q.g = g
	run.parts.append(q)
	return q

static func coin(run: Run, x: float, y: float, gem_: String = "") -> Coin:
	var c = Coin.new(x, y)
	c.gem = gem_
	if run.no_coins:
		return c                                     # (0.65) a treasure's last race: no coin on the road
	run.coins.append(c)
	return c

# ---------- shapes of coins ----------

static func set_shapes(text: String) -> void:
	var found: Array = []
	var cur: Shape = null
	var base_re = RegEx.create_from_string("base\\s+(\\d+)")
	for raw in text.split("\n"):
		var line: String = raw.strip_edges(false, true)
		if line.begins_with("#") or line.strip_edges() == "":
			continue
		if line.begins_with("="):
			var m = base_re.search(line)
			cur = Shape.new()
			cur.name = line.substr(1).split(",")[0].strip_edges()
			cur.base = mini(12, int(m.get_string(1))) if m != null else 0
			found.append(cur)
		elif cur != null and cur.rows.size() < 14:
			cur.rows.append(line.substr(0, 40))
	var any_re = RegEx.create_from_string("[^. ]")
	shapes = []
	for s in found:
		var ok = false
		for r in s.rows:
			if any_re.search(r) != null:
				ok = true
		if ok:
			shapes.append(s)
	for s in shapes:
		var cols = 0
		for r in s.rows:
			cols = maxi(cols, r.length())
		s.cols = cols
		s.top = 40.0 + (s.base + s.rows.size() - 1) * CELL

# ---------- (19/12) the forest's road ----------

static func set_forest(text: String) -> void:
	var found: Array = []
	var cur: Section = null
	for raw in text.split("\n"):
		var line: String = raw.replace("\r", "").replace("\t", "    ")
		if line.begins_with("#") or line.strip_edges() == "":
			continue
		if line.begins_with("["):
			cur = Section.new()
			cur.name = line.substr(1).split("]")[0].strip_edges()
			found.append(cur)
		elif cur == null:
			continue
		elif line.begins_with("niveau"):
			cur.level = clampi(int(line.substr(6).strip_edges()), 1, 3)
		elif line.begins_with("de "):
			cur.from = float(line.substr(3).strip_edges())
		elif line.length() > 3 and line[0] in ["0", "1", "2"] and line[1] in [".", "="]:
			var body = line.substr(3)
			cur.rows.append([int(line[0]), line[1], body])
			cur.cols = maxi(cur.cols, body.strip_edges(false, true).length())
	forest = found.filter(func(s): return s.cols > 0)

## Whether the forest's sections make the road at x: on foot, and nothing else asked of the road there.
static func forest_open(run: Run, x: float, tier: int) -> bool:
	if not FOREST_ON or tier > 0 or x < FOREST_FROM * PPM or biome_at(run, x) != 0 or run.mount != null:
		return false
	if x < run.calm_until or x < run.easy_until or (x >= run.trans_calm.x and x < run.trans_calm.y):
		return false
	if run.fm != null or boss_road(run, x) or not run.drop_kinds.is_empty():
		return false
	if run.coop and x >= run.coop_xb - COOP_CALM and x < run.coop_xb + COOP_VIEW:
		return false
	if run.sec != null and absf(run.sec["x"] - x) > 1.0:   # cut short by something else on the road: never taken up
		run.sec = null                               # again further on (its brambles without their walkway)
	if run.sec == null:                              # (once begun, it is not cut for an animal nor for a swarm due)
		if run.fm_due or forest_room(run, x) < FOREST_SHORT:
			return false
		if run.chase_due > 0 and x / PPM >= run.chase_due:
			return false
		if x / PPM >= run.next_mount and run.mounts.size() > 0 and run.items.is_empty():
			return false
	if forest == null:
		set_forest(FileAccess.get_file_as_string("res://reglages/foret.txt"))
	return not forest.is_empty()

## How many seconds of road are free from x on, before what is due further on (the guards' talks, Vorace, the next
## scenery): a section that does not fit is never begun.
static func forest_room(run: Run, x: float) -> float:
	var v = lay_speed(run, x)
	var room = 12.0
	for z in run.talk_zones:
		var stop: float = z["x0"] + (0.0 if run.coop else run.held) - 900
		if not z["done"] and stop > x - 900:
			room = minf(room, (stop - x) / v)
	for k in 12:
		var at = x + (k + 1) * v
		if boss_road(run, at) or biome_at(run, at) != 0 or (at >= run.trans_calm.x and at < run.trans_calm.y) \
				or (run.coop and at >= run.coop_xb - COOP_CALM and at < run.coop_xb + COOP_VIEW):
			return minf(room, k)
	return room

## Which section comes next: in waves, each wave rising, a step harder every FOREST_STEP metres.
static func _forest_pick(run: Run, x: float) -> Section:
	if forest_only != "":
		for s in forest:
			if s.name == forest_only:
				return s
	var m = x / PPM
	var top = 1.0 + (m - FOREST_FROM) / FOREST_STEP  # 1 at the start, 2 a step on, 3 two steps on...
	var at = run.sec_n % FOREST_WAVE
	var want = clampi(floori(top + (float(at) / maxf(1.0, FOREST_WAVE - 1) - 0.5)), 1, 3)
	var room = forest_room(run, x) / FOREST_CELL
	var fits = forest.filter(func(s): return s.cols <= room)
	var pool: Array = []
	for s in fits:
		if s.from > m or s.level > want or s.name in run.sec_last:
			continue
		for i in (3 if s.level == want else (1 if s.level == want - 1 else 0)):
			pool.append(s)
	if pool.is_empty():
		pool = fits.filter(func(s): return s.level <= want and s.from <= m)
	return wpick(pool if not pool.is_empty() else forest)

## Lays the next columns of the section under way (or begins one), and moves next_x on. Everything comes from x,
## the section's drawing and the road's dice: for two, the same road on both phones.
static func lay_forest(run: Run, x: float) -> void:
	var cw = lay_speed(run, x) * FOREST_CELL
	if run.sec == null:
		var s = _forest_pick(run, x)
		run.sec_last.append(s.name)
		if run.sec_last.size() > 4:
			run.sec_last.pop_front()
		run.sec = {"s": s, "c": 0, "x": x}
		run.secs.append({"x0": x, "x1": x + s.cols * cw, "name": s.name, "level": s.level, "c": 0, "cols": s.cols})
		if run.secs.size() > 12:
			run.secs.pop_front()
	var s: Section = run.sec["s"]
	var c0: int = run.sec["c"]
	var c1 = mini(s.cols, c0 + FOREST_CHUNK)
	var far = x + (c1 - c0) * cw
	for row in s.rows:                               # the floors first (what stands on them looks for them)
		if row[1] != "=":
			continue
		var text: String = row[2]
		for c in range(c0, mini(c1, text.length())):
			if text[c] != "=" or (c > 0 and text[c - 1] == "="):
				continue
			var e = c
			while e < text.length() and text[e] == "=":
				e += 1
			var pl = add_branch(run, x + (c - c0) * cw, (e - c) * cw, row[0])
			far = maxf(far, pl.x + pl.w)
	for row in s.rows:
		if row[1] != ".":
			continue
		var text: String = row[2]
		for c in range(c0, mini(c1, text.length())):
			if text[c] == "w":                       # brambles: one patch, from its first sign to its last
				if c == 0 or text[c - 1] != "w":
					var e = c
					while e < text.length() and text[e] == "w":
						e += 1
					add_bramble(run, x + (c - c0) * cw, (e - c) * cw)
			elif text[c] != " ":
				_forest_thing(run, text[c], x + (c - c0 + 0.5) * cw, row[0])
	run.block_end = maxf(run.block_end, far)
	run.next_x = x + (c1 - c0) * cw
	run.sec["c"] = c1
	run.sec["x"] = run.next_x
	run.secs[-1]["c"] = c1
	if lay_log != null:
		lay_log.append([x, "foret", (c1 - c0) * cw, 0.0, s.name])
	if c1 >= s.cols:                                 # its end: a breath, longer after a wave
		run.secs[-1]["x1"] = run.next_x
		run.sec = null
		run.sec_n += 1
		var wave = run.sec_n % FOREST_WAVE == 0
		var rest: float = float(FOREST_REST[1 if wave else 0]) * lay_speed(run, x)
		if wave:
			run.sec_tale = FOREST_TALE
			var n = floori(rest / 44.0) - 4
			coin_line(run, run.next_x + 60, floor_at(run, run.next_x) - 40, clampi(n, 0, 12))
		run.next_x += rest

static func add_branch(run: Run, x: float, w: float, floor_n: int) -> Plat:
	var pl = Plat.new()
	pl.x = x
	pl.w = (54.0 + maxf(4.0, roundf((w / PIXEL - 54.0) / 16.0)) * 16.0) * PIXEL   # (whole pieces: render.gd BRANCH)
	pl.y = GROUND - FLOOR_H * floor_n
	pl.kind = "branch"
	pl.ph = wrnd(0, 6)
	run.plats.append(pl)
	return pl

## One sign of a drawing, its middle at x, on floor `n`.
## Brambles on the ground from x, `w` long: they close the way there (taller than a tap, longer than a jump).
static func add_bramble(run: Run, x: float, w: float) -> Obs:
	var o = add_obs(run, x, floor_at(run, x + w / 2) - BRAMBLE_H, w, BRAMBLE_H, "bramble", false)
	o.biome = biome_at(run, x)
	o.ph = wrnd(0, 100)
	return o

## A bouncing mushroom, its middle at x: who runs or falls on it is thrown up to the second floor (bounce()).
static func add_shroom(run: Run, x: float, n: int) -> Obs:
	var y = floor_at(run, x) - FLOOR_H * n
	var o = add_obs(run, x - SHROOM_W / 2, y - SHROOM_H, SHROOM_W, SHROOM_H, "shroom", false)
	o.biome = biome_at(run, x)
	o.ghost = true                                   # (it never hurts)
	_forest_trail(run, x, y, SHROOM_V, 0.0, FLOOR_H * 2)
	return o

## He comes down on a mushroom, or runs into it.
static func bounce(run: Run, o: Obs) -> void:
	var p = run.p
	o.squash = 1.0
	p.y = minf(p.y, o.y + 8)
	jump(run, -SHROOM_V * sqrt(maxf(0.25, run.grav())))
	p.sprung = true
	p.jumps = 1
	p.squash = 1
	run.events.pop_back()                            # (its own sound, not the jump's)
	run.events.append("spring")
	burst(run, o.x + o.w / 2, o.y + 10, Color("#ffe9b0"), 12, 260)

## A flyer sent along floor `n`, to meet him when he is at x.
static func add_arrow(run: Run, x: float, n: int) -> Obs:
	var v = lay_speed(run, x)
	var start = x - v * (ARROW_WARN + _cross_time(run)) + run.view_w + 40 - run.sx
	var o = add_dart(run, start, FLOOR_H * n + DART_ALTS[0][0])
	o.lead = ARROW_WARN
	o.meet = x
	return o

## How long a flyer takes from the screen's edge to him, at the speed he runs now.
static func _cross_time(run: Run) -> float:
	return (run.view_w + 60 - run.sx) / (DART_SPEED + maxf(run.speed, 1.0))

static func _forest_thing(run: Run, ch: String, x: float, n: int) -> void:
	var up = FLOOR_H * n
	var f = floor_at(run, x) - up
	match ch:
		"H", "h":
			if ch == "h" and W.randf() < 0.5:
				return
			if n > 0:                                # on a walkway: all of it on it
				var pl = null
				for q in run.plats:
					if q.kind == "branch" and absf(q.y - f) < 4.0 and x > q.x - 40 and x < q.x + q.w + 40:
						pl = q
				if pl == null or pl.w < SPIKY_W + 60:
					return
				x = clampf(x, pl.x + SPIKY_W / 2 + 10, pl.x + pl.w - SPIKY_W / 2 - 10)
				f = pl.y
			var sp = add_obs(run, x - SPIKY_W / 2, f - SPIKY_H, SPIKY_W, SPIKY_H, "spiky", false)
			sp.biome = biome_at(run, x)
			sp.plant = n == 0 and sp.biome == 0      # (19/12) the ground's are plants, the walkways' hedgehogs
		"Y": add_hover(run, x - HOVER_W / 2, up + LOW)
		"S": add_hover(run, x - HOVER_W / 2, up + HEAD, PI * 1.5)
		"r":
			var sk = add_hover(run, x - HOVER_W / 2, up + FOREST_SKIM, PI * 1.5)
			if sk != null:                           # under a walkway: brambles hanging from it, still
				for q in run.plats:
					if q.kind == "branch" and absf(q.y - (f - FLOOR_H)) < 4.0 and x > q.x + 40 and x < q.x + q.w - 40:
						sk.tuft = true
						sk.amp = 0.0
		"C": add_hover(run, x - HOVER_W / 2, up + FOREST_LOW_CEIL, PI * 1.5)
		"M": add_shroom(run, x, n)
		"D": add_arrow(run, x, n)
		"o": coin(run, x, f - 40)
		"G": coin(run, x, f - 70, gem(run))
		"x": add_decor(run, x)
		"/": _forest_trail(run, x, f, JUMP_V, 0.52, FLOOR_H)
		"^": _forest_trail(run, x, f, JUMP_V, 0.08, 0.0)
		"\\": _forest_trail(run, x, f, 0.0, 0.0, -FLOOR_H)

## The way of a jump from x, in coins: up at `v`, the button held `hold` seconds, until he comes down on the floor
## `rise` higher.
static func _forest_trail(run: Run, x: float, f: float, v: float, hold: float, rise: float) -> void:
	var speed = lay_speed(run, x)
	var t = 0.0
	var h = 0.0
	var next = 0.1
	while t < 1.4:
		t += 1.0 / 60
		v -= (JUMP_HELD if t <= hold and v > 0 else JUMP_GRAVITY) / 60.0
		h += v / 60.0
		if v < 0 and h <= rise:
			return
		if t >= next:
			coin(run, x + speed * t, f - h - 44)
			next += 0.105

static func lay_shape(run: Run, s: Shape, x: float, lift: float = 0.0) -> float:
	var n: int = s.rows.size()
	for r in n:
		var row: String = s.rows[r]
		var h = 40.0 + lift + (s.base + n - 1 - r) * CELL
		for k in row.length():
			var ch = row[k]
			if ch == "." or ch == " ":
				continue
			var c = coin(run, x + k * CELL, floor_at(run, x + k * CELL) - h)
			if "yrb".contains(ch) and run.lvl("scatter") > 0:
				c.gem = ch
	return s.cols * CELL

# ---------- a run ----------

## mode: "story" (Histoire: the bosses, then the sceneries every ZONE metres) or "endless" (Run
## illimitée: no boss, a new scenery every ZONE metres from the start).
static func new_run(upgrades: Dictionary, mode: String = "story", seed_: int = -1) -> Run:
	var run = Run.new()
	if seed_ < 0:
		seed_ = forced_seed
	run.seed = seed_ if seed_ >= 0 else W.randi()
	run.rng.seed = run.seed
	W = run.rng
	run.mode = mode
	run.dplay = DUNGEON_PLAY                         # (0.87) level 3's way (the debug menu may change it after)
	run.up = upgrades
	run.sky_ok = mode == "story" or int(upgrades.get("flight", 0)) > 0   # (0.53) the heights: Histoire, or the Vol worn
	run.base = SPEED_BASE + SPEED_SPRINT * SPRINT_K[mini(run.lvl("sprint"), SPRINT_K.size() - 1)]   # (0.84: 3 levels)
	if mode == "story":                              # the guards' talks along the way: the road is empty there
		run.talks = talks_for(STORY_TRY, STORY_CHAP)
		run.chap = STORY_CHAP
		for tk in run.talks:
			if tk["at"] < 0:
				continue
			var x0: float = tk["at"] * PPM + PX
			var dur = 0.0
			for l in tk["lines"]:
				dur += line_time(l)
			var v = minf(FOREST_CAP, sqrt(run.base * run.base + 2.0 * STORY_GAIN * x0))   # (the forest's speed there)
			run.talk_zones.append({"at": tk["at"], "x0": x0, "x1": x0 + v * dur * 1.15 + 200, "lines": tk["lines"], "on": false, "wait": false, "done": false})
	run.speed = SPEED_BASE
	run.road_speed = SPEED_BASE
	run.hearts = (STORY_HEARTS if mode == "story" else HEARTS) + run.lvl("heart")   # Vitalité: a heart more per level
	run.max_hearts = run.hearts
	run.dash.full = DASH_CD[mini(run.lvl("dash"), DASH_CD.size() - 1)]
	run.slow.full = SLOW_CD
	run.boots.full = BOOTS_CD[mini(run.lvl("boots"), BOOTS_CD.size() - 1)]
	run.tnt.full = TNT_CD[mini(run.lvl("tnt"), TNT_CD.size() - 1)]
	run.monster.full = MONSTER_CD[mini(run.lvl("monster"), MONSTER_CD.size() - 1)]
	run.rewind_left = 1 if run.lvl("rewind") > 0 else 0
	run.free_knives = SWISS_FREE[mini(run.lvl("swiss"), SWISS_FREE.size() - 1)] if mode != "story" else 0
	run.idol = IDOL_MUL[mini(run.lvl("idol"), IDOL_MUL.size() - 1)] if mode == "endless" else 0.0   # (0.55)
	run.next_mount = wrnd(MOUNT_FIRST[0], MOUNT_FIRST[1]) / friend(run)
	run.next_fm = wrnd(FM_FIRST[0], FM_FIRST[1])
	run.boss_at = BOSS_AT + wrnd(-100, 100)
	run.next_bonus = wrnd(BONUS_EVERY[0], BONUS_EVERY[1]) * 0.5
	if mode == "endless":                    # no boss: the sceneries come with the marks
		run.boss_at = INF
		run.next_biome_at = ZONE_ENDLESS
		run.by_mark = true
	rules_setup(run)
	return run

# ---------- the floor ----------
# The floor is a line through run.terrain's points. It stays at GROUND almost everywhere: now and then
# it rises one level onto a ledge or sinks one level into a hollow, and always comes back.

static func floor_at(run: Run, x: float) -> float:
	var T: Array = run.terrain
	var i = T.size() - 1
	while i > 0 and T[i].x > x:
		i -= 1
	var a: Vector2 = T[i]
	if i + 1 >= T.size() or x <= a.x:
		return a.y
	var b: Vector2 = T[i + 1]
	return a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)

static func relief(run: Run, x: float, pts: Array) -> void:
	for pt in pts:
		run.terrain.append(Vector2(x + pt[0], GROUND - pt[1]))

static func flat_at(run: Run, x: float, w: float) -> bool:
	return absf(floor_at(run, x) - floor_at(run, x + w)) < 1 and absf(floor_at(run, x) - floor_at(run, x + w / 2)) < 1

## The scenery after `b` on this run (0.53: the heights skipped when they may not come).
static func next_biome(run: Run, b: int) -> int:
	if run.sky_only:
		return SKY                                   # (0.65) Affrontement « Pièces »
	var nb: int = NEXT_BIOME[b]
	if nb == SKY and not run.sky_ok:
		nb = NEXT_BIOME[nb]
	return nb

# (0.83) How one scenery gives way to the next (render.gd draws it), his choice of 05/12: by the one it leads
# to. Into the forest, its great waterfall (« borne »); into the dungeon, its gate; into the city, its toll gate;
# into the heights from the forest, their cliff (with a bank of mist behind it); any other way, and both ends of
# Relique altérée's strip, a bank of mist (« brume »). No more tiles turning (the mosaic), no dark way (refused).
# TRANS: "" (that choice), or one forced for a film (bench --trans=borne|brume|porte).
# The meeting point is further ahead: what stands around it must come in from off screen, whole.
static var TRANS := ""
const TRANS_AHEAD := 1000.0
const TRANS_CALM := 760.0           # only coins this far either side of it (what stands there must be seen whole)
const TRANS_CALM_BEFORE := 500.0    # ... and this much more before it (a figure begun there runs on a while)

## Which scenery a spot belongs to: the new one begins at run.biome_x and scrolls in.
static func biome_at(run: Run, x: float) -> int:
	if run.strip_biome >= 0 and x >= run.strip_x0 and x < run.strip_x1:
		return run.strip_biome                   # Relique altérée: the scenery that nearly came
	return run.biome if x >= run.biome_x else run.prev_biome

## The hero starts shut inside the temple: a short rumble, then the doorway blows out and he runs.
static func launch(run: Run) -> void:
	run.sky_ok = run.mode == "story" or int(run.up.get("flight", 0)) > 0 or run.sky_only   # (0.53) the heights: Histoire, or the Vol worn
	run.wait = 1.2
	run.cam = -TEMPLE_PAN                            # (0.52) on the temple first; he is where he was, inside
	run.sx += TEMPLE_PAN
	var lines: Array = []
	if run.mode == "story":                          # Histoire: the guards outside talk first, the camera still
		for tk in run.talks:
			if tk["at"] == -1.0:
				lines.append_array(tk["lines"])
	if lines.is_empty():
		run.events.append("rumble")
		return
	var total = 0.0
	for l in lines:
		total += line_time(l)
	run.intro = true
	run.say_queue = lines.duplicate()
	run.wait = maxf(0.8, total - 0.5)                # the doorway blows out as the last line ends
	run.intro_len = run.wait

# ---------- Histoire: what the guards say (reglages/dialogues.txt) ----------

## [{at: metres along the way (-1: at the temple, before the blast), lines: [String]}]
static var TALKS: Array = []

static var TURN_CUE := false        # a line says « DEMI-TOUR »: the guards turn back there (else at the first line on the way)

## (0.77) The prologue (« prologue » in dialogues.txt): the very first launch, on black, « who|text » each.
static var PROLOGUE: Array = []

## (0.78) « Pépito (rieur) » in the « qui » column: [who, his face] (the face without accents, its first word:
## « clin d'œil » is « clin »); [who, ""] without one.
static func who_face(who: String) -> Array:
	var i = who.find("(")
	if i < 0 or not who.ends_with(")"):
		return [who, ""]
	var face = who.substr(i + 1, who.length() - i - 2).strip_edges().to_lower()
	for pair in [["é", "e"], ["è", "e"], ["ê", "e"], ["à", "a"], ["â", "a"], ["î", "i"], ["ï", "i"], ["ô", "o"], ["û", "u"], ["ç", "c"], ["œ", "oe"]]:
		face = face.replace(pair[0], pair[1])
	return [who.substr(0, i).strip_edges(), face.get_slice(" ", 0).get_slice("'", 0)]

## Reads reglages/dialogues.txt: « départ | who | a line » or « 1000 | who | a line » (who may be left out),
## one line said per row, in order; rows with the same place make one talk. A line is kept as « who|text ».
## 0.49: the place may be followed by the attempt (« départ 3 ») and a piece of the relic held (« départ jade 2 »):
## TALKS = [{at, try (0: any), chap (pieces held), lines}], talks_for picks one talk per place.
static func set_talks(text: String) -> void:
	TALKS = []
	TURN_CUE = false
	PROLOGUE = []
	DIR_LINES = {}
	for raw in text.split("\n"):
		var line: String = raw.split("#")[0].strip_edges()
		var cols = line.split("|")
		if cols.size() < 2:
			continue
		var where = cols[0].strip_edges().to_lower()
		var who = cols[1].strip_edges() if cols.size() >= 3 else ""
		var said = "|".join(cols.slice(2 if cols.size() >= 3 else 1)).strip_edges()
		var wf = who_face(who)                       # (0.78) « P.I.F. (sarcastique) »: kept as « P.I.F.@sarcastique »
		who = wf[0] + ("@" + wf[1] if wf[1] != "" else "")
		if said == "":
			continue
		if "DEMI-TOUR" in said.to_upper():
			TURN_CUE = true
		said = who + "|" + said
		var words = where.split(" ", false)
		if words.is_empty():
			continue
		var place: String = words[0]
		if place == "prologue":                      # (0.77) the first launch, on black: its own list
			PROLOGUE.append(said)
			continue
		if place == "route" and words.size() >= 2:   # (0.82) on the way, P.I.F. and Pépito: by situation
			if not DIR_LINES.has(words[1]):
				DIR_LINES[words[1]] = []
			DIR_LINES[words[1]].append(said)
			continue
		var at = -1.0 if place in ["depart", "départ", "temple"] else (float(place) if place.is_valid_float() else NAN)
		if place == "falaise":                       # (0.54) before the cliff, after Vorace
			at = CLIFF_TALK
		elif place == "envol":                       # (0.54) off the cliff, in the air
			at = FLIGHT_TALK
		if is_nan(at):
			continue
		var try_n = 0
		var chap = 0
		for wd in words.slice(1):
			if wd.is_valid_int():
				try_n = int(wd)
			elif wd in RELIC_PIECES:
				chap = RELIC_PIECES.find(wd) + 1
		var last = TALKS[-1] if not TALKS.is_empty() else {}
		if last.is_empty() or last["at"] != at or last["try"] != try_n or last["chap"] != chap:
			TALKS.append({"at": at, "try": try_n, "chap": chap, "lines": []})
		TALKS[-1]["lines"].append(said)

## The talks of one attempt: for each place, the talk of this attempt (counted since the last piece won) in
## this chapter (the pieces held; the nearest chapter below that has some). An attempt with no talk of its own
## takes, in turn, the ones written for the second attempt on (the first is the first meeting).
static func talks_for(try_n: int, chap: int) -> Array:
	var c = chap
	while c > 0 and not TALKS.any(func(tk): return tk["chap"] == c):
		c -= 1
	var mine = TALKS.filter(func(tk): return tk["chap"] == c)
	var places: Array = []
	for tk in mine:
		if not tk["at"] in places:
			places.append(tk["at"])
	var out: Array = []
	for at in places:
		var sets = mine.filter(func(tk): return tk["at"] == at)
		var tries: Array = []
		for tk in sets:
			tries.append(maxi(1, tk["try"]))
		var want = maxi(1, try_n)
		if not want in tries:
			var later = tries.filter(func(k): return k >= 2)
			if later.is_empty():
				later = tries.duplicate()
			later.sort()
			want = later[(want - 2) % later.size()]
		for tk in sets:
			if maxi(1, tk["try"]) == want:
				out.append({"at": at, "lines": tk["lines"]})
				break
	return out

## Histoire's kit, imposed (nothing bought or worn counts there). 0.73, the user's rule: every attempt starts at
## level 1 with Fana de TNT, Gemmes dispersées and the Couteau suisse, and nothing else; the relic's powers are
## won again on the way (the Vol off the cliff, the Sphère from the eagle: grant), whatever pieces are held.
const STORY_START := {"tnt": 1, "scatter": 1, "swiss": 1}
static func story_kit(_pieces: int) -> Dictionary:
	return STORY_START.duplicate()

## A piece of the relic won on the way: its power at once (main.gd shows its button and saves the piece).
static func grant(run: Run, id: String) -> void:
	run.up[id] = maxi(1, run.lvl(id))
	if id == "dash":
		run.dash.full = DASH_CD[1]
	elif id == "slow":
		run.slow.full = SLOW_CD

## (19/12) Histoire, the forest before Vorace: level 1.
static func first_forest(run: Run) -> bool:
	return run.mode == "story" and run.biome == 0 and run.zone_t <= 0

## The speed's ceiling (0.49).
static func speed_cap(run: Run) -> float:
	return STORY_CAP if run.mode == "story" else SPEED_CAP

## 0.49: how hard the layout is at x, 0 to 1 (from x alone: the same road on both phones for two).
static func pressure(run: Run, x: float) -> float:
	var k = clampf((x / PPM - PRESS_FROM) / maxf(1.0, PRESS_FULL - PRESS_FROM), 0, 1)
	return k * (PRESS_STORY if run.mode == "story" else 1.0)

## How long a line stays on screen for two (alone, it stays until a touch): long enough to read it.
static func line_time(text: String) -> float:
	return clampf(1.3 + 0.045 * text.substr(text.find("|") + 1).length(), 2.2, 4.8)

const SAY_RATE := 40.0
const SIGN_AHEAD := 70.0         # metres ahead where a record's board is planted (0.48)
const SIGN_GAP := 25.0           # two boards never closer than this (metres)
const MAX_SIGNS := 12

## Whether the lines wait for a touch: alone, yes; for two (the same road on both phones) or in a test, each
## line has its time.
static func say_by_touch(run: Run) -> bool:
	return not run.coop and not run.god

## Whether the hero is where the guards talk (nothing comes at him there: no swarm, no flyer). Alone, from a
## screen before their place until they are done; for two, the stretch of road kept for them.
static func talking(run: Run) -> bool:
	if run.saying != "" or not run.say_queue.is_empty():
		return true
	var px = run.cam + run.sx
	for z in run.talk_zones:
		if run.coop:
			if px >= z["x0"] - 900 and px < z["x1"]:
				return true
		elif not z["done"] and (z["on"] or px >= z["x0"] + run.held - 900):
			return true
	return false

## (0.73) « Passer »: the talk ends at once; what its lines set off still happens (the gliders, the turn back).
static func skip_talk(run: Run) -> void:
	var lines: Array = [run.saying]
	lines.append_array(run.say_queue)
	for l in lines:
		var up_ = str(l).to_upper()
		if run.escort > 0 and "DELTAPLANE" in up_:
			run.glide_go = true
		if run.exploded and run.guards_off < 0 and (not TURN_CUE or "DEMI-TOUR" in up_):
			run.guards_off = run.t
	run.say_queue.clear()
	run.saying = ""
	run.who = ""
	run.say_face = ""
	run.say_age = 0

# ---------- (0.82) Histoire: P.I.F. and Pépito talking on the way (DIR, « route » in dialogues.txt) ----------
# His wish of 01/12: short lines by them while he runs (the guards' talks stay as they are), with their faces. A
# line stays its length's time: DIR_BASE + DIR_PER_CHAR a letter, never under DIR_MIN nor over DIR_MAX (« SAUTE !!! »
# about 1 s, « Si ! À pas sentir ton haleine de chacal » about 3 s), DIR_GAP between two. A situation is commented at
# most every DIR_COOLDOWN seconds (the start and Vorace once). Left alone DIR_IDLE s, P.I.F. sometimes
# (DIR_SAUTE_CHANCE) shouts « SAUTE !!! »; no jump in DIR_SAUTE_WAIT s: « Non, je rigole » or another; the third
# time Pépito cuts him short and that is the end of it.

## The lines of each situation: {key: [« who@face|text »]} (a text with « // »: one of them, at random).
static var DIR_LINES := {}
static var DIR_MIN := 1.0
static var DIR_MAX := 3.5
static var DIR_BASE := 0.55
static var DIR_PER_CHAR := 0.062
static var DIR_GAP := 0.3
static var DIR_COOLDOWN := 20.0
static var DIR_IDLE := 3.0
static var DIR_SAUTE_CHANCE := 0.4
static var DIR_SAUTE_WAIT := 2.0
const DIR_ONCE := ["debut", "vorace", "saute-stop", "breches", "voute"]   # (0.87: level 3's corridor, once)

## How long a line on the way stays: its length's time, between DIR_MIN and DIR_MAX.
static func dir_time(text: String) -> float:
	return clampf(DIR_BASE + DIR_PER_CHAR * text.length(), DIR_MIN, DIR_MAX)

## Comments a situation: its lines queued (`cut`: whatever was being said stops; `after`: after what is being
## said; else only when they are quiet). False when it is not the time (another mode, two players, said lately).
static func dir_say(run: Run, key: String, cut: bool = false, after: bool = false) -> bool:
	if run.mode != "story" or run.coop or not DIR_LINES.has(key) or run.dead:
		return false
	var last = float(run.dir_cd.get(key, -INF))
	if key in DIR_ONCE and last > -INF:
		return false
	if run.t - last < DIR_COOLDOWN:
		return false
	if cut:
		run.dir_queue.clear()
		run.dir_line = {}
		run.dir_gap = 0.0
	elif not after and (not run.dir_line.is_empty() or not run.dir_queue.is_empty()):
		return false
	for l in DIR_LINES[key]:
		var cut_at = str(l).find("|")
		var wf = str(l).substr(0, cut_at)
		var text = str(l).substr(cut_at + 1)
		if " // " in text:                           # one of several, at random
			var alts = text.split(" // ")
			text = alts[randi() % alts.size()].strip_edges()
		run.dir_queue.append({"who": wf.get_slice("@", 0), "face": wf.get_slice("@", 1) if "@" in wf else "", "text": text, "dur": dir_time(text)})
	run.dir_cd[key] = run.t
	return true

## Each frame (Histoire, alone): the line shown, the next one; what sets them off (the start, being idle).
static func dir_update(run: Run, d: float, input: Controls) -> void:
	if run.mode != "story" or run.coop or run.dead:
		return
	if run.saying != "" or not run.say_queue.is_empty() or run.leap != null or run.caught != null:
		run.dir_line = {}                            # the guards talk, or it is over: quiet
		run.dir_queue.clear()
		run.dir_idle = 0.0
		return
	if not run.dir_line.is_empty():
		run.dir_line["age"] = float(run.dir_line["age"]) + d
		if run.dir_line["age"] >= run.dir_line["dur"]:
			run.dir_line = {}
			run.dir_gap = DIR_GAP
	elif run.dir_gap > 0:
		run.dir_gap -= d
	elif not run.dir_queue.is_empty():
		run.dir_line = run.dir_queue.pop_front()
		run.dir_line["age"] = 0.0
		run.events.append("dir")
	if not run.exploded:
		return
	if not run.dir_started and run.t - run.blast_t > 1.5 and not talking(run):
		run.dir_started = true                       # out of the temple, the talk over
		dir_say(run, "debut", false, true)
	var px = run.cam + run.sx
	for m in run.dir_marks.duplicate():              # a nest gone through
		if px > float(m["x"]) + 80:
			run.dir_marks.erase(m)
			if m["kind"] == "nid":
				dir_say(run, "nid")
			elif m["kind"] == "breches" or m["kind"] == "voute":   # (0.87) level 3's corridor ahead: P.I.F. explains
				dir_say(run, m["kind"], true)
	var touched = input.pressed or input.hold
	var quiet = run.dir_line.is_empty() and run.dir_queue.is_empty()   # (idle counts only while they are quiet)
	run.dir_idle = 0.0 if touched or not quiet else run.dir_idle + d
	if run.dir_saute_t >= 0:                         # « SAUTE !!! » said: does he jump?
		run.dir_saute_t += d
		if input.pressed:
			run.dir_saute_t = -1.0
		elif run.dir_saute_t >= DIR_SAUTE_WAIT + dir_time("SAUTE !!!"):
			run.dir_saute_t = -1.0
			dir_say(run, "saute-blague", false, true)
	elif run.dir_idle >= DIR_IDLE and run.dir_saute < 3 and run.p.ground and run.dir_line.is_empty() and run.dir_queue.is_empty() and run.boss == null and run.eagle == null:
		run.dir_idle = 0.0
		if randf() < DIR_SAUTE_CHANCE:
			if run.dir_saute == 2:                   # the third: Pépito has had enough
				if dir_say(run, "saute-stop", true):
					run.dir_saute = 3
			elif dir_say(run, "saute"):
				run.dir_saute += 1
				run.dir_saute_t = 0.0

## Alone: between their place and the end of their talk, the distance does not count.
static func talk_hold(run: Run) -> bool:
	if run.coop:
		return false
	for z in run.talk_zones:
		if z["on"] and not z["done"]:
			return true
	return false

## Alone: the road waits (nothing more is laid) from a screen before their place until they are done.
static func road_held(run: Run) -> bool:
	if run.coop or run.mode != "story":
		return false
	for z in run.talk_zones:
		if not z["done"] and (z["on"] or run.next_x >= z["x0"] + run.held - 900):
			return true
	return false

## Alone: nothing left on the road in front of him (no creature, flyer, swarm, floating thing or animal).
static func road_clear(run: Run) -> bool:
	if run.fm != null or run.fm_due or run.boss != null:
		return false
	var px = run.cam + run.sx
	for o in run.obs:
		if not o.gone and o.x + o.w > px - HERO_HALF - 20:
			return false
	for it in run.bonuses:
		if not it.gone and it.x > px - 40:
			return false
	for it in run.items:
		if it.x > px - 40:
			return false
	return true

# ---------- scenery the hero can brush past ----------
# Which prop stands in which cell is a pure function of the cell number, so the rules (here) and the
# drawing (render.gd) always agree without sharing any state.

static func prop_at(i: int):
	if i < 2 or h01(i, 21) < 0.42:
		return null
	return {"kind": floori(h01(i, 33) * PROP_KINDS), "x": i * PROP_CELL + h01(i, 47) * 60 * PIXEL, "flip": h01(i, 59) > 0.5}

const REACTS := {3: ["#7bd13c", 5], 4: ["#d98cff", 7], 5: ["#7dfff0", 12], 6: ["#7dfff0", 8]}

# ---------- building the road ----------

static func add_obs(run: Run, x: float, y: float, w: float, h: float, kind: String, fragile: bool) -> Obs:
	var o = Obs.new()
	o.x = x
	o.y = y
	o.w = w
	o.h = h
	o.kind = kind
	o.fragile = fragile
	# Faune alcoolisée: some creatures are tipsy ghosts of themselves and hurt nobody
	if not fragile and run.lvl("drunk") > 0 and randf() < DRUNK[run.lvl("drunk")]:
		o.ghost = true
	run.obs.append(o)
	return o

## A platform where the road needs one: during Vorace one of her flying lily pads; otherwise the
## scenery's own: a block of floating ground with a dark hill behind it (forest, ruins), a walkway
## hanging from chains (dungeon), a platform levitating on its thrusters (city).
static func add_platform(run: Run, x: float, y: float, bob: float = PAD_BOB) -> Plat:
	if boss_road(run, x):
		return add_pad(run, x, y, bob)
	var kind: String = PLAT_KIND[biome_at(run, x)]
	if kind == "isle":
		var behind = false
		for hl in run.hills:
			if x > hl.x + 40 and x + PLAT_W < hl.x + hl.w - 40:
				behind = true
				break
		if not behind:
			add_hill(run, x - wrnd(120, 300), wrnd(700, 1200), GROUND - y + wrnd(60, 160))
			run.hills[-1].isles = true
		return add_isle(run, x, y, 1)
	var pl = Plat.new()
	pl.x = x
	pl.y = y
	pl.kind = kind
	if kind == "hover":                      # it floats: a slow sway
		pl.bobbing = true
		pl.y0 = y
		pl.ph = wrnd(0, 6)
		pl.bob = 4
	run.plats.append(pl)
	return pl

static func add_pad(run: Run, x: float, y: float, bob: float = PAD_BOB) -> Plat:
	var pl = Plat.new()
	pl.x = x
	pl.y = y
	pl.y0 = y
	pl.kind = "pad"
	pl.bobbing = true
	pl.ph = wrnd(0, 6)
	pl.bob = bob
	run.plats.append(pl)
	return pl

static func add_hill(run: Run, x: float, w: float, h: float) -> void:
	var hl = Hill.new()
	hl.x = x
	hl.w = w
	hl.h = h
	hl.biome = biome_at(run, x)
	hl.seed = floori(wrnd(0, 1e6))
	run.hills.append(hl)

## A platform's top under x (0.50: a sloped one rises or falls evenly from one end to the other).
static func top_at(pl: Plat, x: float) -> float:
	return pl.y + pl.slope * clampf((x - pl.x) / pl.w, 0.0, 1.0)

static func add_isle(run: Run, x: float, y: float, size: int) -> Plat:
	var pl = Plat.new()
	pl.x = x
	pl.y = y
	pl.w = ISLE_W[size]
	pl.kind = "isle"
	pl.size = size
	run.plats.append(pl)
	return pl

static func add_decor(run: Run, x: float) -> void:
	var dc = Decor.new()
	dc.x = x
	dc.biome = biome_at(run, x)
	run.decor.append(dc)

## (0.53) A rock pinnacle out of the heights' mist, its top `h` over the floor line: a wall from there down.
static func add_pinnacle(run: Run, x: float, h: float) -> Obs:
	var o = add_obs(run, x, floor_at(run, x) - h, PIN_W, h + 260, "pinnacle", false)
	o.biome = SKY
	o.ghost = false                              # (rock: never one of the tipsy creatures)
	return o

static func add_spiky(run: Run, x: float) -> void:
	if "spiky" in run.drop_kinds:                    # (0.58) a Course du jour without hedgehogs: none at all
		return
	add_obs(run, x, floor_at(run, x) - SPIKY_H, SPIKY_W, SPIKY_H, "spiky", false).biome = biome_at(run, x)

## A hanging danger, still in mid-air: low (`h` above the floor of its middle: jump it) or at head height.
## A hanging spider whose middle is `h` above the floor. A red one (higher than LOW) goes up and down
## round that height; spiders of one column share `ph` so its opening moves as a whole.
static func add_hover(run: Run, x: float, h: float, ph: float = -1.0) -> Obs:
	var above = 0                                # never a third spider in one column (counted on what the road
	for qx in run.spider_xs:                     # laid, never on what the player broke: the same seed, the same road)
		if absf(qx - x) < HOVER_W:
			above += 1
	if above >= SPIDER_COLUMN:
		return null
	run.spider_xs.append(x)
	if run.spider_xs.size() > 64:
		run.spider_xs = run.spider_xs.filter(func(q): return q > x - 3000)
	var o = add_obs(run, x, floor_at(run, x) - h - HOVER_H / 2, HOVER_W, HOVER_H, "hover", false)
	o.biome = biome_at(run, x)
	o.ph = ph if ph >= 0 else wrnd(0, TAU)
	o.mid = h > 100
	o.y0 = o.y
	if o.mid:
		o.amp = clampf(minf(h - HOVER_H / 2, SPIDER_TOP - h), 0, SPIDER_AMP)
	return o

## (0.74) The heights' lily pads, on LILY_LINES lines from the ceiling down to the mist (the user's « 2 lignes de
## dispo minimum, la certitude absolue ») : columns LILY_STEP apart at least where, in every one, two lines side by
## side stay free (the corridor). From one column to the next the corridor moves one line at most, and never in two
## columns running (he has a column's length to follow it). The other lines are filled (`dense`: a nest, a lily pad
## on each, sometimes two side by side, sometimes a big one, sometimes a red one swinging over two lines of its
## block, never into the corridor; otherwise only the lines along the corridor). The coins run down the corridor.
const LILY_LINES := 6
const LILY_LINE := 104.0             # (CEIL + 6 x 104 = 648: the mist where it holds him, GROUND + MIST_SINK)
const LILY_STEP := 230.0
const LILY_BIG_W := HOVER_W * 1.85       # (its picture 57 px wide with its wings out)
const LILY_SWING := 2.2              # seconds of a red one's way there and back

static func lily_y(j: float) -> float:
	return CEIL + (j + 0.5) * LILY_LINE

static func _lily_field(run: Run, x: float, dense: bool, cols: int) -> float:
	var step = maxf(LILY_STEP, lay_speed(run, x) * 0.27)
	var c = 1 + W.randi() % (LILY_LINES - 3)         # the corridor: lines c and c + 1 (it starts away from the edges)
	var held = 0
	var lead = 80.0
	for k in cols:
		if k > 0 and held >= 1 and W.randf() < 0.6:
			var dir = 1 if W.randf() < 0.5 else -1
			if c + dir < 0 or c + dir > LILY_LINES - 2:
				dir = -dir
			c += dir
			held = 0
		else:
			held += 1
		var at = x + lead + k * step
		_lily_column(run, at, c, dense)
		var mid = CEIL + (c + 1) * LILY_LINE         # the corridor's middle
		coin_line(run, at - step * 0.5 + 10, mid + 14, 3 if k > 0 else 2)
		if k == 0:
			run.cues.append({"x": at, "y": mid})
	return lead + (cols - 1) * step + LILY_BIG_W + 240

static func _lily_column(run: Run, at: float, c: int, dense: bool) -> void:
	for block in [range(c - 1, -1, -1), range(c + 2, LILY_LINES)]:   # above, below: from the corridor outwards
		var lines: Array = Array(block)
		var i = 0
		while i < lines.size():
			var j: int = lines[i]
			var next_to = i == 0                     # (along the corridor: it may only lean away from it)
			var away = -1.0 if j < c else 1.0
			if not dense and not next_to:
				break
			var roll = W.randf()
			if i + 1 < lines.size() and roll < (0.28 if dense else 0.2):   # a red one over this line and the next
				var o = _lily(run, at + wrnd(-20, 20), lily_y(j), false)
				o.osc = LILY_LINE
				o.odir = away
				o.ph = wrnd(0, TAU)
				i += 2
				continue
			if dense and not next_to and roll > 0.9:  # a hole in the nest
				i += 1
				continue
			var jig = wrnd(0, 16) * away if next_to else wrnd(-16, 16)
			if dense and roll > 0.72 and roll <= 0.9:    # a big one
				_lily(run, at - (LILY_BIG_W - HOVER_W) / 2 + wrnd(-15, 15), lily_y(j) + jig, true)
			else:
				_lily(run, at + wrnd(-22, 22), lily_y(j) + jig, false)
				if dense and roll > 0.6 and roll <= 0.72:   # and another by its side: a cluster
					_lily(run, at + 66 + wrnd(0, 12), lily_y(j) + (wrnd(0, 10) * away if next_to else wrnd(-10, 10)), false)
			i += 1

## (0.74) One lily pad of the heights, its middle at y (world), still (a red one gets its swing after).
static func _lily(run: Run, x: float, y: float, big: bool) -> Obs:
	var w = LILY_BIG_W if big else HOVER_W
	var o = add_obs(run, x, y - HOVER_H / 2, w, HOVER_H, "hover", false)
	o.biome = SKY
	o.big = big
	o.ph = wrnd(0, TAU)
	o.y0 = o.y
	o.amp = 0.0
	return o

## A wave of flyers from x: their number and spacing follow the speed (WAVE_*). On foot, at head height
## (stay down) or, with Double saut, just over a jump; a low one (jump it) only first, with WAVE_JUMP
## seconds before the next: a jump lasts 0.63 s, a flyer at head height must find him back on the floor.
## With the Vol, each takes his height when its "!" shows. Returns the stretch of road it takes.
static func _wave(run: Run, x: float, tier: int) -> float:
	var k = clampf((lay_speed(run, x) - SPEED_BASE) / (1200.0 - SPEED_BASE), 0, 1)
	var n = clampi(roundi(lerpf(WAVE_N[0], WAVE_N[1], k) * wrnd(0.6, 1.0)), WAVE_N[0], WAVE_N[1])
	var dt_ = lerpf(WAVE_GAP[0], WAVE_GAP[1], k)
	var v = maxf(lay_speed(run, x), 1.0)
	var at = 0.0
	for i in n:
		var alt = 170.0
		if tier >= 2:
			alt = wpick(DART_ALTS[2])
		else:                                        # (0.55) on foot: a low one (jump), a high one (stay down)...
			alt = dart_alt(run, tier)                # never twice the same in a row
		var o = add_dart(run, x + at * v, alt)
		o.aim = tier >= 2
		at += dt_ if tier >= 2 else maxf(dt_, DART_FOOT_GAP)   # (on foot: each one can be jumped, they follow him)
	return at * v + DART_W + 200

## A nest of spiders from x: 4 or 5 of them NEST_STEP apart, all on screen at once. The low one (yellow, still)
## is jumped; around it, where he is in the air, only spiders out of his reach; elsewhere spiders over his head
## (their lowest still above him), and at most one at head height (pass it when it is up), far from the jump.
static func _nest(run: Run, x: float) -> float:
	var v = maxf(lay_speed(run, x), 1.0)
	var n = 5 if W.randf() < 0.4 else 4
	var low_k = W.randi() % 2
	var xl = x + low_k * NEST_STEP
	var in_air = v * 0.45 + HOVER_W                  # around the low one: he is in the air there
	var head_left = x / PPM >= FROM_MID
	for k in n:
		var at = x + k * NEST_STEP
		var h: float
		if k == low_k:
			h = LOW
		elif absf(at - xl) < in_air:
			h = SKY_HOVERS[2]                        # over his jump: out of reach
		elif head_left and absf(at - xl) >= spider_gap(run, x) and W.randf() < 0.35:
			h = HEAD
			head_left = false
		else:
			h = wpick(SKY_HOVERS)
		add_hover(run, at, h)
	run.dir_marks.append({"kind": "nid", "x": x + (n - 1) * NEST_STEP + HOVER_W})   # (0.82) P.I.F.'s rotors, once through
	return (n - 1) * NEST_STEP + HOVER_W

## (0.67) Whether x is in the dungeon laid in two parts.
static func split_at(run: Run, x: float) -> bool:
	return SPLIT_ON and biome_at(run, x) == 3 and dungeon_play(run) == 0   # (0.87: with the Sphère, the corridor)

# (0.86) The Panos' places (render.gd _pano_choose): one every PANO_EVERY art pixels, about half used. In the dungeon
# the road keeps their stretch free of its deck (« totalement indépendantes d'autre décors »): no cycle of the
# dungeon in two runs into it (PANO_W_MAX: the widest of them, PANO_ROOM on each side).
const PANO_EVERY := 2900.0
const PANO_W_MAX := 340.0
const PANO_ROOM := 220.0
static var PANO_GAPS := true                         # (off: the benches of the dungeon in two alone, split_067)

## The next dungeon Pano's stretch kept free of the deck, from x on (game units), or (INF, INF).
static func pano_gap(run: Run, x: float) -> Vector2:
	var a = x / PIXEL
	for i in range(floori(a / PANO_EVERY) - 1, floori(a / PANO_EVERY) + 3):
		if i < 1 or Art.h01(i, 83) < 0.45:
			continue
		var cx = i * PANO_EVERY + (Art.h01(i, 31) - 0.5) * PANO_EVERY * 0.5
		if biome_at(run, cx * PIXEL) != 3:
			continue
		var g = Vector2((cx - PANO_W_MAX / 2) * PIXEL - PANO_ROOM, (cx + PANO_W_MAX / 2) * PIXEL + PANO_ROOM)
		if g.y > x:
			return g
	return Vector2(INF, INF)

## Whether a cycle of the dungeon in two from x stays clear of a Pano's stretch.
static func split_clear(run: Run, x: float) -> bool:
	if not PANO_GAPS:
		return true
	var g = pano_gap(run, x)
	return x + SPLIT_CYCLE * PPM <= g.x or x >= g.y

## (0.69) One cycle of the dungeon in two, from x: the deck all along; at its start two pipes crossing in an X (up
## and down, one shape); then each part's dangers, one at a time in each part (the hard part closer together, with
## many coins; the calm part far apart, a few coins). Kept clear: round the mouths (to jump over them) and where
## the pipes let the ball out. During a swarm (or as it is due), no danger at all.
static func lay_split(run: Run, x: float) -> void:
	var L = SPLIT_CYCLE * PPM
	var v = lay_speed(run, x)
	var fl = floor_at(run, x)
	var deck_y = fl - DECK_H
	if x > run.split_end + 1.0:                      # a new stretch of dungeon: which part is the hard one
		run.split_hard = 0 if W.randf() < 0.5 else 1
		run.split_next = [x + 200.0, x + 200.0]
		run.split_starts.append(x)
		if run.split_starts.size() > 4:
			run.split_starts.pop_front()
	run.split_end = x + L
	_deck(run, x, x + L, deck_y)
	var a = x + 100.0
	var shape: String = TUBE_SHAPES[W.randi() % TUBE_SHAPES.size()]
	if TUBE_FORCE != "":
		shape = TUBE_FORCE
	var tw = TUBE_W
	var lower = 0 if W.randf() < 0.6 else 1          # (0.70) from any line to any other: one pipe from each part
	var upper = 2 if W.randf() < 0.6 else 3
	var to_a = [1, 2, 3].filter(func(k): return k != lower)
	var to_b = [0, 1, 2].filter(func(k): return k != upper)
	_tube(run, a, tw, fl, deck_y, lower, to_a[W.randi() % to_a.size()], shape)
	_tube(run, a, tw, fl, deck_y, upper, to_b[W.randi() % to_b.size()], shape)
	var quiet = run.fm != null or run.fm_due
	var base = maxf(spider_gap(run, x), v * 1.0)
	var spots = [[a + 200.0, a + tw - 80.0], [a + tw + 300.0, x + L - 140.0]]   # where dangers may stand (never
	# round a mouth: room to jump over it, or to roll into it)
	var last_end = x
	for part in 2:                                   # 0 below, 1 above
		var hard = part == run.split_hard
		var gap = base * (SPLIT_HARD if hard else SPLIT_HARD * SPLIT_CALM)
		var floor_y = fl if part == 0 else deck_y
		var at = maxf(float(run.split_next[part]), spots[0][0])
		var prev_low = false                         # the one before blocked the floor's line (he had to jump)
		var placed = 0
		while at < x + L - 40:
			var inside = false
			for sp in spots:
				if at >= sp[0] and at <= sp[1]:
					inside = true
			if not inside:
				at = spots[1][0] if at < spots[1][0] else x + L
				continue
			if quiet:
				break
			var k = W.randf()
			var low = k < 0.65                       # the floor's line blocked (jump it) or the jump's (stay down)
			if placed > 0 and low != prev_low:
				at += v * 0.3                        # (a change of line: room to land, or to come down)
				if at > x + L - 40:
					break
			if part == 0:
				if low and k < 0.35:
					add_spiky(run, at)
				else:
					var o = add_hover(run, at, LOW if low else HEAD)
					if o != null:                    # (a mobile one never goes up into the deck)
						o.amp = minf(o.amp, maxf(0.0, DECK_H - SLAB_T - 20 - ((LOW if low else HEAD) + HOVER_H / 2)))
			else:
				if low and k < 0.3:
					if not "spiky" in run.drop_kinds:
						add_obs(run, at, deck_y - SPIKY_H, SPIKY_W, SPIKY_H, "spiky", false).biome = 3
				else:
					var h = DECK_H + (LOW if low else HEAD)
					var o = add_hover(run, at, h)
					if o != null:                    # (nor down through it)
						o.amp = minf(o.amp, maxf(0.0, h - HOVER_H / 2 - DECK_H - 20))
			if hard:                                 # the hard part's coins: where its free line is
				if low:
					for ci in 4:                     # an arc over it, from its part's floor
						var ck = ci / 3.0
						coin(run, at - 70 + 200 * ck, floor_y - 40 - 110 * 4 * ck * (1 - ck))
				else:
					coin_line(run, at - 60, floor_y - 40, 4)
			placed += 1
			prev_low = low
			last_end = maxf(last_end, at + 80)
			at += gap * wrnd(1.0, 1.3)
		run.split_next[part] = at if not quiet else x + L
		if hard and quiet:                           # (a swarm: the hard part's coins still)
			coin_line(run, spots[1][0], floor_y - 40, 5)
		elif not hard:                               # the calm part: a few coins
			coin_line(run, spots[1][0] + 40, floor_y - 40, 2)
	run.block_end = maxf(run.block_end, last_end)
	run.next_x = x + L

## (0.69) A pipe of the dungeon in two: from its mouth at a (on the floor if it goes up, on the deck if it goes
## down) to its way out tw further, on the other part's floor. The ball's middle follows `path`.
static func _tube(run: Run, a: float, tw: float, fl: float, deck_y: float, from: int, to: int, shape: String) -> Zone:
	var z = Zone.new()
	z.x = a
	z.w = tw
	z.kind = "tube"
	z.from_line = from
	z.to_line = to
	z.shape = shape
	z.open = true
	var y0 = line_y(fl, deck_y, from) - BALL_MID
	var y1 = line_y(fl, deck_y, to) - BALL_MID
	z.tube = 1 if y1 < y0 else -1
	z.path = tube_path(a, y0, a + tw, y1, shape, z.tube)
	var total = 0.0
	z.lens.append(0.0)
	for i in range(1, z.path.size()):
		total += z.path[i].distance_to(z.path[i - 1])
		z.lens.append(total)
	run.zones.append(z)
	return z

## (0.70) Where a line of the dungeon in two has the ball's bottom: the floor, a jump over it, the deck, a jump
## over the deck.
static func line_y(fl: float, deck_y: float, k: int) -> float:
	return [fl, fl - TUBE_AIR, deck_y, deck_y - TUBE_AIR][clampi(k, 0, 3)]

const TUBE_AIR := 150.0                # (0.70) a mouth in the air: this high over its floor (a plain jump reaches it)
const BALL_MID := 28.5                 # (0.69) the ball's middle over the floor (it is drawn so)

## (0.69) The way of a pipe of the dungeon, 48 points from (x0, y0) to (x1, y1): a diagonal easing out of its
## mouth and into its way out (rampe), with a loop in its middle (looping), waving (serpent), or in four steps
## (escalier). `dir` +1 going up: the loop goes up the way it climbs.
static func tube_path(x0: float, y0: float, x1: float, y1: float, shape: String, dir: int) -> PackedVector2Array:
	var out = PackedVector2Array()
	var n = 48
	for i in n + 1:
		var u = float(i) / n
		var x = lerpf(x0, x1, u)
		var e = u * u * (3 - 2 * u)
		var y = lerpf(y0, y1, e)
		match shape:
			"looping":                               # a full loop, the ball upside down at its top (low in the lower
				var u0 = 0.2 if dir > 0 else 0.58    # part, where the deck does not hide it)
				if u > u0 and u < u0 + 0.22:
					var v = (u - u0) / 0.22
					x += 54.0 * sin(TAU * v)
					y -= 54.0 * (1.0 - cos(TAU * v))
			"serpent":
				y += 46.0 * sin(3.0 * PI * u) * sin(PI * u)
			"escalier":                              # four steps: flat, then a rise
				var k = u * 4.0
				var st = floorf(minf(k, 3.999))
				var f = clampf((k - st - 0.5) / 0.5, 0.0, 1.0)
				y = lerpf(y0, y1, (st + f * f * (3 - 2 * f)) / 4.0)
		out.append(Vector2(x, y))
	return out

## (0.69) Where the ball is in a pipe of the dungeon, `u` of the way along it (by the length run).
static func tube_at(z: Zone, u: float) -> Vector2:
	if z.path.is_empty():
		return Vector2(z.x + z.w * u, GROUND - BALL_MID)
	var want = clampf(u, 0.0, 1.0) * z.lens[z.lens.size() - 1]
	for i in range(1, z.lens.size()):
		if z.lens[i] >= want:
			var seg = maxf(0.001, z.lens[i] - z.lens[i - 1])
			return z.path[i - 1].lerp(z.path[i], (want - z.lens[i - 1]) / seg)
	return z.path[z.path.size() - 1]

## (0.67) The deck of the dungeon in two, from x0 to x1: slabs end to end (their pillars down to the floor).
static func _deck(run: Run, x0: float, x1: float, y: float) -> void:
	var at = x0
	var row = x0                                     # (08/12) one drawing for slabs end to end, this deck's and the
	for o in run.plats:                              # one before it (render.gd)
		if o.kind == "slab" and not is_nan(o.row) and absf(o.y - y) < 2.0 and absf(o.x + o.w - x0) < 2.0:
			row = o.row
	while at < x1 - 0.5:
		var w = minf(1100.0, x1 - at)
		if x1 - (at + w) < 40.0:                     # (08/12) a short end goes with the last slab: never a gap in
			w = x1 - at                              # the vault, the ball up there would drop through it
		var pl = Plat.new()
		pl.x = at
		pl.y = y
		pl.w = w
		pl.kind = "slab"
		pl.t = SLAB_T
		pl.row = row
		run.plats.append(pl)
		at += w

## (0.87) Level 3's way for this run (DUNGEON_PLAYS): in two for two, or without the Sphère; else the one chosen.
static func dungeon_play(run: Run) -> int:
	if run.coop or run.lvl("sphere") <= 0:
		return 0
	return clampi(run.dplay, 0, 2)

## (0.87) The vault of level 3's corridor over x (one of its slabs), or null.
static func vault_over(run: Run, x: float) -> Plat:
	for pl in run.plats:
		if pl.vault > 0 and x >= pl.x and x <= pl.x + pl.w:
			return pl
	return null

## (0.87) How far level 3's corridor may run from x: up to the next Pano's place or where two sceneries meet,
## two cycles at most (x itself when x stands in one: no room).
static func corridor_room(run: Run, x: float) -> float:
	var room = x + 2.0 * SPLIT_CYCLE * PPM
	if PANO_GAPS:
		var g = pano_gap(run, x)
		if x >= g.x:
			return x
		room = minf(room, g.x)
	if x < run.trans_calm.y:
		if x >= run.trans_calm.x:
			return x
		room = minf(room, run.trans_calm.x)
	if run.biome_x > x:
		room = minf(room, run.biome_x)
	return room

## (0.87) A piece of level 3's corridor, from x (false: none here): the vault all along (the deck of the dungeon in
## two, a roof only), then the Brèches' walls and beds of spikes (a cycle's worth), or the Voûte's strips (all
## that begin within a cycle; the vault ends a while past the last). It runs only as far as there is room (never
## into a Pano's place: corridor_room), as close to it as it fits (a fixed cycle would leave half of the room
## unused). A new stretch starts from the first numbers again, its sign at the way in (render.gd) and, in
## Histoire, P.I.F.'s word for it.
static func lay_corridor(run: Run, x: float, dp: int) -> bool:
	var L = SPLIT_CYCLE * PPM
	var fl = floor_at(run, x)
	var deck_y = fl - DECK_H
	var room = corridor_room(run, x)
	var fresh = x > run.dg_end + DG_RESUME           # a new stretch (after a short break, a Pano's place or a swarm,
	var from = x + 60.0                              # the same one goes on, the vault coming back in sight first)
	if x > run.dg_end + 1.0:
		from = x + (520.0 if dp == 1 else 700.0)
	var quiet = run.fm == null and not run.fm_due    # (a swarm due: nothing laid, the vault goes on over it)
	if dp == 1 and room - x < (1300.0 if fresh else 500.0):
		return false
	if dp == 2:
		var v = lay_speed(run, x) + BALL_PLUS * PPM
		var k = 0.0 if fresh else clampf(run.dg_n / DG_RAMP, 0.0, 1.0)
		var at = from if fresh else maxf(run.dg_next + lerpf(VAULT_GAP[0], VAULT_GAP[1], k) * v, from)
		if at + (VAULT_SHORT + VAULT_TAIL) * v > room and (quiet or fresh or room - x < 400.0):
			return false                             # (no strip would fit: no vault with nothing under it, unless a swarm)
	if fresh:
		run.dg_n = 0
		run.dg_next = from                           # (room to see the vault come, and to roll up)
		run.dg_form = 1
		run.dg_side = 1
		run.dg_h = 0
		run.dg_starts.append(x)
		if run.dg_starts.size() > 4:
			run.dg_starts.pop_front()
		run.dir_marks.append({"kind": DUNGEON_PLAYS[dp], "x": x - 700.0})
	var span = minf(L, room - x)
	if dp == 1:
		_lay_breach(run, x, span, fl, deck_y + SLAB_T, from)
	else:
		_lay_vault(run, x, L, fl, deck_y + SLAB_T, room, from)
		if run.dg_next > x:                          # (the vault ends a while past its last strip: never a stretch
			span = clampf(run.dg_next + VAULT_TAIL * (lay_speed(run, x) + BALL_PLUS * PPM) - x, 400.0, room - x)   # of nothing under it)
	run.dg_end = x + span
	var deck0 = run.plats.size()
	_deck(run, x, x + span, deck_y)
	for i in range(deck0, run.plats.size()):
		run.plats[i].vault = dp
	run.block_end = maxf(run.block_end, run.dg_next)
	run.next_x = x + span
	return true

## (0.87) The Brèches: walls (rolled up) and beds (on foot) one after the other. The first two of a stretch are
## walls (the new thing, alone), then a bed (the change); then the form changes three times in five. The gap
## before each is in seconds at the ball's speed (the faster), shorter as the stretch goes on, shorter still when
## the form stays; a bed is long in seconds at his speed on foot (a short jump clears the first ones).
static func _lay_breach(run: Run, x: float, L: float, fl: float, under: float, from: float) -> void:
	var v = lay_speed(run, x)
	var vb = v + BALL_PLUS * PPM
	var end = maxf(run.dg_next, x + 60.0)            # where the last thing ended (or where the first may stand)
	while true:
		var k = clampf(run.dg_n / DG_RAMP, 0.0, 1.0)
		var want = 1
		if run.dg_n == 2:
			want = 0
		elif run.dg_n > 2:
			want = run.dg_form if W.randf() < 0.4 else 1 - run.dg_form
		var gap = 0.0
		if run.dg_n > 0:
			var T: Array = BREACH_GAP if want != run.dg_form else BREACH_SAME
			gap = lerpf(T[0], T[1], k) * wrnd(1.0, 1.2) * vb
		var at = maxf(end + gap, from)               # (`from`: past the vault's way in, as it comes back in sight)
		var w = WALL_W if want == 1 else v * lerpf(BREACH_BED[0], BREACH_BED[1], k)
		if at + w > x + L - 40:
			break
		if run.fm != null or run.fm_due:             # (a swarm: the corridor stays empty)
			break
		if want == 1:
			add_wall(run, at, under)
			coin_line(run, at + WALL_W + 50, floor_at(run, at) - 30, 3)   # past it: his once through
		else:
			add_spikes(run, at, w, false)
			for ci in 5:                             # an arc over it: the jump that clears it
				var ck = ci / 4.0
				coin(run, at - 30 + (w + 60) * ck, floor_at(run, at) - 80 - 100 * 4 * ck * (1 - ck))
		end = at + w
		run.dg_form = want
		run.dg_n += 1
	run.dg_next = end

## (0.87) The Voûte: strips of spikes, on the floor (the ball must be up under the vault) or under the vault (down
## on the floor), from one side to the other, sometimes twice on one side; the first of a stretch on the floor. Between
## two, a gap in seconds at the ball's speed (rolled up all along), shorter as the stretch goes on; in the longer
## gaps, once the stretch is under way, a spider halfway up at one end of it (cross before it, or after).
## (08/12) Once two strips are known, portcullises: the first alone, then slaloms of two to four, one side then the
## other, HERSE_GAP apart (the ball over there in time, with a moment to spare), a coin in each slit.
static func _lay_vault(run: Run, x: float, L: float, fl: float, under: float, room: float, from: float) -> void:
	var v = lay_speed(run, x) + BALL_PLUS * PPM
	var end = run.dg_next                            # where the last strip ended (a new stretch: where the first goes)
	var last = room - VAULT_TAIL * v                 # (past the last strip, the vault goes on a while)
	while true:
		var k = clampf(run.dg_n / DG_RAMP, 0.0, 1.0)
		var side = 0
		if run.dg_n > 0:
			side = run.dg_side if run.dg_n > 2 and W.randf() < 0.25 else 1 - run.dg_side
		var gap = 0.0
		var gap_lo = 0.0
		if run.dg_n > 0:
			gap_lo = lerpf(VAULT_GAP[0], VAULT_GAP[1], k) * v
			gap = gap_lo * wrnd(1.0, 1.25)
			if side == run.dg_side:
				gap = maxf(gap, 0.5 * v)
		var lo = maxf(end + gap_lo, from)
		var n_h = 0                                  # (08/12) portcullises this time, how many
		if run.dg_n >= 2 and (run.dg_h == 0 or W.randf() < HERSE_ODDS):
			n_h = 1 if run.dg_h == 0 else 2 + mini(2, floori(k * 2.0 + W.randf() * 1.2))
		if n_h > 0:
			var hg = lerpf(HERSE_GAP[0], HERSE_GAP[1], k) * v
			var at_h = maxf(minf(end + gap, last - HERSE_W), lo)
			while n_h > 0 and at_h + n_h * HERSE_W + (n_h - 1) * hg * 1.15 > last:
				n_h -= 1                             # (too many for the room: fewer)
			if n_h == 0 or at_h > x + L - 40:
				break
			if run.fm != null or run.fm_due:
				break
			var s = side
			for i in n_h:
				add_herse(run, at_h, s == 1, under)
				coin(run, at_h + HERSE_W / 2, (floor_at(run, at_h) - 30.0) if s == 1 else under + 30.0)   # in its slit
				end = at_h + HERSE_W
				run.dg_side = s
				s = 1 - s
				at_h = end + hg * wrnd(1.0, 1.15)
			run.dg_h += 1
			run.dg_n += 1
			continue
		var at = maxf(minf(end + gap, last - VAULT_SHORT * v), lo)   # (a gap drawn too long for the room: shorter)
		var w = minf(maxf(v * lerpf(VAULT_RUN[0], VAULT_RUN[1], k) * wrnd(0.9, 1.1), VAULT_SHORT * v), last - at)
		if at > x + L - 40 or w < VAULT_SHORT * v:
			break                                    # (it starts in this cycle, and is never short enough to jump)
		if run.fm != null or run.fm_due:
			break
		add_spikes(run, at, w, side == 1, under)
		var safe_y = under + 30.0 if side == 0 else floor_at(run, at) - 30.0
		coin_line(run, at + 40, safe_y, clampi(floori((w - 80) / 90.0), 2, 8))
		if run.dg_n > 0 and side != run.dg_side and gap >= 0.8 * v and k >= 0.25 and W.randf() < 0.6:
			var early = W.randf() < 0.5             # a spider in the middle, at the gap's start or its end
			var sx_ = end + 40.0 if early else at - 40.0 - HOVER_W
			var o = add_hover(run, sx_, (fl - under) / 2.0)
			if o != null:
				o.amp = 0.0
		end = at + w
		run.dg_side = side
		run.dg_n += 1
	run.dg_next = end

## (0.87) A cracked wall of the Brèches, from the floor up to the vault's underside: the ball breaks it.
static func add_wall(run: Run, x: float, under: float) -> Obs:
	var f = floor_at(run, x)
	var o = add_obs(run, x, under, WALL_W, f - under, "wall", false)
	o.biome = 3
	o.ghost = false                                  # (stone: never one of the tipsy creatures)
	return o

## (0.87, 08/12) A portcullis of the Voûte: an iron grate from the vault down (`up`) or out of the floor, all but a
## slit on the other side (HERSE_SLIT): the ball must be over there as it passes. Nothing breaks it.
static func add_herse(run: Run, x: float, up: bool, under: float) -> Obs:
	var f = floor_at(run, x)
	var h = f - under - HERSE_SLIT
	var o = add_obs(run, x, under if up else f - h, HERSE_W, h, "herse", false)
	o.biome = 3
	o.up = up
	o.ghost = false
	return o

## (0.87) A bed (a strip) of spikes, w long: on the floor, or under the vault points down (`up`).
static func add_spikes(run: Run, x: float, w: float, up: bool, under: float = 0.0) -> Obs:
	var k = maxi(1, roundi((w / PIXEL - 10.0) / 24.0))   # (its middle repeated whole: never a spike cut, render.gd)
	w = (10.0 + 24.0 * k) * PIXEL
	var y = under if up else floor_at(run, x) - SPIKE_H
	var o = add_obs(run, x, y, w, SPIKE_H, "spikes", false)
	o.biome = 3
	o.up = up
	o.ghost = false
	return o

## (0.87) A wall goes down: it flies apart into its own stones, each from its place (the low ones, by the
## ball, punched up and only a little ahead, never over what comes next; the high ones dropping nearly where
## they were), dust and sparks from its cracks, its coins; `rolled`: the ball went through it (nothing else: on
## foot it is a blow, hit() follows).
static func breach(run: Run, o: Obs, rolled: bool) -> void:
	o.gone = true
	var cx = o.x + o.w / 2
	var B: Dictionary = Art.meta.get("gates", {}).get("breach", {})
	var stones: Array = B.get("stones", [])
	var ih := float(B.get("h", 166))
	var foot = o.y + o.h + 3 * PIXEL                 # the picture's bottom row (render.gd: a little into the floor)
	var top = o.y - 10 * PIXEL                       # ... and its top, behind the vault's slab
	var struck = run.p.y - BALL_TALL / 2             # where the ball met it
	for k in stones.size():
		var st: Array = stones[k]
		var cy = foot + (float(st[1]) + float(st[3]) / 2 - ih) * PIXEL
		if cy - float(st[3]) * PIXEL / 2 < top:
			continue                                 # (hidden up there: it stays)
		var near = clampf(1.0 - absf(cy - struck) / 170.0, 0, 1)
		var q = part(run, o.x + (float(st[0]) + float(st[2]) / 2) * PIXEL, cy, run.speed * lerpf(0.3, 1.12, near) * rnd(0.85, 1.15) + rnd(-30, 80), lerpf(rnd(-140, 30), rnd(-620, -280), near), rnd(1.0, 1.5), Color.WHITE, (float(st[2]) + float(st[3])) * PIXEL / 4, 1900)
		q.shard = -3 - k
		q.vr = rnd(-7, 7) * (1.0 + 1.5 * near)
	for i in 16:                                     # dust of its stones, and sparks out of its cracks
		var hot = i % 3 == 0
		part(run, cx + rnd(-26, 26), o.y + rnd(0.1, 1.0) * o.h, run.speed * rnd(0.3, 1.1) + (rnd(80, 300) if hot else 0.0), rnd(-260, -40) if hot else rnd(-120, 40), rnd(0.3, 0.6) if hot else rnd(0.5, 0.9), colour_of(["#ffb347", "#ffe08a", "#ff8a1f"] if hot else ["#565262", "#6c6676", "#847c86", "#403e50"]), rnd(4, 8) if hot else rnd(10, 18), 900.0 if hot else -30.0)
	if rolled:
		for i in 3:                                  # three coins out of it, ahead of him
			var c = coin(run, cx + rnd(-10, 10), floor_at(run, cx) - rnd(40, 120))
			c.toss = true
			c.blast = true
			c.tvx = maxf(run.speed, 320.0) * rnd(1.0, 1.8)
			c.tvy = rnd(-700, -200)
	run.shake = maxf(run.shake, 0.45)
	run.events.append("smash")

## A rare floating thing: an hourglass (a brake) or, once a run, an urn (0.55: no feather), zigzagging up and
## down within reach of a jump. For two: nothing (the hourglass would change one player's speed; the bubble is
## their second chance).
static func add_bonus(run: Run, x: float) -> void:
	var roll = W.randf()
	var ph = wrnd(0, 2)
	if run.coop and not run.race:                    # (0.65: a race of the Affrontement has them: each his own)
		return
	var it = Item.new()
	it.x = x
	if roll < 0.0:
		it.kind = "brake"
	elif run.mode != "story" and x / PPM >= URN_EVERY * (run.urn_n + 1):
		it.kind = "urn"                              # (0.65) Run illimitée and Affrontement only: one every URN_EVERY m
		run.urn_n += 1
		run.urn_laid = true
	else:
		it.kind = "brake"                            # (0.55: where a feather was; the road's dice unchanged)
	it.ph = ph
	it.y = floor_at(run, x) - BONUS_LOW
	run.bonuses.append(it)

## A flyer: it waits beyond the right edge until the screen reaches it, shows a "!" at its height, then crosses.
## Two spiders of a row: this far apart (SPIDER_GAP_*).
static func spider_gap(run: Run, x: float) -> float:
	return maxf(SPIDER_GAP_MIN, lay_speed(run, x) * SPIDER_GAP_TIME)

static func add_dart(run: Run, x: float, alt: float, own: bool = false) -> Obs:
	var o = add_obs(run, x, floor_at(run, x) - alt - DART_H / 2, DART_W, DART_H, "dart", false)
	o.biome = biome_at(run, x)
	o.state = "wait"
	o.t = 0
	o.ph = rnd(0, 6) if own else wrnd(0, 6)      # (own: sent at him, at a moment of his: not the road's dice)
	o.own = own
	o.alt = alt                                  # (0.55: on foot, the height it crosses at)
	return o

## 0.55, on foot: a flyer crosses where he will be some way on (DART_FREEZE + its crossing), whatever is there.
## Laid low (to be jumped) or high (to stay under), it must not meet what asks the other: a high one where a
## jump is needed (something standing in his way, a hole), a low one where a jump is barred (something at the
## height of the jump). As it stops, it takes the other height if that one fits, or goes if none does.
static func _dart_lane(run: Run, o: Obs, px: float) -> void:
	var v = maxf(run.speed, 1.0)
	var cross = (run.cam + run.view_w + 60 - px) / (DART_SPEED + v)
	var meet = px + v * (DART_FREEZE + cross)
	o.meet = meet
	var asks = _asks(run, run.obs, run.pits, meet - DART_FAIR, meet + DART_FAIR)
	var jump_needed: bool = asks[0]
	var jump_barred: bool = asks[1]
	var low = o.alt < DART_LOW_MAX
	if low and jump_barred:
		if jump_needed:
			o.gone = true                                # (neither height leaves a way: it does not come)
		else:
			o.alt = DART_ALTS[0][1]
	elif not low and o.alt < DART_HIGH_MAX and jump_needed:
		if jump_barred:
			o.gone = true
		else:
			o.alt = DART_ALTS[0][0]

## 0.55: what the road between x0 and x1 asks of him on foot: [a jump is needed (something standing in his
## way, a hole), a jump is barred (something at the height of the jump)].
static func _asks(run: Run, obs: Array, pits: Array, x0: float, x1: float) -> Array:
	var jump_needed = false
	var jump_barred = false
	for q in obs:
		if q.gone or q.kind == "dart" or q.x + q.w < x0 or q.x > x1:
			continue
		var f = floor_at(run, q.x + q.w / 2)
		var top = f - (q.y - q.amp)                      # its highest point over the floor, and its lowest
		var bottom = f - (q.y + q.h + q.amp)
		if bottom < HERO_H - 6:
			jump_needed = true
		if top > HERO_H - 6 and bottom < JUMP_TOP:
			jump_barred = true
	for hp in pits:
		if hp.x1 > x0 and hp.x0 < x1:
			jump_needed = true
	return [jump_needed, jump_barred]

## 0.55: road laid after a flyer on foot stopped (its height known): if what is laid where it meets him asks
## the other way (a jump under a high one, no jump over a low one), it does not come.
static func _darts_vs_new(run: Run, obs0: int, pits0: int) -> void:
	if obs0 >= run.obs.size() and pits0 >= run.pits.size():
		return
	var fresh = run.obs.slice(obs0)
	var holes = run.pits.slice(pits0)
	for o in run.obs:
		if o.kind != "dart" or o.gone or o.aim or o.lead > 0 or o.meet <= 0:
			continue
		var asks = _asks(run, fresh, holes, o.meet - DART_FAIR, o.meet + DART_FAIR)
		if (o.alt < DART_LOW_MAX and asks[1]) or (o.alt >= DART_LOW_MAX and o.alt < DART_HIGH_MAX and asks[0]):
			o.gone = true

## 0.55: a flyer's height on foot (not aimed at him): one of the tier's, never the last flyer's again.
static func dart_alt(run: Run, tier: int) -> float:
	var alts: Array = DART_ALTS[mini(tier, 1)].filter(func(h): return absf(h - run.last_alt) > 1)
	var a: float = wpick(alts)
	run.last_alt = a
	return a

static func coin_line(run: Run, x: float, y: float, n: int) -> void:
	for i in n:
		coin(run, x + i * 44, y)

## (0.54) The heights: an arc of coins from `base` over the floor line, rising `peak` in its middle.
static func sky_arc(run: Run, x: float, base: float, peak: float, n: int, span: float) -> void:
	for i in n:
		var k = float(i) / (n - 1)
		coin(run, x + span * k, floor_at(run, x + span * k) - base - peak * 4 * k * (1 - k))

static func coin_arc(run: Run, x: float, peak: float, n: int, span: float) -> void:
	for i in n:
		var k = float(i) / (n - 1)
		coin(run, x + span * k, floor_at(run, x + span * k) - 40 - peak * 4 * k * (1 - k))

static func burst(run: Run, x: float, y: float, color: Color, n: int, spd: float = 220.0) -> void:
	for i in n:
		var a = rnd(0, TAU)
		var v = rnd(spd * 0.3, spd)
		part(run, x, y, cos(a) * v, sin(a) * v - 80, rnd(0.3, 0.7), color, rnd(4, 9), 700)

# A tight place and what it holds: coins all along, a few gems, once in a blue moon a heart.
static func tight(run: Run, kind: String, x: float, w: float, y: float) -> Zone:
	var z = Zone.new()
	z.x = x
	z.w = w
	z.kind = kind
	z.open = biome_at(run, x) == 3                   # (0.59) the dungeon's pipes: for anyone
	run.zones.append(z)
	var count = floori((w - 160) / 40)
	for i in count:
		var c = coin(run, x + 80 + i * 40, y)
		c.tight = kind
		if i % 6 == 3:
			c.gem = gem(run)
	if W.randf() < 0.03:
		var c = coin(run, x + w - 70, y)
		c.tight = kind
		c.heart = true
	return z

# Gemmes dispersées: among the coins just laid, a few turn into gems.
static func scatter(run: Run, start: int) -> void:
	var rate: float = SCATTER[run.lvl("scatter")]
	if rate <= 0:
		return
	for i in range(start, run.coins.size()):
		var c: Coin = run.coins[i]
		if c.gem == "" and not c.heart and randf() < rate:
			c.gem = gem_kind()

# ---------- spawning ----------
# One pattern at run.next_x, then a gap sized on the current speed so it stays fair. What can appear
# depends on what the player owns: nothing asks for a skill not bought yet.

## 0.55, the Affrontement: fallen, he watches another runner. The camera follows `x` (where that one is,
## world), the road goes on being laid ahead of it (the same seed: the same road as theirs), the hanging
## dangers move; nothing touches anybody.
static func spectate(run: Run, dt: float, x: float) -> void:
	W = run.rng
	run.t += dt
	var want = x - run.home
	run.cam = want if absf(want - run.cam) > 1500 else lerpf(run.cam, want, minf(1.0, dt * 5.0))
	for o in run.obs:
		if o.osc > 0:
			o.y = o.y0 + o.odir * o.osc * (0.5 - 0.5 * cos(run.t * TAU / LILY_SWING + o.ph))
		elif o.kind == "hover" and o.amp > 0:
			o.y = o.y0 - sin(run.t * TAU / SPIDER_PERIOD + o.ph) * o.amp
	run.obs = run.obs.filter(func(o): return not o.gone and o.x + o.w > run.cam - UNLOAD)
	run.plats = run.plats.filter(func(pl): return pl.x + pl.w > run.cam - UNLOAD)
	run.coins = run.coins.filter(func(c): return c.x > run.cam - UNLOAD)
	while run.terrain.size() > 2 and run.terrain[1].x < run.cam - 1500:   # (0.65: was 300: the scenery behind him lost its floor and vanished)
		run.terrain.pop_front()
	var edge = run.cam + run.view_w + 200
	var n = 0
	while run.next_x < edge and n < 80:
		spawn_pattern(run)
		n += 1

## (0.54) The forest ends at a cliff over the heights' mist: the floor climbs to it, runs flat to its edge
## and drops; the heights begin at its edge. A few coins along its top, nothing else.
static func lay_cliff(run: Run, x: float) -> void:
	run.cliff_due = false
	var edge = x + CLIFF_RISE + CLIFF_TOP
	relief(run, x, [[0, 0], [CLIFF_RISE, CLIFF_H], [CLIFF_RISE + CLIFF_TOP + CLIFF_LIP, CLIFF_H], [CLIFF_RISE + CLIFF_TOP + CLIFF_LIP + 1, 0]])
	coin_line(run, x + CLIFF_RISE + 60, GROUND - CLIFF_H - 40, floori((CLIFF_TOP - 120) / 44))
	run.prev_biome = run.biome
	run.biome = SKY
	run.biome_x = edge
	run.cliff_x = edge
	run.next_x = edge + CLIFF_CALM
	run.calm_until = maxf(run.calm_until, run.next_x + 700)   # (coins only, his first moments in the air)
	run.block_end = edge

## (0.54) The heights come next: their cliff will be laid at the next pattern. Histoire, alone: the guards are
## after him again first (they come back running), and say so (« falaise »).
static func _cliff_begin(run: Run) -> void:
	run.cliff_due = true
	if run.mode != "story" or run.coop:
		return
	run.guards_off = -1.0
	if run.guards.is_empty():
		for i in 2:
			run.guards.append({"x": DOOR_X, "v": 0.0, "on": false})
	for i in run.guards.size():
		var g = run.guards[i]
		g.on = true
		g.glide = false
		g.gone = false
		g.x = run.cam - 260 - 140 * i
		g.v = run.speed
	var lines = _talk_lines(run, CLIFF_TALK)
	if not lines.is_empty():
		var px = run.cam + run.sx
		run.talk_zones.append({"at": run.dist + 0.5, "x0": px - run.held + 20, "x1": px + 4000, "lines": lines, "on": false, "wait": false, "done": false})

## (0.54) The lines of this attempt's talk at a place (CLIFF_TALK, FLIGHT_TALK), none if there is none.
static func _talk_lines(run: Run, at: float) -> Array:
	for tk in run.talks:
		if tk["at"] == at:
			return tk["lines"]
	return []

## (0.54) Off the cliff, the Vol has taken him: Histoire, alone, the guards jump after him on leaf gliders and
## shout (« envol »); they follow him a while, then fall behind.
static func _cliff_flight(run: Run) -> void:
	if run.mode != "story" or run.coop or run.guards.is_empty():
		return
	run.escort = GLIDE_ESCORT
	for i in run.guards.size():
		var g = run.guards[i]
		g.on = true
		g.glide = true
		g.gone = false
		g.x = minf(g.x, run.cliff_x - 30 - 60 * i)
		g.y = GROUND - CLIFF_H - 50
		g.v = 0.0
	var lines = _talk_lines(run, FLIGHT_TALK)
	if not lines.is_empty():
		var px = run.cam + run.sx
		run.talk_zones.append({"at": run.dist, "x0": px - run.held, "x1": px + 4000, "lines": lines, "on": false, "wait": false, "done": false})

## (0.58) The road's kinds of danger a Course du jour may keep or leave out (Daily.FAMILIES).
const DAILY_DANGERS := ["spiky", "double", "hover", "spiders", "nest", "lowhover", "skyhover", "curtain", "fly", "wave", "log"]

static func spawn_pattern(run: Run) -> void:
	var laid = run.coins.size()
	if run.cliff_due and not run.coop and not road_held(run):
		lay_cliff(run, run.next_x)                   # (0.54) the forest ends: its cliff, then the heights
		return
	if run.mount != null and not run.coop and road_held(run):
		return
	if run.mount != null and run.fm == null and not run.fm_due and run.boss == null and (biome_at(run, run.next_x) != SKY or MOUNTS[run.mount.kind].get("fly", false)):
		spawn_ride(run)
		scatter(run, laid)
		return
	var x = run.next_x
	if run.coop:
		for z in run.talk_zones:                     # Histoire for two: nothing on the road while the guards talk
			if x >= z["x0"] - 900 and x < z["x1"]:   # (from a screen before, so that nothing is left in sight)
				run.next_x = z["x1"]
				return
	elif road_held(run):                             # alone: nothing more until they are done
		return
	if run.coop and run.mode == "story" and x >= run.coop_xf + COOP_VIEW and not run.coop_gems:
		run.coop_gems = true                         # for two: Vorace's blue gems, at a place on the road
		var g0 = run.coop_xg
		for k in 16:
			coin(run, g0 + k * 48, floor_at(run, g0 + k * 48) - 40, "b")
		run.calm_until = g0 + 16 * 48 + DEATH_CALM
		run.easy_until = run.calm_until + DEATH_EASY
		run.next_x = maxf(x, run.coop_xf + COOP_VIEW + COOP_GAP)
		return
	if x >= run.coop_biome_x:                        # for two: the next scenery begins at the first pattern past
		var cliff = run.biome == 0 and next_biome(run, run.biome) == SKY   # (0.54: the heights' cliff there)
		if not cliff:                                # the mark, the same on both phones (alone: update(), when
			run.prev_biome = run.biome               # he reaches the mark, just off screen)
			run.biome = next_biome(run, run.biome)
			run.biome_x = x + TRANS_CALM + 200.0     # (0.83: what stands where they meet comes in whole, coins
			run.trans_calm = Vector2(x, run.biome_x + TRANS_CALM)   # only around it)
		if run.mode == "story":
			run.coop_biome_x = coop_next_mark(run.coop_biome_x - COOP_AHEAD) + COOP_AHEAD
		else:
			run.coop_biome_x = (floorf(x / (ZONE_ENDLESS * PPM)) + 1) * ZONE_ENDLESS * PPM
		if cliff:
			lay_cliff(run, x)
			return
	var dp = dungeon_play(run) if SPLIT_ON and biome_at(run, x) == 3 else 0   # (0.87) level 3 with the Sphère
	if dp > 0 and run.mount == null and run.boss == null and x >= run.calm_until and (run.fm == null and not run.fm_due or x <= run.dg_end + DG_RESUME) and lay_corridor(run, x, dp):   # (a swarm due goes on under the vault, one lane lit; never starts a stretch. Its room: corridor_room)
		scatter(run, laid)
		return
	if split_at(run, x) and split_clear(run, x) and (run.coop or (run.mount == null and run.boss == null and x >= run.calm_until and not (x + SPLIT_CYCLE * PPM > run.trans_calm.x and x < run.trans_calm.y))):   # (for two: the road alone decides; 0.83: no stretch running into where two sceneries meet)
		lay_split(run, x)                            # (0.67) the dungeon in two
		scatter(run, laid)
		return
	var G = GROUND
	var tier = tier_of(run)
	var sky = biome_at(run, x) == SKY                # (0.53) the heights: laid for the Vol, only what flies
	if sky:
		tier = 2
	var riding = run.mount != null or run.items.size() > 0
	var press = pressure(run, x)
	var more = 1.0 + PRESS_CHAINS * press
	# The first metres are a warm-up: one obstacle at a time, nothing in the air.
	var opts: Array
	if x < 70 * PPM:                                 # (0.86: two hedgehogs already, fewer calm ones)
		opts = ["spiky", "spiky", "double", "double", "coins", "plat", "hollow"]
	else:
		opts = ["spiky", "spiky", "double", "perch", "hop", "fly", "coins", "plat", "plat", "log", "gallery", "stairs", "ledge", "ledge", "hollow",
			"hills", "hills", "hills", "padchain", "padchain", "padchain", "padzig", "padzig"]
	if x >= 70 * PPM:                                # (0.86, « vraiment trop vide ») more of the ground's dangers
		for i in roundi(MORE_GROUND):
			opts.append_array(["double", "row", "hop"])
	if x / PPM >= FROM_LOW:                          # many spiders: dangers at every height
		opts.append_array(["hover", "hover", "hover", "hover", "hover"])
		for i in roundi(CHAIN_SPIDERS * more):
			opts.append("spiders")
	if x / PPM >= FROM_NESTS:                        # 0.49: the nests later (900 m)
		for i in roundi(CHAIN_NESTS * more):
			opts.append("nest")
	if x / PPM >= FROM_DARTS:                        # flyers come in waves too (0.49: from 400 m)
		for i in roundi(CHAIN_WAVES * more):
			opts.append("wave")
	if tier < 2 and x >= 70 * PPM:                   # on foot: fewer flyers, more hedgehogs and low spiders
		opts.erase("fly")
		opts.append_array(["spiky", "lowhover", "lowhover"] if x / PPM >= FROM_LOW else ["spiky"])
	if tier >= 2 and x >= 70 * PPM:                  # the Vol: dangers at every height
		opts.append_array(["fly", "wave", "wave", "skyhover", "skyhover", "skyhover", "curtain", "curtain", "curtain", "curtain"])
	if x / PPM < FROM_DARTS:                         # 0.49: no flyer before 400 m
		opts = opts.filter(func(k): return k != "fly" and k != "wave")
	var fit: Array = shapes.filter(func(s): return s.top <= REACH[tier])
	if fit.size() > 0 and x >= 70 * PPM:
		opts.append_array(["shape", "shape"])
	if tier < 2 and shapes.size() > 0 and x >= 70 * PPM:
		opts.append("skyshape")
	if riding:
		opts = opts.filter(func(k): return k != "cave")
	if biome_at(run, x) == 3 and x >= 70 * PPM:      # (0.59) the dungeon: pipes for anyone, of three kinds
		opts.append_array(["pipeup", "pipedrop", "log"])
	if run.mode == "story" and biome_at(run, x) == 0:   # (0.59) Histoire, level 1: no pipes in the forest
		opts = opts.filter(func(k): return k != "log" and k != "gallery")
	if x >= 70 * PPM:                                # (0.86) fewer calm patterns, fewer and fewer
		var cut = lerpf(float(CALM_CUT[0]), float(CALM_CUT[1]), press)
		var kept: Array = []
		for k in opts:
			if not k in CALM_KINDS or W.randf() >= cut:
				kept.append(k)
		if not kept.is_empty():
			opts = kept
	if x < run.calm_until or (x >= run.trans_calm.x and x < run.trans_calm.y):   # (0.83: where two sceneries meet)
		opts = ["coins"]
	elif x < run.easy_until:
		opts = ["spiky", "coins", "coins", "plat", "ledge", "hollow"]
	if run.chase_fled and run.chase_due == -2.0 and x / PPM >= CHASE_PLANT_M:   # (0.83) past the planted pygmy
		var lucky = W.randf() < float(CHASE_RHINO[0]) and "rhino" in run.mounts
		run.chase_due = CHASE_PLANT_M + 30.0 + W.randf() * (float(CHASE_RHINO[1]) - 30.0) if lucky else -1.0
	if run.coop and x >= run.coop_xb - COOP_CALM and x < run.coop_xb + COOP_VIEW:
		opts = ["coins"]                             # for two: nothing but coins as Vorace comes
	if run.fm != null or run.fm_due:
		opts = ["coins"]
	elif boss_road(run, x):
		opts = ["plat", "plat", "steps", "padchain", "coins"]
	elif not riding and run.chase_due > 0 and x / PPM >= run.chase_due:
		opts = ["mount"]                             # (0.83) the rhino of the start, after its pygmy
	elif not riding and x > 70 * PPM and x / PPM >= run.next_mount and run.mounts.size() > 0:
		opts = ["mount"]
	if sky:                                          # (0.53) the heights: in the air only, pinnacles out of the mist
		# (0.54) laid in figures that read at a glance, the coins showing the way through: rows of pinnacles
		# rising and falling, a gap between a pinnacle and a glider, gliders in a slant, a moving curtain, a
		# fonceur now and then; never a danger dropped anywhere (the first SKY_EASY metres: pinnacles only)
		var into = (x - run.biome_x) / PPM
		if x < run.calm_until or run.fm != null or run.fm_due:
			opts = ["skycoins"]
		elif into < SKY_EASY:                        # (0.74) lily pads on lines, two of them always free
			opts = ["lilyrow", "lilyrow", "lilyrow", "lilyfield", "skycoins"]
		else:
			opts = ["lilyfield", "lilyfield", "lilyfield", "lilyrow", "lilycurtain", "lilycurtain", "glidestair", "glidestair", "fly", "wave", "skycoins"]
		if run.sky_n >= SKY_SERIES and opts.size() > 1:   # (0.59) a series laid: a breath of coins
			opts = ["skybreath"]
		if run.eagle != null:                        # (0.60) the eagle's fight: coins only
			opts = ["skycoins"]
	if not run.drop_kinds.is_empty() and not sky:     # (0.58) a Course du jour keeping only some dangers
		var kept = opts.filter(func(k): return not k in run.drop_kinds)
		var dangers = kept.filter(func(k): return k in DAILY_DANGERS)   # (the dangers kept come more often:
		for i in 2:                                                    # the road is not left empty)
			kept.append_array(dangers)
		opts = kept if not kept.is_empty() else ["coins"]
	if not forest_open(run, x, tier):                # (19/12) the forest's road: reglages/foret.txt
		run.sec = null                               # (cut short by what the road owes elsewhere)
	elif run.sec == null and run.sec_tale > 0:       # between two waves of sections: the forest's reliefs, its pipes
		run.sec_tale -= 1
		var tales = opts.filter(func(k): return k in FOREST_TALES)
		if run.mode != "story":                      # (its pipes are rarer now: not lost)
			tales.append_array(["log", "gallery"])
		if not tales.is_empty():
			opts = tales
	else:
		lay_forest(run, x)
		scatter(run, laid)
		return
	var kind: String = wpick(opts)
	var extent = 0.0

	var n_plats = run.plats.size()
	var n_obs = run.obs.size()
	match kind:
		"spiky":
			add_spiky(run, x)
			extent = SPIKY_W
		"shape":
			extent = lay_shape(run, wpick(fit), x)
		"hover":
			if tier >= 2 and x / PPM >= FROM_LOW and W.randf() < 0.5:   # the Vol: any height
				add_hover(run, x + 88, wpick([LOW, HEAD] + SKY_HOVERS))
			elif x / PPM < FROM_MID or W.randf() < 0.6:
				add_hover(run, x, LOW)
			else:                                  # at head height: coins underneath, for whoever stays down
				add_hover(run, x + 88, HEAD)
				coin_line(run, x, floor_at(run, x) - 40, 5)
			extent = 220
		"spiders":                                 # two or three spiders in a row: a still yellow one (jump it), red ones moving
			var n = 2 + W.randi() % (3 if press >= 0.5 else 2)   # (0.49: up to four once the layout presses)
			for i in n:
				var h = LOW if i % 2 == 0 else (wpick([HEAD] + SKY_HOVERS) if tier >= 2 else HEAD)
				add_hover(run, x + i * spider_gap(run, x), h)
			extent = (n - 1) * spider_gap(run, x) + HOVER_W
		"nest":                                    # a nest: many spiders at once (as the dragonfly sees them)
			extent = _nest(run, x)
		"lowhover":                                # a low spider: jump it
			add_hover(run, x, LOW)
			coin_arc(run, x - 40, 150, 5, 160)
			extent = 220
		"skyhover":                                # a spider high up, coins just under it
			var h: float = wpick(SKY_HOVERS)
			add_hover(run, x + 120, h)
			coin_line(run, x, floor_at(run, x) - (h - 110), 7)
			extent = 400
		"curtain":                                 # a column of two red spiders moving together, two places empty: through there
			var g = W.randi() % (CURTAIN.size() - 1)   # the lower of the two free places
			if run.last_gap >= 0:
				g = clampi(g, run.last_gap - CURTAIN_SHIFT, run.last_gap + CURTAIN_SHIFT)
			run.last_gap = g
			var cx = x + CURTAIN_LEAD
			var ph = wrnd(0, TAU)
			for k in CURTAIN.size():
				if k != g and k != g + 1:
					add_hover(run, cx, CURTAIN[k], ph)
			for i in 5:                            # coins where the gap is in the middle of its course
				coin(run, cx - 140 + i * 70, floor_at(run, cx) - (CURTAIN[g] + CURTAIN[g + 1]) / 2)
			extent = CURTAIN_LEAD + HOVER_W + 120
		"double":
			var d = lay_speed(run, x) + 90
			add_spiky(run, x)
			add_spiky(run, x + d)
			extent = d + SPIKY_W
		"row":                                       # (0.86) three hedgehogs in step (four once the layout presses)
			var d = lay_speed(run, x) + 90
			var n = 3 + (1 if W.randf() < press else 0)
			for i in n:
				add_spiky(run, x + i * d)
			coin_arc(run, x + d * 0.5 - 60, 150, 4, 180)
			extent = (n - 1) * d + SPIKY_W
		"fly":
			add_dart(run, x, wpick(DART_ALTS[tier]) if tier >= 2 else dart_alt(run, tier)).aim = tier >= 2
			extent = 120
		"skybreath":                                 # (0.59) the heights: after a series, a breath (coins, room)
			run.sky_n = 0
			for i in 12:
				coin(run, x + i * 44, floor_at(run, x) - 250 - 60 * sin(i * 0.5))
			extent = 12 * 44 + SKY_BREATH
		"skycoins":                                  # (0.53) the heights: coins in the air (0.54: a gentle wave)
			var h0: float = wpick([170.0, 250.0, 330.0])
			for i in 9:
				coin(run, x + i * 44, floor_at(run, x) - h0 - 40 * sin(i * 0.7))
			extent = 9 * 44
		"pinrow":                                    # (0.54) a row of pinnacles, each a step higher or lower than the last
			var n = 3 + (1 if press >= 0.5 else 0) + W.randi() % 2
			var step = maxf(PIN_GAP, lay_speed(run, x) * PIN_TIME)
			var i = W.randi() % PIN_HS.size()
			for k in n:
				var h: float = PIN_HS[i]
				var at = x + 80 + k * step
				add_pinnacle(run, at, h)
				sky_arc(run, at - 50, h + 60, 60, 5, PIN_W + 100)   # over its top
				if k == 0:                             # (0.59) over the first one's top
					run.cues.append({"x": at, "y": floor_at(run, at) - h - 70})
				var dir = (1 if W.randf() < 0.5 else -1) if i > 0 and i < PIN_HS.size() - 1 else (1 if i == 0 else -1)
				i += dir                               # (at the bottom or the top, it turns back: never twice the same)
			extent = (n - 1) * step + PIN_W + 240
			run.sky_n += 1
		"lilyrow":                                   # (0.70; 0.74 on lines) columns of lily pads along a corridor
			extent = _lily_field(run, x, false, 3 + (1 if press >= 0.5 else 0) + W.randi() % 2)   # two lines tall
			run.sky_n += 1
		"lilyfield":                                 # (0.74) a nest of lily pads everywhere, a corridor two lines tall
			extent = _lily_field(run, x, true, 4 + W.randi() % 3 + (1 if press >= 0.5 else 0))
			run.sky_n += 1
		"lilycurtain":                               # (0.74) one column of them, two lines free (the old curtain)
			extent = _lily_field(run, x, true, 1)
			run.sky_n += 1
		"pinthread":                                 # (0.54) a pinnacle, a glider over it: through the gap between
			var h: float = PIN_HS[W.randi() % 2]
			add_pinnacle(run, x + 80, h)
			var gl = add_hover(run, x + 80 + PIN_W / 2 - HOVER_W / 2, h + THREAD_GAP + HOVER_H / 2)
			if gl != null:
				gl.amp = THREAD_AMP
			coin_line(run, x, floor_at(run, x) - h - THREAD_GAP / 2 + 20, floori((PIN_W + 160) / 44))
			extent = PIN_W + 300
			run.sky_n += 1
			run.cues.append({"x": x + 80, "y": floor_at(run, x) - h - THREAD_GAP / 2})   # (0.59) through the gap
		"glidestair":                                # (0.54) three gliders in a slant: under the rising ones, over
			var rising = W.randf() < 0.5               # the falling ones (the coins show which)
			var step = maxf(GLIDE_STEP, lay_speed(run, x) * 0.42)
			for k in 3:
				var h: float = STAIR_HS[k if rising else 2 - k]
				var gl = add_hover(run, x + 120 + k * step, h)
				if gl != null:
					gl.amp = THREAD_AMP
				var cy = h - 130 if rising else h + 130
				coin_line(run, x + 120 + k * step - 30, floor_at(run, x) - cy, 3)
				if k == 0:                             # (0.59) under the rising ones, over the falling ones
					run.cues.append({"x": x + 120, "y": floor_at(run, x) - cy})
			extent = 2 * step + HOVER_W + 240
			run.sky_n += 1
		"wave":                                      # a wave of flyers, more and closer together the faster he goes
			extent = _wave(run, x, tier)
		"swarm":                                     # two flyers, one after the other, at different heights
			var alts: Array = DART_ALTS[2].duplicate()
			wshuffle(alts)
			add_dart(run, x, alts[0]).aim = true
			var gap2 = maxf(520.0, lay_speed(run, x) * DART_FOOT_GAP)
			add_dart(run, x + gap2, alts[1])
			extent = gap2
		"perch":                                     # a platform over a hedgehog: jump over it, or onto it
			var y = G - 135
			add_platform(run, x, y)
			coin_line(run, x + 40, y - 40, 4)
			add_spiky(run, x + PLAT_W / 2 - SPIKY_W / 2)
			extent = PLAT_W
		"hop":                                       # a hedgehog under an arch of coins
			add_spiky(run, x + 140)
			coin_arc(run, x + 40, 150, 7, 260)
			extent = 320
		"steps":                                     # two ledges climbing (the boss fight)
			for k in 2:
				var px = x + k * 300
				var py = G - 120 - k * 112
				add_platform(run, px, py)
				coin_line(run, px + 60, py - 40, 3)
			extent = 300 + PLAT_W
		"plat":                                      # a platform to hop on, with a reward
			var y = G - 135
			add_platform(run, x, y)
			coin_line(run, x + 40, y - 40, 4)
			if W.randf() < 0.35 + 0.2 * road_luck(run):   # (the road's dice, always rolled: only the odds are his)
				coin(run, x + PLAT_W / 2, y - 110, gem(run))
			extent = PLAT_W
		"cave":                                      # two ways: down through the hollow, or over its roof
			var R = 70.0
			var w = roundf(wrnd(800, 1200))
			var y = G - SLAB_H
			relief(run, x, [[0, 0], [R, -HOLLOW], [R + w, -HOLLOW], [2 * R + w, 0]])
			var pl = Plat.new()
			pl.x = x + R
			pl.y = y
			pl.w = w
			pl.t = SLAB_T
			pl.kind = "slab"
			run.plats.append(pl)
			coin_line(run, x + R + w * 0.25, G + HOLLOW - 40, floori(w * 0.5 / 44))
			coin_line(run, x + R + 70, y - 40, mini(16, floori((w - 140) / 60)))
			coin(run, x + R + w - 60, y - 110, gem(run))
			var mk = Monkey.new()
			mk.x = x + R + w * wrnd(0.3, 0.7)
			mk.ph = wrnd(0, 6)
			run.monkeys.append(mk)
			extent = 2 * R + w
		"hollow":                                    # one level down for a while, coins at the bottom
			var R = 70.0
			var w = roundf(wrnd(600, 950))
			relief(run, x, [[0, 0], [R, -HOLLOW], [R + w, -HOLLOW], [2 * R + w, 0]])
			coin_line(run, x + R + 30, G + HOLLOW - 40, floori((w * 0.4) / 44))
			if x > 70 * PPM:
				add_spiky(run, x + R + w * 0.7)
				if w * 0.45 >= lay_speed(run, x) * GAP_TIME + SPIKY_W + 20 and W.randf() < lerpf(float(UNDER[0]), float(UNDER[1]), press):
					add_spiky(run, x + R + w * 0.25)     # (0.86) a second one when the hollow is long enough
			extent = 2 * R + w
		"ledge":                                     # one level up for a while
			var R = 150.0
			var w = roundf(wrnd(700, 1100))
			relief(run, x, [[0, 0], [R, STEP], [R + w, STEP], [2 * R + w, 0]])
			if x > 70 * PPM and W.randf() < 0.6:
				add_spiky(run, x + R + w * 0.55)
				if w * 0.4 >= lay_speed(run, x) * GAP_TIME + SPIKY_W + 20 and W.randf() < lerpf(float(UNDER[0]), float(UNDER[1]), press):
					add_spiky(run, x + R + w * 0.12)     # (0.86) a second one when the ledge is long enough
			else:
				coin_line(run, x + R + 60, G - STEP - 40, 6)
			extent = 2 * R + w
		"pipeup":                                    # (0.59) the dungeon: in by the floor, out by the floor thrown up high
			var w = roundf(wrnd(700, 1000))
			tight(run, "gallery", x, w, G + GALLERY - 22).launch = true
			coin_arc(run, x + w + 60, PIPE_PEAK - 40, 7, 420)
			extent = w + 520
		"pipedrop":                                  # (0.59) the dungeon: a mouth half way up or high, out by the floor
			var hs: Array = [[150.0], [150.0, 250.0], [150.0, 250.0, 330.0]][tier]
			var h: float = wpick(hs)
			var w = roundf(wrnd(650, 900))
			var z = tight(run, "chute", x, w, G - 24)
			z.mouth = h
			coin_arc(run, x - 260, h + 10, 5, 240)
			extent = w + 120
		"log":                                       # a hollow trunk behind the path: only a ball gets in
			tight(run, "log", x, LOG_W, G - 24)
			extent = LOG_W
		"gallery":                                   # a gallery under the path: the same
			var w = roundf(wrnd(800, 1200))
			tight(run, "gallery", x, w, G + GALLERY - 22)
			extent = w
		"stairs":                                    # three ledges climbing to the canopy
			for k in 3:
				var px = x + k * 300
				var py = G - 120 - k * 112
				add_platform(run, px, py)
				coin_line(run, px + 60, py - 40, 3)
			coin(run, x + 600 + PLAT_W / 2, G - 344 - 110, gem(run))
			var mk = Monkey.new()
			mk.x = x + 600 + PLAT_W * 0.6
			mk.ph = wrnd(0, 6)
			run.monkeys.append(mk)
			add_spiky(run, x + 420)
			extent = 600 + PLAT_W
		"hills":                                     # a dark hill, and its scenery's platforms in front of it
			var w = roundf(wrnd(700, 1500))
			var h = roundf(wrnd(160, 520))
			add_hill(run, x, w, h)
			run.hills[-1].isles = true
			var n: int = wpick([2, 3, 3]) if tier >= 1 else wpick([2, 2, 3])
			var rise = 125.0 if tier >= 1 else 105.0     # a plain jump reaches 120
			var ix = x + wrnd(20, 80)
			var last: Plat = null
			for k in n:
				var size: int = wpick([0, 1, 1, 2])
				var lvl_k = 1 if (k == n - 1 and n > 2) else k
				var iy = G - 130 - lvl_k * rise - (k % 2) * 20
				var pl: Plat
				if PLAT_KIND[biome_at(run, ix)] == "isle":
					pl = add_isle(run, ix, iy, size)
					if biome_at(run, ix) == 0 and W.randf() >= ISLE_FLAT:   # 0.50: the forest's may slope, fixed
						var tilts: Array = ISLE_UP.map(func(v): return -float(v))   # (up; the last one down too)
						if k == n - 1:
							tilts.append_array(ISLE_DOWN)
						pl.slope = wpick(tilts)
				else:
					pl = add_platform(run, ix, iy)
				for c in maxi(2, floori((pl.w - 60) / 44)):   # its coins follow its top
					coin(run, ix + 30 + c * 44, top_at(pl, ix + 30 + c * 44) - 40)
				ix += pl.w + wrnd(70, 150)
				last = pl
			if W.randf() < 0.3 + 0.2 * road_luck(run):    # (0.50: 110 above the last one's top under it, slope or not)
				var gy = G - 130 - (n - 1) * rise - 110
				if last != null and ix - 120 > last.x and ix - 120 < last.x + last.w:
					gy = minf(gy, top_at(last, ix - 120) - 110)
				coin(run, ix - 120, gy, gem(run))
			if x > 70 * PPM and W.randf() < 0.65:     # below, a hedgehog: up there is the safe way
				add_spiky(run, x + wrnd(0.3, 0.6) * (ix - x))
			extent = maxf(w, ix - x)
		"padchain":                                  # pads one after the other, up and down, bobbing out of step
			var hs: Array = wpick([[135, 220, 135, 250], [135, 200, 265, 200], [180, 135, 220, 135], [135, 235, 135]])
			for k in hs.size():
				var px = x + k * 320
				add_platform(run, px, G - hs[k], PAD_BOB + k * 3)
				coin_line(run, px + 60, G - hs[k] - 40, 3)
			if x > 70 * PPM and not boss_road(run, x) and W.randf() < 0.5:
				add_spiky(run, x + 320 + PLAT_W / 2)
			extent = hs.size() * 320
		"padzig":                                    # a climb from pad to pad, a gem at the top
			var n = 4 if tier >= 1 else 3
			for k in n:
				var px = x + k * 260
				var py = G - 130 - k * 105
				add_platform(run, px, py, 5)
				coin_line(run, px + 70, py - 40, 2)
			coin(run, x + (n - 1) * 260 + PLAT_W / 2, G - 130 - (n - 1) * 105 - 110, gem(run))
			extent = (n - 1) * 260 + PLAT_W
		"skyshape":                                  # a drawing of coins up in the sky: only the Vol gets there
			var s: Shape = wpick(shapes)
			var lift = maxf(0, REACH[tier] + 60 - (40 + s.base * CELL))
			extent = lay_shape(run, s, x, minf(lift, REACH[2] - 40 - s.top))
		"mount":                                     # an animal waiting: a trail of coins leads to it
			coin_line(run, x, G - 40, 5)
			var it = Item.new()
			it.x = x + 330
			if run.chase_due > 0 and x / PPM >= run.chase_due:
				it.kind = "rhino"                    # (0.83) the rhino of the start
				run.chase_due = -1.0
			else:
				it.kind = wpick(run.mounts)
			it.ph = wrnd(0, ZIG_PERIOD * 2)
			it.y = G - ZIG_LOW
			run.items.append(it)
			run.next_mount = x / PPM + wrnd(MOUNT_NEXT[0], MOUNT_NEXT[1]) / friend(run)
			extent = 460
	# Under a roof nobody can jump, so nothing there may have to be jumped over.
	# (0.86, « vraiment trop vide ») under the pads and platforms of a calm pattern, hedgehogs: up there is the
	# safe way, as on a perch; never two closer than a landing needs (the dice always rolled: the same road)
	if kind in UNDER_KINDS and x >= 70 * PPM and not sky and not boss_road(run, x) and x >= run.easy_until and run.fm == null and not run.fm_due:
		var p_under = lerpf(float(UNDER[0]), float(UNDER[1]), press)
		var room = lay_speed(run, x) * GAP_TIME + SPIKY_W + 20   # (a jump over one, landed, then the next)
		var last_sx = -INF
		for o in run.obs:
			if o.kind == "spiky" and o.x >= x - room and o.x <= x + extent:
				last_sx = maxf(last_sx, o.x)
		for i in range(n_plats, run.plats.size()):
			var pl: Plat = run.plats[i]
			var sx = pl.x + pl.w / 2 - SPIKY_W / 2
			var roll = W.randf()
			if roll < p_under and absf(sx - last_sx) >= room and absf(floor_at(run, sx) - G) < 1.0 and absf(floor_at(run, sx + SPIKY_W) - G) < 1.0 and G - top_at(pl, sx + SPIKY_W / 2) >= 120:
				var near = false
				for o in run.obs:
					if o.kind == "spiky" and absf(o.x - sx) < room:
						near = true
				if not near:
					add_spiky(run, sx)
					last_sx = sx
	for i in run.plats.size():                       # (0.87: only what this pattern laid, a roof or a thing under
		var pl: Plat = run.plats[i]                  # one; level 3's walls and spikes under its vault went with
		if pl.t > 0:                                 # the next pattern, unseen)
			for j in run.obs.size():
				var o: Obs = run.obs[j]
				if (i >= n_plats or j >= n_obs) and o.x + o.w > pl.x - 30 and o.x < pl.x + pl.w + 30 and o.y + o.h > pl.y + pl.t:
					o.gone = true
	if not kind in ["coins", "skycoins", "mount"]:   # (0.73: the heights' coins too; else a swarm due
		run.block_end = x + extent                   # never found its room there, and the road stayed empty)

	# The gap to the next pattern is set in distance (GAP_DIST), so the road keeps its density as the
	# speed grows; only where a jump would no longer have room to land does it widen with the speed.
	# 0.49: with the pressure, shorter gaps (never shorter than what a landing needs, `need`).
	var need = lay_speed(run, x) * GAP_TIME * (1 - PRESS_NEED * press) + GAP_MARGIN
	var dense = BATTERY_GAP if run.lvl("battery") > 0 and kind != "coins" else 1.0   # (0.84) Pile survoltée: twice the dangers
	var gap = maxf(GAP_DIST * (1 - PRESS_GAP * press) * dense, need) * wrnd(0.85, 1.15 - 0.2 * press) * (1.3 if kind == "coins" else 1.0)
	if kind == "spiders":
		gap = maxf(gap, spider_gap(run, x))           # as much room after the row as within it
	var clear = run.fm == null and not run.fm_due and not boss_road(run, x) and kind != "wave"
	if clear and x / PPM >= run.next_bonus and x / PPM > 300:   # a life or a brake, floating in the gap
		add_bonus(run, x + extent + gap * 0.5)
		run.next_bonus = x / PPM + wrnd(BONUS_EVERY[0], BONUS_EVERY[1])
		clear = false
	# A wide gap gets something that asks no jump: a danger at head height, or a fonceur.
	if sky:
		clear = false                                # (0.54) the heights: nothing dropped between their figures
	if gap > GAP_FILL and x / PPM >= FROM_MID and clear and W.randf() < lerpf(float(FILL[0]), float(FILL[1]), press):
		add_hover(run, x + extent + gap * 0.5, HEAD)
		if gap > 2.2 * GAP_FILL and W.randf() < press:   # (0.86) a very wide gap (the speed grows): a second one
			add_hover(run, x + extent + gap * 0.72, HEAD)
	elif gap > GAP_FILL and x / PPM >= FROM_DARTS and clear and W.randf() < (0.35 if tier >= 2 else 0.15) + PRESS_FILL * press:
		add_dart(run, x + extent + gap * 0.5, 170.0 if tier >= 2 else dart_alt(run, tier)).aim = tier >= 2
	if x / PPM > 70 and not boss_road(run, x) and W.randf() < DECOR_RATE and not sky:
		add_decor(run, x + extent + gap * wrnd(0.3, 0.6))     # something to smash
	if x / PPM > 40 and kind != "hills" and W.randf() < 0.22 and not sky:
		add_hill(run, x + extent + gap * wrnd(-0.2, 0.3), wrnd(500, 1400), wrnd(100, 480))   # scenery only
	if (kind == "coins" or W.randf() < 0.55) and not sky:
		var n = mini(8, floori((gap - 200) / 44))
		var cx = x + extent + 100
		if n >= 3:
			var calm = run.fm == null and not run.fm_due
			var styles: Array
			if tier == 2 and calm:
				styles = ["line", "arc", "wave", "wave", "zig", "steps", "double"]
			else:
				styles = ["line", "line", "arc", "zig", "steps", "double"]
				if calm and x > 300 * PPM:
					styles.append("sky")
			var style: String = wpick(styles)
			if style == "arc":
				coin_arc(run, cx, 200.0 if tier > 0 else 110.0, n, (n - 1) * 44)
			else:
				for i in n:
					var wx = cx + i * 44
					var f = floor_at(run, wx)
					var h = 40.0
					match style:
						"wave": h = 320 - sin(i * 0.7) * 130
						"zig": h = 120.0 if i % 2 == 1 else 50.0       # up and down: hops
						"steps": h = 40 + mini(i, n - 1 - i) * 30         # a little hill of coins
						"sky": h = 400 + sin(i * 0.9) * 30               # out of reach without the Vol
					coin(run, wx, f - h)
					if style == "double":
						coin(run, wx, f - 84)                           # two rows, both caught at a run (the top one by the leaves on his head)
			if W.randf() < 0.12 * road_luck(run) and run.lvl("scatter") > 0:
				coin(run, cx + n * 44 + 30, floor_at(run, cx + n * 44 + 30) - 110, gem(run))
	run.next_x = x + extent + gap
	if lay_log != null:                              # (0.86: tests/density_086.gd reads what was laid, and its room)
		lay_log.append([x, kind, extent, gap, "fm" if (run.fm != null or run.fm_due) else ("calm" if x < run.calm_until else ("trans" if x >= run.trans_calm.x and x < run.trans_calm.y else ("easy" if x < run.easy_until else "")))])
	scatter(run, laid)

# Coins along the sides of a regular shape: 4 sides is a diamond (or a square, turned), 12 a circle.
static func shape(run: Run, cx: float, cy: float, r: float, sides: int, each: int, turn: float) -> void:
	for k in sides:
		var a = turn + k * TAU / sides
		var b = turn + (k + 1) * TAU / sides
		for i in each:
			var t = float(i) / each
			coin(run, cx + r * (sin(a) + (sin(b) - sin(a)) * t), cy - r * (cos(a) + (cos(b) - cos(a)) * t))

# What comes while a mount is ridden. The gorilla plays on the floor and under the vines; the rhino on
# the floor only; the dragonfly everywhere. Flat ground throughout, and creatures that keep their place.
static func spawn_ride(run: Run) -> void:
	var x = run.next_x
	var G = GROUND
	var v = run.speed
	var kind: String = run.mount.kind
	var extent = 0.0
	var first = run.obs.size()

	if kind == "gorilla":
		# (0.86, his design of 07/12) waves of missiles, each leaving free the two lanes of one level (the floor or
		# the vines), crates to break by landing, coins; no other danger. Two waves far enough apart in time to
		# change level between them (up: a jump and the leap to the vines; down: a press).
		var top = HANG_Y - 50
		var L: Array = GORILLA_LANES
		var apart = v * GORILLA_SWITCH + 260
		match wpick(["low", "high", "volley", "volley", "volley", "crates", "crates", "diag", "swing"]):
			"low":                                       # the upper two lanes: stay on the floor
				add_dart(run, x, L[2])
				add_dart(run, x, L[3])
				coin_line(run, x - 200, G - 40, 8)
				extent = 360
			"high":                                      # the lower two: up to the vines
				add_dart(run, x, L[0])
				add_dart(run, x, L[1])
				coin_line(run, x - 200, top, 8)
				extent = 360
			"volley":                                    # two or three waves, the free level changing each time
				var n = 2 + (1 if W.randf() < 0.5 else 0)
				var up = W.randf() < 0.5
				for k in n:
					var at = x + k * apart
					var free_up = up == (k % 2 == 0)
					add_dart(run, at, L[0] if free_up else L[2])
					add_dart(run, at, L[1] if free_up else L[3])
				extent = (n - 1) * apart + 360
			"crates":                                    # crates on the floor, coins over them: jump, land, break
				var count = 1 + W.randi() % 3
				for k in count:
					add_decor(run, x + 200 + k * 150)
				coin_arc(run, x, 220, 6, 260)
				extent = 200 + count * 150 + 120
			"swing":                                     # coins swinging from the floor to the vines and back
				for i in 12:
					coin(run, x + i * 44, G - 40 + (top - G + 40) * sin(i / 11.0 * PI))
				extent = 520
			"diag":
				var rising = W.randf() < 0.5
				for i in 10:
					var k = i / 9.0
					coin(run, x + i * 44, G - 40 + (top - G + 40) * (k if rising else 1.0 - k))
				extent = 400
	elif kind == "rhino":
		match wpick(["crates", "crates", "spiky", "spiky", "mix", "line", "heap", "heap"]):
			"crates":                                    # scenery to charge through, coins along it
				var count = 1 + W.randi() % 3
				for k in count:
					add_decor(run, x + k * 170)
				coin_line(run, x + 30, G - 40, count * 4 - 1)
				extent = count * 170
			"spiky":
				add_spiky(run, x)
				extent = SPIKY_W
			"mix":
				add_decor(run, x)
				add_spiky(run, x + v * 0.7 + 260)
				extent = v * 0.7 + 260 + SPIKY_W
			"line":
				coin_line(run, x, G - 40, 12)
				extent = 500
			"heap":                                      # two rows at a run, the third for a hop
				coin_line(run, x, G - 40, 5)
				coin_line(run, x + 22, G - 78, 4)
				coin_line(run, x + 44, G - 116, 3)
				extent = 200
	else:
		var lanes = [70.0, 180.0, 290.0, 400.0, 510.0]   # heights above the floor
		match wpick(["flyers", "flyers", "flyers", "gate", "gate", "gate", "tower", "zigzag", "shape"]):
			"flyers":                                # (three times what it was: the dragonfly's sky is full)
				var mixed: Array = lanes.duplicate()
				wshuffle(mixed)
				mixed = mixed.slice(0, 5 if W.randf() < 0.4 else 4)
				for k in mixed.size():
					add_hover(run, x + k * 200, mixed[k])
				extent = mixed.size() * 200
			"gate":                                      # two creatures in a column, a wide opening next to them
				var open = W.randi() % 4
				var gph = wrnd(0, TAU)
				var closed: Array = []
				for k in lanes.size():
					if k != open and k != open + 1:
						closed.append(k)
				wshuffle(closed)
				for k in closed.slice(0, SPIDER_COLUMN):
					add_hover(run, x + 200, lanes[k], gph)
				coin_line(run, x, G - (lanes[open] + lanes[open + 1]) / 2, 8)
				extent = 360
			"tower":                                     # a column of creatures from the floor up: over the top
				var count = SPIDER_COLUMN
				var tph = wrnd(0, TAU)
				for k in count:
					add_hover(run, x + 110, 60 + k * 110, tph)
				coin_line(run, x, G - 60 - count * 110 - 30, 6)
				extent = 260
			"zigzag":                                    # each slope lasts over a second, whatever the speed
				var half = maxi(7, ceili(v * 1.2 / 44))
				var count = half * 3
				for i in count:
					var k = i % (2 * half)
					var f = float(k) / half if k < half else float(2 * half - k) / half
					coin(run, x + i * 44, 150 + (G - 250) * f)
				extent = count * 44
			"shape":
				var drawn: Array = shapes.filter(func(s): return s.top <= REACH[2] - 80)
				if drawn.size() > 0 and W.randf() < 0.6:
					var s: Shape = wpick(drawn)
					extent = lay_shape(run, s, x, wrnd(0, REACH[2] - 80 - s.top))
				else:
					var fig: Array = wpick([[4, 3, 0.0], [4, 3, PI / 4], [3, 4, 0.0], [12, 1, 0.0]])
					shape(run, x + 100, wrnd(210, G - 190), 96, fig[0], fig[1], fig[2])
					extent = 200
	# laid for the ride: if the animal is lost, what was laid for it goes too (see dismount)
	for i in range(first, run.obs.size()):
		run.obs[i].ride = true
	run.block_end = x + extent
	run.next_x = x + extent + (v * 0.7 + 220) * wrnd(0.9, 1.3) * (0.4 if kind == "dragonfly" else 1.0)

# ---------- the boss ----------

static func _boss_ball(run: Run, mouth: Vector2, h: float) -> void:      # a ball along a lane, h above the floor
	var o = add_obs(run, mouth.x, mouth.y, ACID_BALL, ACID_BALL, "acid", false)
	o.ghost = false
	o.ball = true
	o.lane = GROUND - h - ACID_BALL / 2
	o.vx = run.speed - ACID_CLOSING

static func _boss_lob(run: Run, mouth: Vector2, ahead: float, T: float = 0.9) -> void:   # a blob that lands `ahead` of the hero
	var land = run.cam + run.sx + ahead + run.speed * T
	var g = 1600.0
	var o = add_obs(run, mouth.x, mouth.y, ACID_BALL, ACID_BALL, "acid", false)
	o.ghost = false
	o.lob = true
	o.land = land
	o.vx = (land - mouth.x) / T
	o.vy = (GROUND - ACID_BALL - mouth.y - 0.5 * g * T * T) / T
	o.g = g

# ---------- Vorace's fairness ----------
# Every danger she sends is met by the hero over a span of time, and asks him either to be off the ground
# then ("air": a puddle, a low ball) or to stay on it ("ground": a ball at middle height, which a jump
# runs into). A ball up high passes over a short jump: it never decides anything. A new attack is only
# thrown if, with the dangers already on their way, a short jump (TAP_AIR in the air) still gets him
# through everything, with REACT seconds to spare between two moves.
static var TAP_AIR := 0.6333          # JUMP_V up, JUMP_GRAVITY down (tune.gd works it out again)
const REACT := 0.2
const WIND := 0.45                   # her jaws open this long before she fires
const FAN_LANES := [64.0, 168.0, 272.0, 376.0, 480.0, 560.0]   # up to the ceiling
const FLY_PACE := 1.3                # against a flyer she fires 1.3 times as often
const SLACK := 0.06

## When the hero will meet what lies from x0 to x1 (world units), closing in at `rel`, `delay` seconds from now.
static func _span(run: Run, x0: float, x1: float, rel: float, delay: float, need: String) -> Array:
	var hx = run.cam + run.sx
	return [delay + (x0 - hx - HERO_HALF) / rel, delay + (x1 - hx + HERO_HALF) / rel, need]

static func _ball_need(h: float) -> String:
	if h < 60:
		return "air"                             # at his feet: jump it
	if h < 200:
		return "ground"                          # at his head: a jump runs into it
	return ""

## What is already on its way.
static func _threats(run: Run) -> Array:
	var v = maxf(run.speed, BOSS_SPEED)          # the speed he settles at in the fight: the tightest timing
	var out: Array = []
	for o in run.obs:
		if o.kind != "acid" or o.gone:
			continue
		if o.puddle:
			out.append(_span(run, o.x, o.x + o.w, v, 0, "air"))
		elif o.lob:
			out.append(_span(run, o.land - (ACID_PUDDLE - ACID_BALL) / 2, o.land + (ACID_PUDDLE + ACID_BALL) / 2, v, 0, "air"))
		elif o.drop:
			out.append(_span(run, o.x - 27, o.x + 63, v, 0, "air"))
		elif o.ball:
			var need = _ball_need(GROUND - o.lane - ACID_BALL / 2)
			if need != "":
				out.append(_span(run, o.x, o.x + o.w, ACID_CLOSING, 0, need))
	return out.filter(func(t): return t[1] > 0)

## What an attack would add, thrown WIND seconds from now (b.ahead and b.pair_lane already chosen).
static func _attack_threats(run: Run, b: Boss, move: String) -> Array:
	var v = maxf(run.speed, BOSS_SPEED)          # the speed he settles at in the fight: the tightest timing
	var at = run.cam + run.sx + run.speed * WIND     # where he will be when she fires
	var rel_mouth = run.cam + b.sx + BOSS_MOUTH_X     # the balls leave from her mouth
	var out: Array = []
	var puddle_at = func(ahead: float, w: float, left: float) -> void:
		var land = at + ahead + v * 0.9
		out.append(_span(run, land - left, land - left + w, v, 0, "air"))
	var ball = func(h: float) -> void:
		var need = _ball_need(h)
		if need != "":
			out.append(_span(run, rel_mouth, rel_mouth + ACID_BALL, ACID_CLOSING, WIND, need))
	match move:
		"puddle": puddle_at.call(b.ahead, ACID_PUDDLE, (ACID_PUDDLE - ACID_BALL) / 2)
		"spray":
			puddle_at.call(320.0, ACID_PUDDLE, (ACID_PUDDLE - ACID_BALL) / 2)
			puddle_at.call(760.0, ACID_PUDDLE, (ACID_PUDDLE - ACID_BALL) / 2)
		"rain":
			puddle_at.call(420.0, 90.0, 27.0)
			puddle_at.call(860.0, 90.0, 27.0)
		"low", "mid", "high": ball.call(LANE[move])
		"pair":
			ball.call(LANE["high"])
			ball.call(b.pair_lane)
	return out

## Whether one short jump, or staying down, gets him through both. `slack` widens the room asked for:
## an attack is only thrown with some to spare (where it lands is a prediction).
static func _fits(a: Array, c: Array, slack: float = 0.0) -> bool:
	var first = a if a[0] <= c[0] else c
	var second = c if a[0] <= c[0] else a
	var gap = REACT + slack
	if first[2] == "ground" and second[2] == "ground":
		return true                              # stay down for both
	if first[2] == "air" and second[2] == "air":  # room to land between them, or both under one easy jump
		return second[0] >= first[1] + gap or second[1] - first[0] <= TAP_AIR - 2 * gap
	var air = first if first[2] == "air" else second
	var low = second if first[2] == "air" else first
	if low[1] <= air[0]:
		return low[1] + gap <= air[0]            # the head-high ball goes by, then the jump
	if low[0] >= air[1]:
		return air[1] + gap <= low[0]            # the jump lands, then the ball goes by
	return false

static func _attack_fits(run: Run, b: Boss, move: String, now: Array) -> bool:
	var adds = _attack_threats(run, b, move)
	for i in adds.size():
		for t in now:
			if not _fits(adds[i], t, SLACK):
				return false
		for j in range(i + 1, adds.size()):
			if not _fits(adds[i], adds[j], SLACK):
				return false
	return true

## The Vol: whoever keeps one height (within CAMP_BAND) for CAMP_TIME gets a flyer aimed at it, unless
## a flyer is already on its way or something near that height is coming anyway (he must move for it).
static func camp(run: Run, dt: float) -> void:
	var p = run.p
	if run.lvl("flight") == 0 or run.mount != null or run.boss != null or run.eagle != null or run.fm != null or run.fm_due or run.leap != null or run.dead or run.out < 2 or talking(run):
		run.camp_t = 0
		return
	if absf(p.y - run.camp_y) > CAMP_BAND:
		run.camp_y = p.y
		run.camp_t = 0
		return
	run.camp_t += dt
	if run.camp_t < CAMP_TIME:
		return
	var px = run.cam + run.sx
	var alt = floor_at(run, px) - (p.y - HERO_H / 2)
	var window = px + run.speed * (DART_WARN + 1.0)   # where he will be when it reaches him
	for o in run.obs:
		if o.gone:
			continue
		if o.kind == "dart" and o.x < run.cam + run.view_w + 900:
			return                                   # one flyer at a time
		if o.kind != "dart" and o.x + o.w > px and o.x < window:
			var oa = floor_at(run, o.x) - (o.y + o.h / 2)
			if absf(oa - alt) < 160:
				return                               # something at his height is coming: that will move him
	var dt_ = add_dart(run, run.cam + run.view_w + 80, clampf(alt, DART_ALTS[0][0], DART_TOP), true)
	dt_.aim = true
	run.camp_t = CAMP_TIME - CAMP_AGAIN

## Vorace. For two, she rolls her own dice (she aims at each hero apart, so each phone throws its own
## attacks) and comes and goes at places on the road (coop_xb, coop_xf), which is laid for her already.
static func boss(run: Run, d: float) -> void:
	if not run.coop:
		_boss_step(run, d)
		return
	var keep = W
	W = run.boss_rng
	_boss_step(run, d)
	W = keep

static func _boss_step(run: Run, d: float) -> void:
	var p = run.p
	if run.boss == null:
		if run.boss_done or run.biome != 0 or run.prev_biome != 0:
			return                                   # only ever in the forest
		if (run.cam + run.sx < run.coop_xb) if run.coop else (run.dist < run.boss_at):
			return
		var nb = Boss.new()
		nb.sx = run.view_w + 60
		run.boss = nb
		run.items.clear()                            # no mount waiting during the fight
		for o in run.obs:                            # nor any other danger: Vorace alone (for two the road
			if run.coop:                             # left her room already)
				break
			if not o.gone and o.x + o.w > run.cam + run.sx + 40:
				o.gone = true
				for i in 6:
					part(run, o.x + rnd(0, o.w), o.y + rnd(0, o.h), rnd(-80, 80), rnd(-160, -20), rnd(0.3, 0.6), colour_of(["#f4f0e0", "#cfd3e6"]), rnd(6, 14), -60)
		run.relic = 1
		run.shake = maxf(run.shake, 0.6)
		run.events.append("boss")
		dir_say(run, "vorace", true)                 # (0.82) « Oarf ! C'est foutu ! »
		return
	var b: Boss = run.boss
	var mouth = Vector2(run.cam + b.sx + BOSS_MOUTH_X, BOSS_MOUTH_Y)
	b.t += d
	b.open = maxf(0, b.open - d)
	if b.phase == "enter":                           # it slides in from the right edge
		b.sx += (run.view_w - BOSS_W + BOSS_BACK - b.sx) * minf(1, d * 2.5)
		if b.t > BOSS_ENTER:
			b.phase = "fight"
			b.t = 0
		return
	if b.phase == "fight":
		if b.wind > 0:                               # its jaws open, acid glows: then it fires
			b.wind -= d
			if b.wind <= 0:
				b.open = 0.35
				match b.attack:
					"puddle":
						_boss_lob(run, mouth, b.ahead)
						run.events.append("spit")
					"spray":                         # two puddles, room to land between them
						_boss_lob(run, mouth, 320)
						_boss_lob(run, mouth, 760)
						run.events.append("spit")
					"low", "mid", "high", "vine":
						_boss_ball(run, mouth, LANE[b.attack])
						run.events.append("acid")
					"pair":                          # a short jump or staying down gets through
						_boss_ball(run, mouth, LANE["high"])
						_boss_ball(run, mouth, b.pair_lane)
						run.events.append("acid")
					"fan":                           # in the air (dragonfly, Vol): every lane up to the ceiling but two neighbours
						var hs = FAN_LANES
						var gap_k = W.randi() % (hs.size() - 2)   # three lanes free
						if b.last_gap >= 0:              # within reach of the last opening
							gap_k = clampi(gap_k, b.last_gap - 1, b.last_gap + 1)
						b.last_gap = gap_k
						for k in hs.size():
							if k < gap_k or k > gap_k + 2:
								_boss_ball(run, mouth, hs[k])
						run.events.append("acid")
					"rain":                          # drops from the sky, their shadows on the floor first
						for ahead in [420.0, 860.0]:
							var x: float = run.cam + run.sx + ahead + run.speed * 0.9
							var o = add_obs(run, x, -60, ACID_BALL, ACID_BALL, "acid", false)
							o.ghost = false
							o.drop = true
							o.vx = 0
							o.vy = 0
							o.g = 2 * (GROUND - ACID_BALL + 60) / (0.9 * 0.9)
						run.events.append("spit")
		else:
			b.next -= d
			if b.next <= 0:
				# what it throws depends on how he gets about
				var M: String = run.mount.kind if run.mount != null else ""
				var moves: Array
				var flying = M == "dragonfly" or (M == "" and run.lvl("flight") > 0)
				if flying:                               # up there nothing was safe from her: balls across the whole height
					moves = ["fan", "fan", "fan", "rain", "low", "high", "mid"]
				elif M == "rhino":
					moves = ["puddle", "spray", "low", "low", "high", "rain"]
				else:
					moves = ["puddle", "spray", "low", "low", "mid", "high", "pair", "rain"]
					if p.hang:
						moves.append_array(["vine", "vine"])
				# the first one, in a shuffled list, that leaves a way through (on foot: see _fits)
				b.ahead = wrnd(380, 640)
				b.pair_lane = wpick([LANE["low"], LANE["mid"]])
				wshuffle(moves)
				var now = _threats(run)
				var chosen = ""
				for mv in moves:
					if M != "" or flying or _attack_fits(run, b, mv, now):
						chosen = mv
						break
				if chosen == "":
					b.next = 0.2                         # nothing fair right now: she waits a moment
				else:
					b.attack = chosen
					b.wind = WIND
					b.next = maxf(0.7, 1.2 - b.t * 0.025) / (FLY_PACE if flying else 1.0)    # more and more often
		var over = (run.cam + run.sx >= run.coop_xf) if run.coop else (b.t > BOSS_FIGHT)
		if over and b.wind <= 0:                       # a tree comes down on it
			b.phase = "fall"
			b.t = 0
			b.wx = run.cam + b.sx
			b.crushed = false
			for o in run.obs:                        # (0.73) her balls and puddles still about: « pouf », gone
				if o.kind == "acid" and not o.gone:
					o.gone = true
					var cx = o.x + o.w / 2
					var cy = o.y + o.h / 2
					for i in 10:
						part(run, cx + rnd(-14, 14), cy + rnd(-14, 14), rnd(-120, 120), rnd(-160, 20), rnd(0.35, 0.6), colour_of(["#f4f0e0", "#d8e8c8", "#b8f070"]), rnd(10, 18), -40)
					burst(run, cx, cy, Color("#a8ff3c"), 8, 220)
					run.events.append("poof")
			if not run.coop:                         # nothing else on the road while she goes down (for two: laid so)
				run.next_x = maxf(run.next_x, run.cam + run.view_w + 2600)
			run.events.append("timber")
		return
	# falling: it stays where it stood; the tree lands at 0.9 s and drives it into the ground
	b.sx = b.wx - run.cam
	if not b.crushed and b.t >= 0.9:
		b.crushed = true
		run.shake = 1
		run.events.append("bossfall")
	if b.t > DEATH_TIME:                             # gone under the ground: the fight is won
		run.boss = null
		run.boss_done = true
		# the rewards, further on, while the speed comes back: coins thrown from where she sank, then a
		# line of blue gems at running height off the right edge, then the scenery changes
		for i in 24:
			loot(run, run.cam + run.sx + wrnd(40, 400), GROUND - wrnd(80, 300))
		for g in ["y", "r", "b"]:
			loot(run, run.cam + run.sx + wrnd(100, 300), GROUND - 200)
			run.coins[run.coins.size() - 1].gem = g
		run.events.append("bossdown")
		run.urns += 1                                # (0.55) an urn for her (the urns are won, never bought)
		run.urn_why.append("Vorace vaincue")
		run.events.append("urn")
		if run.mode == "story" and run.chap < 1:     # 0.49: her piece of the relic (0.53: the crown, the Vol), at once
			run.won = 0
			if run.coop or not run.sky_ok:           # (0.54) alone, its Vol comes as he falls off the cliff
				grant(run, RELIC_POWERS[0])
			run.events.append("relic")
		if run.coop:
			return                                   # (for two the road laid her gems and what follows)
		var g0 = run.cam + run.view_w + 200
		for k in 16:
			coin(run, g0 + k * 48, floor_at(run, g0 + k * 48) - 40, "b")
		run.calm_until = g0 + 16 * 48 + DEATH_CALM
		run.easy_until = run.calm_until + DEATH_EASY
		run.next_x = maxf(run.next_x, g0)
		# the world moves on after the gems (with the Relique altérée, another scenery only goes by)
		run.next_biome_at = run.dist + (g0 + 16 * 48 - run.cam - run.sx) / PPM
		run.by_mark = false

# ---------- blows, breaks, mounts ----------

# A coin thrown out of something broken: it pops up ahead of the hero, then flies to him (see update).
static func loot(run: Run, x: float, y: float) -> void:
	var c = coin(run, x + rnd(-10, 10), y)
	c.vx = rnd(40, 360)
	c.vy = rnd(-560, -260)
	c.loot = 0

# Breaking a creature (Esquive, boots, TNT): a burst, and a coin.
static func destroy(run: Run, o: Obs) -> void:
	o.gone = true
	var cx = o.x + o.w / 2
	burst(run, cx, o.y + o.h / 2, Color("#b04a8f"), 14, 320)
	loot(run, cx, o.y + o.h / 2)
	run.shake = maxf(run.shake, 0.25)
	run.events.append("break")

# Smashing scenery: four spinning pieces of its own picture (render.gd cuts them out), dust, four coins.
## (0.86) The gorilla lands: every crate within `r` of it bursts, stones and dust along the floor both ways.
static func slam(run: Run, x: float, fy: float, r: float) -> void:
	var broke = 0
	for dc in run.decor:
		if not dc.broken and absf(dc.x + DECOR_W / 2 - x) < r:
			smash(run, dc)
			broke += 1
	for i in 10:
		var side = -1.0 if i % 2 == 0 else 1.0
		part(run, x + side * rnd(10, 60), fy - rnd(2, 10), side * rnd(80, 320), rnd(-300, -80), rnd(0.3, 0.55), colour_of(["#8a8fa8", "#e9dcc0", "#6a6f8c"]), rnd(4, 9), 1600)
	run.shake = maxf(run.shake, 0.45 if broke > 0 else 0.25)
	run.events.append("slam")

static func smash(run: Run, dc: Decor) -> void:
	dc.broken = true
	var cx = dc.x + DECOR_W / 2
	var cy = floor_at(run, cx) - 50
	for q in 4:
		var s = part(run, cx + (16 if q % 2 == 1 else -16), cy + (-16 if q < 2 else 16), run.speed * rnd(0.45, 1.25), rnd(-560, -140), rnd(0.6, 0.95), Color.WHITE, 4, 1700)
		s.shard = q
		s.biome = dc.biome
		s.vr = rnd(-13, 13)
	for i in 6:                                      # dust
		part(run, cx + rnd(-24, 24), cy + rnd(-20, 20), run.speed * rnd(0.3, 0.9), rnd(-90, 30), rnd(0.3, 0.55), colour_of(["#e9dcc0", "#cbb894", "#fff6dc"]), rnd(10, 20), -80)
	for i in CRATE_COINS:                            # its coins burst out ahead of him: they fall, bounce and wait
		var c = coin(run, cx + rnd(-14, 14), cy - rnd(0, 30))
		c.toss = true
		c.blast = true
		c.tvx = maxf(run.speed, 320.0) * rnd(0.9, 2.2)
		c.tvy = rnd(-900, -240)
	burst(run, cx, cy, Color("#e8c890"), 12, 420)    # splinters
	run.shake = maxf(run.shake, 0.3)
	run.events.append("crate")

# Bottes de métal: the quake where the boots hit the floor. Crates within BOOTS_RANGE break; creatures
# down there (on the floor or low above it) are crushed. Nothing up high, nor a boss, nor her acid.
static func quake(run: Run, x: float, fy: float) -> void:
	var R: float = BOOTS_RANGE[mini(run.lvl("boots"), BOOTS_RANGE.size() - 1)]
	for o in run.obs:
		if o.gone or o.kind == "acid" or o.kind == "spikes" or o.kind == "herse" or absf(o.x + o.w / 2 - x) > R + o.w / 2:
			continue                                 # (0.87: the spikes and portcullises of level 3 stand)
		if o.kind == "wall":
			breach(run, o, true)                     # (0.87) a cracked wall of the Brèches comes down too
		elif o.kind == "spiky" or o.y + o.h > fy - 150:
			destroy(run, o)
	for dc in run.decor:
		if not dc.broken and absf(dc.x + DECOR_W / 2 - x) < R + 40:
			smash(run, dc)
	for i in 22:                                     # stones and dust thrown along the floor both ways
		var side = -1.0 if i % 2 == 0 else 1.0
		part(run, x + side * rnd(0, R), fy - rnd(2, 14), side * rnd(80, 420), rnd(-420, -120), rnd(0.35, 0.7), colour_of(["#8a8fa8", "#cfd3e6", "#e9dcc0", "#6a6f8c"]), rnd(5, 12), 1600)
	run.shake = maxf(run.shake, 0.7)
	run.events.append("quake")

# Fana de TNT: a stick thrown ahead in an arc; it lands TNT_FLIGHT later, a few metres ahead of him.
static func throw_tnt(run: Run) -> void:
	var sh = Shot.new()
	sh.x = run.cam + run.sx + 10
	sh.y = run.p.y - 60
	var land = sh.x + run.speed * TNT_FLIGHT + 320
	var g = 2000.0
	sh.vx = (land - sh.x) / TNT_FLIGHT
	sh.vy = (floor_at(run, land) - 24 - sh.y - 0.5 * g * TNT_FLIGHT * TNT_FLIGHT) / TNT_FLIGHT
	run.shots.append(sh)
	run.events.append("throw")
	run.dir_tnt = dir_say(run, "tnt")                 # (0.82) « Mais t'as fini, oui ?! »

static func shots(run: Run, d: float) -> void:
	for sh in run.shots:
		sh.t += d
		sh.vy += 2000 * d
		sh.x += sh.vx * d
		sh.y += sh.vy * d
		sh.spin += d * 14
		if randf() < 0.7:                            # the fuse sparks
			part(run, sh.x, sh.y - 12, rnd(-60, 60), rnd(-120, -20), 0.25, colour_of(["#ffd35c", "#fff3a8", "#ff7a2a"]), rnd(3, 6), 300)
		if sh.t >= TNT_FLIGHT:
			blast(run, sh.x, sh.y)
	run.shots = run.shots.filter(func(q): return q.t < TNT_FLIGHT)

## The stick blows up: every creature and obstacle ahead of him, up to past the right edge, goes (a swarm
## too); the bosses and their acid stand.
static func blast(run: Run, x: float, y: float) -> void:
	var px = run.cam + run.sx
	var far = run.cam + run.view_w + 160
	var broke = 0                                    # (0.82) what it destroyed, a crate included
	for o in run.obs:
		if not o.gone and o.kind != "acid" and o.kind != "spikes" and o.kind != "herse" and o.x + o.w > px + 20 and o.x < far:
			if o.kind == "wall":                     # (0.87: the Brèches' walls come down, their spikes stand)
				breach(run, o, true)
			else:
				destroy(run, o)
			broke += 1
	for dc in run.decor:
		if not dc.broken and dc.x + DECOR_W > px + 20 and dc.x < far:
			smash(run, dc)
			broke += 1
	var f = run.fm
	if f != null and not f.hit and f.sx < run.view_w + 120:
		broke += 1
		f.hit = true
		f.waves = 1
		f.phase = "rush"                             # gone at once, whatever it was doing
		f.t = 1.0
		f.sx = -999
		for k in f.act.size():
			if f.act[k]:
				burst(run, run.cam + run.view_w - 110, fm_y(k, f.wide), Color("#7fe0c8"), 10, 300)
	for i in 40:                                     # the fireball
		var a = rnd(0, TAU)
		var v = rnd(120, 640)
		part(run, x, y, cos(a) * v, sin(a) * v - 120, rnd(0.35, 0.8), colour_of(["#ff2e1f", "#ff7a1a", "#ffd23c", "#fff3a0", "#4a4f6c"]), rnd(8, 20), 500)
	run.boom = maxf(run.boom, 0.55)
	run.shake = 1
	run.events.append("tnt")
	if run.dir_tnt:                                  # (0.82) the throw was commented: what it did
		run.dir_tnt = false
		run.dir_cd.erase("tnt-casse")
		run.dir_cd.erase("tnt-rien")
		dir_say(run, "tnt-casse" if broke > 0 else "tnt-rien", false, true)

# Hit on a mount: the animal takes the blow in the hero's place and vanishes in a puff. `ended`: its
# time is up (the rhino), it trots off and nothing is lost.
static func dismount(run: Run, ended: bool = false) -> void:
	var p = run.p
	var px = run.cam + run.sx
	for i in (10 if ended else 24):
		part(run, px + rnd(-60, 60), p.y - rnd(0, 110), rnd(-160, 160), rnd(-220, -20), rnd(0.4, 0.9), colour_of(["#f4f0e0", "#cfd3e6", "#9aa0b8"]), rnd(9, 20), -120)
	var gn = Gone.new()
	gn.kind = run.mount.kind
	gn.hang = p.hang
	gn.x = px
	gn.y = p.y
	run.gone = gn
	# What was laid ahead for the ride may be out of reach on foot: it vanishes in a puff. The coins stay.
	for o in run.obs:
		if o.ride and not o.gone and o.x + o.w > px:
			o.gone = true
			for i in 8:
				part(run, o.x + rnd(0, o.w), o.y + rnd(0, o.h), rnd(-80, 80), rnd(-160, -20), rnd(0.3, 0.6), colour_of(["#f4f0e0", "#cfd3e6"]), rnd(6, 14), -60)
	run.mount = null
	p.hang = false
	p.vine_leap = false
	p.jumps = 1
	if ended:
		p.inv = 0.8
		run.events.append("bye")
	else:
		p.inv = 1.5
		run.shake = 0.5
		run.flash = 0.6
		run.events.append("unmount")
	run.next_mount = maxf(run.next_mount, run.dist + wrnd(900, 1200) / friend(run))

# Losing a heart leaves a moment of invincibility; the last one ends the run (or triggers the rewind).
# On a mount nothing is lost: the animal vanishes instead. `o` may be null (a swarm, a fall).
static func hit(run: Run, o: Obs) -> void:
	if run.mount != null and MOUNTS[run.mount.kind].get("tough", false):   # the rhino: what would hurt is smashed, or bounces off
		if o != null and o.kind != "acid" and not o.gone:
			destroy(run, o)
		elif o != null:
			o.gone = true
		run.shake = maxf(run.shake, 0.3)
		return
	if o != null:
		o.gone = true
	if run.reprieve_t > 0:                           # (0.84) the Sursis: nothing touches him any more
		return
	if run.mount != null:
		dismount(run)
		return
	_spoil_section(run)
	if run.leaves >= LEAF_FULL and not run.god:      # (19/12) the leaves take it
		_scatter_leaves(run)
		run.p.inv = HURT_INV
		run.shake = 0.35
		pop(run, "OUF !", Color("#c9f27a"), 16)
		run.events.append("leafbreak")
		return
	_scatter_leaves(run)
	if run.god:                                      # the debug menu's invincibility
		pass
	elif run.lvl("purse") > 0:                       # (0.84) Bourse de vie: a blow costs PURSE_COST coins, KO without them
		if run.gold >= PURSE_COST:
			run.gold -= PURSE_COST
			_purse_spill(run)
		else:
			run.hearts = 0
	elif run.lvl("speedo") > 0:                      # (0.84) Compteur: a blow costs speed, KO under SPEEDO_MIN
		if run.speedo_v - SPEEDO_HIT >= SPEEDO_MIN:
			run.speedo_loss += SPEEDO_HIT
			run.events.append("speedo")
		else:
			run.hearts = 0
	else:
		run.hearts -= 1
	run.shake = 0.6
	run.flash = 1
	if run.hearts > 0 or run.god:
		run.p.inv = HURT_INV
		burst(run, run.cam + run.sx, run.p.y - 40, Color("#ff4d6d"), 12, 300)
		run.events.append("hurt")
		return
	_knock_out(run)

## (0.84) The last blow: the Rembobinage first, then the Sursis (a last sprint, the end after it), then the end.
static func _knock_out(run: Run) -> void:
	if run.rewind_left > 0:
		run.rewind_left -= 1
		run.hearts = run.max_hearts
		run.p.inv = 2
		run.glitch = 1
		run.obs = run.obs.filter(func(q): return q.x > run.cam + run.view_w)
		run.fm = null
		run.fm_due = false
		if not run.coop:                             # (for two no laser drone: it would bend his road)
			run.next_fm = run.dist + rnd(170, 300)
		run.events.append("rewind")
		return
	if run.lvl("reprieve") > 0 and not run.reprieved and not (run.coop and not run.race) and biome_at(run, run.cam + run.sx) != SKY:
		_reprieve_start(run)
		return
	_ko_final(run)

## The end of a run (after the Sursis too): the bubble for two, the long fall from the heights, Dernier élan's
## bounce (at the speed he has then: after a Sursis, much further), or thrown ahead head first.
static func _ko_final(run: Run) -> void:
	if run.coop and not run.race:                    # two players: he floats after the other, who can bring him back
		to_bubble(run)
		return
	_fatal(run)
	if not run.coop and biome_at(run, run.cam + run.sx) == SKY:   # (0.59) level 2: no way back, the long fall (0.74: in
		_skyfall_start(run)                                         # the Course illimitée too: no capture in the air)
		return
	if run.lvl("lastLeap") > 0:                      # Dernier élan: knocked out, he still bounces a few metres further
		var p = run.p
		var lp = Leap.new()
		lp.n = run.lvl("lastLeap")
		lp.v = maxf(420, run.speed) * (LEAP_KICK + LEAP_KICK_LVL * lp.n)   # thrown ahead faster than he ran
		lp.come = _come_now(run)
		run.leap = lp
		p.vy = -minf(LEAP_UP_MAX, LEAP_UP + LEAP_UP_SPEED * run.speed)     # and higher the faster he went
		p.ground = false
		p.plat = null
		p.rotor = false
		p.flew = false
		burst(run, run.cam + run.sx, p.y - 40, Color("#ff4d6d"), 14, 320)
		run.events.append_array(["hurt", "bounce"])
		return
	var p2 = run.p                                   # thrown ahead: he lands head first (see update), then the end
	var lp2 = Leap.new()
	lp2.n = 0
	lp2.v = maxf(360, run.speed) * PLANT_KICK
	lp2.come = _come_now(run)
	run.leap = lp2
	p2.vy = -PLANT_UP
	p2.ground = false
	p2.plat = null
	p2.rotor = false
	p2.flew = false
	burst(run, run.cam + run.sx, p2.y - 40, Color("#ff4d6d"), 14, 320)
	run.events.append_array(["hurt", "fling"])

## (0.85) The blow that ends the run: the pygmies set off from off the screen at once (run.t), if they may come
## for him here (not in Histoire's dungeon, its slimes; not when the guards are already at his heels): -1 if not.
static func _come_now(run: Run) -> float:
	if not capture_ok(run) or not capture_here(run, run.cam + run.sx) or guards_after(run):
		return -1.0
	if run.mode == "story" and story_level(run) == 3 and not run.slimes.is_empty():
		return -1.0
	return run.t

## (0.84) The Sol de lave (a rule item, reglages/plan-objets-combines.md): standing on the floor itself is a blow,
## and he is thrown up out of it at once, still able to jump again or fly (the Vol); only the platforms and the
## mounts carry him. Within the blow's invincibility the lava still throws him up, without a heart: he never
## stands in it. Not in the pipes nor rolled up (under the floor), nor on the heights' mist.
static func _lava_touch(run: Run, px: float, fl: float, mounted: bool) -> void:
	var p = run.p
	if mounted or p.ball != null or not p.ground or p.plat != null or run.sky or run.dist < LAVA_FROM:
		return
	if run.leap != null or run.dead or run.bubble or run.caught != null or run.fatal or talking(run):
		return
	if p.inv <= 0:
		hit(run, null)
		if run.leap != null or run.dead or run.bubble or run.fatal:
			return                                   # (the last heart: the usual end, thrown ahead)
	p.vy = -LAVA_KICK
	p.ground = false
	p.plat = null
	p.jumps = 1
	p.rotor = false
	p.flew = false
	for i in 22:                                     # a splash of lava, big enough to be read at speed
		part(run, px + rnd(-24, 24), fl - 2, rnd(-220, 220), rnd(-560, -200), rnd(0.45, 0.85), colour_of(["#ff7a1a", "#ffb43a", "#fff0a0", "#c8320e"]), rnd(7, 14), 1400)
	run.events.append_array(["bounce", "lava"])

## (0.84) The Bourse de vie's blow: the coins it costs fly out of him (a few big ones, read at speed).
static func _purse_spill(run: Run) -> void:
	var x = run.cam + run.sx
	for i in 18:
		part(run, x + rnd(-16, 16), run.p.y - 40 + rnd(-16, 16), rnd(-320, 220), rnd(-620, -240), rnd(0.5, 0.9), colour_of(["#ffd35c", "#ffe9a0", "#e0a020"]), rnd(6, 11), 1500)
	run.events.append("purse")

## (0.84) The Sursis: knocked out, he runs on REPRIEVE_MUL times faster for REPRIEVE_S[level] seconds, untouchable;
## what he picks up counts; then the end (_ko_final), at the speed he has then.
static func _reprieve_start(run: Run) -> void:
	run.reprieved = true
	run.reprieve_t = REPRIEVE_S[mini(run.lvl("reprieve"), REPRIEVE_S.size() - 1)]
	run.hearts = 0
	run.p.inv = run.reprieve_t + 0.2
	run.shake = 0.6
	run.flash = 1
	run.glitch = 0.6
	burst(run, run.cam + run.sx, run.p.y - 40, Color("#ff4d6d"), 16, 340)
	run.events.append_array(["hurt", "reprieve"])

static func _reprieve_step(run: Run, dt: float) -> void:
	if run.reprieve_t <= 0:
		return
	run.reprieve_t = maxf(0.0, run.reprieve_t - dt)
	run.p.inv = maxf(run.p.inv, run.reprieve_t + 0.2)
	if randf() < 0.6:                                # red sparks behind him: the time running out
		part(run, run.cam + run.sx - 20, run.p.y - rnd(10, 60), rnd(-260, -120), rnd(-80, 40), rnd(0.2, 0.4), colour_of(["#ff4d6d", "#ffb0a0", "#c8320e"]), rnd(4, 8), 0)
	if run.reprieve_t == 0 and run.leap == null and not run.dead:
		run.p.inv = 0
		run.events.append("reprieveEnd")
		_ko_final(run)

## (0.84) Whether the next blow ends the run (the hole's « fatal moment »): the hearts, or the rule's own measure.
static func last_blow(run: Run) -> bool:
	if run.god or run.rewind_left > 0 or run.reprieve_t > 0 or (run.lvl("reprieve") > 0 and not run.reprieved):
		return false
	if run.lvl("purse") > 0:
		return run.gold < PURSE_COST
	if run.lvl("speedo") > 0:
		return run.speedo_v - SPEEDO_HIT < SPEEDO_MIN
	return run.hearts == 1

## (0.84) Turbine à pièces: what the coins carried add to his speed (px/s).
static func turbine_bonus(run: Run) -> float:
	if run.lvl("turbine") <= 0:
		return 0.0
	return mini(TURBINE_MAX, floori(run.gold / float(TURBINE_STEP))) * PPM

## (0.84) What the rule items change at the start (new_run, and the debug menu after it): the Pile survoltée's speed,
## a single « heart » for the Bourse de vie and the Compteur (their own measure is the life).
static func rules_setup(run: Run) -> void:
	if run.lvl("battery") > 0 and not run.battery_on:
		run.battery_on = true
		run.base *= BATTERY_SPEED
	if run.lvl("purse") > 0 or run.lvl("speedo") > 0:
		run.hearts = 1
		run.max_hearts = 1
	run.speedo_v = run.base                          # (the dial before the first step: his starting speed)

## What the road may ask of him: 2 with the Vol, 1 with Double saut, 0 on foot (in coop: road_tier).
static func tier_of(run: Run) -> int:
	if run.road_tier >= 0:
		return run.road_tier
	return 2 if run.lvl("flight") > 0 else (1 if run.lvl("doubleJump") > 0 else 0)

# ---------- coop: the bubble ----------
# Whoever loses his last heart floats in a bubble just above the other, a little behind; the other jumps
# into it and he is back (BUBBLE_BACK seconds safe, one heart). Each phone moves the partner's bubble after
# its own hero, and its own bubble after the partner: the two pictures agree closely enough.
const BUBBLE_UP := 150.0                 # the bubble's middle above the floor under the one it follows
const BUBBLE_BEHIND := 20.0
const BUBBLE_R := 50.0                 # (big enough to hold him: his leaves too)
const BUBBLE_BACK := 1.0

static func _bubble_target(run: Run, x: float, t: float) -> Vector2:
	return Vector2(x - BUBBLE_BEHIND, floor_at(run, x) - BUBBLE_UP + sin(t * 2.4) * 10)

static func to_bubble(run: Run) -> void:
	var p = run.p
	run.bubble = true
	run.bubble_pos = Vector2(run.cam + run.sx, p.y - 40)
	p.rotor = false
	p.flew = false
	p.diving = false
	p.ball = null
	p.inv = 0
	run.shake = 0.6
	run.flash = 0.6
	burst(run, run.cam + run.sx, p.y - 40, Color("#c9f3ff"), 18, 300)
	run.events.append("bubble")

## Floating: the bubble eases after the partner. With nobody left to save him, the run is over.
static func _float(run: Run, d: float, move: float) -> void:
	var p = run.p
	var px = run.cam + run.sx
	var mx = px                                      # after the partner where he is drawn (smoothed)
	if run.mate_view != null and not run.mate_view.is_empty():
		mx = float(run.mate_view.get("x", px))
	elif run.mate != null:
		mx = float(run.mate.get("x", px))
	var target = _bubble_target(run, mx, run.t)
	run.bubble_pos.x += move                         # carried along at the run's pace, then eased into place
	run.bubble_pos += (target - run.bubble_pos) * minf(1, d * 2.5)
	p.y = run.bubble_pos.y + 40
	p.vy = 0
	p.ground = false
	p.flying = false
	if run.mate == null or run.mate.get("b", false):
		die(run)                                     # both in bubbles, or the partner gone: the run ends

## The partner's bubble follows this hero; touching it brings him back (his phone is told: "rescue").
static func _rescue_check(run: Run, px: float, box: Box, d: float, move: float) -> void:
	run.mate_bubble.x += move                        # carried along at the run's pace, then eased into place
	run.mate_bubble += (_bubble_target(run, px, run.t) - run.mate_bubble) * minf(1, d * 2.5)
	if run.p.ground:
		return                                       # he has to jump into it
	var c = run.mate_bubble
	var nx = clampf(c.x, box.l, box.r)
	var ny = clampf(c.y, box.t, box.b)
	if Vector2(nx, ny).distance_to(c) > BUBBLE_R:
		return
	run.mate["b"] = false
	burst(run, c.x, c.y, Color("#c9f3ff"), 20, 320)
	run.events.append("rescue")

## Brought back by the partner: on his feet where he is, a moment safe, one heart.
static func back(run: Run) -> void:
	if not run.bubble or run.dead:
		return
	var p = run.p
	var px = run.cam + run.sx
	run.bubble = false
	run.hearts = maxi(run.hearts, 1)
	p.y = floor_at(run, px)
	p.vy = 0
	p.ground = true
	p.plat = null
	p.jumps = 0
	p.inv = BUBBLE_BACK
	burst(run, px, p.y - 40, Color("#c9f3ff"), 20, 320)
	run.events.append("back")

## The blow that ends the run, the moment it lands (before Dernier élan's bounces, while he sinks into a
## hole): main.gd takes the photo of the fall then.
static func _fatal(run: Run) -> void:
	if not run.fatal:
		run.fatal = true
		run.events.append("fatal")

## Histoire: whether the guards are at his heels (out of the doorway, not turned back yet, no boss).
static func guards_after(run: Run) -> bool:
	if run.coop or run.mode != "story" or run.blast_t < 0 or run.guards_off >= 0 or run.boss != null or run.dead or run.sky:
		return false
	for g in run.guards:
		if g.on and not g.get("gone", false) and not g.get("glide", false):
			return true
	return false

## (0.82) The heights: pygmies on their gliders trailing him (not fleeing the eagle, not gone).
static func gliders_after(run: Run) -> bool:
	if not run.sky or run.coop:
		return false
	if run.eagle != null:                            # (0.82) the eagle there: while they flee (the camera stays put,
		return run.guards.any(func(g): return g.get("glide", false) and not g.get("gone", false) and g.has("flee"))   # their flight seen)
	return run.guards.any(func(g): return g.get("glide", false) and not g.get("gone", false) and not g.has("flee"))

## Histoire: the guards after him. Out of the doorway one after the other, at his pace (hv: how fast he goes,
## world) while the camera has not caught him up, then in fast to their place behind him; turned back, they
## run off to the left. Caught: _capture moves them.
static func _guards(run: Run, d: float, hv: float) -> void:
	if run.caught != null:
		return
	if run.mode != "story" or run.blast_t < 0:       # (0.47: after an escape, they run off, whatever the mode)
		for g in run.guards:
			g.v = move_toward(g.v, -GUARD_FLEE, 1600 * d)
			g.x += g.v * d
		return
	if run.guards.is_empty():
		for i in 2:
			run.guards.append({"x": DOOR_X, "v": 0.0, "on": false})
	var px = run.cam + run.sx
	var since = run.t - run.blast_t
	if run.escort > 0 and run.saying == "" and run.say_queue.is_empty() and not talk_hold(run):
		run.escort -= d                              # (0.54) the gliders' time counts once they are done shouting
	for i in run.guards.size():
		var g = run.guards[i]
		if g.get("gone", false):
			continue
		if g.get("glide", false):                    # (0.54) on their leaf gliders, behind him in the air
			if not run.glide_go and (talk_hold(run) or run.saying != "" or not run.say_queue.is_empty()):
				continue                             # (on the cliff's edge until a line calls for the gliders)
			if g.has("flee"):                        # (0.82) the eagle came: up out of the sky, or down into the mist
				g.ft = float(g.ft) + d
				var acc = -FLEE_UP if g.flee < 0 else FLEE_DOWN
				g.vy = float(g.vy) + acc * d
				var seen = GLIDE_SEEN + GLIDE_SEEN_STEP * (1 - i)   # (their place on the screen kept, drifting back a
				g.fx = float(g.fx) - FLEE_DRIFT * d                 # little: seen going up or down, not swept off by
				if g.fx < seen:                                      # the camera)
					g.fx = float(g.fx) + (seen - g.fx) * minf(1.0, d * 3.0)
				g.v = hv
				g.x = run.cam + g.fx
				g.y += g.vy * d
				g.rot = clampf(float(g.ft) * 1.6, 0.0, 0.9) * (-1.0 if g.flee < 0 else 1.0)
				if g.y < CEIL - 260 or g.y > GROUND + 300:
					g.gone = true
				continue
			if run.eagle != null and run.sky and g.y != 0.0:   # (0.82) it is there: panic
				g.flee = -1 if i == 0 else 1
				g.ft = 0.0
				g.fx = g.x - run.cam
				g.vy = -260.0 if i == 0 else 120.0
				g.rot = 0.0
				run.events.append("flee")
				continue
			var trail = run.escort <= 0 and run.sky and run.eagle == null and not run.dead   # (0.73) then all along the
			if run.escort > 0 or trail:                                                       # heights, behind him on
				var back_x = GLIDE_BACK + GLIDE_BACK_STEP * i                                 # screen, until the eagle
				var want_x = px - back_x
				if trail:                            # (the second further left, half out of the screen)
					want_x = run.cam + maxf(GLIDE_SEEN + GLIDE_SEEN_STEP * (1 - i), run.sx - back_x)
				var mid = run.p.y - HERO_H / 2
				var dy = -GLIDE_DY if i == 0 else GLIDE_DY
				var want_y = clampf(mid + dy, CEIL + 60, GROUND - 60)
				if absf(want_y - mid) < GLIDE_DY * 0.8:     # (against the ceiling or the mist: his other side)
					want_y = clampf(mid - dy, CEIL + 60, GROUND - 60)
				want_y += 16 * sin(run.t * 2.2 + i * 1.9)
				g.v = hv + clampf((want_x - g.x) * 1.6, -300.0, 700.0)
				g.x += g.v * d
				g.y += (want_y - g.y) * minf(1.0, d * 3.0)
				if absf(g.x - px) < 210 and absf(g.y - mid) < 150:   # (0.82) he bounced up to them: out of his way
					var away = signf(g.y - mid) if g.y != mid else (-1.0 if i == 0 else 1.0)
					g.y = clampf(move_toward(g.y, mid + away * 150, 1400 * d), CEIL + 40, GROUND - 30)
			else:                                    # tired, or the eagle there: slower and lower, out of sight, gone
				g.v = move_toward(g.v, hv * 0.45, 500 * d)
				g.x += g.v * d
				g.y += 70 * d
				if g.x < run.cam - 220:
					g.gone = true
			continue
		if not g.on:
			if since < GUARD_OUT + GUARD_NEXT * i:
				continue
			g.on = true
			g.x = DOOR_X
			g.v = hv
		if run.guards_off >= 0:                      # turned back: off to the left, faster and faster
			g.v = move_toward(g.v, -GUARD_FLEE, 1600 * d)
			g.x += g.v * d
			continue
		var want = px - GUARD_GAP - GUARD_STEP * i
		if run.out < 2:
			g.v = hv
		else:
			g.v = hv + clampf((want - g.x) * GUARD_CLOSE, -0.5 * hv, GUARD_RUSH)
		g.x = minf(g.x + g.v * d, want + 8)

## Caught (Histoire, alone): they leap on him, a cloud of dust and blows, then he goes off tied to a spit,
## carried back to the temple. True once it is over (the end).
static func _capture(run: Run, d: float, px: float, fl: float) -> bool:
	var c = run.caught
	var t0: float = c.t
	c.t += d
	var k = clampf(c.t / (CATCH_LEAP + 0.6), 0, 1)  # the camera steps back a little (the distance waits)
	var sx2 = lerpf(c.sx0, c.sx0 + CATCH_SHIFT * run.view_w, k * k * (3 - 2 * k))
	run.cam -= sx2 - run.sx
	run.held -= sx2 - run.sx
	run.sx = sx2
	run.dist = (run.cam - run.held) / PPM
	if c.t < 0:                                      # from far behind: they run in (0.47)
		if floori(c.t / 0.28) > floori(t0 / 0.28):
			run.events.append("wriggle")
		return false
	if c.t < CATCH_LEAP:                             # his legs still kicking; they come
		if floori(c.t / 0.28) > floori(t0 / 0.28):
			run.events.append("wriggle")
		return false
	if t0 < CATCH_LEAP:                              # on him: the cloud bursts
		run.shake = maxf(run.shake, 0.7)
		run.events.append("pounce")
		for i in 22:
			part(run, px + rnd(-30, 30), fl - rnd(0, 50), rnd(-420, 420), rnd(-420, -60), rnd(0.4, 0.8), colour_of(["#e8dcc0", "#c9b89a", "#a8926e"]), rnd(6, 12), 900)
	if c.t < CATCH_FIGHT:                            # the fight: blows, dust, things flying out
		if floori(c.t / 0.17) > floori(t0 / 0.17) and (not run.fast or randf() < 0.3):   # (hurried: not every blow heard)
			run.events.append("scuffle" if randf() < 0.6 else "bonk")
			run.shake = maxf(run.shake, 0.25)
		if randf() < 0.5:
			part(run, px + rnd(-50, 50), fl - rnd(0, 60), rnd(-260, 260), rnd(-300, -40), rnd(0.3, 0.6), colour_of(["#e8dcc0", "#c9b89a", "#a8926e"]), rnd(4, 9), 700)
		return false
	if t0 < CATCH_FIGHT:                             # the dust settles: tied to a spit, off he goes
		c.x = px
		run.events.append("skewer")
		for i in 16:
			part(run, px + rnd(-60, 60), fl - rnd(0, 40), rnd(-200, 200), rnd(-200, -40), rnd(0.4, 0.7), colour_of(["#e8dcc0", "#c9b89a"]), rnd(6, 11), 500)
		c.phase = "offer" if run.knives + run.free_knives > 0 or story_revive_ok(run) else "gone"   # a Couteau suisse (or 0.59: Histoire's one chance a level): offered (main.gd)
		c.timer = ESC_OFFER
		if c.phase == "offer" and run.reprieved and run.lvl("swiss") > 0 and run.free_knives > 0 and escape_start(run):
			run.events.append("cut")                 # (0.84) Couteau suisse + Sursis: the escape goes by itself
			_release(run)
			return true
	if t0 < CATCH_FIGHT + 0.6 and c.t >= CATCH_FIGHT + 0.6:
		run.events.append("snap")                    # (the photo: him on the spit)
	match c.phase:
		"offer":                                     # the knife offered: slowly on, staying in sight
			c.timer -= d
			c.x = maxf(c.x - CATCH_SLOW * d, run.cam + run.view_w * 0.3)
			if c.timer <= 0:
				c.phase = "gone"
		"escape":
			c.x = maxf(c.x - CATCH_SLOW * d, run.cam + run.view_w * 0.3)
			_escape_step(run, d)
		_:                                           # carried off to the temple: the end
			c.gone_t += d
			c.x -= CATCH_WALK * d
			if c.x < run.cam - 160 or c.gone_t > CATCH_END - CATCH_FIGHT:
				die(run)
				return true
	return false

## (0.59) Histoire, level 3 (the dungeon): slimes hop after him, SLIME_N of them, their gaps behind him. Into
## the dungeon they come from the left edge; out of it (or a boss) they fall behind and go.
const SLIME_N := 3
const SLIME_GAP := 110.0
const SLIME_STEP := 70.0
const SLIME_HOP := 0.55              # seconds for the first one to hop on him, once he is knocked out
const SLIME_GONE := 1.6              # ... swallowed for good: this long, then the end

static func _slimes(run: Run, d: float, hv: float) -> void:
	if run.caught != null:
		return
	var px = run.cam + run.sx
	var on = run.mode == "story" and not run.coop and run.boss == null and not run.dead and run.leap == null and story_level(run) == 3
	if on and run.slimes.is_empty():
		for i in SLIME_N:
			run.slimes.append({"x": run.cam - 80.0 - i * 90.0, "ph": i * 1.7})
	for i in run.slimes.size():
		var sl: Dictionary = run.slimes[i]
		sl.ph += d * 7.0
		if on:
			var want = px - SLIME_GAP - SLIME_STEP * i
			sl.x += (hv + clampf((want - sl.x) * 1.5, -0.4 * hv, 520.0)) * d
		else:
			sl.x += hv * 0.5 * d                     # (left behind)
	if not on:
		run.slimes = run.slimes.filter(func(sl): return sl.x > run.cam - UNLOAD)

## (0.59) The slime got him: it hops on him and swallows him; his one chance on this level offered (main.gd:
## the same escape as from the pygmies, « Extirpe-toi ! »), else swallowed for good. True once it is over.
static func _slime_capture(run: Run, d: float, px: float) -> bool:
	var c = run.caught
	var t0: float = c.t
	c.t += d
	match c.phase:
		"hop":
			if c.t >= SLIME_HOP:
				run.events.append("slurp")
				run.shake = maxf(run.shake, 0.5)
				c.phase = "offer" if story_revive_ok(run) else "gone"
				c.timer = ESC_OFFER
				if c.t - d < SLIME_HOP + 0.5:
					run.events.append("snap")        # (the photo: him in the slime)
		"offer":
			c.timer -= d
			if c.timer <= 0:
				c.phase = "gone"
		"escape":
			_escape_step(run, d)
		_:
			c.gone_t += d
			if c.gone_t > SLIME_GONE:
				die(run)
				return true
	return false

## (0.59) Histoire's levels: 1 the forest, 2 the heights, 3 the dungeon, 4 the city (where he is now).
static func story_level(run: Run) -> int:
	return {0: 1, SKY: 2, 3: 3, 2: 4}.get(biome_at(run, run.cam + run.sx), 1)

## (0.59) Histoire: his one way back on this level is still there (level 1: out of the pygmies' hands; level 3:
## out of a slime). Level 2 has none.
static func story_revive_ok(run: Run) -> bool:
	if run.mode != "story" or run.coop:
		return false
	var lv = story_level(run)
	return lv in [1, 3] and not run.revives.has(lv)

## (0.89) Knocked out, planted, nothing left to play for: no chance offered now or to come (no Couteau suisse, no
## Histoire's one chance), the rope held, or planted where no one comes. Alone, not in a race; not the long fall
## of the heights (Histoire's staging). Then a press hurries the end (skip_end).
static func end_skippable(run: Run) -> bool:
	if END_FAST <= 1.0 or run.coop or run.race or run.dead or run.fast or run.skyfall != null:
		return false
	if run.leap == null or not run.leap.planted:
		return false
	var c = run.caught
	if c == null:
		return true
	if c.phase == "gone":
		return true
	var chance = run.knives + run.free_knives > 0 or story_revive_ok(run)
	return not chance and c.phase in ["fight", "hop"]

## (0.89) The end hurried: the capture (or the slime, or the planting) plays on END_FAST times as fast, all of
## it (the photo of him on the spit included), to the count.
static func skip_end(run: Run) -> bool:
	if not end_skippable(run):
		return false
	run.fast = true
	run.events.append("hurry")
	return true

## Alone, any mode, no boss: whether the pygmies come for him when he falls (0.47: wherever he is).
static func capture_ok(run: Run) -> bool:
	return not run.coop and not run.dead and run.boss == null and run.exploded

## (0.85, his rule of 06/12) Where the pygmies never come for him: the heights (pillars and mist) and a floor of
## lava (the Sol de lave, or the lava floor shown by the debug's « Sol »). There he stays planted, then the end.
static func capture_here(run: Run, x: float) -> bool:
	if biome_at(run, x) == SKY or run.sky:
		return false
	return not lava_floor(run)

## (0.85) The floor is lava for this run (its rule, or drawn so).
static func lava_floor(run: Run) -> bool:
	return run.lvl("lavaFloor") > 0 or Art.shown_floor() == "lave"

## The Couteau suisse used (main.gd took it from the stock): the escape begins. False if not offered now.
static func escape_start(run: Run) -> bool:
	var c = run.caught
	if c == null or c.phase != "offer":
		return false
	if story_revive_ok(run):                     # (0.59) Histoire: the level's one chance, no knife needed
		run.revives[story_level(run)] = true
	elif run.free_knives > 0:                    # (0.54) the one equipped first, then the stock
		run.free_knives -= 1
	else:
		run.knives = maxi(0, run.knives - 1)
	var n = run.escapes
	var harder = 1.0 + ESC_HARDER * n
	var zw = clampf(ESC_ZONE + ESC_LANTERN * run.lanterns, 0.05, ESC_ZONE_MAX) * pow(0.85, n)
	if run.lvl("swiss") >= 2:                    # (0.54) the Couteau suisse, level 2: easier
		zw = minf(zw * SWISS_ZONE, 0.6)
		harder *= SWISS_SLOW
	c.phase = "escape"
	c.esc = {"time": ESC_TIME, "full": ESC_TIME, "rope": ESC_ROPE + n, "ropes": ESC_ROPE + n, "cur": 0.0, "cv": ESC_CURSOR * harder,
		"zone": 0.5, "zv": ESC_DRIFT * harder * (1.0 if rnd(0, 1) < 0.5 else -1.0), "w": zw}
	run.events.append("knife")
	return true

## The escape going on: the cursor and the zone to and fro, the time running out.
static func _escape_step(run: Run, d: float) -> void:
	var e: Dictionary = run.caught.esc
	e.time -= d
	e.cur += e.cv * d
	if e.cur > 1.0 or e.cur < 0.0:
		e.cur = clampf(e.cur, 0.0, 1.0)
		e.cv = -e.cv
	var half = e.w / 2
	e.zone += e.zv * d
	if e.zone > 1.0 - half or e.zone < half:
		e.zone = clampf(e.zone, half, 1.0 - half)
		e.zv = -e.zv
	if e.time <= 0:
		run.caught.phase = "gone"                    # the rope held: carried off
		run.events.append("held")

## A touch during the escape: the cursor in the zone cuts a rope (the last one: free), out of it costs time.
static func escape_tap(run: Run) -> void:
	var c = run.caught
	if c == null or c.phase != "escape":
		return
	var e: Dictionary = c.esc
	if absf(e.cur - e.zone) <= e.w / 2:
		e.rope -= 1
		run.events.append("cut")
		if e.rope <= 0:
			_release(run)
	else:
		e.time -= ESC_MISS
		run.events.append("miss")

## Free: he drops from the spit where it is, the pygmies dazed run off, the road ahead is cleared and the
## camera catches him up; one heart, a moment untouchable.
static func _release(run: Run) -> void:
	var c = run.caught
	var x: float = c.x
	run.escapes += 1
	if c.get("by", "") == "slime":                   # (0.59) out of the slime: it is thrown back, dazed
		run.events.append("pop")
		for sl in run.slimes:
			sl.x -= 500.0
	run.caught = null
	run.leap = null
	run.fatal = false
	run.hearts = maxi(1, run.hearts)
	var p = run.p
	p.roll = 0
	p.vy = -520
	p.ground = false
	p.plat = null
	p.jumps = 1
	p.y = floor_at(run, x) - 30
	p.inv = 2.5
	run.sx = x - run.cam
	run.out = 1                                      # the camera catches him up (as out of the temple)
	run.catch_from = run.sx
	run.catch_t = 0
	for o in run.obs:
		if o.x < run.cam + run.view_w + 700:
			o.gone = true
	run.fm = null
	run.guards = [{"x": x - 40, "v": -GUARD_FLEE * 0.4, "on": true}, {"x": x + 40, "v": -GUARD_FLEE * 0.3, "on": true}]
	if run.guards_off < 0:
		run.guards_off = run.t
	for i in 18:
		part(run, x + rnd(-40, 40), p.y - rnd(0, 40), rnd(-260, 260), rnd(-320, -60), rnd(0.4, 0.8), colour_of(["#e0c98e", "#8a5a2b", "#fff3a8"]), rnd(4, 9), 700)
	run.events.append("free")

## Coins picked up: with the Idole dorée, IDOL_MUL[level] more (its fractions kept until they make a coin).
static func add_gold(run: Run, v: int) -> void:
	var extra = 0
	if run.idol > 0:
		run.idol_acc += v * run.idol
		extra = floori(run.idol_acc)
		run.idol_acc -= extra
	run.gold += v + extra

## (19/12) The sections behind him, judged once: no blow from its first column to its last is a « Sans faute ! »
## (an « EXPLOIT ! » for the hardest ones): gold, and a leaf more round him. Only run on foot, start to end.
static func _judge_sections(run: Run) -> void:
	var px = run.cam + run.sx
	for q in run.secs:
		if q.get("done", false) or px < float(q["x0"]):
			continue
		if run.mount != null or run.boss != null or run.sky or run.leap != null:
			q["spoilt"] = true
		if px <= float(q["x1"]) + 30:
			return
		q["done"] = true
		if not q.get("spoilt", false):
			_clean(run, int(q["level"]))

static func _clean(run: Run, level: int) -> void:
	run.cleans += 1
	var had = run.leaves >= LEAF_FULL
	add_gold(run, LEAF_GOLD * level * (2 if had else 1))
	run.leaves = mini(LEAF_FULL, run.leaves + 1)
	if not had:
		run.leaf_t = run.t
	if run.leaves >= LEAF_FULL and not had:
		pop(run, "BOUCLIER DE FEUILLES !", Color("#c9f27a"), 16)
		run.events.append("leafshield")
	else:
		pop(run, "EXPLOIT !" if level >= 3 else "SANS FAUTE !", Color("#ffd35c") if level >= 3 else Color("#c9f27a"), 16)
		run.events.append("clean")

static func _spoil_section(run: Run) -> void:
	var px = run.cam + run.sx
	for q in run.secs:
		if px >= float(q["x0"]) and px <= float(q["x1"]) + 30:
			q["spoilt"] = true

static func _scatter_leaves(run: Run) -> void:
	if run.leaves == 0:
		return
	run.leaf_lost = run.leaves
	run.leaf_off = run.t
	run.leaves = 0

## (12/12) A word rising over him a moment (« Frôlé ! »...): `col` its colour, `size` the typeface's (8 or 16).
static func pop(run: Run, text: String, col: Color, size: int = 8) -> void:
	for q in run.pops:                               # the older ones step up out of its way
		q["dy"] = float(q["dy"]) - (12.0 if size <= 8 else 20.0)
	run.pops.append({"text": text, "col": col, "t": 0.0, "life": POP_LIFE, "dy": 0.0, "size": size})
	if run.pops.size() > 4:
		run.pops.pop_front()

static func _age_pops(run: Run, d: float) -> void:
	for q in run.pops:
		q["t"] = float(q["t"]) + d
	run.pops = run.pops.filter(func(q): return q["t"] < q["life"])

## (12/12) « Frôlé ! »: how near he goes by a danger (its box and his, as the blows test them). While it is
## about level with him (and he is in the air, or was a moment ago) its nearest gap is kept; once it is behind him, untouched, a gap of GRAZE_MAX or less
## is a near miss. Only what hurts counts (never a crate, a ghost, nor what he broke or went through).
static func _graze_track(run: Run, o: Obs, box: Box) -> void:
	var l = o.x + 6
	var r = o.x + o.w - 6
	if o.plant and o.snap_t < 0 and o.x + o.w / 2 <= run.cam + run.sx + 10:   # right over it, or bitten: it snaps shut
		o.snap_t = run.t
		if run.p.y > o.y - FLOOR_H:
			run.events.append("snap")
	if r < box.l:                                    # gone by
		o.near_done = true
		if not o.touch and o.near <= GRAZE_MAX:
			graze(run, o)
		return
	var gx = maxf(0.0, maxf(l - box.r, box.l - r))
	if gx > GRAZE_MAX * 3:
		return
	if GRAZE_MOVE > 0 and run.t - run.air_t > GRAZE_MOVE:
		return                                       # (19/12) he only ran on under it: he risked nothing
	var gy = maxf(0.0, maxf(o.y + 6 - box.b, box.t - (o.y + o.h - 6)))
	o.near = minf(o.near, sqrt(gx * gx + gy * gy))

const GRAZE_COLS := ["#fff3a8", "#ffd35c", "#ffa24a", "#ff6f6f"]   # a series' words, warmer step by step

static func graze(run: Run, o: Obs) -> void:
	var n_ = run.graze_n + 1 if run.t - run.graze_t <= GRAZE_CHAIN else 1
	run.graze_n = n_
	run.graze_t = run.t
	run.grazes += 1
	add_gold(run, mini(GRAZE_GOLD + n_ - 1, GRAZE_GOLD_MAX))
	pop(run, "FRÔLÉ !" if n_ == 1 else "FRÔLÉ ×%d" % n_, Color(GRAZE_COLS[mini(n_, GRAZE_COLS.size()) - 1]), 16)
	var cx = clampf(run.cam + run.sx, o.x, o.x + o.w)   # a few sparks where it went by him
	var cy = clampf(run.p.y - HERO_H / 2, o.y, o.y + o.h)
	burst(run, cx, cy, Color(GRAZE_COLS[mini(n_, GRAZE_COLS.size()) - 1]), 6 + 2 * mini(n_, 4), 220)
	run.events.append("graze")

## (0.73) Out of the Sphère's mode at once (a mount's back, the heights).
static func _unroll(run: Run) -> void:
	if run.ball_on:
		run.ball_on = false
		run.events.append("unroll")

## 0.55, the Corne de brousse equipped (Run illimitée, alone): out of the temple on the rhino's back, for
## HORN_M[level] metres (then it goes, as when its time is up).
static func call_mount(run: Run) -> void:
	var mt = Mount.new()
	mt.kind = "rhino"
	mt.until = run.dist + HORN_M[mini(run.lvl("horn"), HORN_M.size() - 1)]
	run.mount = mt
	_unroll(run)
	run.p.inv = maxf(run.p.inv, 0.5)
	burst(run, run.cam + run.sx, run.p.y - 60, Color("#ffd35c"), 16, 260)
	run.events.append("horn")

## (0.59) Histoire, level 2: knocked out in the heights there is no way back. He drops off the bottom of the
## screen; then, seen from the forest's floor far below, he comes down from very high, head first, sinks into
## the ground all of him, and a tomb comes out of it at once. Then the end.
# (0.73) Histoire, level 2: knocked out in the heights there is no way back, and the fall is seen all the way
# down (the user's « admirer la chute pendant 3 s »). A blow throws him up (SKYFALL_DROP), then the forest's floor
# is there at once, but SKYFALL_PX art pixels lower: render.gd draws what lies between (the pinnacles' trunks under
# the clouds, the canopy: fall-pinnacles, fall-canopy) and the picture comes down to the forest in SKYFALL_TIME,
# him in the middle of it, tumbling. Then the last of his fall, head first into the floor, and his fall staged as
# any other (the urns' « Chute »: a tomb, a flower, a cloud).
const SKYFALL_DROP := 0.35           # seconds of the blow (thrown up, before the long way down)
const SKYFALL_TIME := 3.0            # the way down
static var SKYFALL_PX := 1088.0      # how far down the forest is (art pixels; render.gd: its pictures' heights)
const SKYFALL_V := 1500.0            # the last of his fall, onto the floor (units/s)
const SKYFALL_HOLD := 2.4            # head first in the ground, before the end
const SKYFALL_MID := 165.0           # where he is on the screen on the way down (art pixels from the top)

static func _skyfall_start(run: Run) -> void:
	var p = run.p
	var lp = Leap.new()
	lp.v = 0.0
	lp.still = true
	run.leap = lp
	run.skyfall = {"t": 0.0, "ph": "drop", "at": 0.0, "dy": 0.0, "y0": p.y}
	p.vy = -420.0
	p.ground = false
	p.plat = null
	p.rotor = false
	p.flew = false
	p.flying = false
	burst(run, run.cam + run.sx, p.y - 40, Color("#ff4d6d"), 14, 320)
	run.events.append_array(["hurt", "fling"])

static func _skyfall(run: Run, d: float, px: float) -> void:
	var s: Dictionary = run.skyfall
	var p = run.p
	s.t += d
	match s.ph:
		"drop":                                      # the blow: thrown up, tumbling
			p.vy += 1800 * d
			p.y += p.vy * d
			p.roll += d * 5
			if s.t > SKYFALL_DROP:
				_skyfall_cut(run, px)
		"down":                                      # the long way down, the picture with him
			var k = clampf((s.t - s.at) / SKYFALL_TIME, 0, 1)
			var e = k * k * (3 - 2 * k)
			s.dy = SKYFALL_PX * (1 - e)
			var screen_y = lerpf(float(s.y1), SKYFALL_MID, minf(1, k * 4))   # (from where he was to the middle)
			p.y = (screen_y - s.dy) * PIXEL
			p.roll += d * (2.2 + 1.5 * k)              # (0.74) limp: a slow tumble
			if randf() < 0.5:                        # the wind of his fall
				part(run, px + rnd(-40, 40), p.y - rnd(0, 80), rnd(-30, 30), -rnd(500, 900), rnd(0.2, 0.4), Color(1, 1, 1, 0.6), rnd(3, 6), 0)
			if k >= 1:
				s.ph = "fall"
				s.dy = 0.0
				run.events.append("whoosh")
		"fall":                                      # the last of it, head first
			p.y += SKYFALL_V * d
			p.roll = PI
			var fl = floor_at(run, px)
			if p.y >= fl:
				p.y = fl
				s.ph = "planted"
				s.at = s.t
				run.leap.planted = true
				run.leap.pt = 0.0
				run.shake = 1.0
				run.events.append("plant")
				for i in 26:                         # a spray of earth
					part(run, px + rnd(-24, 24), fl - 2, rnd(-300, 300), rnd(-520, -140), rnd(0.5, 0.9), colour_of(["#8a6a42", "#6a4f30", "#b08a58", "#f4f0e0"]), rnd(6, 13), 1400)
		"planted":                                   # his legs kicking, his fall staged; then the end
			run.leap.pt += d
			if s.t - s.at > 0.8 and not s.get("shot", false):
				s.shot = true
				run.events.append("tomb")            # (main.gd: the photo, now)
			if s.t - s.at > SKYFALL_HOLD and not run.dead:
				die(run)

## The cut, right after the blow: the forest's floor (the heights' road and mist gone), SKYFALL_PX lower.
static func _skyfall_cut(run: Run, px: float) -> void:
	var s: Dictionary = run.skyfall
	s.ph = "down"
	s.at = s.t
	s.y1 = clampf(run.p.y / PIXEL, 30.0, 300.0)       # (where he is on the screen now: from there to the middle)
	s.dy = SKYFALL_PX
	run.biome = 0
	run.prev_biome = 0
	run.biome_x = -INF
	run.next_biome_at = INF
	run.strip_biome = -1
	run.sky = false
	run.cliff_x = -INF
	run.terrain = [Vector2(px - 6000, GROUND), Vector2(px + 9000, GROUND)]
	run.pits = []
	run.obs = []
	run.coins = []
	run.zones = []
	run.plats = []
	run.hills = []
	run.signs = []
	run.guards = []
	run.p.y = (float(s.y1) - SKYFALL_PX) * PIXEL
	run.p.roll = PI
	run.events.append("whoosh")

static func die(run: Run) -> void:
	_fatal(run)
	run.dead = true
	if run.leap != null and run.leap.planted:
		return                                       # (stuck head first: he stays there, quietly)
	run.shake = 1
	burst(run, run.cam + run.sx, run.p.y - 40, Color("#5cf2e0"), 26, 420)
	run.events.append("hit")

## A press on the floor: a jump. (0.87) Rolled up under level 3's vault: in the Brèches the ball only hops
## (BREACH_HOP: never over the spikes); in the Voûte it goes up to the vault's rail.
static func _ground_press(run: Run, px: float, mounted: bool, M: Dictionary, spring: float) -> void:
	var vlt = vault_over(run, px) if run.ball_on and not mounted else null
	if vlt != null and vlt.vault == 2:
		_flip(run, true)
	else:
		jump(run, (M["jump"] if mounted else -JUMP_V) * spring * (BREACH_HOP if vlt != null else 1.0))

## (0.87) The Voûte: the ball sent up against the vault (`up`) or back down to the floor, VAULT_PUSH at once.
static func _flip(run: Run, up: bool) -> void:
	var p = run.p
	run.flip = up
	p.ground = false
	p.plat = null
	p.jumps = 2
	p.buf = 0.0
	p.vy = -VAULT_PUSH if up else VAULT_PUSH
	burst(run, run.cam + run.sx, p.y - (0.0 if up else BALL_TALL), Color("#7fd8ff"), 8, 160)
	run.events.append("flip")

## (0.87) Level 3's vault over him or just ahead (the Vol stops before it: no room for the rotor under it).
static func _vault_near(run: Run, px: float) -> bool:
	return vault_over(run, px) != null or vault_over(run, px + 300.0) != null

static func jump(run: Run, v: float) -> void:
	var p = run.p
	if run.lvl("battery") > 0 and run.mount == null:   # (0.84) Pile survoltée: a quicker, shorter jump
		v *= BATTERY_JUMP
	p.vy = v
	p.sprung = false
	p.ground = false
	p.plat = null
	p.jumps += 1
	p.buf = 0
	p.coyote = 0.0
	run.events.append("jump")

# ---------- follower monsters ----------

# A new line-up of mosquitoes. How many lanes they take grows with the distance run; a lane the hero
# can reach with what he owns is always left free.
static func wave(run: Run) -> void:
	var f: Swarm = run.fm
	var N = fm_lanes(run)
	var tr = tier_of(run)
	var reach = N if tr == 2 else (3 if tr == 1 else 2)
	var level = clampi(floori(run.dist / 450 + wrnd(-0.6, 0.6)), 0, 3)
	var safe = W.randi() % reach
	f.wide = fm_wide(run)                            # (0.80)
	f.act = []
	f.act.resize(N)
	f.act.fill(false)
	if f.wall and not f.walled:                      # (0.59) a wall of will-o'-the-wisps: every lane, and a pipe
		f.walled = true                              # under it, laid where he will be as it charges
		f.act.fill(true)
		f.level = 3
		var sp = maxf(run.speed, 300.0)
		var gx = run.cam + run.sx + sp * 1.0
		var z = tight(run, "gallery", gx, sp * 2.8, GROUND + GALLERY - 22)
		z.open = true
		z.wall = true
		f.phase = "aim"
		f.t = 0
		f.sx = run.view_w + 90
		f.hit = false
		return
	if _vault_near(run, run.cam + run.sx) or _vault_near(run, run.cam + run.view_w):   # (0.87) level 3's corridor: one
		f.act.resize(FM_LANES)                       # wisp on the floor's line or its jump's (the other stays free)
		f.act[W.randi() % 2] = true
		f.level = 1
		f.phase = "aim"
		f.t = 0
		f.sx = run.view_w + 90
		f.hit = false
		f.ghost = run.lvl("drunk") > 0 and randf() < DRUNK[run.lvl("drunk")]
		run.events.append("fm")
		return
	if split_at(run, run.cam + run.sx):              # (0.69) the dungeon in two: one wisp in each part, on its floor's
		f.act.resize(FM_LANES)
		f.act[W.randi() % 2] = true                  # line or its jump's (the other line stays free)
		f.act[3 + W.randi() % 2] = true
		f.level = 1
		f.phase = "aim"
		f.t = 0
		f.sx = run.view_w + 90
		f.hit = false
		f.ghost = run.lvl("drunk") > 0 and randf() < DRUNK[run.lvl("drunk")]
		run.events.append("fm")
		return
	if level < 2:                                    # one or two lanes, among those he is likely to be in
		var low: Array = [0, 1, 2].filter(func(k): return k != safe)
		wshuffle(low)
		for k in low.slice(0, level + 1):
			f.act[k] = true
	else:
		var twin = -1
		if level != 3:
			twin = safe + 1 if (safe + 1 < N and (safe == 0 or W.randf() < 0.5)) else safe - 1
		for k in N:
			f.act[k] = k != safe and k != twin
	if not run.coop and f.wide:                      # (0.74) up high with the Vol: the top is no hiding place, his lane
		var his = fm_lane_of(run, N)                 # is struck too (randi, not W: the road stays the seed's)
		if his >= N - 1:
			f.act[his] = true
			if not f.act.has(false):
				var away = range(N).filter(func(k): return absi(k - his) >= 2)
				f.act[away[randi() % away.size()]] = false
	f.level = level
	f.phase = "aim"
	f.t = 0
	f.sx = run.view_w + 90
	f.hit = false
	f.ghost = run.lvl("drunk") > 0 and randf() < DRUNK[run.lvl("drunk")]
	run.events.append("fm")

## (0.56) The city's drones: seconds before their beam burns (negative: burning or done), -9 when none.
static func laser_in(f) -> float:
	if f == null or f.biome != 2:
		return -9.0
	if f.phase == "aim":
		return f.aim - f.t + LASER_ON
	if f.phase == "fire":
		return LASER_ON - f.t
	return -9.0

## (0.56) A city drone's beam would catch him standing where he is (one of the lanes aimed at crosses him on
## his floor): render.gd shows « SAUTE ! » as it comes.
static func laser_jump(run: Run) -> bool:
	var f = run.fm
	if f == null or f.biome != 2 or f.ghost:
		return false
	var fl = floor_at(run, run.cam + run.sx)
	for k in mini(f.act.size(), FM_LANES):
		var y0 = fm_y(k, f.wide) - LASER_H / 2
		if f.act[k] and y0 + 4 < fl - 2 and y0 + LASER_H - 4 > fl - HERO_H + 6:
			return true
	return false

static func followers(run: Run, d: float, box: Box, dashing: bool) -> void:
	var p = run.p
	var px = run.cam + run.sx
	if run.fm == null and (run.boss != null or run.eagle != null):
		run.fm_due = false
		run.next_fm = maxf(run.next_fm, run.dist + 150)
		return
	if run.fm == null:
		if run.mount != null:                        # never on top of a ride
			run.fm_due = false
			run.next_fm = maxf(run.next_fm, run.dist + 100)
			return
		if not run.fm_due and run.dist >= run.next_fm and not talking(run):
			run.fm_due = true                        # from now on only coins are laid ahead
		if not run.fm_due or px < run.block_end + 60:
			return                                   # waits until the road is clear
		var nf = Swarm.new()
		nf.biome = biome_at(run, px)
		nf.waves = 1 + (1 if run.dist > 450 and W.randf() < 0.6 else 0) + (1 if run.dist > 900 and W.randf() < 0.5 else 0)
		nf.aim = 1.7
		nf.wall = nf.biome == 3 and run.dist > 450 and not run.coop and W.randf() < WISP_WALL and not split_at(run, px) and not _vault_near(run, px) and not _vault_near(run, px + 1200.0)   # (0.59; 0.69: not in the dungeon in two)
		run.fm = nf
		wave(run)
	var f: Swarm = run.fm
	var before = laser_in(f)
	f.t += d
	if f.biome == 2 and not f.ghost and before > -1.0:   # (0.56) the beeps before the beam, then its burst
		var now = laser_in(f)
		for tk in LASER_TICKS:
			if before > tk and now <= tk:
				run.events.append("lasertick")
		if before > 0 and now <= 0:
			run.events.append("laser")
	if f.phase == "aim":                             # they follow the hero from the right edge
		f.sx += (run.view_w - 110 - f.sx) * minf(1, d * 5)
		if f.t >= f.aim:
			f.phase = "fire" if f.biome == 2 else "rush"
			f.t = maxf(0.0, f.t - f.aim)             # (0.56: carried on, the countdown stays even)
			if f.phase == "rush":
				run.events.append("rush")
		return
	if f.phase == "fire":                            # the city's drones stay put and fire along their lanes
		if not f.hit and not f.ghost and f.t > LASER_ON and f.t < LASER_OFF:
			for k in f.act.size():
				var y0 = fm_y(k, f.wide) - LASER_H / 2
				if not f.act[k] or y0 + 4 > box.b or y0 + LASER_H - 4 < box.t:
					continue
				if dashing:
					break
				if p.inv == 0:
					f.hit = true
					hit(run, null)
					if run.dead or run.leap != null or run.fm == null:
						return
				break
		if f.t < LASER_END:
			return
		f.sx = -999                                  # gone: the wave is over
	else:
		f.sx += (260.0 if f.t < 0.14 else -FM_RUSH) * d   # a short recoil, then the charge
	var x0 = run.cam + f.sx - FM_W / 2
	var under = p.ball != null and (p.ball.kind == "gallery" or p.ball.tube != 0)   # (0.59) in a pipe: out of their reach
	if not f.hit and not f.ghost and not under and x0 + 8 < box.r and x0 + FM_W - 8 > box.l:
		for k in f.act.size():
			var y0 = fm_y(k, f.wide) - FM_H * FM_THICK / 2
			if not f.act[k] or y0 + 6 > box.b or y0 + FM_H * FM_THICK - 6 < box.t:
				continue
			if dashing:
				f.hit = true
				f.sx = -999
				add_gold(run, 3)
				burst(run, px + 40, y0 + FM_H * FM_THICK / 2, Color("#7fe0c8"), 18, 340)
				run.shake = maxf(run.shake, 0.3)
				run.events.append("break")
			elif p.inv == 0:
				f.hit = true
				hit(run, null)
				if run.dead or run.leap != null or run.fm == null:
					return
			break
	if f.sx > -FM_W:
		return
	if not f.hit:
		run.events.append("dodge")
	f.aim = 1.15
	f.waves -= 1
	if f.waves > 0:
		wave(run)
		return
	run.fm = null
	run.fm_due = false
	run.next_fm = run.dist + wrnd(FM_NEXT[0], FM_NEXT[1])
	run.next_x = maxf(run.next_x, run.cam + run.view_w + 150)   # obstacles come back from beyond the screen

# ---------- update ----------

static func _puff(run: Run, px: float, y: float) -> void:     # curling up and uncurling: a puff of leaves
	for i in 12:
		part(run, px + rnd(-22, 22), y - rnd(8, 60), rnd(-180, 120), rnd(-200, 40), rnd(0.3, 0.6), colour_of(["#8fd14a", "#c9e86a", "#5fae3a", "#f4f0e0"]), rnd(5, 11), 300)

static func _leaves(run: Run, px: float, y: float) -> void:   # leaves shaken off his rotor
	part(run, px + rnd(-40, 40), y - 105, rnd(-160, -40), rnd(-40, 60), 0.6, colour_of(["#8fd14a", "#c9e86a", "#5fae3a"]), rnd(4, 8), 300)

## For the debug menu: the boxes the rules test, in world units. kind: hero, danger, ghost (harmless),
## waiting (not dangerous yet), coins (what he picks up), ledge (where a falling hero lands). "coin": the
## circle that also picks up coins.
static func hitboxes(run: Run) -> Dictionary:
	var p = run.p
	var px = run.cam + run.sx
	var M: Dictionary = MOUNTS[run.mount.kind] if run.mount != null else {}
	var half: float = M["half"] if run.mount != null else (BALL_HALF if run.ball_on else HERO_HALF)
	var tall: float = M["tall"] if run.mount != null else (BALL_TALL if run.ball_on else HERO_H)
	var out: Array = []
	var box = func(L: float, R: float, T: float, B: float, kind: String) -> void:
		out.append({"L": L, "R": R, "T": T, "B": B, "kind": kind})
	box.call(px - half, px + half, p.y - tall + 6, p.y - 2, "hero")
	for o in run.obs:
		if not o.gone:
			box.call(o.x + 6, o.x + o.w - 6, o.y + 6, o.y + o.h - 6, "ghost" if o.ghost else ("waiting" if o.kind == "dart" and o.state != "go" else "danger"))
	var grab = M.has("grab_w")
	if grab:
		box.call(px - M["grab_w"], px + M["grab_w"], p.y - M["grab_h"], p.y + 10, "coins")
	elif p.ball != null or run.ball_on:
		box.call(px - COIN_HALF, px + COIN_HALF, p.y - BALL_REACH, p.y + BALL_UNDER, "coins")
	else:
		box.call(px - COIN_HALF, px + COIN_HALF, p.y - tall - COIN_TOP, p.y + COIN_UNDER, "coins")
	for pl in run.plats:
		box.call(pl.x - HERO_HALF, pl.x + pl.w + HERO_HALF, minf(pl.y, pl.y + pl.slope), maxf(pl.y, pl.y + pl.slope), "ledge")
	var f = run.fm
	if f != null and not f.ghost and not f.hit:
		for k in f.act.size():
			if not f.act[k]:
				continue
			if f.phase == "fire":
				var y0 = fm_y(k, f.wide) - LASER_H / 2
				box.call(run.cam - 200, run.cam + f.sx, y0 + 4, y0 + LASER_H - 4, "danger" if f.t > LASER_ON and f.t < LASER_OFF else "waiting")
			else:
				var x0 = run.cam + f.sx - FM_W / 2
				var y1 = fm_y(k, f.wide) - FM_H * FM_THICK / 2
				box.call(x0 + 8, x0 + FM_W - 8, y1 + 6, y1 + FM_H * FM_THICK - 6, "danger" if f.phase == "rush" else "waiting")
	return {"boxes": out, "coin": null}

static func _ease_speed(v: float, pace: float, ramp: float, dt: float) -> float:
	if pace > v:
		return minf(pace, v + ramp * dt)
	return v + (pace - v) * minf(1, dt * 3)

## 0.48: the boards at friends' records (and his own) are planted on the road once they are near, where he
## will be at that distance (the distance can stand still a while in Histoire: placed early it would drift).
static func place_signs(run: Run) -> void:
	for sg in run.signs:
		if sg["x"] == INF and float(sg["d"]) > run.dist and float(sg["d"]) - run.dist < SIGN_AHEAD:
			sg["x"] = run.cam + run.sx + (float(sg["d"]) - run.dist) * PPM

## The signs for a run: `board` the friends' list (net.gd: friends), `mode` story or endless, `mine` his best.
## Only records ahead of the start, the nearest first, MAX_SIGNS at most, two boards never closer than
## SIGN_GAP metres (the better one stays).
static func signs_for(board: Array, mode: String, mine: int) -> Array:
	var out = []
	for e in board:
		var d = int(e.get("best" if mode == "story" else "endless", 0))
		if d >= 50 and not e.get("me", false):
			out.append({"d": d, "name": str(e.get("name", "?")), "own": false, "x": INF, "look": str(e.get("sign", ""))})   # (0.58: his board's style)
	if mine >= 50:
		out.append({"d": mine, "name": "", "own": true, "x": INF})
	out.sort_custom(func(a, b): return a["d"] < b["d"])
	var kept = []
	for sg in out:
		if not kept.is_empty() and sg["d"] - kept[-1]["d"] < SIGN_GAP:
			if sg["own"]:                            # (his own record wins over a friend's next to it)
				kept[-1] = sg
			continue
		kept.append(sg)
	return kept.slice(0, MAX_SIGNS)

static func update(run: Run, dt: float, input: Controls) -> void:
	W = run.rng                                      # this run's road dice (the shop's preview has its own)
	# Particles and screen effects keep living after death.
	run.shake = maxf(0, run.shake - dt * 2.5)
	run.glitch = maxf(0, run.glitch - dt * 1.6)
	run.flash = maxf(0, run.flash - dt * 4)
	run.p.squash = maxf(0, run.p.squash - dt * 7)
	run.boom = maxf(0, run.boom - dt * 2.2)
	run.blend = minf(1, run.blend + dt / 1.2)
	var ts = 1.0
	if run.slow.t > 0:                               # the Sablier slows the world, not the timers
		ts = SLOW_PACE + (1 - SLOW_PACE) * maxf(0, 1 - run.slow.t / SLOW_EASE)
	var d = dt * ts
	if run.gone != null:
		run.gone.t += dt
		if run.gone.t > 0.7:
			run.gone = null
	for q in run.parts:
		q.life += d
		q.vy += q.g * d
		q.x += q.vx * d
		q.y += q.vy * d
		if q.shard < 0 and q.shard > -3:
			if q.shard == -2:
				q.rot += q.vr * d                    # (a stick of TNT spins)
			continue
		q.rot += q.vr * d                            # a piece of crate (0.87: or a wall's stone) tumbles and bounces
		var f = floor_at(run, q.x) - (q.s if q.shard <= -3 else 8.0)   # (a stone: on its own size)
		if q.y > f and q.vy > 0:
			q.y = f
			q.vy *= -0.5
			q.vx *= 0.7
			q.vr *= 0.6
	run.parts = run.parts.filter(func(q): return q.life < q.span)
	_age_pops(run, dt)                               # (12/12) the words over him
	if run.dead:
		return
	_judge_sections(run)                             # (19/12) « Sans faute ! »

	if run.saying != "" or not run.say_queue.is_empty():   # Histoire: the guards' lines, one after the other
		run.say_age += dt
		var next = run.saying == ""
		if run.saying != "" and not say_by_touch(run):
			next = run.say_age >= line_time(run.saying)
		elif run.saying != "" and input.pressed:     # alone: a touch shows the whole line, the next touch goes on
			input.pressed = false                    # (the touch is for the words: no jump)
			if run.say_age * SAY_RATE >= run.saying.length():
				next = true
			else:
				run.say_age = run.saying.length() / SAY_RATE
		if next:
			run.say_age = 0
			if run.say_queue.is_empty():
				run.saying = ""
				run.who = ""
				run.say_face = ""
			else:
				var l: String = run.say_queue.pop_front()
				var cut = l.find("|")
				var wf = l.substr(0, cut) if cut >= 0 else ""
				run.who = wf.get_slice("@", 0)
				run.say_face = wf.get_slice("@", 1) if "@" in wf else ""
				run.saying = l.substr(cut + 1)
				run.events.append("say")
				if run.escort > 0 and "DELTAPLANE" in run.saying.to_upper():
					run.glide_go = true              # (0.54) « Aux deltaplanes ! »: off the cliff they jump
				if run.exploded and run.guards_off < 0 and (not TURN_CUE or "DEMI-TOUR" in run.saying.to_upper()):
					run.guards_off = run.t               # (on the way: the guards chasing him turn back)
	dir_update(run, dt, input)                       # (0.82) P.I.F. and Pépito on the way
	if run.wait > 0:                                 # still inside: the temple shakes, dust falls from the lintel
		var was_wait = run.wait
		if run.intro and say_by_touch(run):          # alone: the doorway waits for the last line to be read
			if run.saying != "" or not run.say_queue.is_empty():
				run.wait = maxf(run.wait, 1.05 + dt)
			else:
				run.wait = minf(run.wait, 1.05)
		run.wait -= dt
		run.wait_max = maxf(run.wait_max, run.wait + dt)
		if run.cam < 0:                              # (0.52) the camera slides from the temple to the doorway,
			var k = clampf(1.0 - maxf(run.wait, 0.0) / maxf(run.wait_max, 0.01), 0.0, 1.0)   # eased in and out
			var wx = run.cam + run.sx
			run.cam = 0.0 if run.wait <= 0 else -TEMPLE_PAN * (1.0 - k * k * (3.0 - 2.0 * k))
			run.sx = wx - run.cam
		if run.intro and was_wait >= 0.75 and run.wait < 0.75:
			run.events.append("rumble")
		if not run.intro or run.wait < 0.75:
			run.shake = maxf(run.shake, 0.22)
			if randf() < 0.6:
				part(run, rnd(60, 125), GROUND - rnd(195, 225), rnd(-20, 40), rnd(20, 120), 0.5, Color("#cfd3e6"), rnd(4, 8), 500)
		if run.wait > 0:
			return
		run.exploded = true
		run.blast_t = run.t
		run.shake = 1
		run.boom = 1
		if run.lvl("flight") > 0:
			run.p.cruise = CRUISE_TIME               # with the Vol, he flies out of the doorway
		if run.lvl("horn") > 0 and run.mode == "endless" and not run.coop and run.mount == null:
			call_mount(run)                          # (0.55) the Corne de brousse: out on the rhino
		for i in 46:                                 # the doorway bursts outward in blocks of stone and moss
			part(run, rnd(60, 130), GROUND - rnd(40, 220), rnd(80, 900), rnd(-760, -40), rnd(0.8, 1.7), colour_of(["#8a8fa8", "#6a6f8c", "#4a4f6c", "#7bd13c", "#cfd3e6"]), rnd(8, 22), 1500)
		for i in BLAST_COINS:                        # the temple's gold flies out: real coins, which bounce and wait
			var c = coin(run, rnd(70, 130), GROUND - rnd(50, 200))   # (its own dice: the road is already being laid,
			c.toss = true                            # more or less far depending on the screen's width)
			c.blast = true
			c.tvx = rnd(420, 1500)
			c.tvy = rnd(-820, -120)
		run.events.append("boom")

	var p = run.p
	for pl in run.plats:                             # the pads bob
		if pl.bobbing:
			pl.y = pl.y0 + sin(run.t * PAD_SPEED + pl.ph) * pl.bob

	# --- actives ---
	var mate_acts: Array = run.act_in                # for two: what the partner started (remote_act)
	run.act_in = []
	var was_dashing = run.dash.t > 0
	run.dash.t = maxf(0, run.dash.t - dt)
	run.dash.cd = maxf(0, run.dash.cd - dt)
	run.boots.cd = maxf(0, run.boots.cd - dt)
	run.tnt.cd = maxf(0, run.tnt.cd - dt)
	if was_dashing and run.dash.t == 0:
		p.inv = maxf(p.inv, DODGE_INV)              # out of the Esquive: a moment to find his feet
	var slow_was = run.slow.t
	run.slow.t = maxf(0, run.slow.t - dt)
	run.slow.cd = maxf(0, run.slow.cd - dt)
	if slow_was > 0:                                 # the Sablier running out: ticks, then the world catching up
		for at in SLOW_TICKS:
			if slow_was > at and run.slow.t <= at:
				run.events.append("slowtick")
		if run.slow.t == 0:
			run.events.append("slowend")
	if run.leap == null and input.tnt and run.lvl("tnt") > 0 and run.tnt.cd == 0:
		run.tnt.cd = run.tnt.full
		throw_tnt(run)
	if run.leap == null and input.dash and run.lvl("dash") > 0 and run.dash.cd == 0:
		run.dash.t = DODGE_TIME
		run.dash.cd = run.dash.full
		run.events.append("dash")
		if run.coop:
			run.acts.append("dash")                  # (for two: the partner's Esquive too, remote_act)
	elif "dash" in mate_acts and run.dash.t == 0:
		run.dash.t = DODGE_TIME
		run.dash.cd = run.dash.full
		run.events.append("dash")
	var monster_was = run.monster.t                  # RedMonster: twice his speed for a few seconds
	run.monster.t = maxf(0, run.monster.t - dt)
	_reprieve_step(run, dt)
	run.monster.cd = maxf(0, run.monster.cd - dt)
	if monster_was > 0 and run.monster.t == 0:
		run.events.append("monsterend")
	if run.leap == null and input.monster and run.lvl("monster") > 0 and run.monster.cd == 0 and run.mount == null and run.boss == null:
		run.monster.t = MONSTER_TIME[mini(run.lvl("monster"), MONSTER_TIME.size() - 1)]
		run.monster.cd = run.monster.full
		run.events.append("monster")
		if run.coop:
			run.acts.append("monster")
	elif "monster" in mate_acts and run.monster.t == 0:
		run.monster.t = MONSTER_TIME[clampi(run.lvl("monster"), 1, MONSTER_TIME.size() - 1)]
		run.monster.cd = run.monster.full
		run.events.append("monster")
	if run.monster.t > 0 and randf() < 0.6:          # red fizz flying off behind him
		part(run, run.cam + run.sx - rnd(10, 40), run.p.y - rnd(10, 70), -rnd(160, 420), rnd(-60, 40), rnd(0.2, 0.45), colour_of(["#ff3b3b", "#ff6b4a", "#ffd35c"]), rnd(4, 9), 0)
	if input.ball and run.lvl("sphere") > 0 and not run.dead and not run.sky and run.mount == null:   # (0.65) Normal /
	# Sphère, no wait (0.73: never on a mount's back)
		run.ball_on = not run.ball_on                # (0.68: never in the heights, where all is flight)
		run.p.balled = 0
		run.events.append("roll" if run.ball_on else "unroll")
		if run.ball_on:                              # (0.68) rolled up: no Vol (its cruise ends, the rotor stops)
			run.p.cruise = 0
			run.p.rotor = false
	if run.ball_on and run.p.ball == null:
		run.p.roll += run.speed * dt / 26
		run.p.balled += dt
	if run.leap == null and input.slow and run.lvl("slow") > 0 and run.slow.cd == 0:
		run.slow.t = SLOW_TIME[run.lvl("slow")]
		run.slow.cd = SLOW_CD
		run.events.append("slow")
		if run.coop:
			run.acts.append("slow")
	elif "slow" in mate_acts and run.slow.t == 0:
		run.slow.t = SLOW_TIME[clampi(run.lvl("slow"), 1, SLOW_TIME.size() - 1)]
		run.slow.cd = SLOW_CD
		run.events.append("slow")
	var dashing = run.dash.t > 0

	# --- scrolling: the hero first runs out of the temple, then the camera follows him ---
	run.t += d
	if run.coop or not (run.wait > 0 or talking(run)):   # 0.49: alone, the speed stops growing while they talk
		run.pace_t += d
	# The hero's own speed grows up to its cap; a mount, then the boss, impose theirs while they last.
	var own: float
	if run.mode == "story":                          # each scenery from its own speed, gaining 0.18 m/s a second
		own = run.base + ZONE_SPEED.get(run.biome, SPEED_BASE) - SPEED_BASE + (run.pace_t - run.zone_t) * STORY_GAIN
	else:
		own = run.base + run.pace_t * SPEED_GAIN * run.gain_mul
	own = minf(own, FOREST_CAP if first_forest(run) else speed_cap(run)) + turbine_bonus(run)   # (0.84: the Turbine à pièces beyond the cap)
	var raw = maxf(SPEED_BASE * 0.6, own)           # without the hourglasses picked up: what the road is laid for
	run.speedo_v = own - run.brake - run.speedo_loss   # (0.84) the Compteur's measure: his own speed, no floor
	own = maxf(SPEED_BASE * 0.6, own - run.brake - run.speedo_loss)
	var pace = own
	var road_pace = raw
	if run.monster.t > 0:                            # RedMonster: twice his speed; the road stays laid for his own
		pace *= MONSTER_MUL
	if run.reprieve_t > 0:                           # (0.84) the Sursis: the last sprint (the road laid for his own)
		pace *= REPRIEVE_MUL
	if run.boss != null:
		pace = BOSS_SPEED * (DEATH_PACE if run.boss.phase == "fall" else 1.0)
		road_pace = pace
	elif run.mount != null:
		var R: Dictionary = MOUNTS[run.mount.kind]
		pace = own * R["mul"] if R.has("mul") else minf(speed_cap(run), R["base"] + R["gain"] * run.mount.t)
		road_pace = raw * R["mul"] if R.has("mul") else pace
	# Slowing down is quick; speeding back up (after a mount or the boss) is gradual.
	var ramp = MOUNTS[run.mount.kind].get("ramp", RAMP) if run.mount != null and run.boss == null else RAMP
	if run.monster.t > 0 and run.mount == null and run.boss == null:
		ramp = MONSTER_RAMP
	if run.ball_on:                                  # (0.65) the Sphère's mode: faster
		pace += BALL_PLUS * PPM
	run.speed = _ease_speed(run.speed, pace, ramp, dt)
	run.road_speed = _ease_speed(run.road_speed, road_pace, ramp, dt)
	if run.eagle != null and run.eagle.vmax >= 0:    # (0.60) the eagle beaten: he slows down onto the column
		run.speed = minf(run.speed, run.eagle.vmax)
		run.road_speed = minf(run.road_speed, run.eagle.vmax)
	run.own = own
	run.relic = maxf(0, run.relic - dt * 0.6)
	var gorilla_on = run.mount != null and run.mount.kind == "gorilla"
	run.vine = clampf(run.vine + (1.0 if gorilla_on else -1.0) * dt * 2.5, 0, 1)
	if run.leap != null:
		run.leap.v = 0.0 if run.leap.planted else maxf(160, run.leap.v * (1 - LEAP_DRAG * d))   # knocked out: he only slows down, slowly
		if run.skyfall != null:
			run.leap.v = 0.0                         # (0.59: the long fall: straight down)
	# he is thrown out of the temple faster than he runs
	var move: float
	if run.leap != null:
		move = run.leap.v * d
	else:
		move = (run.speed + (DODGE_SPEED if dashing else 0.0)) * (1.8 if run.exploded and run.sx < run.home else 1.0) * d
	var px0 = run.cam + run.sx                      # where he was: the Esquive sweeps everything between
	var lead = run.home + (EXIT_LEAD * run.view_w if run.intro and run.mode == "story" else 0.0)
	if run.out == 0:                                 # out of the temple, the camera still
		run.sx = minf(lead, run.sx + move)
		if run.sx >= lead:
			run.out = 1 if lead > run.home else 2
			run.catch_from = run.sx
			run.catch_t = 0
	else:
		var back = 0.0
		if run.out == 1:                             # Histoire: the camera catches him up, eased in and out
			run.catch_t += d
			var k = clampf(run.catch_t / EXIT_CATCH, 0, 1)
			var sx2 = lerpf(run.catch_from, run.home, k * k * (3 - 2 * k))
			back = run.sx - sx2
			run.sx = sx2
			if k >= 1:
				run.out = 2
		elif run.out == 2 and run.caught == null:    # (0.54) the gliders after him: the camera steps back a little,
			var shift = GLIDE_SHIFT if run.escort > 0 else (GLIDE_TRAIL_SHIFT if gliders_after(run) else (GUARD_SHIFT if guards_after(run) else 0.0))
			var want = run.home + shift * run.view_w    # room behind him for them (0.82: on foot and trailing him too)
			if absf(run.sx - want) > 0.01:
				var sx2 = move_toward(run.sx, want, GLIDE_PAN * d)
				back = run.sx - sx2
				run.sx = sx2
		run.cam += move + back
		if talk_hold(run):
			run.held += move + back                  # (alone, while the guards talk: the distance waits)
	var nd = (run.cam - run.held) / PPM
	if nd < run.dist and not run.coop:               # (after an escape the camera may go back a little: the
		run.held = run.cam - run.dist * PPM          # distance waits instead)
	else:
		run.dist = nd
	var px = run.cam + run.sx
	_guards(run, d, (px - px0) / d if d > 0 else 0.0)
	_slimes(run, d, (px - px0) / d if d > 0 else 0.0)
	var fl = floor_at(run, px)                      # the floor right under him
	if run.mount != null and not MOUNTS[run.mount.kind].get("fly", false) and run.cliff_x > 1000.0 and px > run.cliff_x - CLIFF_TOP * 0.6 and px < run.cliff_x:
		dismount(run, true)                          # (0.70) the gorilla (or the rhino) stops before the heights...
		if not run.coop and "dragonfly" in MOUNTS:   # ... and a dragonfly is offered there instead
			var it = Item.new()
			it.x = run.cliff_x + 700.0
			it.kind = "dragonfly"
			it.ph = 0.0
			it.y = GROUND - ZIG_LOW
			run.items.append(it)
	var sky_now = biome_at(run, px) == SKY and run.leap == null
	if sky_now and not run.sky and run.sky_dist0 < 0:   # (0.60) where the heights began (the eagle comes from there)
		run.sky_dist0 = run.dist
	if sky_now and not run.sky:                      # (0.53) into the heights: no floor any more, he takes off
		if run.mount != null and not MOUNTS[run.mount.kind].get("fly", false):
			dismount(run, true)
		if run.mount == null:
			p.ground = false
			p.plat = null
			if absf(px - run.cliff_x) < 300:         # (0.54) off the cliff: a leap into the void, then he falls
				p.vy = minf(p.vy, -CLIFF_LEAP)       # until the Vol takes him
				p.cruise = 0
				p.rotor = false
				run.soar = CLIFF_FALL
				run.events.append("leap")
			else:
				p.cruise = maxf(p.cruise, CRUISE_TIME * 0.5)   # at cruising height on his own until the first press
				run.events.append("takeoff")
	if sky_now and run.ball_on:                      # (0.68) into the heights: unrolled, the Vol takes him
		run.ball_on = false
		run.events.append("unroll")
	run.sky = sky_now

	if run.skyfall != null:                          # (0.59) Histoire, the heights: the long fall to the forest's floor
		_skyfall(run, d, px)
		return
	if run.leap != null and run.leap.planted:        # --- head first in the ground, legs kicking ---
		var dd = d * END_FAST if run.fast else d     # (0.89) hurried by a press: all of it, only faster
		var kicks = floori(run.leap.pt / 0.28)
		run.leap.pt += dd
		if run.caught != null and run.caught.get("by", "") == "slime":   # (0.59) a slime got him
			if _slime_capture(run, dd, px):
				return
		elif run.caught != null:                     # (Histoire: the guards were at his heels)
			if _capture(run, dd, px, fl):
				return
		elif floori(run.leap.pt / 0.28) > kicks and run.leap.pt < PLANT_TIME:
			run.events.append("wriggle")             # his legs kicking, the earth crumbling round his head
			for i in 3:
				part(run, px + rnd(-14, 14), fl - 2, rnd(-120, 120), rnd(-220, -80), rnd(0.3, 0.5), colour_of(["#8a6a42", "#6a4f30", "#b08a58"]), rnd(4, 7), 1400)
		if run.caught == null and run.leap.pt > PLANT_TIME and not run.dead:
			die(run)
			return
	elif run.leap != null:                           # --- thrown (Dernier élan: bouncing along) ---
		p.vy += 2000 * d
		p.y += p.vy * d
		p.roll += d * 11
		p.flying = false
		if p.y >= fl:
			p.y = fl
			for i in 8:
				part(run, px + rnd(-20, 20), fl - 2, rnd(-160, 160), rnd(-110, -20), 0.35, Color("#f4f0e0"), rnd(4, 9), 0)
			run.leap.n -= 1
			if run.leap.n >= 0:
				p.vy = minf(-420, p.vy * -LEAP_BOUNCE)     # each bounce a little lower than the last
				run.shake = maxf(run.shake, 0.3)
				run.events.append("bounce")
			else:                                    # the last landing: head first, stuck
				run.leap.planted = true
				run.leap.v = 0
				p.vy = 0
				p.roll = PI
				for i in 14:                         # a spray of earth
					part(run, px + rnd(-16, 16), fl - 2, rnd(-220, 220), rnd(-380, -120), rnd(0.4, 0.7), colour_of(["#8a6a42", "#6a4f30", "#b08a58", "#f4f0e0"]), rnd(5, 11), 1400)
				run.shake = maxf(run.shake, 0.6)
				if capture_ok(run) and run.mode == "story" and story_level(run) == 3 and not run.slimes.is_empty():
					var sl: Dictionary = run.slimes[0]   # (0.59) Histoire, the dungeon: the first slime swallows him
					run.caught = {"by": "slime", "t": 0.0, "x": px, "sx0": run.sx, "gx": [sl.x], "gx0": [sl.x], "phase": "hop", "timer": 0.0, "gone_t": 0.0, "esc": {}}
				elif capture_ok(run) and capture_here(run, px):
					var near = guards_after(run)     # at his heels (Histoire, before their turn), or from far behind
					var gx: Array = run.guards.map(func(g): return g.x) if near else [px - GUARD_GAP, px - GUARD_GAP - GUARD_STEP]
					var gx0: Array = gx.duplicate() if near else [run.cam - CATCH_FROM[0], run.cam - CATCH_FROM[1]]
					var t0 = 0.0 if near else -CATCH_COME
					if not near and run.leap.come >= 0:   # (0.85) they set off at the blow: what is left of their run
						t0 = -maxf(0.0, CATCH_COME - (run.t - run.leap.come))
					run.caught = {"t": t0, "x": px, "sx0": run.sx, "gx": gx, "gx0": gx0, "phase": "fight", "timer": 0.0, "gone_t": 0.0, "esc": {}}
					for o in run.obs:                # (what he left behind him: gone)
						if o.x + o.w < px:
							o.gone = true
				if run.caught == null and lava_floor(run) and not run.sky:   # (0.85) head first in the lava: it burns
					for i in 26:
						part(run, px + rnd(-26, 26), fl - 2, rnd(-240, 240), rnd(-600, -200), rnd(0.5, 0.9), colour_of(["#ff7a1a", "#ffb43a", "#fff0a0", "#c8320e"]), rnd(7, 14), 1400)
					run.events.append("lava")
				run.events.append("plant")
				return
	elif run.bubble:                                 # --- coop: fallen, he floats after the partner ---
		_float(run, d, move)
	else:
		# --- player ---
		var M: Dictionary = MOUNTS[run.mount.kind] if run.mount != null else {}
		var mounted = run.mount != null
		var gorilla = gorilla_on
		var spring = 1.0 + SPRING_K * run.lvl("spring")
		p.inv = maxf(0, p.inv - dt)
		p.buf = maxf(0, p.buf - dt)
		p.coyote = maxf(0, p.coyote - dt)
		if not p.ground:
			run.air_t = run.t
		p.spin = maxf(0, p.spin - dt)
		p.flying = false
		var half: float = M["half"] if mounted else (BALL_HALF if run.ball_on else HERO_HALF)
		var tall: float = M["tall"] if mounted else (BALL_TALL if run.ball_on else HERO_H)
		if p.ball != null and p.ball.tube != 0 and px > p.ball.x + p.ball.w:   # (0.69) out of a pipe of the dungeon
			var tz: Zone = p.ball
			p.ball = null
			p.bdx = 0.0
			var end = tz.path[tz.path.size() - 1]
			p.y = end.y + BALL_MID
			p.vy = -120.0 if tz.to_line == 1 or tz.to_line == 3 else -180.0   # (0.70: out in the air, he drops)
			p.ground = false
			p.plat = null
			p.jumps = 1
			_puff(run, px, p.y)
			run.events.append("bounce")
		if p.ball != null and px > p.ball.x + p.ball.w:   # out at the far end, back on his feet
			var out_of: Zone = p.ball
			p.ball = null
			p.y = fl
			_puff(run, px, p.y)
			run.events.append("unroll")
			if out_of.launch:                        # (0.59) thrown up high out of it
				p.ground = false
				p.plat = null
				p.vy = -(out_of.launch_v if out_of.launch_v > 0 else PIPE_LAUNCH)
				p.jumps = 1
				run.events.append("bounce")
		if p.ball == null and not mounted and run.ball_on:   # (0.69) rolling over a mouth of the dungeon in two (0.70: or
			var on_deck = p.plat != null and p.plat.kind == "slab"   # jumping through one in the air)
			for z in run.zones:
				if z.tube == 0 or px < z.x - 40 or px >= z.x + 60:
					continue
				var air = z.from_line == 1 or z.from_line == 3
				var ok = false
				if air:
					var above_deck = z.from_line == 3
					var deck_y = floor_at(run, z.x) - DECK_H
					ok = not p.ground and absf(p.y - BALL_MID - z.path[0].y) < 52 and ((p.y <= deck_y + 4) == above_deck)
				elif p.ground:
					ok = (z.from_line == 0 and p.plat == null) or (z.from_line == 2 and on_deck)
				if ok:
					p.ball = z
					p.balled = 0
					p.plat = null
					p.ground = true
					p.vy = 0
					_puff(run, px, p.y)
					run.events.append("roll")
					break
		if p.ball == null and not mounted and p.plat == null:   # the Sphère (0.59: or a pipe of the dungeon): in he rolls
			for z in run.zones:
				if z.tube != 0:
					continue                         # (0.69: taken above, by their mouth)
				if not run.ball_on and not (z.open and not SPLIT_ON and run.lvl("sphere") <= 0):
					continue                         # (0.65, 0.67) in the Sphère's mode only (before the dungeon in two: its open pipes for all)
				if z.mouth > 0:                      # (0.59) a mouth in the air: in as he passes it
					var my = floor_at(run, z.x) - z.mouth
					if not p.ground and px >= z.x and px < z.x + 130 and absf(p.y - HERO_H * 0.5 - my) < 64:
						p.ball = z
						break
				elif (p.ground or (z.wall and p.y > fl - 50)) and px >= z.x and px < z.x + (maxf(110.0, z.w - 140) if z.wall else 110.0):
					p.ball = z
					break
			if p.ball != null:
				p.balled = 0
				_puff(run, px, p.y)
				run.events.append("roll")
		if p.ball != null:
			var z: Zone = p.ball
			var k = minf(1, minf((px - z.x) / 70, (z.x + z.w - px) / 70))
			p.ground = true
			p.flew = false
			p.plat = null
			p.vy = 0
			p.rotor = false
			p.flew = false
			p.jumps = 0
			p.y = fl + (GALLERY * maxf(0, k) if z.kind == "gallery" else 0.0)
			p.bdx = 0.0
			if z.tube != 0:                          # (0.69) along the pipe's way, the ball drawn where it is on it
				var at = tube_at(z, (px - z.x) / z.w)
				p.y = at.y + BALL_MID
				p.bdx = at.x - px
			elif z.mouth > 0:                          # (0.59) down from the mouth to the floor, then along it
				var u = clampf((px - z.x) / PIPE_SLOPE, 0, 1)
				p.y = lerpf(fl - z.mouth + HERO_H * 0.5, fl, u * u * (3 - 2 * u))
			p.roll += run.speed * d / 26
			p.balled += dt
		elif run.soar > 0 and not mounted:
			# (0.54) off the cliff: he falls, whatever is pressed, until the relic's Vol takes him
			run.soar -= dt
			p.ground = false
			p.plat = null
			p.rotor = false
			p.flying = false
			p.vy += JUMP_GRAVITY * run.grav() * d
			p.y += p.vy * d
			if run.soar <= 0 or p.y > GROUND - 40:     # (never down into the mist)
				run.soar = 0
				p.vy = -140
				p.cruise = CRUISE_TIME * 0.6         # at cruising height on his own until the first press
				p.jumps = 2
				burst(run, px, p.y - HERO_H / 2, Color("#9cff7a"), 24, 320)
				burst(run, px, p.y - HERO_H / 2, Color("#fff3a8"), 12, 200)
				run.relic = 1
				run.glitch = maxf(run.glitch, 0.4)
				run.events.append("soar")
				if run.mode == "story" and run.won == 0:
					grant(run, RELIC_POWERS[0])      # (Histoire: the crown's Vol, his new power, comes now)
				_cliff_flight(run)
		elif mounted and M.get("fly", false):
			# the dragonfly: held, it climbs; let go, it sinks. It turns round at once.
			p.ground = false
			p.plat = null
			p.rotor = false
			p.flew = false
			p.vy += ((-480.0 if input.hold else 440.0) - p.vy) * minf(1, d * 16)
			p.y += p.vy * d
			if p.y > fl - 12:
				p.y = fl - 12
				p.vy = minf(p.vy, 0)
			if p.y - tall < CEIL:
				p.y = CEIL + tall
				p.vy = maxf(p.vy, 0)
		elif p.cruise > 0 and not mounted and not run.ball_on:
			# with the Vol, out of the temple: he flies on his own at cruising height until the first press
			p.cruise -= dt
			p.ground = false
			p.plat = null
			p.jumps = 2
			p.rotor = true
			p.spin = 0.22
			p.flying = true
			var target = fl - CRUISE_H
			p.vy += ((target - p.y) * 5 - p.vy) * minf(1, d * 5)
			p.y += p.vy * d
			if randf() < 0.25:
				_leaves(run, px, p.y)
			if input.pressed or input.hold or p.cruise <= 0:   # taken in hand: a press is a flap, as in flight
				p.cruise = 0
				p.rotor = input.pressed or input.hold
				if input.pressed:
					p.vy = minf(p.vy, -flap(run))
					run.events.append("flap")
		elif run.flip:
			# (0.87) the Voûte: the ball on its way up to the vault's rail (its gravity the other way), or stuck there
			var vlt = vault_over(run, px)
			if vlt == null or not run.ball_on or p.ball != null:
				run.flip = false                     # the vault ends, or he unrolled: down he falls
				p.ground = false
				p.plat = null
				p.jumps = 1
				p.vy = 0.0
				if vlt != null and not run.ball_on:  # (unrolled: his head against the vault)
					p.y = minf(fl, vlt.y + vlt.t + HERO_H)
				run.events.append("unflip")
			else:
				var vu = vlt.y + vlt.t
				if p.ground:
					p.y = vu + BALL_TALL
					p.vy = 0
					p.phase += 1.75 * TAU * d
					if input.pressed:
						_flip(run, false)
					elif randf() < 0.3:              # sparks along the rail
						part(run, px - 18, vu + 2, rnd(-160, -40), rnd(20, 90), 0.25, colour_of(["#7fd8ff", "#e8faff"]), rnd(3, 6), 600)
				else:
					p.vy -= JUMP_GRAVITY * run.grav() * d
					p.y += p.vy * d
					if p.y - BALL_TALL <= vu:
						p.y = vu + BALL_TALL
						p.vy = 0
						p.ground = true
						p.squash = 1
						for i in 6:
							part(run, px + rnd(-16, 16), vu + 2, rnd(-140, 140), rnd(20, 90), 0.3, colour_of(["#7fd8ff", "#e8faff", "#9a98aa"]), rnd(3, 7), 900)
						run.events.append("stick")
		elif p.hang:
			# the gorilla under the vines: it swings from one to the next until a press lets go
			p.y = HANG_Y
			p.vy = 0
			p.phase += 1.5 * TAU * d
			if input.pressed:
				p.hang = false
				p.vy = 160
				p.jumps = 1
				run.events.append("drop")
		else:
			if input.stomp and run.lvl("boots") > 0 and run.boots.cd == 0 and not mounted and run.boss == null:
				run.boots.cd = run.boots.full        # Bottes de métal: on the floor the quake comes at once,
				if p.ground:                         # in the air he plunges down and it comes as he lands
					quake(run, px, p.y)
				else:
					p.diving = true
					p.rotor = false
					p.vy = maxf(p.vy, BOOTS_DIVE)
					run.events.append("dive")
			if input.pressed:
				if p.ground:                         # on foot, a press is a plain jump (0.87: under level 3's vault,
					_ground_press(run, px, mounted, M, spring)   # the ball hops, or goes up to it)
				elif p.coyote > 0 and not run.ball_on:   # (11/12) just off an edge: still the jump from the floor
					p.jumps = 0
					_ground_press(run, px, mounted, M, spring)
				elif gorilla and p.jumps < 2:        # the gorilla's second jump goes as high as it takes to reach the vines
					jump(run, -sqrt(2 * 2400 * maxf(80, p.y - HANG_Y + 40)))
					p.vine_leap = true
					burst(run, px, p.y, Color.WHITE, 8, 160)
				elif not mounted and run.lvl("doubleJump") > 0 and p.jumps < 2 and not run.ball_on:   # (0.68: not rolled up)
					jump(run, -JUMP_DOUBLE * spring)
					burst(run, px, p.y, Color.WHITE, 6, 120)
					p.rotor = run.lvl("flight") > 0 and not _vault_near(run, px)
				elif not mounted and run.lvl("flight") > 0 and not p.diving and not run.ball_on and not _vault_near(run, px):   # in the air, every press lifts him at once (0.87: never under level 3's vault)
					p.rotor = true
					p.spin = 0.22
					p.vy = minf(p.vy, -flap(run))
					run.events.append("flap")
				else:
					p.buf = JUMP_BUF                 # pressed just before landing: remembered
			if p.rotor and not mounted and _vault_near(run, px):
				p.rotor = false                      # (0.87) level 3's vault ahead: no room for the rotor
			if not input.hold:
				if p.rotor and p.vy < 0:
					p.vy *= 1.0 - VOL_STOP           # the climb stops (at once with VOL_STOP 1)
				p.rotor = false                      # released: he drops straight away
			if p.ground and p.plat != null and (px < p.plat.x - HERO_HALF or px > p.plat.x + p.plat.w + HERO_HALF):
				p.ground = false                     # ran off the end of a ledge
				p.plat = null
				p.jumps = 1
				p.coyote = COYOTE
			if p.ground and p.plat != null:
				p.y = top_at(p.plat, px)             # a pad carries him up and down, a slope up or down
			if p.ground and p.plat == null:          # on a slope he follows it; where the floor gives way, he falls
				if fl - p.y > 40:
					p.ground = false
					p.jumps = maxi(p.jumps, 1)
					p.coyote = COYOTE
				else:
					p.y = fl
			if not p.ground:
				var before = p.y
				var heavy = BOOTS_FALL if run.lvl("boots") > 0 and p.vy > 0 and not mounted else 1.0   # Bottes de métal: he falls faster
				if p.diving:
					p.vy = maxf(p.vy, BOOTS_DIVE)
				elif p.rotor:
					p.flew = true
					p.vy = minf(-flap(run), p.vy + JUMP_GRAVITY * d)   # the leaf rotor: a steady climb while held
				elif p.flew:
					p.vy += JUMP_GRAVITY * VOL_DROP * heavy * run.grav() * d    # released after flying: down quickly
				else:
					p.vy += (JUMP_HELD if (input.hold and p.vy < 0 and not p.vine_leap and not p.sprung) else JUMP_GRAVITY * heavy) * run.grav() * d
				p.flying = p.rotor or p.spin > 0 or (run.sky and not mounted)   # (0.73: in the heights, always under
				if p.flying and randf() < 0.25:                                 # his rotor: nowhere to stand there)
					_leaves(run, px, p.y)
				p.y += p.vy * d
				if p.vine_leap and p.y <= HANG_Y:    # the vines: caught
					p.y = HANG_Y
					p.vy = 0
					p.hang = true
					p.vine_leap = false
					p.jumps = 0
					run.events.append("grab")
				if p.y - tall < CEIL and not (gorilla and (p.vine_leap or p.hang)):   # (0.87: the gorilla's leap to the vines goes
					p.y = CEIL + tall                                       # past the top: its feet hang at HANG_Y)
					if p.vy < 0:
						p.vy = 0
				var hh = BALL_TALL if run.ball_on and not mounted else HERO_H   # (0.87: rolled up, the ball's own height)
				for pl in run.plats:                 # under a cave roof: he bumps his head
					var under: float = pl.y + pl.t
					if pl.t > 0 and px > pl.x and px < pl.x + pl.w and ((p.y > under + hh * 0.6 and p.y - hh < under) or (pl.vault > 0 and p.y - hh < under)):
						p.y = under + hh             # (0.87: under level 3's vault, never above it)
						if p.vy < 0:
							p.vy = 0
				var land = fl if p.y >= fl and not run.sky else NAN   # (0.53: no one stands on the heights' mist)
				if run.sky and p.y >= fl + MIST_SINK and p.vy > 0 and not mounted:
					if p.vy > 260:                       # (0.70) at the bottom he flies on along the mist: no bounce
						for i in 6:                      # (a puff as he reaches it)
							part(run, px + rnd(-34, 34), fl + rnd(-4, 14), rnd(-160, 160), rnd(-140, -30), rnd(0.4, 0.7), colour_of(["#e8f4f0", "#cfe3df", "#ffffff"]), rnd(8, 14), -60)
						run.events.append("mist")
					p.y = fl + MIST_SINK
					p.vy = 0.0
					p.diving = false
					p.jumps = maxi(p.jumps, 1)
					if randf() < 0.2:                    # skimming it: a wisp of mist behind him
						part(run, px - rnd(10, 30), fl + rnd(0, 10), -rnd(60, 160), -rnd(10, 40), rnd(0.3, 0.6), Color("#e8f4f0"), rnd(6, 10), 0)
				var on = null
				if p.vy > 0:                         # ledges only catch a falling hero
					for pl in run.plats:
						if pl.vault > 0:
							continue                 # (0.87: level 3's vault is a roof only)
						var top = top_at(pl, px)
						if before <= top + absf(pl.slope) * 0.05 and p.y >= top and px > pl.x - HERO_HALF and px < pl.x + pl.w + HERO_HALF:
							land = top
							on = pl
							break
				if not is_nan(land):
					var vy_in = p.vy                     # (0.89: how hard he comes down, for the sound)
					p.y = land
					p.vy = 0
					p.ground = true
					p.flew = false
					p.plat = on
					p.jumps = 0
					p.squash = 1
					p.rotor = false
					p.flew = false
					p.spin = 0
					p.vine_leap = false
					p.sprung = false
					var thumped = p.diving or (gorilla and mounted)
					if p.diving:                         # the boots hit the floor: the quake
						p.diving = false
						quake(run, px, land)
					if gorilla and mounted:              # (0.86) the gorilla lands: the crates around it burst
						slam(run, px, land, M["slam"])
					if vy_in > LAND_SOUND_V and not thumped:
						run.events.append("touchdown")   # (0.89) a soft thud: his weight (the quake, the slam have theirs)
					for i in 5:
						part(run, px + rnd(-16, 16), land - 2, rnd(-140, 140), rnd(-70, -20), 0.3, Color("#f4f0e0"), rnd(4, 8), 0)
					if on != null:
						run.events.append("land")
					if p.buf > 0:
						_ground_press(run, px, mounted, M, spring)
			else:
				# strides per second: quicker as he speeds up, but never a blur
				p.phase += (1.75 + (minf(900, run.speed) - 360) / 600) * TAU * d * (1.4 if dashing else 1.0)
				if randf() < 0.25:
					part(run, px - 30, p.y - 2, rnd(-90, -30), rnd(-50, -10), 0.35, Color("#f4f0e0"), rnd(4, 8), 0)
		if run.lvl("lavaFloor") > 0:                 # (0.84) Sol de lave: the floor burns
			_lava_touch(run, px, fl, mounted)
		if dashing and randf() < 0.8:
			part(run, px - 20, p.y - rnd(5, 75), -300, 0, 0.25, Color("#ffd35c"), rnd(4, 8), 0)

		# --- the red spiders go up and down ---
		for o in run.obs:
			if o.osc > 0:                            # (0.74) a red lily pad: up and down over its two lines, all the time
				o.y = o.y0 + o.odir * o.osc * (0.5 - 0.5 * cos(run.t * TAU / LILY_SWING + o.ph))
			elif o.kind == "hover" and o.amp > 0:
				var gap = o.x - (px + HERO_HALF)         # (0.63) one way only, up or down, from y0 +- amp to y0 (the
				var k = clampf((gap - SPIDER_STILL_M * PPM) / (SPIDER_RUN_M * PPM), 0.0, 1.0)   # height the road laid,
				o.y = o.y0 + (1.0 if sin(o.ph) >= 0 else -1.0) * o.amp * k   # fair), reached SPIDER_STILL_M m before him
		# --- the rare floating things: they zigzag up and down; touched, they are his ---
		for it in run.bonuses:
			if it.x < run.cam + run.view_w - 30:
				it.x += run.speed * BRAKE_PACE * d          # once in sight, they fly on ahead of him at 75 % of his speed
			var fb = floor_at(run, it.x)
			var zk = fmod(run.t / BONUS_ZIG + it.ph, 2.0)
			it.y = fb - BONUS_LOW - (BONUS_HIGH - BONUS_LOW) * (zk if zk < 1 else 2 - zk)
			if it.gone or absf(px - it.x) > (52.0 if it.kind == "brake" else 40.0) * SIZE:
				continue
			var tall_b: float = MOUNTS[run.mount.kind]["tall"] if run.mount != null else (BALL_TALL if run.ball_on else HERO_H)
			if it.y < p.y - tall_b - 30 or it.y > p.y + 10:
				continue
			it.gone = true
			if it.kind == "urn":
				run.urns += 1
				run.urn_why.append("Trouvée sur la route")
				burst(run, it.x, it.y, Color("#ffd35c"), 22, 300)
			else:
				run.brake += run.own * BRAKE_SHARE              # 20 % of his speed, now
				burst(run, it.x, it.y, Color("#7fd8ff"), 16, 260)
			run.events.append(it.kind)
		run.bonuses = run.bonuses.filter(func(b_): return not b_.gone and b_.x > run.cam - UNLOAD)

		# --- mounts: the ones ahead wait to be touched, and may be missed ---
		if run.mount != null:
			run.mount.t += dt
			var time: float = MOUNTS[run.mount.kind].get("time", 0.0)
			if run.mount.until > 0:                  # (0.55) the Corne's rhino: as far as it said
				if run.dist >= run.mount.until:
					dismount(run, true)
			elif time > 0 and run.mount.t >= time:
				dismount(run, true)
		for it in run.items:
			var tame = run.lvl(it.kind + "Tamed")           # Dompté (each animal its own): it waits for him, and reaches out
			it.x += run.speed * MOUNTS[it.kind]["ahead"] * maxf(0, 1.0 - TAME_SLOW * tame) * d
			var f = floor_at(run, it.x)
			if it.kind == "dragonfly":
				var k = fmod((run.t + it.ph) / ZIG_PERIOD, 2.0)
				it.y = f - ZIG_LOW - (ZIG_HIGH - ZIG_LOW) * (k if k < 1 else 2 - k)
			if run.mount != null or absf(px - it.x) > TAME_REACH[mini(tame, TAME_REACH.size() - 1)]:
				continue
			var reach = false
			if it.kind == "gorilla":
				reach = p.y - HERO_H < f - PERCH + 24 + TAME_UP * tame  # up to the gorilla: a high jump
			elif it.kind == "rhino":
				reach = p.y > f - 50 - TAME_RHINO * tame           # the rhino: at its level, not over it
			else:
				reach = absf(p.y - HERO_H / 2 - it.y) < 64 + TAME_UP * tame   # the dragonfly: where it flies
			if not reach:
				continue
			var mt = Mount.new()
			mt.kind = it.kind
			run.mount = mt
			_unroll(run)                             # (0.73) on its back, never rolled up
			it.gone = true
			p.rotor = false
			p.flew = false
			p.hang = false
			p.vine_leap = false
			p.diving = false
			p.inv = maxf(p.inv, 0.5)
			if MOUNTS[it.kind].get("fly", false):
				p.ground = false
				p.plat = null
				p.vy = -200
				p.y = minf(p.y, floor_at(run, it.x) - 60)
			elif not p.ground:                       # caught in the air: they come down together
				p.vy = maxf(p.vy, 0)
				p.jumps = 1
			burst(run, it.x, p.y - 70, Color("#ffd35c"), 16, 260)
			run.events.append("mount")

		run.h = maxf(0, (floor_at(run, px) - p.y) / PPM)
		run.max_h = maxf(run.max_h, run.h)

		# --- obstacles ---
		var box = Box.new()
		box.l = (minf(px0, px) if dashing else px) - half   # the Esquive: all the way he went
		box.r = px + half
		box.t = p.y - tall + 6
		box.b = p.y - 2
		if gorilla and p.hang:                       # (0.86) hanging: its body under the vines, as drawn
			box.t = GORILLA_HANG[0]
			box.b = GORILLA_HANG[1]
		for o in run.obs:
			if p.ball != null:
				break                                # nothing reaches him in there
			if o.kind == "dart":                     # waiting beyond the edge, then the warning, then across in one go
				if o.state == "wait" and (run.fm != null or run.fm_due):
					o.gone = true                    # never a fonceur (or a missile) during a swarm
					continue
				if o.state == "wait" and o.x <= run.cam + run.view_w + 40:
					o.state = "warn"
					o.t = 0
					if o.lead > 0:                   # (19/12: it goes in time to meet him where it was drawn)
						o.lead = maxf(0.6, (o.meet - px) / maxf(run.speed, 1.0) - _cross_time(run))
					run.events.append("warn")
				if o.state == "warn":
					o.x = run.cam + run.view_w + 60
					var was_t = o.t
					o.t += d
					var lasts = o.lead if o.lead > 0 else DART_WARN
					var still = DART_WARN - DART_FREEZE
					if not o.aim:                    # (0.55) on foot: the height it was laid at, over his floor
						if was_t < still and o.t >= still and run.mount == null and not o.own and o.lead == 0:
							_dart_lane(run, o, px)   # (as it stops: a height that leaves him a way through)
						o.y = floor_at(run, px) - o.alt - DART_H / 2
					elif o.t < still:                # its "!" follows his height, then (0.54) stays still its last
						var alt = clampf(floor_at(run, px) - (p.y - tall / 2), DART_ALTS[0][0], DART_TOP)   # seconds
						var want = floor_at(run, px) - alt - DART_H / 2   # (lazily: it lags behind him, slowly)
						o.y = move_toward(o.y, want, minf(DART_TRACK * d, absf(want - o.y) * (1.0 - exp(-DART_LAG * d))))
					elif was_t < still and not o.own:   # (0.55) as it stops: never where the last one crossed
						var fl_ = floor_at(run, px)
						var a = fl_ - (o.y + DART_H / 2)
						if absf(a - run.last_aim) < DART_SPREAD:   # (the nearer to him of the two, off the last one's)
							var up = run.last_aim + DART_SPREAD * 1.6
							var down = run.last_aim - DART_SPREAD * 1.6
							var up_ok = up <= DART_TOP
							var down_ok = down >= DART_ALTS[0][0]
							a = up if up_ok and (not down_ok or absf(up - a) <= absf(down - a)) else down
							o.y = fl_ - clampf(a, DART_ALTS[0][0], DART_TOP) - DART_H / 2
					if o.t >= lasts:
						o.state = "go"
						o.alt = floor_at(run, px) - (o.y + DART_H / 2)   # (over the floor: a dip on the way changes nothing)
						if o.aim and not o.own:
							run.last_aim = o.alt
						run.events.append("dart")
				if o.state == "go":
					o.x -= DART_SPEED * d            # (0.61: at its own height, never along the ground's)
					if not p.ground and o.x < run.cam + run.view_w:
						o.air = true                 # (0.82) he jumped while it was on its way
					if not o.gone and not o.dodged and o.x + o.w < px - HERO_HALF - 10:
						o.dodged = true              # gone past him: one missile dodged (not the ghosts)
						if not o.ghost:
							run.events.append("missile")
							dir_say(run, "missile-saut" if o.air else "missile-sol")   # (0.82)
			if o.kind == "eagle":                    # (0.60) the eagle rushing along its line
				o.x += o.vx * d
			elif o.kind == "hail":                   # ... the storm's hail, falling slowly into the mist
				o.y += o.vy * d
				if o.y > GROUND + 40:
					o.gone = true
			if o.kind == "acid":
				o.x += o.vx * d
				if o.lob:                            # a blob in the air: where it lands, a puddle of acid stays
					o.vy += o.g * d
					o.y += o.vy * d
					var f = floor_at(run, o.x + o.w / 2)
					if o.y + o.h >= f:
						o.lob = false
						o.vx = 0
						o.x -= (ACID_PUDDLE - o.w) / 2
						o.w = ACID_PUDDLE
						o.h = 22
						o.y = f - o.h
						o.puddle = true
						for i in 10:
							part(run, o.x + rnd(10, o.w - 10), f - 6, rnd(-160, 160), rnd(-320, -80), rnd(0.3, 0.6), colour_of(["#a8ff3c", "#5cf25c", "#e8ffb0"]), rnd(5, 10), 1200)
						run.events.append("splash")
				elif o.ball:
					o.y += (o.lane - o.y) * minf(1, d * BALL_SETTLE)
				elif o.drop:                         # a drop from the sky: a small puddle where it lands
					o.vy += o.g * d
					o.y += o.vy * d
					var f = floor_at(run, o.x + o.w / 2)
					if o.y + o.h >= f:
						o.drop = false
						o.x -= 27
						o.w = 90
						o.h = 22
						o.y = f - o.h
						o.puddle = true
						run.events.append("splash")
			if not o.near_done and not o.gone and not o.fragile and not o.ghost:   # (12/12) how near he goes by it
				if p.inv > 0 or dashing:
					o.touch = o.touch or o.x + 6 < box.r + GRAZE_MAX * 3   # (blinking, or in an Esquive: no risk taken)
				_graze_track(run, o, box)
			if o.kind == "shroom":                   # (19/12) falling or running on it: thrown up
				o.squash = move_toward(o.squash, 0.0, d * 3.2)
				if p.vy >= 0 and p.y > o.y + 4 and p.y < o.y + o.h + 30 and absf(px - o.x - o.w / 2) < o.w / 2 - 8 \
						and run.mount == null and not run.ball_on and run.leap == null and not p.diving:
					bounce(run, o)
				continue
			if o.gone or o.x + 6 > box.r or o.x + o.w - 6 < box.l or o.y + 6 > box.b or o.y + o.h - 6 < box.t:
				continue
			o.touch = true                           # (12/12) touched: never a near miss
			if o.kind == "wall":                     # (0.87) the Brèches: the ball (or the Esquive, the boots) breaks
				var rolled = run.ball_on or dashing or p.diving   # through; on foot he crashes through it: a blow
				breach(run, o, rolled)
				if not rolled and p.inv == 0:
					hit(run, o)
					if run.dead:
						return
					break
				continue
			if o.kind == "spikes" or o.kind == "herse" or o.kind == "bramble":   # (0.87; 19/12) nothing breaks them; once hurt, he is let through
				if o.passed or p.inv > 0 or dashing:
					continue
				hit(run, o)
				o.gone = false
				o.passed = true
				if run.dead:
					return
				break
			if dashing and o.kind == "acid":
				continue                             # the Esquive passes through what cannot be broken
			if dashing or (p.diving and o.kind != "acid"):
				destroy(run, o)                      # broken by the Esquive, or crushed by the boots
			elif o.ghost:
				if not o.passed:
					o.passed = true
					burst(run, o.x + o.w / 2, o.y + o.h / 2, Color("#c9f3ff"), 6, 120)
			elif p.inv == 0:
				hit(run, o)
				if run.dead:
					return
				break
		# scenery that can be smashed, run past with Brise-tout, on the rhino, or in an Esquive
		if run.lvl("breaker") > 0 or dashing or M.get("smash", false):
			var from_x = (minf(px0, px) if dashing else px) - 50
			for dc in run.decor:
				var dcx = dc.x + DECOR_W / 2
				if not dc.broken and dcx > from_x and dcx < px + 50 and p.y > floor_at(run, dc.x) - 160:
					smash(run, dc)
		shots(run, d)                            # Fana de TNT: the sticks in the air
		if run.leap == null:
			followers(run, d, box, dashing)
		if run.dead:
			return
		if run.leap == null:
			boss(run, d)
			eagle(run, d)                        # (0.60) Histoire, the heights' guardian
			camp(run, d)
		if run.coop and run.mate != null and run.mate.get("b", false):
			_rescue_check(run, px, box, d, move)        # the partner's bubble: jump into it to bring him back
		# sinking into a hole on his last heart, with nothing to save him: that is the fatal moment
		if p.y > GROUND + 24 and not p.ground and last_blow(run) and run.mount == null and (not run.coop or run.race):
			for hp in run.pits:
				if px > hp.x0 - 60 and px < hp.x1 + 60:
					_fatal(run)
					break
		# fallen into a hole: a heart goes, and he is put back on the far side
		if p.y > GROUND + 150:
			var pit = null
			for hp in run.pits:
				if px > hp.x0 - 60 and px < hp.x1 + 60:
					pit = hp
					break
			if pit != null:
				run.cam = pit.x1 + 40 - run.sx
				p.y = GROUND
				p.vy = 0
				p.ground = true
				p.flew = false
				p.jumps = 0
			else:
				p.y = floor_at(run, run.cam + run.sx)
			p.inv = 0
			hit(run, null)
			if run.god:
				p.inv = 0.5
			if run.dead:
				return
	run.items = run.items.filter(func(it): return not it.gone and it.x > run.cam - UNLOAD)
	run.decor = run.decor.filter(func(dc): return dc.x > run.cam - 900)   # (0.65: wide pictures, kept until well off screen)
	run.hills = run.hills.filter(func(hl): return hl.x + hl.w > run.cam - 1300)   # (0.68: was 200: a hill's last picture,
	# which runs well past its stretch, vanished behind him)
	run.zones = run.zones.filter(func(z): return z.x + z.w > run.cam - UNLOAD or z == run.p.ball)
	run.obs = run.obs.filter(func(o): return not o.gone and o.x + o.w > run.cam - UNLOAD)
	run.plats = run.plats.filter(func(pl): return pl.x + pl.w > run.cam - UNLOAD)

	while run.terrain.size() > 2 and run.terrain[1].x < run.cam - 1500:   # (0.65: was 300: the scenery behind him lost its floor and vanished)
		run.terrain.pop_front()

	place_signs(run)
	# --- spawning ---
	var edge = run.cam + run.view_w + 200
	var obs0 = run.obs.size()
	var pits0 = run.pits.size()
	var spawned = 0                                  # (11/12) a bound, as in the loop above: a piece of road that
	while run.next_x < edge and not road_held(run) and spawned < 80:   # moved nothing on would hang the game
		spawn_pattern(run)
		spawned += 1
	_darts_vs_new(run, obs0, pits0)                  # (0.55) a flyer stopped where the new road asks otherwise

	for z in run.talk_zones:                         # Histoire: the guards start talking here
		if run.coop:
			if not z["on"] and run.cam + run.sx >= z["x0"]:
				z["on"] = true
				run.say_queue.append_array(z["lines"])
			continue
		# Alone: at their place the distance stops; they wait until nothing is left on the road, talk (a touch
		# for each line), and once they are done the road comes again from the right edge.
		if not z["on"] and run.dist >= z["at"]:
			z["on"] = true
			z["wait"] = true
		elif z["wait"] and road_clear(run):
			z["wait"] = false
			run.say_queue.append_array(z["lines"])
		elif z["on"] and not z["wait"] and not z["done"] and run.saying == "" and run.say_queue.is_empty():
			z["done"] = true
			run.next_x = maxf(run.next_x, run.cam + run.view_w + 60)
	# --- scenery change ---
	if run.coop and run.mode == "story" and run.cam + run.sx >= run.coop_zone_at:
		run.coop_zone_at = coop_next_mark(run.coop_zone_at)   # for two: a new place, its speed from here (the
		run.zone_t = run.pace_t                               # road laid it at this mark, see lay_speed)
		run.relic = 1
		run.glitch = maxf(run.glitch, 0.5)
		run.events.append("biome")
	var Z = ZONE_ENDLESS if run.mode == "endless" else ZONE
	if run.dist >= run.next_biome_at:
		run.by_mark = true                           # from now on the changes come with the distance marks
		run.next_biome_at = maxf(2 * Z, (floorf(run.dist / Z) + 1) * Z) if run.mode != "endless" else (floorf(run.dist / Z) + 1) * Z
		var at = run.cam + run.view_w + 400 + TRANS_AHEAD   # the new scenery starts ahead, off screen, and scrolls in
		at = maxf(at, run.pano_end + TRANS_CALM + 300.0)   # (0.86: past the Panos decided: one stays whole in its scenery)
		at = maxf(at, run.next_x + TRANS_CALM + 200.0)   # (past what is laid already: a stretch of the dungeon in
		var calm = Vector2(at - TRANS_CALM - TRANS_CALM_BEFORE, at + TRANS_CALM)   # two ran on behind the city's gate)
		if run.coop:
			pass                                     # (for two, spawn_pattern changed it already, at a place on the road)
		elif run.lvl("drunk") > 0:                   # Relique altérée: the next scenery only goes by, and this one comes back
			var sb = next_biome(run, run.biome)
			run.strip_biome = NEXT_BIOME[sb] if sb == SKY else sb   # (never the heights: no floor to run on)
			run.strip_x0 = at
			run.strip_x1 = at + RELIC_STRIP
			run.trans_calm = Vector2(calm.x, at + RELIC_STRIP + TRANS_CALM)   # (0.83: mist at both its ends)
		elif run.biome == 0 and next_biome(run, run.biome) == SKY:
			_cliff_begin(run)                        # (0.54) from the forest to the heights: a cliff, laid ahead
		else:
			run.prev_biome = run.biome
			run.biome = next_biome(run, run.biome)
			run.biome_x = at
			run.trans_calm = calm
		if run.mode == "story":                      # a new place: its own speed (ZONE_SPEED), gaining STORY_GAIN
			run.zone_t = run.pace_t
			run.brake = 0.0                          # (the hourglasses picked up count for one place)
		run.relic = 1
		run.glitch = maxf(run.glitch, 0.5)           # the relic flares: it is what moves the world
		run.events.append("biome")
	if run.strip_biome >= 0:
		if run.strip_x1 < run.cam + run.view_w and run.strip_x1 > run.cam + run.view_w - run.speed * dt * 1.5:
			run.relic = 1                            # the way back comes into sight: the relic flickers again
			run.glitch = maxf(run.glitch, 0.4)
		if run.strip_x1 < run.cam - 400:
			run.strip_biome = -1

	if run.leap == null:
		# --- scenery reacting as he runs past: it shivers and lets something go ---
		var cell = floori(px / PROP_CELL)
		for i in [cell - 1, cell]:
			var pr = prop_at(i)
			if pr == null or not REACTS.has(pr["kind"]) or pr["kind"] in PROP_GONE:
				continue
			var react: Array = REACTS[pr["kind"]]
			if run.touched.has(i) or p.y < fl - TOUCH_H or biome_at(run, pr["x"]) != 0 or not flat_at(run, pr["x"], PROP_CELL * 0.6):
				continue
			var cx: float = pr["x"] + 34 * PIXEL
			if px < cx - 20 or px > cx + 90:
				continue
			run.touched[i] = run.t
			if pr["kind"] == PROP_LANTERN:
				run.lanterns += 1                    # lit: counted (the escape's zone grows with them)
				run.events.append("lantern")
			for k in react[1]:
				part(run, cx + rnd(-40, 40), fl - rnd(60, 150), rnd(-50, 90), rnd(-150, -30), rnd(0.7, 1.4), Color(react[0]), rnd(4, 8), 90)
			run.events.append("shroom" if pr["kind"] == PROP_SHROOM else "rustle")
		for i in run.touched.keys():
			if run.t - run.touched[i] > 6:
				run.touched.erase(i)

		# --- monkeys in the vines: climb high enough under one and it waves back ---
		for m in run.monkeys:
			if m.seen < 0 and absf(px - m.x) < 70 and p.y < GROUND - MONKEY_H:
				m.seen = run.t
				run.events.append("monkey")
				burst(run, m.x, 150, Color("#ffd35c"), 10, 200)
	run.monkeys = run.monkeys.filter(func(m): return m.x > run.cam - UNLOAD)

	# --- coins and gems ---
	var reach: float = MAGNET[run.lvl("magnet")]
	var mm = run.lvl(run.mount.kind + "Magnet") if run.mount != null else 0   # the mount's own Aimant
	if mm > 0:
		reach = maxf(reach, MOUNT_MAGNET[mini(mm, MOUNT_MAGNET.size() - 1)])
	var cy = p.y - (20.0 if p.ball != null or run.ball_on else 40.0)
	var grab_w = 0.0
	var grab_h = 0.0
	if run.mount != null and MOUNTS[run.mount.kind].has("grab_w"):
		grab_w = MOUNTS[run.mount.kind]["grab_w"]
		grab_h = MOUNTS[run.mount.kind]["grab_h"]
	var tall_now = MOUNTS[run.mount.kind]["tall"] if run.mount != null else (BALL_TALL if run.ball_on else HERO_H)
	for c in run.coins:
		if run.bubble:
			break                                    # floating: he picks up nothing
		if c.tight != "" and p.ball == null:
			continue                                 # inside a tight place: for the ball only
		if c.blast and not c.toss:                   # it landed before the road under it was laid: it follows the floor
			var under = floor_at(run, c.x) - 40
			if under < c.y - 1:
				c.y = under                          # a ledge was built there: up on it
			elif under > c.y + 1:
				c.toss = true                        # a hollow: it drops in
				c.tvx = 0
				c.tvy = 0
		if c.toss:                                   # thrown by the blast: it falls, bounces lower each time, then stays
			c.tvy += 1000 * d
			c.x += c.tvx * d
			c.y += c.tvy * d
			var f = floor_at(run, c.x) - 40
			if c.y > f and c.tvy > 0:
				c.y = f
				c.tvy *= -0.45
				c.tvx *= 0.55
				if c.tvy > -70:
					c.toss = false
		var dx = px - c.x
		var dy = cy - c.y
		var dist = sqrt(dx * dx + dy * dy)
		if c.loot >= 0:                              # out of a crate: thrown up and ahead, then drawn to the hero
			c.loot += d
			if c.loot < 0.32:
				c.vy += 1500 * d
				c.x += (c.vx + run.speed) * d
				c.y += c.vy * d
				continue
			if dist >= 44:
				c.x += dx / dist * 1000 * d + run.speed * d
				c.y += dy / dist * 1000 * d
				continue
		var caught = false
		if dashing and c.x > minf(px0, px) - COIN_HALF and c.x < px + COIN_HALF and c.y < p.y + COIN_UNDER and c.y > p.y - tall_now - COIN_TOP:
			caught = true                            # the Esquive went through it
		elif grab_w > 0:                             # a mount's own reach
			caught = absf(dx) < grab_w and c.y > p.y - grab_h and c.y < p.y + 10
		elif p.ball != null or run.ball_on:
			caught = absf(dx) < COIN_HALF and c.y < p.y + BALL_UNDER and c.y > p.y - BALL_REACH
		else:
			caught = absf(dx) < COIN_HALF and c.y < p.y + COIN_UNDER and c.y > p.y - tall_now - COIN_TOP
		if caught:
			c.gone = true
			if c.heart:                              # a life back, or its worth in gold when none is missing
				if run.lvl("speedo") > 0 and run.speedo_loss > 0:   # (0.84) Compteur: a blow's speed back
					run.speedo_loss = maxf(0.0, run.speedo_loss - SPEEDO_HIT)
				elif run.hearts < run.max_hearts:
					run.hearts += 1
				else:
					add_gold(run, HEART_GOLD)
				run.events.append("heart")
				burst(run, c.x, c.y, Color("#ff6b8a"), 14, 260)
			elif c.gem != "":
				add_gold(run, GEMS.get(c.gem, 10))
				run.gems += 1
				run.events.append("gem")
				burst(run, c.x, c.y, Color({"y": "#ffe36a", "r": "#ff6b6b"}.get(c.gem, "#5cc8ff")), 10, 220)
			else:
				add_gold(run, 1)
				run.events.append("coin")
				if run.speedo_loss > 0 and run.lvl("turbine") > 0:   # (0.84) Compteur + Turbine: picking up heals
					run.speedo_loss = maxf(0.0, run.speedo_loss - SPEEDO_COIN)
				burst(run, c.x, c.y, Color("#fff3a8"), 4, 150)
			continue
		if dist < reach:
			c.x += dx / dist * 700 * d + run.speed * d
			c.y += dy / dist * 700 * d
	run.coins = run.coins.filter(func(c): return not c.gone and c.x > run.cam - UNLOAD)
