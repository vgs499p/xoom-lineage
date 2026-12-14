# What Motorola's kernel had and ours does not

Compared on 2026-12-14: the tablet's own Honeycomb boot image (Linux 2.6.36.3, built 3 May 2011), the board files in LineageOS/motorola-kernel-stingray (branch cm-10.1), and our Linux 7.3.8. The part names below were also found in the shipped kernel's binary.

## Added in patch 0019, not tested on the tablet

| Part | Where | Mainline driver |
|---|---|---|
| Gyroscope L3G4200D | I2C 3, 0x68, ready on PH3 | st_gyro |
| Light sensor MAX9635 | I2C 1, 0x4b, interrupt PV1 | max44009 |
| Barometer BMP085 | I2C 1, 0x77, interrupt PW0, reset PI3 | bmp280 |
| Notification LED | CPCAP ADLC, powered by SW5 | leds-cpcap |

## A driver exists, still to do

| Part | What is needed |
|---|---|
| CPU frequency scaling | The voltages and speeds are in our device tree, but `CPU_FREQ` is off. It was switched off as a suspect in a boot loop in November 2026; the loop went on without it. Try it alone, with a way back. |
| CPU idle, memory frequency scaling | The same: both were switched off then. |
| HDMI | Hot plug on PN7, 5 V on PC4, DDC on I2C 2. Which supplies feed it is not clear from the source. |
| Camera flash LM3559 | I2C 3, 0x53, enable on PT4. The lm3560 driver knows the chip. |
| USB host | Our device tree fixes the port as a device. Motorola switched it: host power on PT2, data switch on PV4. |

## No driver in mainline

| Part | What there is |
|---|---|
| Rear camera OV5650 (I2C 3, 0x36), focus DW9714L (0x0c) | Motorola's source. The focus driver exists, the sensor driver does not. Whether the staging Tegra 2 camera input driver can take this sensor is not checked. |
| Front camera SOC2030 (I2C 3, 0x3c) | Motorola's source |
| Deep sleep (LP0) | Ours stops at LP1. Motorola's kernel starts macros 14 and 15 in the CPCAP's microcontroller first; mainline has no code for that. |
| Privacy LED | CPCAP BLEDC. A few lines in leds-cpcap. |
| Charger BQ24617 | No data connection, only status lines: PV5, PD1, PV6. The battery gauge DS2781 already works. |
| Proximity sensor (I2C 4, 0x12, interrupt PZ3) | Motorola's source |
| GPS BCM4750 | Reset PH0, standby PH1. The program that talks to it is closed. |
| Modem MDM6600 | Motorola's power sequence; the radio software is closed. |
| Video encoding, and decoding other than H.264 | Nvidia's closed firmware |

Motorola's kernel has no vibration driver.
