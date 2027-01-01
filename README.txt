AGENT 64 — ALPHA 2.3 | QUICK PLANT
Godot 4.8 / Windows 64-bit

INSTALL (FULL CUMULATIVE PROJECT)
1. Close Godot and the game.
2. Extract this ZIP directly INTO your existing Agent64_09 game folder,
   where project.godot and main.gd already exist. Alternatively, extract
   to a fresh Agent64_23 folder: all scripts, textures and audio are included.
3. Choose Replace the files in the destination when Windows asks.
4. Reopen project.godot and press F5.
   The title screen now says AGENT 64 — ALPHA 2.3.
5. Continue your saved campaign or choose a new mission.
   Campaign files use the existing Godot custom user directory Agent64.
   Older city IDs, inventory, field missions and active source are retained.
   A completed 18-city campaign keeps its main victory and 18 secured cities;
   the expanded 30-city nationwide cleanup is reopened.
No previous update or separate asset pack is required. This distribution
does not contain editor caches, player saves or a Windows executable.

QUICK PLANT (NEW IN 2.3)
- Spacebar plants one crystal immediately at the agent's feet while on
  foot. P remains an alternative key; right-click still walks to the
  clicked location and plants there.
- Instant planting cancels pending click-to-move and click-to-plant
  orders. Key repeat is ignored, and a blocked planting spot or empty
  inventory never spends a crystal.
- Space still skips the train montage from either the exterior view or
  cabin. Boarding, arrival, the map, journal and pause menu do not plant.
- The F1 command reference and starting hint describe the new key.
- Existing saves, cities, graphics, audio and other gameplay remain intact.

GREAT AMERICAN RAIL NETWORK (NEW IN 2.2)
- 30 cities and 43 bidirectional schematic railway links. New stations:
  Portland, Sacramento, Las Vegas, Phoenix, Albuquerque, Dallas, Houston,
  New Orleans, Memphis, Nashville, Charlotte, Buffalo.
- All new stations have a unique regional skyline and field mission.
  Desert stations feature cacti and mesas; the coastal and river districts
  have their own color palettes and waterfronts.
- N opens the rail map. Click a city node or a destination list entry.
  Click NEXT/PREV (or Page Down/Page Up) for the second page. Arrow keys
  cycle through all options. L switches local/express. T or Enter boards.
  The map shows the selected region, infected passengers inbound,
  immediate service availability and highlighted automatic connections.
- Platform 1 remains dedicated to scheduled commuter services. Express
  trains use a separate Platform 2, accessed via a reserved end crossing
  during automatic boarding. Manual free walking remains within the
  station and city walkable areas.
- Local single-deck trains, streamlined express cars and panorama
  double-decker cars. The train montage features regional city, mountain,
  desert, forest and waterfront dioramas, animated scenic railway crossing
  gates and a passing background freight consist. Gates and freight are
  cosmetic and not an additional playable traffic system.
- The original train jingle and explorable cabin (I) remain. Space skips
  the montage; arrival shows the destination district and plays a chime.
- Infected commuter transfers and remote outbreaks include the new cities.
  Previously uninfected destinations do not receive free starter crystals.
  The 30-city field journal (J) and national cleanup progress are expanded.
- All train routes and timetables are fictional gameplay abstractions.
  Regional landmarks are original stylized procedural geometry.

STREETS ALIVE (NEW IN 2.1)
- Rebuilt original character geometry with smooth oval-section torso,
  coat and limb profiles, twelve visual wardrobe styles, six or more
  body proportions, varied hats and hairstyles, facial details, glasses,
  seams, buttons and hand-attached commuter luggage. The agent retains
  his recognizable dark outfit, adding purple uniform details, a wrist
  scanner and field pouches. No external character assets are required.
  Each recorded passenger appearance ID deterministically selects the
  new outfit and face, so returning passengers and restored saves retain
  their identity. Existing older saves receive the new visual models.
- Speed-responsive walking/running, eased visual turns, bending knees,
  heel and hand motion, blinking, breathing and subtle idle gestures.
  Infected people retain their purple glow and hunched reaching gait.
  Curing restores normal materials. No gameplay positions, speed rules,
  infection rates, crystal costs or train schedules are changed.
- Visual gestures for planting, collecting, treating, pushing and
  staggering, plus ticket counter and platform waiting movements.
  A gesture does not delay an action, freeze input or alter inventory.
