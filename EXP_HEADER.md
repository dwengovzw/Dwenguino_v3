# EXP header (J7): shared pins and motor current read-out (branch `motor-current`)

## Pinout on the bottom silkscreen

The bottom side now carries a pinout next to J7 (group "EXP pinout (bottom)").
- Each label is `<header pin> <GPIO>`.
- The label nearest the header is for the odd pin (inner column); the outer label is for the even pin.
- A **dot** marks a pin that is also used on the board, with a short tag saying by what.
- Pins 1/2 sit beside the LCD socket, so the legend under the header lists the power pins
  (1, 3, 39 = 5V; 2, 4, 38, 40 = GND).

## Header pins shared with on-board functions

| Pin | GPIO | Also used by | Social robot uses it? |
|---|---|---|---|
| EXP5 | IO35 | Qwiic SDA + pull-up | yes (RGB_1_B, D15) |
| EXP6 | IO8 | **motor 1 current read-out** (new) | no |
| EXP7 | IO34 | Qwiic SCL + pull-up | yes (RGB_1_G, D14) |
| EXP9 | IO12 | RGB LED red (LED13) | no |
| EXP10 | IO6 | RGB LED green | yes (RGB_2_G, A5) |
| EXP11 | IO13 | RGB LED blue | no |
| EXP15 | IO10 | **motor 2 current read-out** (new) | no |
| EXP19 | IO21 | IMU INT1 (via R36 10k) | no |
| EXP21/23/25/27 | IO18/17/16/15 | buttons W/S/E/N (via RN13 1k) | no |
| EXP28 | P13 | LCD backlight | no |
| EXP33/35 | IO43/44 | UART header J8 | no |
| EXP37 | EN | reset button | no |

The social robot uses EXP5, 7, 8, 10, 12, 13, 14, 16, 18, 20 and 30/32/34/36 (`pins_arduino.h`).
EXP5, EXP7 and EXP10 were already shared before this branch.

## Motor current read-out

- **Source:** the DRV8876 IPROPI outputs 1000 µA per amp. Into the existing R31/R32 1.8 kΩ that is
  **1.8 V/A**, so the ADC range is about 0–1.7 A. This matches the driver's own current limit of
  3.3 V / 1.8 kΩ ≈ 1.83 A.
- **Sensing window:** the drivers now run in PH/EN mode (PMODE to GND). IPROPI is valid while
  driving in either direction and while braking (slow decay), not in coast or sleep.
- **Path to the ESP32:** IPROPI → R37/R38 220 kΩ → IO8 / IO10, with C37/C38 10 nF to GND on the
  ESP32 side.
  - MOTOR1 → IO8 (EXP6, A7). MOTOR2 → IO10 (EXP15, SS).
  - The only ADC1 pins the social robot leaves free are IO8 and IO10 (IO9 is VIN sense). ADC1 keeps
    working with Wi-Fi on.
- **Why 220k + 10n:**
  - It smooths the PWM (τ ≈ 2 ms) and gives the ADC a stiff source.
  - It keeps EXP6/EXP15 usable as ordinary pins. `INPUT_PULLUP` still reads high (≈ 2.7 V).
    Signals into the header see 330 Ω × 10 nF ≈ 3 µs edges.
  - A signal on the header pin only shifts IPROPI by ≈ 27 mV, so the driver's current limit is
    unaffected.
  - The reading only means something while the pin isn't used for something else. EXP15 is also SS
    for the LED-matrix SPI blocks.
- **Firmware:**
  - `analogSetPinAttenuation(pin, ADC_11db)`, then `analogReadMilliVolts(pin) / 1800.0` gives amps.
  - Suggested names in `pins_arduino.h`: `MOTOR_1_ISENSE = 8`, `MOTOR_2_ISENSE = 10`.

## Encoders (not added)

