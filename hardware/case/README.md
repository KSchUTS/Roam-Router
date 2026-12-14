# Roam dual-Pi case (v1, not printed yet)

A 3D-printable enclosure for a **Raspberry Pi 5** (the router, with a dedicated
M.2 Wi-Fi card) and a **Raspberry Pi 4** side by side, with **two extra 2.5 Gb
Ethernet ports** from USB 3 adapters. Outside size about **133 × 158 × 41 mm**
(width × depth × height, lid on, without feet).

| Front | Rear |
|---|---|
| ![front](img/assembly_front.png) | ![rear](img/assembly_rear.png) |

Floor seen from above (front at the bottom): Pi 5 standoffs top left, Pi 4 top right,
NIC rails bottom right.

![base](img/base_top.png)

Files:
- `roam_case.scad`: the parametric model (OpenSCAD 2021.01 or newer). Every size is a variable at the top.
- `stl/roam_case_base.stl`: print upright, no supports.
- `stl/roam_case_lid.stl`: already flipped top side down for printing, no supports.

Re-export after changing a parameter:

```sh
openscad -D 'part="base"' -o stl/roam_case_base.stl roam_case.scad
openscad -D 'part="lid"'  -o stl/roam_case_lid.stl  roam_case.scad
```

Open `roam_case.scad` in OpenSCAD and press F5 to see the assembly with see-through
stand-ins for the boards, HAT, adapters and fan.

## Layout

- **Pi 5, left side, ports facing the front bay.** Its USB-C and micro HDMI come out
  of the left wall; its microSD slot is in the rear wall (finger notch). The M.2 HAT
  sits on top of it, over the Active Cooler.
- **Pi 4, right side, turned the other way.** Its Ethernet and four USB ports come out
  of the rear wall, USB-C and micro HDMI out of the right wall. Its microSD is inside
  (lid off to swap it).
- **Front bay (66 mm deep):** the two USB NIC adapters lie front to back with their
  RJ45 sockets showing through the front wall. Their cables plug into the Pi 5's blue
  USB 3 ports. The Pi 5's own Ethernet port reaches the front through a keystone coupler
  and a 15 cm patch cable.
- **Front panel, left to right:** Pi 5 Ethernet (keystone), NIC A, NIC B.
- **Lid:** grille over the Pi 5 HAT, 40 mm fan over the Pi 4, two RP-SMA antenna holes,
  three M3 screws. The front-left corner has no screw (the keystone is there); the lid's
  locating lip holds it.

## Parts list

Prices are rough, December 2026. Links are examples, not tested in this case.

