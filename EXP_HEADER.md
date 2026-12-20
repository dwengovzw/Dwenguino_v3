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
- **Sensing window:** current is sensed while driving and while braking (slow decay, the board's
  PWM mode), not in coast.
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

- R33 is now 6.8 kΩ (C23212, was 120 kΩ), so the CH224A asks the charger for **9 V** instead of 20 V.
  - Every USB-PD charger above 15 W offers 9 V, and so do Quick Charge chargers.
  - Plain 5 V chargers stay at 5 V.
- After the K34 diode VM is about 8.6 V. That is fine for 6 V and 9 V motors, and 12 V motors run at about 70 % speed.
- Use the barrel jack for 12 V or 24 V loads such as LED strips.
- Front silkscreen: "USB 9V MAX" beside the USB-C connector and "DC 24V MAX" under the DC jack.