- Animated seated background travelers in the train cabin and a
  uniformed conductor. Station clerks use their own idle gesture.
  The cabin's decorative characters are not extra simulated residents.
- Twelve baked articulated clothing surfaces per character, with a
  hidden blink surface, shared primitive meshes, and a bounded cache of
  48 character geometry entries for repeat visitors. Low preset also
  hides decorative sidewalk walkers; citizens in the playable area
  remain. The OpenGL Compatibility renderer is still the default.
- The controls, three save slots, graphics settings, both rail service
  modes, map, clinic screening, hotel storage and train jingle remain.
  Testing is headless in Godot 4.8; visual quality and actual frame rates
  on the Windows GT 730 remain for playtesting.

OPERATION LOCKDOWN (FROM 2.0)
- NEW: three independent save slots. On the title screen choose SAVE SLOT
  1, 2 or 3 before starting or continuing. Slot 1 uses the original save
  and backup without moving or deleting them. Each slot can hold either
  Campaign or Endless. Confirmation only overwrites the selected slot.
  F2, hotel saves and arrival autosaves write to the active slot.
- NEW: graphics and window size buttons on title and pause menus.
  Low disables sun shadows, reduces rain to 450 particles, hides moving
  street traffic and caps at 30 FPS; Balanced restores the familiar
  visuals (1800 rain particles) at a 60 FPS cap; High increases rain
  detail (2400). The window cycles 960x540, 1280x720, 1600x900 and
  1920x1080. Settings persist separately from campaigns. Low is the
  recommended starting preset on older GPUs. The Compatibility renderer
  remains in use; actual GT 730 frame rates need Windows playtesting.
- EXPRESS is the default: T still boards to any selected destination
  with automatic connections, just like 1.9. Open the map (N) and press
  L, or click the EXPRESS/LOCAL button, to select scheduled Local service.
  Local serves adjacent cities only. Choose a neighbor, close the map,
  watch the next-service board, and press T when the correct train's
  doors open. Once boarding is accepted the train waits for the agent.
  If you don't want to wait, use Express instead. The train montage and
  original jingle are unchanged. The selection is saved.
- CLINIC SCREENING: in East Market's First Aid clinic, stand by the
  screening marker and press G. Three crystals power 75 seconds of
  fictional departure screening. Infected citizens cannot leave this
  city by local or background-simulated rail transfers while active.
  Healthy riders and incoming trains can still travel. No citizen is
  deleted, automatically cured, or made immune. Cure them yourself.
  An active screen counts down elsewhere too, during local gameplay or
  exterior travel; it freezes on the pause screen, map, journal and
  cabin. Local HUD and platform sign show remaining time.
- Red rings on the rail map indicate hotspots (6+ infected, including
  inbound). Green outer rings indicate active screening. Infection and
  reinfection still follow the existing actual passenger simulation.
- HOTEL LOCKER: inside the City Hotel, near the locker marker, press X
  to store up to 5 crystals and Z to withdraw up to 5. Storage is
  specific to that city and campaign slot; there is no free stock.
  Press G at the hotel desk separately to save. Near one planted cluster,
  a compact label shows base harvest value and growing/mature state.
  Bonus equipment rewards remain separate.
- Some real alighting commuters now pause briefly at reserved platform
  waiting spots. Crystal lure and pushing can interrupt the waiting.
  Existing ticket desk, infection, immunity and boarding remain active.
- Later Endless waves now have faster pulses (minimum half the starting
  interval) and a larger pulse radius (up to 8 m); normal Campaign
  retains its original pulse mechanics. Each city has regional hotel
  signage and a different original civic-park sculpture design family.

BEYOND DOWNTOWN (FROM 1.9)
- Walk through the station's east gate into East Market, then use the
  signed Downtown gateway at the market's far east edge. Every city now
  includes a walkable City Hotel, Platform Cafe and Civic Park with a
  fountain, trees, paved paths and regional building colors. The new
  buildings have real doorways, solid furniture and independent cutaway
  roofs. Point-and-click, arrow movement, planting, radar and train
  boarding continue working in the larger area. Fresh campaigns place
  one of the original residents in the park; older residents retain
  their saved positions. Station staff are decorative, not infectable
  residents or additional passengers. A new station-service chime
  accompanies arrival announcements. The train montage jingle is intact.
- Press G at the hotel desk to save your campaign. At the cafe bulletin,
  G gives the current local infection report. Neither adds free crystals.
