# CE notes (branch `motor-current`)

These notes list the board changes made for CE conformity (Radio Equipment Directive 2014/53/EU)
and what must still happen outside the KiCad files. The full requirements, design check and test
plan are in the "Dwenguino v3: CE certification" doc.

## Board changes

All new parts reuse LCSC numbers already in the BOM, so JLC charges no new extended-part fees.

| Ref | Part | Where | Why |
| --- | --- | --- | --- |
| F4 | 1812L300/30GR PTC, 3 A hold, 30 V (C48985875, same as F1) | DC jack J1 → F4 → Q7 (net `VIN_JACK` → `VIN_RAW`) | The DC input was unfused. F4 limits a LiPo pack or a big adapter to a PS2-type source (EN 62368-1 fire safety). |
| D18, D19 | SD05 (C502527, same as D17) | SERVO1_S and SERVO2_S, next to U10 and SERVO2 | ESD clamps on the exposed servo signal pins (IEC 61000-4-2) |
| D20 | SRV05-4 (C7420376, same as D4) | BTN_N/E/S/W on the button side of RN13 | ESD clamps on the button lines; the metal switch tops are touchable |
| D21 | SD05 | IO0 at the C (BOOT) button | Same reason, and IO0 has no series resistor |

Silkscreen:
- Front: "6-24V 3A" under the DC jack, and "USB 5/9V 3A" beside USB-C.
- Back: "DC IN 6-24V 3A" and "USB-C 5V/9V 3A".
- Back marking block:
  - CE mark, 6 mm high;
  - WEEE crossed-out bin, 8 mm high;
  - "Dwenguino v3", "Dwengo vzw", "www.dwengo.org";
  - "Batch: JLCJLCJLCJLC".
  The logos are board-only footprints `#LOGO1` and `#LOGO2`; they are not in the BOM or CPL.
- The old 1.7 mm CE mark on the front was removed because it was below the 5 mm minimum.

## JLC order options

These options are not in the production files, so set them on the order page:
- **Surface finish:** LeadFree HASL or ENIG. The default leaded HASL breaks RoHS.
- **Remove Order Number → Specify a location:** JLC prints its order number at "JLCJLCJLCJLC".
  That number becomes the batch code GPSR asks for. Keep the JLC order record in the technical file.
- The PCBA solder is lead-free. Ask JLC for the RoHS declaration with the order.

## Firmware position

- The board ships with the Dwengo build of TinyUF2. It never turns on Wi-Fi or BLE and has no
  network service, password or remote update.
- Users flash their own firmware and are responsible for it.
- The EN 18031-1 assessment therefore records the shipped state: no network interface active.
- The manual must tell users to keep the radio in its certified settings. The Arduino-ESP32 and
  ESP-IDF defaults (EU country, default TX power and PHY data) already do this.
- For the lab, prepare a separate test firmware: continuous TX through Espressif's RF test tool,
  plus a "mode A" sketch with Wi-Fi traffic, motors and servos running.

## Not changed (residual risks to check in the tests)

- **U1 temperature:** U1 has one GND via and no room for more because of the FB trace. The heating
  test sets the continuous servo-load rating for the manual.
- **J1 next to the antenna:** the J1 jack body sits 1.5 mm outside the antenna keepout. The
  keepout itself is clean on all layers. Check radiated power against a reference module.
- **Motor leads:** no filter on the board. Kit and manual advice: solder 100 nF across each motor,
  and keep leads short.
- **EXP header:** most pins are unprotected. It is a female socket with recessed contacts, so only
  air discharge reaches it.

## Draft safety text for the manual (translate to NL/FR)

- Educational equipment for use under the supervision of a teacher or adult, age 14+. Not a toy.
- Power the board only from a USB-C supply (5 V or 9 V) or a DC adapter of 6–24 V. The adapter
  must meet EN 62368-1 and be a limited power source (PS2/LPS, at most 100 W). Battery packs must
  have their own fuse or protection circuit.
- Use cables of at most 3 m.
- Parts near the motor drivers and the 5 V regulator can get hot under heavy load. Do not touch
  them while motors or servos run, and allow the board to cool.
- Do not exceed [continuous load from the heating test] on the servo outputs.
- Radio: Wi-Fi / Bluetooth LE, 2400–2483.5 MHz, max 20 dBm EIRP.
- Hereby, Dwengo vzw declares that the radio equipment type Dwenguino v3 is in compliance with
  Directive 2014/53/EU. The full text of the EU declaration of conformity is available at:
  [URL].
- Firmware that you load yourself is your own responsibility. Keep the radio settings of the
  Espressif SDK.
- WEEE: do not dispose of with household waste; return to a collection point (Recupel in Belgium).
