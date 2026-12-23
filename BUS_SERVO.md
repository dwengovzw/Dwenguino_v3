# Bus servo port: options (branch `bus-servo`)

Goal: let the Dwenguino v3 drive serial bus servos (Feetech/Waveshare ST and SC, ROBOTIS Dynamixel)
directly, at the voltage each servo needs, like the Waveshare Bus Servo Adapter (A).

Status: implemented on this branch (schematic + PCB). The sections after "Implemented design" are the
original exploration, kept as background; the multi-connector / auto-direction options were not chosen.

## Implemented design

One-wire half-duplex TTL port, Waveshare style, powered straight from VIN.

| Item | Part | Notes |
|---|---|---|
| J13 (PCB ref `BUS`) | HC-5264-3A, C2845815, 3 A | 5264 / Molex SPOX footprint, latch towards the board edge. Pin 1 DATA, 2 V+, 3 GND (Feetech order; Dynamixel also has V+ in the middle, so a reversed plug only swaps DATA and GND) |
| R35 | 330 Ω 0603, C23138 | series resistor IO41 → BUS_DATA |
| R34 | 2.2 kΩ 0603, C4190 | pull-up BUS_DATA → 3V3 |
| D17 | PESD5V0S1BA, C5180216, SOD-323 | ESD diode on IO41, 15 pF typ (was SD05, up to 300 pF, too slow for 1 Mbaud) |
| Q1 | AP40P04Q, C5443650 (was AO3401A) | reverse-polarity PMOS, -40 V, ≤13 mΩ, -30 A, PDFN3x3 |

