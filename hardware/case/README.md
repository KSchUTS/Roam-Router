# Roam router case (v2, not printed yet)

A 3D-printable case that fits **either a Raspberry Pi 5 or a Raspberry Pi 4** (one board at
a time), with **two extra 2.5 Gb Ethernet ports** from USB 3 adapters and room for a
**dedicated Wi-Fi radio**. The same base and lid print for both boards. Outside size about
**126 × 156 × 41 mm** (width × depth × height, lid on, without feet).

| Pi 5 (with M.2 Wi-Fi HAT) | Pi 4 (with a USB Wi-Fi adapter) |
|---|---|
| ![Pi 5](img/assembly_front.png) | ![Pi 4](img/assembly_pi4.png) |

Rear view and the floor seen from above (front at the bottom):

| Rear | Floor |
|---|---|
| ![rear](img/assembly_rear.png) | ![floor](img/base_top.png) |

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
stand-ins. Set `board = "pi4"` or `"pi5"` to switch the stand-ins; the printed parts don't change.

## How one case fits both boards

The Pi 4 and Pi 5 share the board size, the mounting holes, and the positions of USB-C,
micro HDMI and microSD. They differ in the **order of the Ethernet and USB jacks**
(Pi 5: Ethernet, USB 3, USB 2; Pi 4: USB 2, USB 3, Ethernet). So the board sits **inside**,
set back 64 mm from the front wall. None of its own Ethernet or USB jacks needs a cutout;
short cables bring them to a standard front panel.

- **Left wall:** USB-C power and both micro HDMI ports (direct, same place on both boards).
- **Rear wall:** microSD slot with a finger notch.
- **Front panel, left to right:**
  1. Keystone: the Pi's own Ethernet port (15 cm patch cable inside).
  2. Keystone: one of the Pi's USB ports (USB-A keystone coupler), for tethering a phone
     or a USB stick. `ks_count = 1` drops it.
  3. and 4. RJ45 sockets of the two USB 3 to 2.5 GbE adapters, which lie on rails
     beside the board and plug into the Pi's two blue USB 3 ports.
- **Lid:** grille over the board, 40 mm exhaust fan over the adapters, two RP-SMA
  antenna holes about 130 mm apart, three M3 screws.

## Dedicated Wi-Fi

The Pi 4 has no PCIe connector, so the Wi-Fi radio differs by board. Both use the same
two antenna holes in the lid.

- **Pi 5:** a PCIe M.2 E-key HAT on top of the board with an MT7922 card. The lid
  leaves about 4 mm over the card.