| Qty | Part | Notes |
|---|---|---|
| 1 | Raspberry Pi 5 + official Active Cooler | Needs a 5 V / 5 A USB-C supply (see the main README). |
| 1 | Raspberry Pi 4 + low heatsink (≤ 10 mm) | 5 V / 3 A USB-C supply. |
| 1 | [Waveshare PCIe to M.2 E-Key HAT+](https://www.waveshare.com/wiki/PCIE_TO_M.2_E_KEY_HAT%2B) for Pi 5 | Takes 2230 E-key cards, sits over the Active Cooler. ([Pi Hut listing](https://thepihut.com/products/pcie-to-m-2-e-key-hat-for-raspberry-pi-5)) |
| 1 | Wi-Fi card: AMD RZ616 (MediaTek MT7922), M.2 2230 A+E key | The main README's recommended card; the `rpi5` image already has `mt7921e` and the MT7922 firmware. Avoid Intel CNVi cards. |
| 2 | MHF4 (IPEX4) to RP-SMA bulkhead pigtail, **20 cm** | Most 2230 cards use MHF4, not U.FL; check yours. 20 cm reaches the lid holes with the lid off to one side. |
| 2 | Dual-band 2.4/5 GHz RP-SMA antenna | |
| 2 | USB 3 (USB-A) to 2.5 GbE adapter, Realtek **RTL8156B**, short built-in cable | Lies inside the case. **Needs a driver the image doesn't have yet** (see below). |
| 1 | Cat6 keystone coupler (pass-through) | Snaps into the 1.6 mm front panel. |
| 1 | 15 cm slim Cat6 patch cable | Pi 5 Ethernet to the keystone. |
| 1 | 40 × 40 × 10 mm 5 V fan (e.g. Noctua NF-A4x10 5V) + 4 × M3 × 14 screws | Optional (`fan40 = false` gives a grille). Powered from the Pi 4's 5 V and GND pins (4 and 6). |
| 8 | M2.5 × 6 screws | Self-tap into the printed standoffs, or set `standoff_hole = 3.6` for heat-set inserts. |
| 3 | M3 × 10 screws | Lid. Self-tap, or `post_hole = 4.0` for heat-set inserts. |
| 4 | Stick-on rubber feet, 10 mm round, **5 mm or taller** | The floor vents need the gap under the case. |
| 2–3 | 4–5 mm zip ties | Hold the NIC adapters on their rails. |

**Driver needed:** the current `build.sh` has no USB 2.5 GbE driver. RTL8156B
adapters need `kmod-usb-net-rtl8152` (plus `r8152-firmware`) added to the image before
the two front ports work. That is a separate change to the router image.

## Cooling

- Air comes in through floor slots under each board (hence tall feet) and through
  side slots near the top of each side wall.
- The Pi 5 Active Cooler pulls air through the HAT's cut-out and the lid grille above it.
- The lid fan over the Pi 4 should **blow out** (label side of the fan facing the lid),
  which also pulls air past the NIC adapters. USB 2.5 GbE adapters run warm (around
  1 W each).
- Rough heat inside at full load: Pi 5 about 10 W, Pi 4 about 6 W, Wi-Fi card 2 to 3 W,
  two adapters about 2 W. Without the fan, expect the Pi 4 to throttle under sustained load.
- Print in **PETG or ASA**, not PLA: PLA softens near 55 °C, which the inside can reach.

## Antennas

- Default (`antenna_mount = "lid"`): two holes in the lid, front-left and right, about
  105 mm apart. Vertical antennas on a flat box give the best horizontal coverage, and
  the spacing is more than half a wavelength at 2.4 GHz (62 mm).
- The lid then stays tied to the HAT by the pigtails; lift it and lay it beside the case.
- `antenna_mount = "rear"` moves both holes to the rear wall above the Pi 4 ports instead
  (closer together, about 40 mm, so a less even pattern), so the lid comes off freely.
- Keep the pigtails away from the USB 3 cables: USB 3 is known to interfere with 2.4 GHz.

## Port cutouts

- Ethernet/USB openings are the jack size plus 0.8 mm each side. USB-C and HDMI openings
  are sized for the plug overmold (13 × 8 mm and 12 × 8 mm) so normal cables fit, not only slim ones.
- Keystones snap into a 14.9 × 16.5 mm opening in a wall thinned to 1.6 mm. Keystone
  sizes vary by brand: adjust `ks_w`, `ks_h`, `ks_panel`.
- More keystones: raise `ks_count`. Extra ones go to the right of the first, at `ks_pitch`.

## Guesses to check before printing

Everything marked `GUESS` in the `.scad` file. The big ones:

1. **USB NIC adapter size** (`nic_l`, `nic_w`, `nic_h`, `nic_jack_z`): I assumed 62 × 24 × 17 mm
   with the RJ45 socket centre 8.5 mm up. Measure the adapter you buy; these decide the
   front openings.
2. **HAT height** (`hat_gap` = 16 mm above the Pi 5 board) and footprint. The lid has
   about 4 mm spare over the Wi-Fi card.
3. **Pi 4 jack overhang** past the board edge (`rear_gap` = 2.5 mm).
4. **Keystone cutout** (`ks_w`, `ks_h`).
5. The Pi 5 power button is not reachable with the lid on.

A cheap first step: print only the front and rear walls (cut the model in your slicer at
about 30 mm from each end) and test-fit the jacks, keystone and adapters.

## Alternatives considered

- **Dual 2.5 GbE PCIe HAT** (Waveshare PCIe to 2-CH 2.5G ETH HAT+, Radxa Dual 2.5G Router HAT):
  faster and more reliable wired ports than USB, but the Pi 5 has a single PCIe lane,
  so the Wi-Fi card would have to move to USB. Chosen against for v1 because a dedicated
  Wi-Fi card was the goal.
- **Pi 4 stacked above the Pi 5:** smaller footprint (about 70 × 100 mm) but about 75 mm
  tall, worse airflow, and the Pi 4 would sit right on top of the Wi-Fi card.
