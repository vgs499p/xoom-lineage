# What Motorola's kernel had and ours does not

Compared on 2026-12-14: the tablet's own Honeycomb boot image (Linux 2.6.36.3, built 3 May 2011), the board files in LineageOS/motorola-kernel-stingray (branch cm-10.1), and our Linux 7.3.8. The part names below were also found in the shipped kernel's binary.

## Added in patch 0019, not tested on the tablet

| Part | Where | Mainline driver |
|---|---|---|
| Gyroscope L3G4200D | I2C 3, 0x68, ready on PH3 | st_gyro |
| Light sensor MAX9635 | I2C 1, 0x4b, interrupt PV1 | max44009 |
| Barometer BMP085 | I2C 1, 0x77, interrupt PW0, reset PI3 | bmp280 |
| Notification LED | CPCAP ADLC, powered by SW5 | leds-cpcap |

## Prepared, not tested on the tablet

| Part | State |
|---|---|
| CPU frequency scaling | `build.sh OUT_DIR cpufreq` builds a kernel with it. It starts at full speed and scaling is switched on by hand. It was switched off as a suspect in a boot loop in November 2026; the loop went on without it. |
| CPU idle, memory frequency scaling | Not prepared. Both were switched off then too. Try them after CPU frequency scaling. |
| HDMI | Separate device tree, `xoom-hdmi.dtb`. Hot plug on PN7, 5 V on PC4, DDC on I2C 2. Motorola's kernel controls no other supply for it, but leaves VCSI on. |
| Camera flash LM3559 | In the device tree (I2C 3, 0x53, enable on PT4). The lm3560 driver stays off: it cannot be used before a camera works. |
| USB host | Separate device tree, `xoom-usbhost.dtb`, switched by hand. Motorola switched it through the CPCAP: host power on PT2, data switch on PV4. |

## No driver in mainline

| Part | What there is |
|---|---|
| Rear camera OV5650 (I2C 3, 0x36), focus DW9714L (0x0c) | Motorola's source. The focus driver and the Tegra 2 CSI receiver (in staging) exist, the sensor driver does not. |
| Front camera SOC2030 (I2C 3, 0x3c) | Motorola's source |
| Deep sleep (LP0) | Ours stops at LP1, and mainline turns LP0 into LP1 on purpose. Motorola's kernel also starts macros 14 and 15 in the CPCAP's microcontroller first; mainline has no code for that. |
| Privacy LED | CPCAP BLEDC. A few lines in leds-cpcap. |
| Charger BQ24617 | No data connection, only status lines: PV5, PD1, PV6. The battery gauge DS2781 already works. |
| Proximity sensor (I2C 4, 0x12, interrupt PZ3) | Motorola's source |
| GPS BCM4750 | Reset PH0, standby PH1. The program that talks to it is closed. |
| Modem MDM6600 | Motorola's power sequence; the radio software is closed. |
| Video encoding, and decoding other than H.264 | Nvidia's closed firmware |

Motorola's kernel has no vibration driver.

## USB port power

Our normal device tree gives the 5 V output of the USB port (PT2) to the USB PHY, whose
driver switches it on as soon as it starts, also when the tablet is the device. Motorola
switched it on only as a host. `xoom-usbhost.dtb` does that too. The normal device tree
is unchanged until it is tested that USB still notices a connected computer without it.
