# Robot-loadable enclosure for the Dwenguino v3 programming jig

This is a 3D-printable enclosure for the pogo-pin jig in `../`. A robot arm drops a Dwenguino into a tapered funnel. The board then locks onto the pogo pins, and unlocks again, when a single post is pushed sideways.

Designed in SolidCraft: `dwenguino_jig_enclosure.sc` is the source. It has named timeline features and one parameter, `funnel_angle`.

![assembly](img/assembly_locked_iso.png)
![mechanism, top plate and DUT hidden](img/mechanism_top_view_locked.png)

## How it works

- **Funnel.** A 40° tapered opening (7 mm tall) guides the board down into a straight throat. The throat is the board outline plus 0.3 mm per side.
  - Capture range at the funnel mouth is about ±5.9 mm. Checked: a board offset by 5.5 mm enters; one offset by 6.2 mm hits the rim.
  - The DC jack, the DUT's USB-C and SW1 stick out past the board edge, so they get notches. The notches taper with the funnel.
- **Seat.** The board rests on the jig's four 12 mm standoffs. The six pogo pins push it up.
- **Lock.** Two slides carry four fingers that move horizontally over the four board corners, right above the standoffs.
  - A 45° ramp under each finger tip pushes the board down onto the pogo pins.
  - When locked, the flat underside holds the board top 0.3 mm above its seated height, so the pogo pins stay compressed by about 1.2 mm.
  - The fingers touch only the bare board corner strip, x 40.5–44.45 mm from centre. They miss LD8, LD13, C23, J7 and the servo headers; this was checked in CAD.
- **One actuator.** A rocker under the front band couples the left and right slides, so they always move in opposite directions.
  - The robot pushes one Ø8 mm post (on the right slide) 9.5 mm toward the centre to lock, and 9.5 mm back to release.
  - A flexure detent (20 × 1.2 mm beam, 0.25 mm bump) clicks into place at both ends of the stroke.
  - The pogo force is vertical and the finger undersides are flat, so a locked slide cannot be pushed back open by the board.

## Robot interface

All coordinates below are relative to the enclosure: x to the right, y away from the front edge, z up from the underside.

| Item | Position |
|---|---|
| Enclosure footprint | 143 × 133 mm, height 32.5 mm (post top at 44.5 mm) |
| DUT centre (place point) | 71.5 mm from the left edge, 74.5 mm from the front edge |
| DUT seated board top | z = 25.2 mm (funnel mouth at z = 32.5 mm) |
| Post, **locked** | 21.5 mm from the right edge, 8.75 mm from the front edge |
| Post, **released** | 12.0 mm from the right edge, 8.75 mm from the front edge |
| Post | Ø8 mm, 12 mm above the top surface, 1 mm chamfer |

Cycle:
1. Make sure the post is at the released position, toward the right wall.
2. Lower the board into the funnel within ±5 mm of the place point. Release it once its bottom is below the funnel mouth, at z ≈ 32 mm or lower.
3. Push the post toward the centre until it clicks (9.5 mm). Push from its right-hand side.
4. Program with `esptool` (see `../README.md`).
5. Push the post back 9.5 mm. The pogo pins lift the board about 1.5 mm, and the robot picks it up.

Gripper: the fingers sit at the corners and the funnel surrounds the edges, so an edge gripper cannot follow the board down into the throat.
- A suction cup on the LCD is the simplest option. The LCD top is about 15 mm above the board, and its glass is about 71 × 24 mm.
- Alternatively, release the board from an edge gripper just above the funnel and let the funnel centre it.

The locking force is mostly the pogo preload through the 45° ramps. I estimate 10–15 N with six P75 pins; this has not been measured.

## Parts to print