- Planted crystals now show a seed (under 3 seconds), growing sprouts
  (3–10 seconds), and full spikes with a rotating maturity marker
  (10+ seconds). Growth visuals restore correctly from saves; the
  actual harvest calculation and crystal attraction rules are unchanged.
- The FuzzBomb features an original mechanical chassis, orbiting energy
  ring, expanding pulse, and nearby pulse cue. The radar points toward
  an active source even when outside scanner range. Campaign uses the
  familiar fixed source site; Endless randomly selects one of six
  reachable sites in the active city. Every new wave picks a different
  city and site, and the current site is saved.
- The station atmosphere now automatically cycles daylight, twilight
  and night over four minutes of active local gameplay. R toggles rain
  and holds automatic weather for 90 seconds; Y cycles automatic lighting,
  locked daylight and locked night. These settings survive Save/Continue.
  Pause, map, journal and rail travel freeze the local atmosphere.
  Compatibility renderer, original game assets and save directory remain
  unchanged. The new geometry is batched to reduce draw calls, but exact
  performance on individual Windows graphics cards has not been tested.

OUTBREAK ON THE MOVE (FROM 1.8)
- New campaigns start with infections in Detroit, Chicago and the active
  outbreak-source city. Most cities begin healthy; infection can reach
  them by rail. Existing campaigns retain the previous starting baseline.
- Infected residents now actively approach nearby susceptible residents
  when unobstructed. Contact spreads the fictional infection according to
  difficulty. Cured immune citizens remain protected.
- Every 14 seconds of active station gameplay or exterior train montage,
  unloaded cities simulate contact infections and an independent train
  transfer. Arriving remote travelers join the resident records; travelers
  heading to your station wait for a visible passenger service. Individuals
  keep their appearance, infection and immunity. A formerly secured city
  can become infected again. The map shows total infections, outbreak
  colors and the last infected rail transfer; unvisited healthy cities are
  unconfirmed until visited. Pause, map, journal and cabin exploration
  freeze this simulation. This is a bounded schematic simulation, not
  multiple simultaneously rendered cities. Remote planted crystals are
  kept but are not consumed by the background model.
- All new destination stations are free of scattered crystal deposits.
  Detroit still has three initial deposits and the selected starting stock.
  Cultivate your own crystals, use the optional equipment and field
  operations, or collect the single +4 supply pickup in each Rail Supply
  shop (G). Player-planted clusters persist on revisits. Existing deposits
  already saved in older campaigns are retained rather than deleted.
- Train passengers carry original suitcases or briefcases. Some arrivals
  actually walk to an available ticket desk, wait and receive a ticket.
  Crystal lures and pushing can interrupt these visits. Major stations can
  unload four travelers and attempt a third boarder per service. These
  tickets are NPC activity, not a new cost or inventory requirement for
  the player. The station queues reset on reloading; the travelers persist.
- Title screen MODE button: choose Campaign or Endless before starting.
  Campaign retains the existing New York FuzzBomb and final nationwide
  goal. Endless begins with an outbreak source in a random non-Detroit
  city; neutralizing it awards half the current crystal cost (rounded
  down, minimum five), relocates the active source to another city and
  begins a new wave. Each wave costs two additional crystals, capped at
  24 extra. Source defeats and wave count are displayed and autosaved.
  The new source creates a small outbreak without removing immunity from
  cured citizens. There is no final victory or competitive leaderboard
  in Endless. Previously neutralized sources cannot generate new pulses.
  The current source city is visible on the HUD and map. F nearby
  neutralizes it; the cost is shown in the HUD.
- Your current save stays in its original Campaign or Endless mode.
  Choosing Start New Mission asks before replacing an occupied slot.
  As of 2.0 each of three slots has its own verified previous-save backup.
  F1/H and all other controls, maps, buildings and original jingle remain.

HUD CONTROLS TOGGLE (FROM 1.7.1)
- The large key-command reference starts collapsed on new and older saves.
- Press F1, or click the Show controls / Hide controls button at the
  bottom of the mission HUD, to expand or collapse the command list.
- The HUD shrinks when collapsed, freeing space and mouse navigation.
  Crystals, infections, objectives, train status and location remain visible.
- Your choice stays in effect across city changes and pause/resume, and
  is remembered on F2 save, save-and-exit and train arrival autosave.