There is no free space on the top side for two more connectors. The right edge holds the motor
terminals, the BUS socket and both servo headers. The options are:
1. **Header adapter:** encoder signals through the EXP header. The free, non-shared,
   non-social-robot GPIOs are IO26 (EXP17), IO14 (EXP29) and IO11 (EXP31, also SPI MOSI). That is
   enough for one channel per motor: the direction is known from the motor command. A small
   plug-on adapter with two JST connectors would make this classroom-friendly.
2. **Combined connectors:** replace the screw terminals with 6-pin motor+encoder connectors (JST-PH).
   This loses the screw terminals for bare-wire motors and LED strips.
3. **Qwiic:** an I²C encoder-counter board on the Qwiic port.

## USB-C PD at 9 V (also on this branch)

- R33 is now 6.8 kΩ (C23212, was 120 kΩ), so the CH224Q asks the charger for **9 V** instead of 20 V.
  - Every USB-PD charger above 15 W offers 9 V. Quick Charge-only chargers stay at 5 V: the CH224Q data pins are not connected, so only PD (over CC) is negotiated.
  - Plain 5 V chargers stay at 5 V.
- After the D13 Schottky (SS54) VM is about 8.6 V. That is fine for 6 V and 9 V motors, and 12 V motors run at about 70 % speed.
- Use the barrel jack for 12 V or 24 V loads such as LED strips.
- Front silkscreen: "USB 9V MAX" beside the USB-C connector and "DC 24V MAX" under the DC jack.

## Changes after the final review

- **Motor drivers in PH/EN mode.** U9/U12 PMODE now go to GND (was 3V3, PWM mode).
  - Reason: the XL9555 starts with all pins as inputs and its 100k pull-ups made IN2 high, so the
    motors ran in reverse at power-on until firmware started.
  - Now EN = IO45/IO46 (strap pins with pull-downs) holds both bridges braked at reset.
    PH = the expander pin sets the direction.
  - Firmware has to change (forward = PH high + PWM on EN). See `../dwengo_esp32_core/TODO.md`.
- **Power switch.** SW1 (3 A AC rating) no longer carries the load current.
  - It now switches the gates of a back-to-back PMOS pair: Q7 + Q1, both AP40P04Q, common source VIN_X.
  - D1 (10 V zener) and R39 100k sit between source and gate; R1 10k feeds SW1.
  - Off, there is no path from J1 to VIN in either direction (no body-diode leak).
  - The pair also keeps reverse-polarity protection.
- **J2 = fused VIN output.** J2 passes VIN to expansion boards through F3, a 1.1 A PTC
  (1206L110/30NR, C7542963).
  - Net `VIN_EXP`, back silk `VIN OUT`.
  - It is not meant as a power input.
- **Schottkys.** D12/D13/D14 are SS54 (5 A, SMA, basic part). The old parts were rated 3 A or less.
- **VBUS TVS.** D16 SMF15A (SOD-123FL, C2943843) clamps VBUS_F.
  - This protects the CH224Q/AW32901 path against hot-plug spikes.
  - The SMF package was chosen over SMAJ15A to save space.
- **ESD.** D11 SRV05-4 spare channels now protect expander pins P10/P11/P12 (on the expander side of RN8/RN9).
  - D17 SD05 protects the BUS data line IO41.
  - EXP28 (P13 / LCD backlight) stays unprotected.
- **Misc.**
  - R40 10k pulls Q3's base down, so the buzzer stays off while IO pins float at reset.
  - C39 10 µF 50 V (1206) is added as bulk on U12's VM pin.
  - The sheet text labels for the Qwiic port now say IO35 = SDA and IO34 = SCL, matching the nets.