| File | Qty | Print orientation | Notes |
|---|---|---|---|
| `stl/1_base.stl` | 1 | as exported (floor down) | holds the jig PCB; USB/LED window in the left wall |
| `stl/2_deck.stl` | 1 | as exported (bottom down) | straight throat, rocker pocket and pivot |
| `stl/3_top_funnel.stl` | 1 | **upside down**, as exported | funnel prints as a 50° overhang; slide pockets open upward, no bridges |
| `stl/4_slide_left.stl` | 1 | flat | |
| `stl/5_slide_right_with_post.stl` | 1 | flat, post up | carries the robot post and the detent spring |
| `stl/6_rocker.stl` | 1 | flat, pins up | |

`dwenguino_jig_enclosure_print_parts.3mf` holds all six parts already laid on their print faces. `dwenguino_jig_enclosure_assembly_locked.step` is the full assembly in the locked pose, including simplified reference models of the jig and DUT.

Material and settings:
- PETG is recommended (detent stress is about 18 MPa in PETG, about 31 MPa in PLA). Use 0.2 mm layers, at least 4 perimeters and 30 % infill.
- The slides must move freely. Pocket clearance is 0.3 mm in y and 0.3 mm above the slides; deburr any elephant's foot on the slide bottoms.
- Print a test piece first if your printer runs tight. The throat clearance of 0.3 mm per side is set in the `Throat sketch` / `Funnel sketch` polylines in the .sc.

## Hardware

- 6 × M3 heat-set inserts (Ø4.2 hole, 6 mm deep) in the base bosses.
- 6 × M3 × 16 socket head screws: top plate + deck → base (Ø6.5 counterbores).
- 4 × M3 × 6 self-tapping or plastite screws: jig PCB (H5–H8) → base bosses (Ø2.5 pilot).
- 4 × M3 × 12 mm standoffs on the jig PCB at H1–H4, fixed from below. Their top faces must be bare, because the DUT rests on them.
- USB-C cable. The jig's USB-C is about 18 mm inside the left wall, so use a cable with a slim overmold at least 20 mm long, or a short USB-C extension. The jig's two LEDs are visible through the same window.

## Assembly

1. Fit the standoffs to the jig PCB and solder the pogo pins (see `../README.md` for the height rule).
2. Press the inserts into the base. Screw the jig PCB onto its four bosses with the USB-C toward the window.
3. Put the deck on the base. Drop the rocker over its pivot post with the pins up.
4. Lay both slides on the deck. The rocker pins go into the slide slots: the upper pin into the left slide, the lower pin into the right slide.
5. Put the top plate on, guiding the post through its slot, and fit the six M3 × 16 screws. Work the post: both slides should move together, with a click at each end.

## Checks done in SolidCraft

- Interference between all parts in the locked, mid-stroke and released poses:
  - No overlaps in the locked or released pose. Contact only where parts rest on each other.
  - Mid-stroke, the only overlap is the detent bump, 0.25 mm into the pocket wall, as intended.
- Rocker pins are 0.15 mm from their slot ends at both ends of the stroke.
- Locked fingers are 0.300 mm above the board top and clear of every modelled component.
- The board column has 0.300 mm clearance to the throat. Retracted fingers are 3.55 mm outside the board's path.
- Funnel capture is as stated above. Changing `funnel_angle` to 35° rebuilds without errors.

## Not verified / assumptions

- Nothing has been printed yet. Fits depend on your printer.
- The LCD module height and other component heights in the reference DUT are approximate, taken from courtyards plus typical heights. The notches are based on courtyards + 1 mm.
- Pogo force and the 1.5 mm pin preload are assumed from the jig design (P75 pins, 12 mm standoffs); the locking force is an estimate.
- The fingers press at the board edge, partly over the standoffs rather than centred on them. Board flex under about 6–10 N of pogo force should be small, but it has not been measured.

## Regenerating

`tools/gen_batches.py <stage>` writes the SolidCraft batch JSON for stages 1, 2, 3, 3b, 4 and 5, into `$OUT`. These are the same batches the .sc was built from, except for the later detent edit, which is already reflected in the script. `tools/check_*.json` are the dry-run clearance checks for the released and mid-stroke poses.