- H still independently toggles the infection radar.

ALL ABOARD! (FROM 1.7)
- Watch trains depart, arrive and open their sliding doors according to
  the live service countdown on the HUD and platform board. Doors remain
  open for 19 seconds during local services. Passengers walk onto and off
  the platform through the actual doors. T still calls your express train
  immediately and routes you to it.
- Both susceptible healthy and infected citizens seek player-planted
  crystals. Healthy citizens consume a cluster; infected citizens take
  one to cure themselves. Cured immune citizens leave crystals alone.
  Natural crystal deposits remain reserved for the player.
- Hold Shift while moving with arrows or left-click to push nearby
  passengers in your direction and briefly distract them from crystals.
  Push toward an open train door from the platform to direct a passenger
  back aboard. Closed doors and scenery remain solid.
- Citizens who board a local service actually travel to a connected city.
  Infected passengers can introduce an outbreak at the destination.
  Passenger manifests and infection status are saved. The local service
  timer restarts on load; no unfinished boarding animation is persisted.
- During the train montage, press I to explore a furnished two-car
  cutaway interior, using arrows or left-click to move along the aisle.
  Walk to the conductor terminal in the forward car, then press G for
  a destination briefing including the waiting infected passenger count.
  Interior passengers are decorative; the exterior journey clock and
  jingle pause while you explore. I resumes the montage and Space
  completes travel from either view. No inventory changes in the cabin.

BEYOND THE STATION (FROM 1.6)
- Walk through the East Market gate at the east edge of the original
  station plaza (near x=21, z=4). Follow the sign or HUD prompt.
- A new 15.5 x 21 metre pedestrianized commercial block in each of the
  30 cities have paving, a crosswalk, fences, regional building colors,
  a rail supply shop and a first-aid clinic (36 walk-in interiors total).
- Walk through the actual open shop doors. Roofs and high walls cut
  away automatically when you enter or they obscure your character.
  Walls, counters and the district boundary are solid. Arrow keys,
  left-click navigation, right-click crystal planting, and infected
  citizen pathfinding work throughout both the station and the market.
- Look for the cyan crystal supply in Rail Supply and the mint kit in
  First Aid. Approach and press G: +4 crystals and one emergency medkit
  respectively, once per city. Press K near an infected citizen to use
  a kit. Existing field-cache kits are used first. Claims and kits are
  saved and cannot be farmed by leaving or reloading.
- On newly generated cities, two of the existing residents begin in the
  market. Existing saves preserve their original resident positions.
  Background rear-street traffic is still decorative; no vehicle hazards.
- The infection radar shows both shop doorways and new supplies (+ signs
  in cyan/mint) when within range. T auto-routes back to your train from
  inside either shop. This is a compact block, not a full open-world city.

TRAIN JOURNEY MONTAGE (FROM 1.6)
- Board the train as before, watch it depart, and enjoy a new 10-second
  original instrumental retro-electronic jingle and 3D train journey.
- A locomotive and three existing detailed silver carriages travel past
  moving scenery with parallax hills, trees, tracks and small buildings.
  The overlay shows the origin, destination, selected rail connections,
  moving route marker, leg count and progress bar. Station announcements
  appear on screen. The existing departure sound remains.
- The jingle naturally fades in the final seconds. Press Space during
  the montage to skip directly to the usual arrival animation. M mutes,
  Esc pauses the journey, and resume continues from the same point.
  Arrival restores the station camera, HUD and ambience and autosaves.
- The jingle is included as raw audio/journey.ogg, with no editor import
  required. Audio uses the existing Compatibility-friendly loader.

FIELD OPERATIONS (FROM 1.5)
- Each of the 30 cities contains one optional field assignment: calibrate
  relay beacons, retrieve research cases, report and contain outbreaks,
  or cultivate crystals. Rewards range from 5 to 9 crystals per assignment.
- Walk near an amber mission marker and press G. Containment assignments
  also require a secured city. If an active source is present, deactivate it first.
- Cultivation assignments require two personally planted crystal clusters
  harvested after at least 10 seconds. Cures using a planted lure do not
  count as personal harvests.
- One mint-colored equipment cache is available per city. Press G nearby.
  Radar amplifier: permanent +3 metres of scanner range (up to 31m).
  Emergency medkit: press K within 2m of an infected citizen to cure them
  without spending crystals; the medkit is consumed only on a cure.
  Growth stabilizer: +2 crystals on the next personally harvested planted
  cluster aged 10 seconds or more. Consumed automatically on that harvest.