- **Layout.**
  - Motor and VM tracks were widened where clearance allowed, and the MOT1_B output got a second B.Cu path.
  - Parallel vias were added at the motor/VBUS_F layer changes.
  - Vias in SMD pads were moved off the pads except one: Q6 pin 2, a small 0.3 mm via with no
    room for a dog-bone.
  - The long VBUS_F and VM runs on In2 (0.5 oz) and the VM run past U9 on F.Cu got narrow net pours
    (`PWR_VBUS_In2_A/B`, `PWR_VM_In2`, `PWR_VM_F`, 1.4–2 mm) over the original 0.5 mm tracks.
    2 mm of 0.5 oz inner copper is ≈ 1.6 A at a 20 °C rise by IPC-2221, which is conservative for
    inner layers. That is enough for the motor share of a 9 V PD supply.
- **Servos and the 5 V buck (3 A).** U1 is now an AP63301WU-7 (3 A, C2158003), the adjustable
  version in the same TSOT-23-6 footprint.
  - Feedback divider: R41 56k / R27 10k (0402) sets 0.8 V × 6.6 = 5.28 V. C40 100 pF is the
    feed-forward cap across R41. After the D14 drop, +5V sits around 4.9–5.0 V.
  - L1 stays 4.7 µH (CR6045-4R7N, Isat 4.5 A). The datasheet suggests 6.8 µH, but there is no
    6×6 mm 6.8 µH part with enough saturation current in stock. At 24 V in and 3 A out the peak is
    ≈ 3.9 A, still under Isat and the 4.1 A minimum current limit.
  - The servo fuse F2 (now BSMD1206-200-12V: 2 A hold, 3.5 A trip, C883135) taps the buck output
    `5V_BUCK` directly, before D14. Servo current no longer runs through D14 and the long +5V
    route, and D14 keeps servo dips from pulling down the logic rail. On USB-only power the servos
    get ≈ 4.4–4.6 V (buck in dropout).
  - Copper from the buck to the headers: 1.5 mm F.Cu from L1 to C6, then a ≈ 2.4 mm In2 pour
    (`PWR_SERVO_In2`), a ≈ 2.6 mm B.Cu pour (`PWR_SERVO_B`) and 1–1.5 mm into F2 and on to both
    headers (SERVO1 gets its own 1.2 mm B.Cu feed). Every layer change has two vias.
  - C41 22 µF next to SERVO2 adds bulk at the headers (C23 is the other one).
  - Result: one MG996R-class servo (stall ≈ 2.5 A) or two medium servos run without resetting the
    board. Two big servos stalled together (≈ 5 A) still trip F2 / hit the buck limit; put those on
    the BUS port (V+ = VIN) or an external supply.
  - The AP63301 delivers 3 A in bursts but runs hot at a continuous 3 A from 24 V
    (TSOT-23, θJA ≈ 89 °C/W). That is fine for servo duty.

## CE hardening

- **DC input fuse:** F4 (3 A PTC, same part as F1) now sits between the DC jack and Q7.
- **ESD clamps:**
  - SD05 on both servo signals (D18, D19) and on IO0 / C button (D21);
  - SRV05-4 on the four direction buttons (D20).
- **Silkscreen:** input ratings on both sides, plus a CE / WEEE / manufacturer / batch block on the back.
- **Details:** JLC order options and the draft manual safety text are in `CE_NOTES.md`.

## Review fixes (22 Dec 2026)

- **D2 (SMBJ26A) now clamps VM** instead of VIN, so energy the motors push back is clamped behind D12. VIN surges still reach it through D12.
- **R5/R6 are 10 kΩ/1 kΩ and R30 is 22 kΩ** (were 100 k/10 k and 100 k). The IO9 ratio is unchanged (1/11). Leakage through D12 on USB-only power no longer lifts VIN enough to switch off the USB 5 V path or show a phantom jack voltage.
- **R42, 10 kΩ from IO40 to GND**, keeps SERVO1 low while the ESP32 is in reset.
- **C42, 100 nF from EN to GND** at the module pin, against spurious resets.
- **D17 is a PESD5V0S1BA** (15 pF) so the bus-servo line is fast enough for 1 Mbaud.
- No bulk electrolytic was added on VM (no top-side space near the rail). Check VM with a scope during motor reversals at 24 V on the first boards.
