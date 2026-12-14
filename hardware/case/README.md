# Roam router case for Raspberry Pi 5 (v4, not printed yet)

A 3D-printable case for a **Raspberry Pi 5** and the custom **Roam PCIe I/O board**
(`../pcb`). The board sits beside the Pi and carries a PCIe switch, two 2.5 Gb Ethernet
ports side by side in one jack, and an M.2 Wi-Fi card, all running off the Pi's PCIe port.
The two new ports sit on the front, right beside the Pi's USB ports. Outside size about
**105 × 93 × 37 mm** (width × depth × height, lid on, without feet).

![front](img/assembly_front.png)

Front panel, left to right: Pi Ethernet (1 GbE), USB 3, USB 2, then the two 2.5 GbE
ports side by side (A, then B), level with the Pi's own Ethernet port.

![front panel](img/front_panel.png)

![rear](img/assembly_rear.png)

## Files

- `roam_case.scad`: parametric model (OpenSCAD 2021.01 or newer).
- `stl/roam_case_base.stl`: print upright, no supports.
- `stl/roam_case_lid.stl`: already flipped top side down, no supports.

```sh
openscad -D 'part="base"' -o stl/roam_case_base.stl roam_case.scad
openscad -D 'part="lid"'  -o stl/roam_case_lid.stl  roam_case.scad
```

Press F5 in OpenSCAD to see the assembly with see-through stand-ins.

## Layout

- **Pi 5** on the left: Ethernet/USB end at the front wall, USB-C and micro HDMI out of the
  left wall, microSD slot in the rear wall.
- **I/O board** on the right (85 × 40 mm, 2 mm from the Pi): side-by-side RJ45 jack at the front,
  M.2 card in the middle, PCIe FFC and 5 V connectors at the rear, facing the Pi's PCIe
  connector and GPIO header. Its outline and holes match `../pcb/board_outline.scad`.
- **Lid:** grille over the Pi's Active Cooler, 40 mm exhaust fan over the I/O board
  (`fan40 = false` swaps it for a grille), two RP-SMA antenna holes about 105 mm apart,
  four M3 screws into bosses in the corners.
- **Vents:** floor under both boards (use feet 5 mm or taller), both side walls, rear wall.

## Parts for the case itself

| Qty | Part |
|---|---|
| 1 | Raspberry Pi 5 + Active Cooler + 5 V / 5 A USB-C supply |
| 1 | Roam PCIe I/O board (see `../pcb`, not built yet) + MT7922 Wi-Fi card |
| 1 | 16-pin PCIe FFC cable, opposite-side contacts, 50 mm or shorter |
| 1 | 4-wire JST-PH to Dupont cable (Pi header pins 2, 4, 6, 14) |
| 2 | MHF4 to RP-SMA bulkhead pigtail, 15–20 cm, + 2 dual-band antennas |
| 1 | 40 × 40 × 10 mm 5 V fan + 4 × M3 × 14 screws (optional) |
| 8 | M2.5 × 6 screws (Pi and I/O board into printed standoffs) |
| 4 | M3 × 10 screws (lid) |
| 4 | Rubber feet, 5 mm or taller |

Print in PETG or ASA, not PLA.

## Guesses to check

- 1x2 RJ45 size (`rj_w` = 32, `rj_h` = 13.6 mm), until the actual jack is chosen.
- The jack opening assumes the jack starts 1 mm from the board's Pi-side edge (centre at
  `rj_y` = 17 mm); the PCB layout has to put it there.
