# Roam PCIe I/O board (rev 0.1, schematic stage, not built)

A custom board that sits **beside the Raspberry Pi 5** in the Roam case and hangs two
2.5 Gb Ethernet ports and a Wi-Fi card off the Pi's single PCIe lane. Its two RJ45 ports
sit side by side on the case's front wall, right next to the Pi's USB ports.

![block diagram](block_diagram.png)

## Status

| Step | State |
|---|---|
| Architecture, parts, board outline | Done (this folder) |
| Schematic | **First draft.** 6 pages, 160 parts, every net connected. Generated from `gen_schematic.py`. Pin numbers marked VERIFY still need checking against the manufacturers' datasheets. |
| PCB layout | Not started |
| Prototype | Not started |

## Files

- `roam_pcie_schematic.pdf`: the schematic (root page plus 5 pages: power and Pi connection, PCIe switch, 2.5 GbE A, 2.5 GbE B, RJ45 and M.2).
- `roam_pcie.kicad_pro`, `*.kicad_sch`: the KiCad 7 project. Opens in KiCad 7 or newer. Nets are joined by global labels, not drawn wires.
- `gen_schematic.py`: the source of the schematic. Every part, pin and net is defined there. Edit it and re-run it rather than editing the `.kicad_sch` files by hand (or switch to hand-editing in KiCad for good once layout starts).
- `roam_pcie.net`: KiCad netlist exported from the schematic.
- `bom.csv`: bill of materials (36 lines, 160 parts).
- `board_outline.scad` → `board_outline.dxf`: board outline and mounting holes for KiCad's Edge.Cuts layer; `board_placement.png` shows the planned placement.
- `block_diagram.dot` → `block_diagram.png`.

Regenerate:

```sh
python3 gen_schematic.py
kicad-cli sch export pdf roam_pcie.kicad_sch -o roam_pcie_schematic.pdf
kicad-cli sch export netlist roam_pcie.kicad_sch -o roam_pcie.net
openscad -D 'show="outline"' -o board_outline.dxf board_outline.scad
dot -Tpng -Gdpi=130 block_diagram.dot -o block_diagram.png
```

## Main parts

| Ref | Part | Why |
|---|---|---|
| U3 | **Diodes PI7C9X2G404SL** PCIe Gen 2 packet switch, LQFP-128 | 1 upstream + 3 downstream x1 ports, built-in 100 MHz reference clock buffer, **public datasheet**, hand-solderable package. (ASMedia switches such as the ASM1184e need an NDA for their datasheets.) |
| U4, U5 | **Realtek RTL8125BG** 2.5 GbE controller | The chip on most 2.5 GbE cards and HATs. OpenWrt's `r8169` driver (already in the `rpi5` image) supports it. |
| J3 | 1x2 ganged (side-by-side) RJ45 with 2.5GBASE-T magnetics and LEDs | One part for both ports, about 32 mm wide and 13.6 mm tall, level with the Pi's Ethernet jack. Two single jacks also fit the 40 mm board edge. **Part not chosen yet.** |
| J4 | M.2 E-key socket (TE 2199230-4 or similar) + 2230 standoff | Wi-Fi card, e.g. AMD RZ616 (MediaTek MT7922), which the `rpi5` image supports. |
| J1 | 16-pin 0.5 mm FFC connector | Raspberry Pi 5 PCIe connector standard; opposite-side-contact cable, 50 mm or shorter. |
| J2 | JST-PH 4-pin | 5 V from the Pi's 40-pin header (pins 2, 4 = 5 V; 6, 14 = GND). The FFC only carries 1 A. |
| U1 | TI TPS62133 | 5 V → 3.3 V, 3 A. Switched on by the Pi's `PCIE_PWR_EN`. |
| U2 | TI TLV62569 | 5 V → 1.0 V, 2 A (switch core and both NIC cores). Starts after 3.3 V is good. |

## Design notes

- **PCIe:** the Pi's lane goes to switch port 0. Ports 1 and 2 go to the NICs, port 3 to the M.2 socket. The switch buffers the Pi's 100 MHz reference clock and gives each device its own copy (common clock). Each transmitter on this board has 100 nF AC-coupling capacitors; the M.2 card carries its own.
- **Power on:** `PCIE_PWR_EN` from the Pi enables the 3.3 V regulator, whose power-good enables 1.0 V. `PCIE_DET_WAKE` is held high from 5 V (3.6k/6.8k divider, per the Pi spec) so the Pi probes PCIe at boot even before the board's 3.3 V is up. A DNP resistor can force the board on.
- **Clock request:** the switch has no CLKREQ#, so the Pi's `PCIE_CLKREQ_N` is tied low and all device CLKREQ# pins are pulled up (clock always on).
- **Power budget:** about 0.7 W switch, about 1 W per NIC, up to about 5 W peak for the Wi-Fi card: roughly 2 A at 5 V peak, from the Pi's header with a 5 A supply.
- **Layout rules (for the next step):** 4 layers (signal, GND, power, signal). PCIe pairs 85 Ω differential, matched within 0.1 mm; reference clock pairs 100 Ω, matched within 0.25 mm; MDI pairs 100 Ω; nothing routed over split planes. Keep the switch and NICs near the jack, the M.2 socket toward the rear, regulators at the edge.
- **Outline:** 85 × 40 mm, M2.5 holes at (23, 3.5), (81.5, 3.5), (3.5, 36.5), (81.5, 36.5), measured from the jack end and the Pi-side edge. The case model (`../case/roam_case.scad`) uses the same numbers.

## Must check before layout

1. **Pin numbers marked VERIFY.** The switch pin map comes from the PI7C9X2G404SL datasheet (a few rows of the summary were ambiguous: check PERP/PERN per port, and the REFCLKO pairs). The RTL8125BG pin map comes from Radxa's published Taco schematic; Realtek's datasheet needs an NDA, so cross-check against a second open design. The Pi 5 FFC pin order comes from pinoutdb.org, and Raspberry Pi's own document says pins 1 and 2 both carry 5 V. Check it against Figure 2 of the official [PCIe connector standard](https://datasheets.raspberrypi.com/pcie/pcie-connector-standard.pdf).
2. **Switch straps and clock outputs:** SLOTCLK, PRSNT polarity, SCAN_EN, and whether the REFCLKO outputs want 49.9 Ω terminations (drawn) or the datasheet's own scheme.
3. **RTL8125BG supply mode:** the schematic powers its cores from the external 1.0 V rail with the internal regulator off (ENSWREG low). Confirm against the reference design.
4. **RJ45 part:** pick a 2.5G-rated 1x2 ganged jack with LEDs (or two single jacks) and replace J3's placeholder pin numbers and footprint.
5. **Pi 5 + switch compatibility:** some PCIe switches misbehave behind a Pi 5 (see raspberrypi/linux #6471). Before ordering boards, try to find and test any PI7C9X2G404-based PCIe expansion card on a Pi 5 with an RTL8125 card behind it.

## Making it

- The 0.4 mm pitch LQFP-128 and QFN-48 parts suit an assembly service (JLCPCB, PCBWay and similar) more than hand soldering.
- The PCB layout is the hard part: controlled-impedance PCIe and 2.5 GbE routing on 4 layers. Plan for an experienced layout pass and at least one prototype round.
