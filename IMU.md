# On-board IMU (branch `imu`)

Goal: give every Dwenguino a 6-axis motion sensor (balancing robots, heading, tilt, crash and tap
detection) without using a connector or an extra GPIO.

Status: implemented on this branch (schematic + PCB), not yet built.

## Implemented design

| Item | Part | Notes |
|---|---|---|
| U15 | LSM6DS3TR-C, C967633 | 3-axis accelerometer + 3-axis gyroscope, LGA-14 2.5 x 3 mm |
| C35 | 100 nF 0603, C14663 | VDDIO (pin 5) decoupling |
| C36 | 100 nF 0603, C14663 | VDD (pin 8) decoupling |
| R36 | 10 kΩ 0603, C25804 | INT1 → IO21 series resistor |

- **Bus:** the internal I²C bus, IO47 = SDA, IO48 = SCL, shared with the XL9555 (0x20) and the LCD
  (0x3E, through the Q5/Q6 level shifter). It uses the existing R11/R12 4.7 k pull-ups.
  SA0 = GND gives **address 0x6A**. CS = 3V3 selects I²C. SDx/SCx (aux bus) are tied to GND.
- **Interrupt:** INT1 → R36 10 k → IO21. IO21 is also **EXP19** on the left expansion header (via RN7
  330 Ω). It was chosen because:
  - it is an RTC GPIO, so wake-on-motion from deep sleep works;
  - it has no ADC, so no analog input is lost;
  - it is not a strapping pin and has no other on-board function.
  - INT2 is not connected.
- **Sharing IO21 with EXP19:** a sensor or button on EXP19 drives the pin through 330 Ω and
  overrides the IMU's 10 k. Students can use EXP19 as normal, with one firmware rule below.
- **PCB:**
  - U15 sits left of Q5/Q6, under the LCD, at about (127.6, 96.2) mm, rotated 270°. Pin 1 is
    top-right. Board axes, from datasheet Figure 1: **IMU +X points to the bottom edge** (towards
    the buttons), **+Y to the right edge** (towards the power switch side), and **+Z out of the top
    side**.
  - A silkscreen axis marker (group "IMU axes") sits left of the W button, below LD0–LD2, because
    the chip itself is hidden under the LCD.
  - Nothing runs on F.Cu under the package, per ST's LGA soldering guidance.
  - SDA goes straight to Q5 on F.Cu.
  - SCL goes F.Cu → In2 → F.Cu to Q6.
  - INT runs on B.Cu along y ≈ 90.5 to the IO21 trace at x ≈ 145.

## Firmware requirements (dwengo_esp32_core)

The LSM6DS3TR-C powers up with INT1 **push-pull, active-high**, so it drives IO21 low. Through 10 k
that is harmless to the IMU, but it fights a student's `INPUT_PULLUP` button on EXP19. At boot,
before user code runs:

1. Write CTRL3_C (0x12): set **PP_OD = 1** (open-drain) and **H_LACTIVE = 1** (active-low). Keep
   IF_INC = 1 and BDU = 1, giving `0x74`.
2. Enable the IO21 internal pull-up when the IMU interrupt is used.
3. Only route events to INT1 (INT1_CTRL 0x0D, MD1_CFG 0x5E) when the user asks for IMU interrupts.
   Otherwise leave INT1 idle (high-Z) so EXP19 is a free pin.

For deep-sleep wake-on-motion, use `esp_sleep_enable_ext0_wakeup(GPIO_NUM_21, 0)`.
