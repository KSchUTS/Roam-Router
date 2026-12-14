# Roam router case for Raspberry Pi 5 (v3, not printed yet)

A 3D-printable case for a **Raspberry Pi 5** in which the **two extra 2.5 Gb Ethernet ports
and the Wi-Fi card are built in, and all three connect to the Pi through its PCIe port**
via a PCIe switch. The two new Ethernet jacks sit on the front, stacked, right beside the
Pi's USB ports. Outside size about **114 × 93 × 51 mm** (width × depth × height, lid on,
without feet).

![front](img/assembly_front.png)

Front panel, left to right: Pi Ethernet (1 GbE), USB 3, USB 2, then the two 2.5 GbE jacks
stacked (board B over board A).

![front panel](img/front_panel.png)

| Rear | Side |
|---|---|
| ![rear](img/assembly_rear.png) | ![side](img/assembly_frontflat.png) |

## Wiring

The Pi 5 has one PCIe lane, so a PCIe switch splits it four ways. Solid lines are PCIe
(16-pin FFC cables), dashed orange lines are 5 V power.

![wiring](img/wiring.png)

Source: `wiring.dot` (`dot -Tpng -Gdpi=130 wiring.dot -o img/wiring.png`).

## Files

- `roam_case.scad`: parametric model (OpenSCAD 2021.01 or newer). Every size is a variable at the top.
- `stl/roam_case_base.stl`: print upright, no supports.
- `stl/roam_case_lid.stl`: already flipped top side down, no supports.
- `wiring.dot`: the wiring diagram above.

```sh
openscad -D 'part="base"' -o stl/roam_case_base.stl roam_case.scad
openscad -D 'part="lid"'  -o stl/roam_case_lid.stl  roam_case.scad
```

Press F5 in OpenSCAD to see the assembly with see-through stand-ins for every board.

## Layout

- **Pi 5** on the left, its Ethernet/USB end at the front wall (direct cutouts), USB-C and
  micro HDMI out of the left wall, microSD slot in the rear wall.
- **On top of the Pi:** the PCIe switch HAT (over the Active Cooler), then the M.2 E-key
  HAT with the Wi-Fi card on top of that.
- **Right of the Pi:** the two 2.5 GbE boards (85 × 37.5 mm, the same length as the Pi),
  stacked on M2.5 × 18 mm standoffs, RJ45 end at the front wall.
- **Right wall:** 40 mm fan blowing out (`fan40 = false` removes it and narrows the case 11 mm).
- **Lid:** grilles over both stacks, two RP-SMA antenna holes about 100 mm apart, four M3
  screws into bosses in the corners.

## Parts list

Prices are rough, December 2026, from the makers' and resellers' listings.