- The field operations card shows your current objective, progress, nearest
  marker and equipment. Amber diamonds on radar indicate mission targets,
  mint diamonds indicate caches. Markers outside range show a direction
  on the radar rim. H hides the radar and moves the operations card up.
- J opens the full 30-city journal. It pauses the outbreak and movement.
  J or Escape closes it. Completed assignments and caches stay claimed.
- New planted crystals visibly grow, rotate and display orbiting cyan
  sparks once mature at 10 seconds. Cured citizens emit a green pulse.
- Platform signs, four moving street vehicles and two animated decorative
  sidewalk pedestrians enhance the city atmosphere. Background pedestrians
  are not part of the infection simulation; rear streets remain scenery; the east market is now playable.
- All operations are optional; you can still travel or complete the main
  objective without completing them. F2 and arrival autosaves retain them.

POINT & CLICK (FROM 1.4)
- LEFT mouse click a clear spot: the agent walks there via the station's
  collision-aware path. A cyan destination ring and dotted path show
  the order. The route includes open doors and goes around walls.
- RIGHT mouse click a clear spot: the agent walks to the clicked location
  and plants one crystal on arrival. Amber markers identify plant orders.
  Inventory is deducted on successful planting only. Click another spot
  or use the arrow keys to cancel an unfinished order. Press Space or P to plant
  at your current position as before.
- Infected residents detect player-planted crystal clusters within
  approximately 6.5 metres, navigate to them, consume one cluster and
  cure themselves. The cured resident becomes immune immediately.
  Natural unplanted crystal deposits remain available to the player.
- A planted crystal is a strategic choice: let it grow and harvest it
  yourself, or allow an infected citizen to consume it for a cure.
  A single planted cluster cures exactly one resident regardless of age.
  Direct C-key cures keep their normal difficulty-dependent cost.
- Infection radar (H toggles): purple infected, green healthy or immune,
  cyan natural crystal deposits, gold player-planted lures. The display
  starts with a 13-metre local range, follows camera rotation, and is hidden while
  traveling, in menus or viewing the railway map.
- Saves retain planted crystals and cured citizens. Pending click orders
  are intentionally cancelled on travel/new campaign/Continue.
- All original arrow-key, station, train and map controls still work.

AMERICAN SKYLINES (FROM 1.3)
- All 30 cities have their own regional color palette, station masonry/
  glazing, sky and sunlight tones, skyline and district plaque.
- Detroit: Art Deco tower; Chicago: twin-antenna skyscraper;
  New York: stepped spire skyscraper; Cleveland: terminal clock tower;
  Pittsburgh: golden bridge; Philadelphia: ornate civic clock tower;
  Boston: red-brick clock hall; Washington: domed capitol;
  Atlanta: pointed glass tower; Miami: pastel Art Deco hotel;
  St. Louis: steel gateway arch; Kansas City: crown tower;
  Denver: mountain skyline; Salt Lake City: granite spires;
  Los Angeles: palms and hills; San Francisco: red suspension bridge;
  Seattle: needle observation tower; Minneapolis: glass crown skyscraper.
- Rear city streets have moving decorative cars, sidewalks, street lamps, crosswalks
  and region-specific palms, pines, cypress, deciduous trees and terrain.
- Landmarks are original compressed-scale 3D interpretations, not exact
  architectural models, photoreal asset scans or real geography.
- The skyline and rear street remain decorative. Alpha 1.6 adds the
  playable east market adjoining the station grounds.
- Zoom out with the mouse wheel and rotate Q/E to view the skyline.
  Tall scenery automatically hides if it might block the agent.
- Static geometry is grouped in GPU-instanced batches without added shadow
  passes. No new image or sound downloads are required.

STREET LIFE (FROM 1.2)
- Agent: detailed dark suit, fedora, purple trim, field backpack, belt,
  lapels, hand and facial features.
- Six civilian outfit roles with stable city/resident identities: office
  commuter, hoodie, overcoat, knit cap, rail employee and traveler.
  Varied skin tones, hairstyles, accessories and body proportions.
- Articulated knees, ankles, elbows, head and arms; smoother idle-to-walk
  blending and separate normal/infected gaits.
- Infected residents retain outfit geometry, with purple-tinted clothing,
  glowing eyes, an identification ring and a hunched reaching animation.
  Curing them restores their normal appearance.