- **Pi 4:** a USB Wi-Fi adapter with detachable antennas (MT7921AU, for example the Alfa
  AWUS036AXML from the main README's tested list) lies in the **Wi-Fi bay** behind the
  NIC adapters, held by two zip-tie anchors, and plugs into the remaining USB 2 port.
  Two short RP-SMA extension cables go from the adapter to the lid.
- A Pi 5 can use the USB adapter instead of the HAT too, if you prefer one parts list.

## Parts list

Prices and links are examples, December 2026; none are tested in this case yet.

**Same for both boards**

| Qty | Part | Notes |
|---|---|---|
| 2 | USB 3 (USB-A) to 2.5 GbE adapter, Realtek **RTL8156B**, short built-in cable | **Needs a driver the image doesn't have yet** (see below). |
| 1 | Cat6 keystone coupler (pass-through) + 15 cm slim patch cable | Pi's own Ethernet. |
| 1 | USB-A keystone coupler + 15 cm USB-A male to male cable | Optional (`ks_count = 1` without it). |
| 2 | Dual-band 2.4/5 GHz RP-SMA antenna | |
| 1 | 40 × 40 × 10 mm 5 V fan (e.g. Noctua NF-A4x10 5V) + 4 × M3 × 14 screws | Optional (`fan40 = false` gives a grille). Powered from the Pi's 5 V and GND pins (4 and 6). |
| 4 | M2.5 × 6 screws | Board into the printed standoffs (self-tap), or `standoff_hole = 3.6` for heat-set inserts. |
| 3 | M3 × 10 screws | Lid. Self-tap, or `post_hole = 4.0` for heat-set inserts. |
| 4 | Stick-on rubber feet, 10 mm round, **5 mm or taller** | The floor vents need the gap under the case. |
| 3–4 | 4–5 mm zip ties | Adapters on their rails. |

**Pi 5**

| Qty | Part | Notes |
|---|---|---|
| 1 | Official Active Cooler | |
| 1 | [Waveshare PCIe to M.2 E-Key HAT+](https://www.waveshare.com/wiki/PCIE_TO_M.2_E_KEY_HAT%2B) | 2230 E-key cards, sits over the Active Cooler. ([Pi Hut listing](https://thepihut.com/products/pcie-to-m-2-e-key-hat-for-raspberry-pi-5)) |
| 1 | AMD RZ616 (MediaTek MT7922), M.2 2230 A+E key | The main README's recommended card; the `rpi5` image has `mt7921e` and the MT7922 firmware. Avoid Intel CNVi cards. |
| 2 | MHF4 (IPEX4) to RP-SMA bulkhead pigtail, 20 cm | Most 2230 cards use MHF4, not U.FL; check yours. |
| 1 | 5 V / 5 A USB-C supply | |

**Pi 4**

| Qty | Part | Notes |
|---|---|---|
| 1 | Low heatsink (≤ 10 mm) | |
| 1 | USB Wi-Fi adapter with RP-SMA antenna sockets, MT7921AU (e.g. Alfa AWUS036AXML) | Body up to about 28 × 80 × 13 mm fits the bay (GUESS on the Alfa's size). |
| 2 | RP-SMA male to RP-SMA female bulkhead extension, 15 cm | From the adapter to the lid. |
| 1 | 5 V / 3 A USB-C supply | |

**Driver needed:** the current `build.sh` has no USB 2.5 GbE driver. RTL8156B adapters
need `kmod-usb-net-rtl8152` (plus `r8152-firmware`) in the image before the two front
ports work. That is a separate change to the router image.

**USB budget:** the two adapters take both USB 3 ports. That leaves two USB 2 ports: one
for the front USB keystone and, on a Pi 4, one for the Wi-Fi adapter.

## Cooling

- Air comes in through floor slots under the board and the Wi-Fi bay (hence tall feet)
  and through side slots near the top of each side wall and the rear wall.
- Pi 5: the Active Cooler pulls air through the HAT's cut-out and the lid grille above it.
- The lid fan over the adapters should **blow out** (fan label facing the lid). It pulls
  air past the NIC adapters (around 1 W each) and the Wi-Fi bay.
- Print in **PETG or ASA**, not PLA: PLA softens near 55 °C, which the inside can reach.

## Antennas

- Two holes in the lid, front-left and rear-right, about 130 mm apart: more than half a
  wavelength at 2.4 GHz (62 mm). Vertical antennas on a flat box give the best horizontal coverage.
- The lid stays tied to the radio by the pigtails or extension cables; lift it and lay it beside the case.
- Keep those cables away from the USB 3 cables: USB 3 is known to interfere with 2.4 GHz.

## Guesses to check before printing

Everything marked `GUESS` in the `.scad` file. The big ones:

1. **USB NIC adapter size** (`nic_l`, `nic_w`, `nic_h`, `nic_jack_z`): assumed 62 × 24 × 17 mm
   with the RJ45 socket centre 8.5 mm up. Measure the adapter you buy; these set the front openings.
2. **HAT height** (`hat_gap` = 16 mm above the Pi 5 board) and footprint.
3. **Keystone cutout** (`ks_w`, `ks_h`): sizes vary by brand.
4. **USB Wi-Fi adapter size** for the Pi 4 bay.
5. The Pi 5 power button is not reachable with the lid on.

A cheap first step: print only the front 30 mm of the base (cut it in the slicer) and
test-fit the keystones and adapters.

## Alternatives considered

- **Board's own jacks through the wall** (like most Pi cases): would need a different
  base for each board, because the jack order differs. Rejected so one print fits both.
- **Dual 2.5 GbE PCIe HAT** on a Pi 5: faster wired ports, but the Pi 5 has one PCIe lane
  (so the Wi-Fi card would have to go), and a Pi 4 can't use it.