| Qty | Part | About | Notes |
|---|---|---|---|
| 1 | Raspberry Pi 5 + official Active Cooler | | |
| 1 | 5 V / 5 A USB-C supply (27 W official) | $12 | Everything inside runs from it. |
| 1 | **Waveshare PCIe TO 4-CH HAT** (ASM1184e PCIe switch), 65 × 56.5 mm | $22 | 1 PCIe in, 4 out, Gen 2 x1 shared. Comes with FFC cables and a switch heatsink. ([CNX write-up](https://www.cnx-software.com/2025/07/09/use-four-pcie-ffc-connectors-on-the-raspberry-pi-5-with-waveshare-pcie-to-4-ch-hat/)) |
| 2 | **Waveshare PCIe TO 2.5G ETH Board (C)** (RTL8125), 85 × 37.5 mm | $10 each | FFC in, RJ45 out; can take 5 V from a 2-pin header. ([CNX write-up](https://www.cnx-software.com/2025/11/30/9-99-2-5gbe-pcie-adapter-for-raspberry-pi-5-uses-realtek-rtl8125-controller/)) |
| 1 | **Waveshare PCIe TO M.2 E KEY HAT+** | $10 | 2230 E-key cards. ([wiki](https://www.waveshare.com/wiki/PCIE_TO_M.2_E_KEY_HAT%2B)) |
| 1 | **AMD RZ616 (MediaTek MT7922)** M.2 2230 A+E key | $15 | The main README's recommended card. Avoid Intel cards (no 5 GHz access point on Linux). |
| 2 | MHF4 (IPEX4) to RP-SMA bulkhead pigtail, 15–20 cm | | Check the card's antenna connector; most 2230 cards use MHF4. |
| 2 | Dual-band RP-SMA antennas | | |
| 3 | 16-pin PCIe FFC cables, 50–100 mm | | One per downstream board; check what comes with the switch HAT. |
| 4 | M2.5 × 18 mm hex standoffs (female-male) | | Board B on top of board A. |
| 1 | 40 × 40 × 10 mm 5 V fan (e.g. Noctua NF-A4x10 5V) + 4 × M3 × 14 screws | $15 | |
| 8 | M2.5 × 6 screws | | Pi and board A into the printed standoffs (self-tap), or `standoff_hole = 3.6` for heat-set inserts. |
| 4 | M3 × 10 screws | | Lid. |
| 4 | Stick-on rubber feet, 10 mm, 5 mm or taller | | The floor vents need the gap. |

Roughly **$85** on top of the Pi, cooler and supply.

**Software:** the `rpi5` image already switches on the PCIe connector and includes the
RTL8125 driver (`r8169`) and the MT7922 driver and firmware, so no image change should be
needed. The switch is Gen 2, so leave the link at Gen 2 (no `pciex1_gen=3`).

**Power:** the switch HAT takes 5 V from the 40-pin header. The two Ethernet boards take
power over the FFC cable by default; if they brown out, feed them 5 V from their 2-pin
header instead. Extra load is roughly 6 W (about 1.2 A at 5 V), well within a 5 A supply.

## Risks to check first

1. **The PCIe switch on a Pi 5.** Some people report that a Pi 5 sees the ASM1184e
   switch but not the devices behind it ([raspberrypi/linux #6471](https://github.com/raspberrypi/linux/issues/6471),
   closed with no general fix; other Pi 5 owners have it working). Your README also notes a
   PCIe HAT that never brought up its link. **Before printing, test the switch HAT with one
   Ethernet board on the bench.** If it fails, the fallback is the
   [Radxa Dual 2.5G Router HAT](https://docs.radxa.com/en/accessories/network/dual-2.5-router-hat)
   (ASM2806 switch, known to work on a Pi 5 per [Jeff Geerling's PCIe database](https://pipci.jeffgeerling.com/hats/radxa-dual-2.5g-router.html)),
   which puts its ports on the HAT above the Pi instead of beside the USB ports.
2. **Bandwidth.** Everything shares one Gen 2 lane (about 4 Gb/s usable). Two 2.5 GbE ports
   and Wi-Fi can't all run flat out at once; routing between two 2.5 GbE ports tops out
   around 2 Gb/s each way.
3. **Heat.** Two HATs sit over the Active Cooler. The right-wall fan pulls air in through the
   floor, left wall and rear vents and across both stacks. Print in PETG or ASA, not PLA.

## Guesses to check before printing

Everything marked `GUESS` in the `.scad` file:

1. **2.5 GbE board mounting holes and RJ45 position** (`eth_holes`, `eth_jack_off`). I
   assumed corner holes 3.5 mm in and the jack centred across the board. If the jack sits
   near one edge, mount the boards with that edge toward the Pi and set `eth_jack_off`, so
   the jacks sit even closer to the USB ports.
2. **HAT heights** (`hat1_gap` = 16 mm over the Pi, `hat2_gap` = 12 mm between the HATs).
3. **Stack spacing for board B** (`eth_stack` = 18 mm).

A cheap first step: print only the front 25 mm of the base (cut it in the slicer) and
test-fit the jacks.