- **Data:** IO41, shared with SERVO2 (the SERVO2 buffer U11 still drives the SERVO2 header, so it
  mirrors bus traffic; don't use SERVO2 and the bus port at the same time). Firmware runs the UART
  with TX = RX = IO41, open-drain. Arduino-ESP32 does this when the RX pin equals the TX pin; in ESP-IDF
  use `GPIO_MODE_INPUT_OUTPUT_OD`. Discard the echo of your own bytes.
- **V+ = VIN:** the DC-jack voltage after the Q7/Q1 power switch, so the servo voltage is whatever adapter is
  plugged in (e.g. 7.4 V for ST3215, 12 V for STS/SCS 12 V servos). USB-C PD does **not** reach the
  port: D12 blocks it, which is intended. VIN is already sensed on IO9, so firmware can refuse to
  move servos at the wrong voltage. Silkscreen next to the socket says `BUS V+=VIN`.
- **Current path for larger servos:**
  - The power switch was reworked in the final review: SW1 now switches the gates of the PMOS pair
    Q7 + Q1 (AP40P04Q, PDFN3x3, back-to-back, common source VIN_X) instead of carrying the current.
  - J1 → Q7 drain: 2 mm F.Cu. Q7/Q1 sources are joined by a 1 mm strap plus a via. Q1 drain → VIN:
    2 mm F.Cu down to the VIN trunk at y = 90.4.
  - VIN trunk: 2.0 mm F.Cu from C1/D1 past D2 (TVS) to D12 (SS54).
  - VIN → socket: three vias from that trunk into the `PWR_VIN_TO_BUS_In2` pour (at least 3.5 mm
    wide, ~170 mm²). Along the right edge it is joined by `PWR_VIN_TO_BUS_F` and `PWR_VIN_TO_BUS_B`
    strips, stitched with five vias at x = 191.1, down to BUS pin 2. A note on Cmts.User marks them.
  - Pours are used here because the inner layer is only 0.5 oz; a track there would be the bottleneck.
  - **Limit: about 3 A, set by the 5264 socket.** SW1 no longer carries load current, and the MOSFETs
    are good for well over 10 A.
- **Layout changes:**
  - The motor screw terminals moved up 3.2 mm and SERVO1/SERVO2 moved down 2.54 mm to make room
    for the socket; their tracks were re-routed.
  - Then the whole right column (SW1, both motor terminals, BUS, SERVO2, SERVO1) moved up 3.07 mm.
    This leaves the same 3.38 mm courtyard clearance to the top-right (H2) and bottom-right (H4)
    mounting holes.
  - C26 moved 0.35 mm left.
  - The x = 189 GND stitching via column next to the edge was removed (VIN strip now runs there).
- **Track cleanup (after the move):**
  - The SW1 → Q1 and Q1-source pours were replaced by the explicit tracks listed above; the
    VIN → socket pours were kept (renamed `PWR_VIN_TO_BUS_*`).
  - About 225 routing chains were straightened to 0/45/90° and zero-length or doubled-back
    segments were removed (2912 → 2580 segments).
  - Off-angle or spiky routes were tidied: the button GND diagonals (now short via stubs), the
    EN spike at RESET, the +5V jog at Q4, the USB-C GND via stubs, VM out of D12, and MOT1_A/MOT2_A.
  - DRC is item-for-item identical to before: 0 errors, 0 unconnected, only the silkscreen and
    library warnings that were already there.
- **Cost:** about +$0.07–0.09 per board for the socket and two resistors, plus the Q1 delta
  (AP40P04Q ≈ $0.16, extended part, +$3 setup per order vs AO3401A basic).

To check on the first boards:
- Check Q1's rotation in JLC's assembly preview (PDFN pin 1 marker).
- Check the 5264 pin-1 orientation against a real Feetech/Waveshare cable. A mismatch only swaps
  DATA and GND, but then the cable needs re-pinning.
- Run a servo at full stall and check Q7 / Q1 temperature.

## 1. What the servos expect

| Family / model | Bus | Connector | Pin 1 / 2 / 3 | Supply | Baud |
|---|---|---|---|---|---|
| Feetech / Waveshare ST (STS3215, ST3215) | TTL half-duplex | 5264-style 3P, 2.5 mm | DATA / VCC / GND | 6–12.6 V (7.4 V and 12 V versions) | 1 Mbps |
| Feetech / Waveshare SC (SC09, SCS0009) | TTL half-duplex | 5264-style 3P | DATA / VCC / GND | 4–6 V | 38.4 k–1 Mbps |
| Feetech SM / SMS | RS-485 | 4P (pinout not confirmed) | – | 12 V or 24 V | – |
| Dynamixel XL330 | TTL, 3.3 V logic, 5 V tolerant | JST EH, B3B-EH-A | GND / VDD / DATA | 3.7–6 V (5 V nominal) | 57.6 k default, up to 4 M |
| Dynamixel XL430 / XC430 | TTL, "5 V or 5 V tolerant" | JST EH, B3B-EH-A | GND / VDD / DATA | 6.5–12 V / 6.5–14.8 V | 57.6 k default, up to 4.5 M |
| Dynamixel XM430-R | RS-485 | JST EH, B4B-EH-A | GND / VDD / D+ / D− | 10–14.8 V | up to 4.5 M |
| Dynamixel AX-12A | TTL | Molex 22-03-5035 | GND / VDD / DATA | 9–12 V | 1 Mbps |
| Dynamixel XL-320 | TTL | Molex 53253-0370 (mini) | GND / VDD / DATA | 6–8.4 V | 1 Mbps |

Sources:
- ROBOTIS e-Manual product pages.
- Waveshare wiki pages for the ST3215, SC09 and Bus Servo Adapter (A).
- Waveshare schematics: `Bus_servo_control_circuit.pdf` and `Bus Servo Adapter (A)-Sch.pdf`.

Stall current is 1–2.7 A per servo, so a chain of 6 servos can peak above 10 A.

What this means for the board:
- **One TTL half-duplex port covers the common, affordable servos.** That includes Feetech/Waveshare ST and SC and Dynamixel XL330, XL430 and AX. RS-485 is only needed for the larger, industrial models.
- **Feetech and Dynamixel swap DATA and GND.** Both put VCC on the middle pin. Each connector type therefore needs its own wiring and clear silkscreen.
- **Servo voltages run from 5 V to 12 V (14.8 V for a few models).** The board must never pass a 20 V PD supply or a 24 V jack supply to 12 V servos.

## 2. Constraints on this board

- **No free ESP32 pins.** Every ESP32-S3 GPIO is in use:
  - Most go to the EXP header J7 through the 330 Ω arrays.
  - IO40/IO41 drive SERVO1/2, IO45/IO46 drive the DRV8876 drivers, and IO43/IO44 carry UART0 and the programming pads.
  - All 16 XL9555 pins are used too. P10–P12 only go to the EXP header.
- **UARTs.** The ESP32-S3 has 3 UARTs. UART0 is the UART header; UART1 and UART2 are free, and the GPIO matrix can route them to any pins.
- **Power.**
  - VM is the diode-OR of the jack and USB-C PD. PD was fixed at 20 V by R33 = 120 k when this was written; since the motor-current branch it is **9 V** (R33 = 6.8 k), marked "USB 9V MAX" on the silkscreen. 9 V is still above the 8.4 V maximum of 7.4 V servos, so the port stays on VIN.
  - D12/D13 (K34, 3 A) and F1 (3 A) limit the shared supply to about 3 A.
  - The input voltage is already measured on IO9 (divider R5/R6).
- **Space.** The board is full. The right edge holds SW1, both motor terminals and SERVO1/2. The LCD covers part of the top side.

## 3. Data interface

### A. TTL with automatic direction: 2 GPIOs (recommended)

This is the Waveshare circuit. Their ESP32 servo boards and the Bus Servo Adapter (A) use it, and both run at 1 Mbps.

```
TX ──10k──B  MMBT3906 (PNP, emitter to 3V3) ── C ── TXEN (10k pull-down)
TX ─────── 74LVC1G126  A→Y, OE = TXEN (active high) ──┬── DATA ──[100R]── connectors
RX ←────── 74LVC1G125  Y←A, OE = TXEN (active low)  ──┘      │
           (RX 10k pull-up)                         pull-up to +5V (2.2–4.7k)
```

How it works:
- **TX low (sending a 0 bit):** the PNP switches on, TXEN goes high, and the '126 pulls DATA low. The RX buffer is off and RX rests high.
- **TX high (idle or a 1 bit):** both the PNP and the '126 switch off. The pull-up makes DATA high, and the '125 passes the bus to RX.
- **No echo.** The ESP32 never receives its own transmission, so the standard Arduino libraries work unchanged:
  - Feetech `SCServo` (SMS_STS class) on `Serial1.begin(1000000, SERIAL_8N1, RX, TX)`.
  - `Dynamixel2Arduino(Serial1, -1)`, with no direction pin.

Changes compared with Waveshare's version:
- **Pull-up to +5 V instead of 3.3 V,** so the bus has 5 V levels for Dynamixel X/AX. LVC inputs and disabled outputs tolerate 5.5 V, and the driver only ever pulls low.
- **Stronger pull-up (2.2–4.7 k instead of 10 k)** for clean 1 Mbps edges on longer chains.
- **100 Ω series resistor plus a clamp to +5 V on DATA,** for a miswired or hot-plugged cable that puts the servo supply on the data pin. At 24 V the resistor burns open and the ESP32 survives.

Limit: the PNP switch-off delay makes this reliable up to about 1 Mbps. That covers Feetech (max 1 Mbps) and Dynamixel at their usual 57.6 k–1 M. It does not cover Dynamixel X at 2–4.5 Mbps.

### B. TTL with a direction GPIO: 3 GPIOs

In RS-485 half-duplex mode, the ESP32 UART drives RTS as the direction signal. This works up to 4.5 Mbps. It costs one more GPIO than option A, and the pins are already scarce.

### C. Add RS-485 on the same two pins (optional)

- **Transceiver:** SP3485EN (3.3 V; a JLCPCB basic part, so no extra fee), with DE and /RE driven by the same TXEN signal.
- **Combining the receivers:** the TTL and RS-485 receive lines are joined with a 74LVC1G08 AND gate. Both idle high, so whichever bus pulls low wins.
- **Termination:** 120 Ω through a solder jumper, plus bias resistors. The auto-direction trick relies on the idle bias.
- **Connector:** B4B-EH-A, Dynamixel order GND / VDD / D+ / D−.
- **Use:** one logical bus with one ID space, spread over three connector types.
- Adds about $0.40 per board. Few educational users have RS-485 servos, so I'd treat this as optional or leave the parts unpopulated.

### D. Discrete open drain with 2N7002 (60 V rated, already on the BOM)

- **TX:** inverted UART TX drives an N-FET that pulls DATA low.
- **RX:** a second 2N7002 acts as a level shifter, the same way as the I2C shifters.
- **Pro:** most robust against wiring faults.
- **Con:** the ESP32 receives its own echo, so every library would need patching to discard it. Not recommended.

## 4. Which two GPIOs

1. **Two EXP header pins (recommended):** IO38 (EXP32) as TX and IO39 (EXP30) as RX.
   - Neither pin is a strapping pin, and neither has ADC or touch, so they are among the least useful EXP pins.
   - Two solder jumpers, closed by default, let a user give the pins back to the EXP header.
2. **UART0 (IO43/IO44): no.** The ROM boot log appears there, and it is shared with the UART header and the test-jig pads.
3. **Share the SERVO1/SERVO2 pins (IO40/IO41): no.** That would lose the PWM servo outputs.
4. **Put the bus servo port on a small add-on board on the EXP header instead.** This needs no main-board change, but the EXP header has no VIN, so the add-on board needs its own power input.

## 5. Servo power

Option P1 rules out one design. Options P2 to P4 combine; P5 is the alternative I'd skip.

**P1. Pass VM straight through (as Waveshare does): no.** It is the cheapest, but it would pass 20 V PD or a 24 V jack straight to 12 V servos.

**P2. A guarded switch with an AW32901 (recommended).**
- The part is already on the BOM, so there is no new part or fee. It switches 5 A at 27 mΩ and takes up to 29 V.
- Two resistors set the over-voltage cut-off anywhere from 4 to 20 V (Vtrip = 1.20 V × (1 + R1/R2)).
- A jumper selects the cut-off:
  - **about 6.2 V:** for 5 V servos (XL330, SC09). This is the setting with no jumper, which is safe for every servo.
  - **about 8.8 V:** for 7.4 V servos (STS3215 7.4 V version, XL-320).
  - **about 13.2 V:** for 12 V servos (STS3215 12 V version, XL430, AX-12, a 3S LiPo).
- Its ACOK output drives a "SERVO PWR" LED. This is hardware protection that needs no firmware and no GPIO.
- The reference tolerance is ±3.3 %, so a 13.2 V setting trips somewhere between 12.8 and 13.6 V.

**P3. Where the servo power comes from.**
- **From VM:** one adapter powers everything. This is shared with the board and the LED strips, so it is limited to about 3 A.
- **From a dedicated SERVO PWR terminal:** a KF127-5.08-2P, already on the BOM as the motor terminal. This is for heavier chains, up to the 5 A limit of the AW32901.
- A jumper or solder jumper picks the source. Use the same ground for both.

**P4. Let a USB-C charger power 12 V servos.**
- **Jumper on CFG1:** 24 kΩ requests 12 V and 120 kΩ requests 20 V. Simple, with no firmware involved.
- **Or I2C:** in single-resistor mode, the CH224A answers on I2C address 0x22/0x23. Register 0x0A selects 5/9/12/15/20/28 V, and register 0x50 reports the maximum current the charger offers.
  - CFG2/SCL and CFG3/SDA are currently unconnected, so they could join the existing I2C bus (IO47/IO48).
  - Firmware would then pick 12 V for servos or 20 V for LED strips.
  - **Risk:** the CH224A is powered only from VBUS. When the board runs from the jack, the unpowered CH224A may load the I2C bus that the XL9555 needs. It would need isolation, for example two 2N7002s like Q5/Q6.

**P5. A dedicated servo buck converter on the board (for example 5 V / 7.4 V at 3–5 A): not for v3.** It adds parts and board area and limits the current.

## 6. Connectors and placement

- **Feetech / Waveshare:** 2× HC-5264-3A. Two ports allow two branches.
- **Dynamixel X TTL:** 1× JST B3B-EH-A.
- **RS-485 (optional):** 1× B4B-EH-A.
- **AX-12 and XL-320:** use their standard adapter cables.
- **Space:**
  - The best candidate is the bottom-left area around the dwengo logo, roughly 25 × 10 mm, which fits the three signal connectors.
  - The power terminal needs about 10 × 8 mm at an edge.
  - Next step: a placement study, including a check of how far the LCD overhangs.

## 7. Recommended package and cost

The package is TTL option A on IO38/IO39, with power options P2 + P3 and the CFG1 jumper from P4. Prices are the LCSC price breaks for 250 boards.

| Part | LCSC | Each | New fee? |
|---|---|---|---|
| 74LVC1G126 | C46472327 | $0.034 | yes |
| 74LVC1G125 | C7394017 | $0.052 | yes |
| MMBT3906 | C7420354 | $0.012 | no (preferred) |
| AW32901 + 2–4 resistors | C407920 | $0.19 | no (on the BOM) |
| SERVO PWR terminal KF127-5.08-2P | C474906 | $0.09 | no (on the BOM) |
| 2× HC-5264-3A | C2845815 | $0.047 | yes |
| B3B-EH-A | C160259 | $0.036 | yes |
| Resistors, caps, LED, jumper header | basic | ~$0.05 | no |

Total: about **$0.51 per board**. Four new extended parts add $3 each per order, about $0.05 per board at 250 pcs. RS-485 (option C) would add about $0.40 per board.

## 8. To verify before implementing

- **Feetech pin order** (DATA / VCC / GND) from a Feetech source. So far only Waveshare's schematics show it.
- **Auto-direction at 1 Mbps** with a long chain of servos.
- **CH224A I2C behaviour,** only if P4 uses I2C: the pull-up level, and the bus load while the chip is unpowered.
- **AW32901 cut-off resistor values** against real 12 V adapters and a full 3S LiPo (12.6 V).
- **Placement:** whether the connectors and terminal fit, and the LCD overhang.