- Character details are combined into vertex-colored meshes for fewer
  body draw surfaces. No new external models, textures or audio required.
- Mouse wheel zooms in to inspect characters. Q/E rotates the view.
- The original movement and cure rules are retained.

OPEN STATIONS (FROM 1.1)
- Walk into the central ticket-hall entrance of all 30 stations.
- Roof and high walls cut away automatically when they obscure the agent.
- Hall furniture, planters and kiosks are solid obstacles; the camera
  follows you. Expanded 44 x 32 m grounds.
- T plans a clear route from inside the hall to your selected train.
- New/unvisited stations have some indoor passengers; starter deposits are only in Detroit.
- Existing saved positions/inventory/progress are retained; positions
  obstructed by scenery are moved to safety.

DIFFICULTY
CASUAL: Start 15 crystals; cure 1; disable FuzzBomb 15; slower spread,
        fewer initially infected; longer bomb pulse interval.
STANDARD: Start 8 crystals; cure 2; disable FuzzBomb 25; baseline cure and source prices.
CHALLENGE: Start 6 crystals; cure 3; disable FuzzBomb 35; faster spread,
           more initially infected; shorter bomb pulse interval.

SAVE / CONTINUE
- Start a new campaign from the title screen (confirm when replacing a save).
- F2 saves at a station. Escape opens pause, with Resume / Save Campaign /
  Save & Return to Title / Save & Exit Game.
- The game autosaves on every completed train arrival and each Endless source defeat.
- Continue Saved Mission restores the current city, inventory, cured
  citizens, all visited outbreaks and planted crystals, FuzzBomb and
  victory state, difficulty, camera, weather, selected destination, mute,
  field operations, equipment, market supply claims, clinic kits, passenger transfers, manifests, the controls visibility choice, background
  population records, simulation clock, mode, source location and waves.
  Older saves start with fresh optional features without losing progress.
- The local save uses user://agent64_campaign_v1.save, with a verified
  previous-save backup. User files are independent of the project folder.
- Saving mid-journey is disabled; resume and finish arrival to save.
- Previous 0.9 versions did not save across sessions; begin a new campaign.
- Safe, versioned serialized value data with checksum; no object deserialization.

CONTROLS
Left-click     Walk to clicked clear spot
Right-click    Walk to clicked clear spot and plant one crystal
Arrow keys     Move (cancels click orders) / navigate map selection
Shift + move   Push nearby passengers, including toward open train doors
F1             Show / hide key-command reference (also clickable)
H              Toggle infection radar
G              Interact with nearby objective, cache or shop supply
K              Use one emergency medkit (field cache or clinic kit)
J              Open / close field operations journal (simulation pauses)
N              Open / close nationwide map
T              Board chosen train immediately (auto-walk + sliding door)
I              Switch between train interior and exterior during journey
Space          Plant crystal at feet on foot; skip train journey in transit
Enter          Board selected train while map is open
Escape         Close journal/map, or pause/resume mission
Q/E            Rotate camera
Mouse wheel    Zoom
P              Alternative plant-at-feet key
C              Cure nearby infected citizen (cost depends on difficulty)
R              Toggle daytime / rainy night
F              Disable active FuzzBomb (cost on HUD, by difficulty/wave)
M              Toggle all sound
F2             Save campaign at a station

MISSION
Campaign: disable the New York FuzzBomb and clear the local outbreak
for the main objective. Optional full campaign: secure all 30 cities.
Endless: follow and neutralize successive outbreak sources, collect the
reward, and continue containing infections as the next wave begins.
Choose any of the 29 other cities from the map; automatic connections are
represented in a ten-second journey montage.

VALIDATION
Godot 4.8 headless: 624 assertions across the core, input, field operations,
district/journey, local rail, HUD controls, outbreak, downtown, lockdown,
character, rail-network and spacebar-control suites. All 870 ordered city pairs verified
connected, plus all 30 actual city visits and nationwide victory. Alpha 2.2 navigation
stress checked 937 valid positions with no failures; 300-second outbreak
stress passed with unique passenger identities. Independently migrated an
actual Alpha 2.1 completed 18-city save into the new network: stock, main
victory and the 18 secured cities were retained. Compatibility renderer
remains enabled. Actual visual appearance, sound playback and Windows
GT 730 frame rate cannot be verified by headless testing.
