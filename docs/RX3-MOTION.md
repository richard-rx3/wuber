# Wuber RX3 motion

Every animation in 4.7.0 is finished code. Keep it, call it, and add to it with the same
tools. Don't redraw it, and don't rebuild it from a picture or an older design pack.

Check it with `lua5.1 tests/local/film.lua`. It replays 33 moments in both layouts and
compares every moving picture, number, colour and turn with `tests/local/film.txt`. If it
fails, put the motion back. `--write` accepts a new look and is the owner's decision.
`lua5.1 tests/local/covered.lua` then checks that no word ends up under a shape.
`lua5.1 tests/local/pictures.lua` checks that pictures keep their light in every theme and
are loaded before they move.

## The tools

| Call | Use |
| --- | --- |
| `M.Bind(key,to,kind,fn)` | A value that springs to a new target. `fn` paints it. Name the key after the thing ("marker Mira Dusk"), never after a widget. |
| `M.Kick(key,x,v,kind,to)` | Start a spring from a place or with a push. Hops, tips, page slides. |
| `M.Mark(name)` then `M.Run(name,seconds,wait,fn)` | A move that plays once after an event. `k` runs 0 to 1. |
| `M.Since(time,seconds,fn)` | The same, counted from a moment you already have, such as `row.at`. |
| `M.Free(key,seconds,fn)` | Light that outlives a redraw. |
| `M.Every(fn)` | Each frame while `fn` returns true. Only for the turning seal and the time line. |
| `K.Mover(region,x,y)` | Moves a region in page units. |
| `M.Warm(frame,files)` | Loads pictures before a move needs them. WoW leaves a new picture blank for its first frame. |
| `K.Portal(region)` | The portal in the theme's colour. |
| `K.Num`, `K.Check`, `K.Slab`, `K.Toggle`, `K.Btn` | Rolling number, self-drawing check, stretching mark, switch, and a button that already presses, lights and hovers. |

`M` is `RX3/Motion.lua`, `K` is in `RX3/Interface.lua`, and the imp, seal, clock, tray and
flying light are in `RX3/Art.lua`.

| Spring | Speed, damping | For |
| --- | --- | --- |
| press | 52, 1 | Finger down, hover |
| release | 30, .5 | Finger up |
| slide | 24, .78 | Marks, clock hand, numbers, dial |
| page | 22, .95 | Seal and time line, the imp's walk, the far edge of a mark |
| pop | 25, .52 | Checks, badge, island, portal |
| set | 20, .8 | Anything kicked: page slide, new marker, tray, join nudge |
| soft | 14, .9 | Shift ring |
| throw | 13, .72 | A stack landing on the tray |
| hop | 17, .62 | The imp's hop |

## Every moment

| Moment | What moves | Where |
| --- | --- | --- |
| Page change | The page slides 20 units and fades from 72%. The window only fades, from 70%. Title-bar icons, tabs and the hint line stay still (`U.bar`). | `U.Draw` |
| Find drivers | No slide: Ride is one page. The seal rises 58 units with its time line and portal. The imp spins into it. The number fades in after 0.3 s. The seal turns while drivers can answer. | `phoneDrivers` |
| A driver answers | Next frame, not next beat. The portal shuts, runes become minutes, the marker grows with seven sparks, the row slides in 14 units in 0.24 s, the imp holds up a letter for 0.34 s, then points. | `onReply`, `clockFace`, `phoneRows` |
| Pick a driver | The hand, the imp's arm and the marker move together. The row's mark slides under the other rows. | `clockFace`, `phoneRows`, `A.Imp` |
| Request | Light flies to Your request and breaks into nine sparks, 0.62 s. Phone only. | `asked` in `Network.lua`, `A.Fly` |
| Tabs | The mark stretches towards the tap. The tab's picture plays 28 frames once. The Eats sign swings. A finger dips the picture 2 units. | `phoneTabs`, `tabPicture` |
| Title bar | Icons bounce for 0.45 s. The gear turns a quarter, the question mark shakes. | `iconButton` |
| Any button | The face drops onto its lip. A ring of light spreads from the tap for 0.36 s inside the round corners. | `K.Btn`, `ripple` |
| Riders ahead, minutes | The dial's arcs, or the window's line, sweep to the new wait. Numbers roll. | `dial`, `A.Line`, `K.Num` |
| I'm ready | A disc spreads from the tap. The check draws itself. | `confirm`, `K.Check` |
| Go online | Light flies to the island, its portal spins, the shift ring fills. | `B.Online`, `pages.Shift` |
| A rider asks | Next frame. The card rises 10 units in 0.28 s, the badge pops, the island widens. It never flashes. | `phoneRider`, `badge` |
| Dismiss | The row fades in 0.18 s. The others stay put. | `leaving` |
| Shift ended | Totals count up and the ring runs out, 0.6 s. | `endedPage` |
| Order | The stack tumbles onto the tray, the tray tips, the totals roll. | `A.Tray`, `sample` |
| Practice ride | The drake waits, then flies. 8 seconds in all. | `flight` in `Pages.lua` |
| Map | The map zooms in while the pin falls, bounces and rings. **Navigate** makes it hop with a wider ring, and a check draws itself. Your blue dot moves only when you do. | `pages.Map`, `navigate` |
| Add trip | The mark slides between Summon, Food and Water and the picture spins or tips. The coin jumps with plus and minus. Save sends light up to Trips, the other notes make room and the new one lands. | `tiles`, `kindPic`, `fare`, `record`, `pages.Trips` |
| Driver list | The rows deal out 0.05 s apart. The route preview slides out of the fold. A badge hops when tapped. | `pages.Drivers`, `pane`, `badge` |
| Whispers | The imp sleeps, then wakes and walks to the middle. Rows slide in 18 units in 0.26 s and fade out in 0.18 s. Request stays put. | `preview`, `nothing`, `face`, `gone` |
| Lesson | The words slide like a page, the step's bar fills and the imp hops once. A portal opens behind him for the summon. Buttons press, light and hover like all others. | `rig`, `picture` in `Practice.lua` |
| The imp | Hops when something happens, cheers when tapped, and watches the mouse while he waits. | `A.Imp`, `A.Hop` |

## Rules that hold for all of it

- Request buttons never move, scale or fade. Nothing you click moves with the page.
- Motion off and Quiet mode show the end state at once. `M.Still()` decides.
- Nothing runs at rest, while hidden or in combat. `M.Stop()` ends everything.
- Never scale a frame that holds text. Grow the picture, fade the words.
- A picture that turns needs a file of its own, with clear space around it.
- Colour a white copy of a picture. WoW's grey filter (`SetDesaturated`) loses half the light.
  The tab films and the portal have `tabs_tint`, `tabs_glow` and `portal_tint` for this.
- Times that must not change: 8 s ride, 24 s flight, 6 s replay, 1.6 s portal, 0.65 s guard.

## If something looks wrong in the real game

The offline tests can't see how WoW draws. Fix the one place below and leave timing alone.

| What you see | Change only |
| --- | --- |
| A turned picture is cut at the corners or smeared | That file: more clear space around it |
| Glows are too strong or look like boxes | `add=true` in that `K.Pic`, or its alpha |
| Tap light shows past a round corner | `STRIPS` in `Interface.lua` |
| A number is cut while it rests | The height given to that `K.Num` |
| Everything stutters in a city | `A.Arc`, which has 60 bars, first |
| A picture blinks out for a moment | Add its file to the `M.Warm` list |
| A picture is missing or green | Exit WoW fully. New files need a restart |
