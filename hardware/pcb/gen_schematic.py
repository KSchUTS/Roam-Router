#!/usr/bin/env python3
"""Generate the KiCad 7 schematic for the Roam PCIe I/O board.

The board sits beside a Raspberry Pi 5 inside the Roam case and hangs everything off
the Pi's single PCIe lane:

  Pi 5 PCIe FFC -> PI7C9X2G404SL PCIe switch (1 up, 3 down, Gen 2 x1)
                     port 1 -> RTL8125BG 2.5 GbE -> RJ45 A of a side-by-side 1x2 jack (next to the Pi)
                     port 2 -> RTL8125BG 2.5 GbE -> RJ45 B (outer)
                     port 3 -> M.2 2230 E-key socket (Wi-Fi card, e.g. MT7922)

Every part, pin and net is defined in this file; the script writes roam_pcie.kicad_sch
(symbols connected by net labels, no drawn wires) and bom.csv. Run it, then:

  kicad-cli sch erc roam_pcie.kicad_sch
  kicad-cli sch export pdf roam_pcie.kicad_sch -o roam_pcie_schematic.pdf
  kicad-cli sch export netlist roam_pcie.kicad_sch -o roam_pcie.net

Pin numbers marked VERIFY come from secondary sources (datasheet excerpts, a reference
schematic) and must be checked against the manufacturer's datasheet before layout.
"""
import csv
import os
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = "roam_pcie"
G = 2.54                      # pin pitch / grid
ROOT_UUID = str(uuid.uuid5(uuid.NAMESPACE_URL, "roam-pcie-root"))
_n = 0


def uid():
    global _n
    _n += 1
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f"roam-pcie-{_n}"))


# --------------------------------------------------------------------------- parts
# A part: ref, symbol name, value, footprint, MPN, pins.
# pins: list of (number, name, type, side, net) ; side "L" or "R"; net None = no connect.
# type: KiCad electrical type (input, output, bidirectional, passive, power_in, power_out, no_connect)
parts = []
notes = []      # (sheet, text) free text
SHEET = "power"
SHEETS = [("power", "Power and Pi 5 connection"), ("switch", "PCIe switch"),
          ("nic1", "2.5 GbE port A"), ("nic2", "2.5 GbE port B"), ("io", "RJ45 jack and M.2 Wi-Fi")]


def part(ref, sym, value, fp, mpn, pins, at, verify=False, desc=""):
    parts.append(dict(ref=ref, sym=sym, value=value, fp=fp, mpn=mpn, pins=pins, at=at,
                      verify=verify, desc=desc, sheet=SHEET))


def two(ref, value, fp, mpn, n1, n2, at, sym="R", desc=""):
    """Two-pin passive drawn horizontally: pin 1 left, pin 2 right."""
    part(ref, sym, value, fp, mpn, [("1", "~", "passive", "L", n1), ("2", "~", "passive", "R", n2)], at, desc=desc)


R0402 = "Resistor_SMD:R_0402_1005Metric"
C0402 = "Capacitor_SMD:C_0402_1005Metric"
C0603 = "Capacitor_SMD:C_0603_1608Metric"
C0805 = "Capacitor_SMD:C_0805_2012Metric"


# Passive placement helper: a column of two-pin parts starting at (x, y)
class Col:
    def __init__(self, x, y, step=7.62):
        self.x, self.y, self.step = x, y, step

    def add(self, ref, value, fp, mpn, n1, n2, sym="R", desc=""):
        two(ref, value, fp, mpn, n1, n2, (self.x, self.y), sym=sym, desc=desc)
        self.y += self.step


rc = {"R": 0, "C": 0, "L": 0, "FB": 0, "D": 0, "Y": 0, "JP": 0}


def ref(kind):
    rc[kind] += 1
    return f"{kind}{rc[kind]}"


def R(col, value, n1, n2, desc=""):
    col.add(ref("R"), value, R0402, "", n1, n2, "R", desc)


def C(col, value, n1, n2="GND", fp=C0402, desc=""):
    col.add(ref("C"), value, fp, "", n1, n2, "C", desc)


# =========================================================================== J1: Pi 5 PCIe FFC
# Pinout per pinoutdb.org (Pi 5 J20). VERIFY against Figure 2 of Raspberry Pi's
# "Raspberry Pi Connector for PCIe" (RP-008298-DS-1): its text says pins 1 AND 2 carry 5 V.
# Names are from the Pi's side: PCIE_TX is what the Pi sends (our switch receives it).
part("J1", "PI5_PCIE_FFC", "Pi 5 PCIe FFC", "Connector_FFC-FPC:Hirose_FH12-16S-0.5SH_1x16-1MP_P0.50mm_Horizontal",
     "Hirose FH12-16S-0.5SH(55)", [
         ("1", "5V", "passive", "R", "+5V_FFC"),
         ("2", "GND", "passive", "R", "GND"),
         ("3", "PCIE_CLK_P", "passive", "R", "PI_REFCLK_P"),
         ("4", "PCIE_CLK_N", "passive", "R", "PI_REFCLK_N"),
         ("5", "GND", "passive", "R", "GND"),
         ("6", "PCIE_RX_P", "passive", "R", "PI_RX_P"),
         ("7", "PCIE_RX_N", "passive", "R", "PI_RX_N"),
         ("8", "GND", "passive", "R", "GND"),
         ("9", "PCIE_TX_P", "passive", "R", "PI_TX_P"),
         ("10", "PCIE_TX_N", "passive", "R", "PI_TX_N"),
         ("11", "GND", "passive", "R", "GND"),
         ("12", "PCIE_PWR_EN", "passive", "R", "PCIE_PWR_EN"),
         ("13", "PCIE_DET_WAKE", "passive", "R", "PCIE_DET_WAKE"),
         ("14", "PCIE_CLKREQ_N", "passive", "R", "PCIE_CLKREQ_N"),
         ("15", "PCIE_RST_B", "passive", "R", "PCIE_RST_N"),
         ("16", "GND", "passive", "R", "GND"),
     ], at=(40, 60), verify=True, desc="Pi 5 PCIe, 16-pin 0.5 mm FFC, opposite-side-contact cable, 50 mm max")

# J2: 5 V from the Pi's 40-pin header (pins 2, 4 = 5 V; 6, 14 = GND). The FFC only gives 1 A.
part("J2", "PWR_IN_4", "5V from Pi GPIO", "Connector_JST:JST_PH_B4B-PH-K_1x04_P2.00mm_Vertical",
     "JST B4B-PH-K-S", [
         ("1", "5V", "passive", "R", "+5V"),
         ("2", "5V", "passive", "R", "+5V"),
         ("3", "GND", "passive", "R", "GND"),
         ("4", "GND", "passive", "R", "GND"),
     ], at=(40, 140), desc="Cable to Pi 5 header pins 2/4 (5 V) and 6/14 (GND)")

c = Col(70, 40)
R(c, "0R DNP", "+5V_FFC", "+5V", "Optional: also take 5 V from the FFC (1 A max)")
R(c, "3.6k", "+5V", "PCIE_DET_WAKE", "DET_WAKE high at boot so the Pi probes PCIe (Pi spec divider)")
R(c, "6.8k", "PCIE_DET_WAKE", "GND")
R(c, "100k", "PCIE_PWR_EN", "GND", "Pi spec: 100k pull-down on PCIE_PWR_EN")
R(c, "10k DNP", "+5V", "PCIE_PWR_EN", "Fit to power the board without PCIE_PWR_EN")
R(c, "0R", "PCIE_CLKREQ_N", "GND", "Clock always on (switch has no CLKREQ)")
C(c, "47uF", "+5V", fp=C0805, desc="Bulk on 5 V input")
C(c, "100nF", "+5V")

# =========================================================================== power
# U1: TPS62133 3.3 V / 3 A buck (VQFN-16 3x3). Pin map VERIFY (TI SLVSAG7).
part("U1", "TPS62133", "TPS62133RGTR", "Package_DFN_QFN:Texas_RGT0016C_EP1.6x1.6mm", "TI TPS62133RGTR", [
    ("11", "PVIN", "power_in", "L", "+5V"),
    ("12", "PVIN", "power_in", "L", "+5V"),
    ("10", "AVIN", "power_in", "L", "+5V"),
    ("13", "EN", "input", "L", "PCIE_PWR_EN"),
    ("7", "FSW", "input", "L", "GND"),
    ("8", "DEF", "input", "L", "GND"),
    ("9", "SS/TR", "passive", "L", "U1_SS"),
    ("1", "SW", "power_out", "R", "U1_SW"),
    ("2", "SW", "power_out", "R", "U1_SW"),
    ("3", "SW", "power_out", "R", "U1_SW"),
    ("14", "VOS", "input", "R", "+3V3"),
    ("5", "FB", "input", "R", "+3V3"),
    ("4", "PG", "output", "R", "PG_3V3"),
    ("6", "AGND", "power_in", "R", "GND"),
    ("15", "PGND", "power_in", "R", "GND"),
    ("16", "PGND", "power_in", "R", "GND"),
    ("17", "EP", "power_in", "R", "GND"),
], at=(40, 200), verify=True, desc="5 V -> 3.3 V, 3 A")
c = Col(70, 185)
two(ref("L"), "1uH 3A", "Inductor_SMD:L_Taiyo-Yuden_MD-3030", "Coilcraft XFL4020-102", "U1_SW", "+3V3", (c.x, c.y), "L"); c.y += 7.62
C(c, "10uF", "+5V", fp=C0805, desc="U1 input")
C(c, "22uF", "+3V3", fp=C0805, desc="U1 output")
C(c, "22uF", "+3V3", fp=C0805)
C(c, "3.3nF", "U1_SS", desc="U1 soft start")
R(c, "100k", "+3V3", "PG_3V3", "PG pull-up")

# U2: TLV62569 1.0 V / 2 A buck (SOT-23-5), enabled by 3.3 V power-good (3.3 V before 1.0 V).
part("U2", "TLV62569DBV", "TLV62569DBVR", "Package_TO_SOT_SMD:SOT-23-5", "TI TLV62569DBVR", [
    ("4", "VIN", "power_in", "L", "+5V"),
    ("1", "EN", "input", "L", "PG_3V3"),
    ("2", "GND", "power_in", "L", "GND"),
    ("3", "SW", "power_out", "R", "U2_SW"),
    ("5", "FB", "input", "R", "U2_FB"),
], at=(40, 250), desc="5 V -> 1.0 V, 2 A (switch core + both NIC cores)")
c = Col(70, 245)
two(ref("L"), "2.2uH 2A", "Inductor_SMD:L_0805_2012Metric", "Murata DFE201610E-2R2M", "U2_SW", "+1V0", (c.x, c.y), "L"); c.y += 7.62
R(c, "100k", "+1V0", "U2_FB", "Vout = 0.6 V x (1 + 100k/150k) = 1.0 V")
R(c, "150k", "U2_FB", "GND")
C(c, "10uF", "+5V", fp=C0805, desc="U2 input")
C(c, "22uF", "+1V0", fp=C0805, desc="U2 output")

# Analog rails behind ferrites
c = Col(70, 290)
two(ref("FB"), "600R@100MHz 2A", "Inductor_SMD:L_0603_1608Metric", "Murata BLM18KG601SN1D", "+1V0", "+1V0_A", (c.x, c.y), "L"); c.y += 7.62
two(ref("FB"), "600R@100MHz 2A", "Inductor_SMD:L_0603_1608Metric", "Murata BLM18KG601SN1D", "+3V3", "+3V3_A", (c.x, c.y), "L"); c.y += 7.62
C(c, "10uF", "+1V0_A", fp=C0603)
C(c, "10uF", "+3V3_A", fp=C0603)
# Power LED
R(c, "1k", "+3V3", "LED_PWR")
part(ref("D"), "LED", "green", "LED_SMD:LED_0603_1608Metric", "", [("2", "A", "passive", "L", "LED_PWR"), ("1", "K", "passive", "R", "GND")], (c.x, c.y), desc="3.3 V on")
c.y += 7.62
# PWR_FLAGs: nets driven from off-board (cable) or by regulators
for net, y in [("+5V", 330), ("GND", 340), ("+5V_FFC", 350)]:
    part(f"#FLG{net}", "PWR_FLAG", "PWR_FLAG", "", "", [("1", "pwr", "power_out", "R", net)], (40, y))

# =========================================================================== U3: PCIe switch
SHEET = "switch"
P = []   # (num, name, type, side, net)


def p(num, name, net, typ="passive", side="L"):
    P.append((str(num), name, typ, side, net))


# Left side: power, straps, clocks in; right side: lanes and resets.
for n in (3, 23, 29, 31, 40, 55, 62, 65, 91): p(n, "VDDC", "+1V0", "power_in")
for n in (13, 14): p(n, "VDDCAUX", "+1V0", "power_in")
for n in (99, 105, 108, 119, 125): p(n, "AVDD", "+1V0_A", "power_in")
for n in (1, 8, 49, 64, 96): p(n, "VDDR", "+3V3", "power_in")
for n in (79, 82, 84): p(n, "CVDDR", "+3V3_A", "power_in")
p(15, "VAUX", "+3V3", "power_in")
p(113, "AVDDH", "+3V3_A", "power_in")
for n in (2, 4, 11, 12, 30, 32, 34, 41, 50, 56, 61, 63, 66, 87, 90, 95, 104, 120, 126): p(n, "VSS", "GND", "power_in")
for n in (109, 112): p(n, "CGND", "GND", "power_in")
p(115, "REXT_GND", "GND", "power_in")
p(129, "EPAD", "GND", "power_in")
p(116, "REXT", "SW_REXT")
p(86, "IREF", "SW_IREF")
p(10, "PERST_L", "PCIE_RST_N", "input")
p(60, "CLKBUF_PD", "GND", "input")
p(74, "REFCLKI_P", "PI_REFCLK_P", "input")
p(73, "REFCLKI_N", "PI_REFCLK_N", "input")
p(110, "REFCLKP", "SW_REFCLK_IN_P", "input")
p(111, "REFCLKN", "SW_REFCLK_IN_N", "input")
p(9, "TEST1", "SW_TEST1")
p(16, "TEST2", "SW_TEST2")
p(17, "TEST3", "SW_TEST3")
p(22, "TEST4", "SW_TEST4")
p(25, "TEST5", "SW_TEST5")
p(51, "TEST6", "SW_TEST6")
p(72, "SCAN_EN", "SW_SCAN_EN")
p(33, "SLOTCLK", "SW_SLOTCLK")
p(26, "SMBCLK", "SW_SMBCLK")
p(27, "SMBDATA", "SW_SMBDATA")
p(92, "TMS", "SW_TMS")
p(94, "TRST_L", "SW_TRST")
for n, nm in [(19, "PRSNT1"), (20, "PRSNT2"), (21, "PRSNT3")]: p(n, nm, "SW_PRSNT")
# straps left at their internal defaults, debug and unused pins
for n, nm in [(18, "VC1_EN"), (24, "RXPOLINV_DIS"), (53, "PL_512B"), (28, "PWR_SAV"),
              (45, "SLOT_IMP1"), (46, "SLOT_IMP2"), (47, "SLOT_IMP3"),
              (36, "GPIO0"), (35, "GPIO1"), (37, "GPIO2"), (38, "GPIO3"), (39, "GPIO4"),
              (42, "GPIO5"), (43, "GPIO6"), (44, "GPIO7"), (70, "EECLK"), (71, "EEPD"),
              (67, "PORTSTATUS0"), (68, "PORTSTATUS1"), (69, "PORTSTATUS2"),
              (88, "TDO"), (89, "TCK"), (93, "TDI"),
              (48, "NC"), (52, "NC"), (54, "NC"), (57, "NC"), (58, "NC"), (59, "NC"), (114, "NC")]:
    p(n, nm, None)
# right side: lanes (port 0 = upstream to the Pi)
R_ = "R"
p(128, "PERP0", "PI_TX_P", "input", R_); p(127, "PERN0", "PI_TX_N", "input", R_)
p(124, "PETP0", "SW_TX0_P", "output", R_); p(123, "PETN0", "SW_TX0_N", "output", R_)
p(97, "PERP1", "NIC1_TX_P", "input", R_); p(98, "PERN1", "NIC1_TX_N", "input", R_)
p(100, "PETP1", "SW_TX1_P", "output", R_); p(101, "PETN1", "SW_TX1_N", "output", R_)
p(102, "PERP2", "NIC2_TX_P", "input", R_); p(103, "PERN2", "NIC2_TX_N", "input", R_)
p(106, "PETP2", "SW_TX2_P", "output", R_); p(107, "PETN2", "SW_TX2_N", "output", R_)
p(122, "PERP3", "WIFI_TX_P", "input", R_); p(121, "PERN3", "WIFI_TX_N", "input", R_)
p(118, "PETP3", "SW_TX3_P", "output", R_); p(117, "PETN3", "SW_TX3_N", "output", R_)
p(85, "REFCLKO_P0", "SW_CLKO0_P", "output", R_); p(83, "REFCLKO_N0", "SW_CLKO0_N", "output", R_)
p(81, "REFCLKO_P1", "NIC1_REFCLK_P", "output", R_); p(80, "REFCLKO_N1", "NIC1_REFCLK_N", "output", R_)
p(78, "REFCLKO_P2", "NIC2_REFCLK_P", "output", R_); p(77, "REFCLKO_N2", "NIC2_REFCLK_N", "output", R_)
p(76, "REFCLKO_P3", "WIFI_REFCLK_P", "output", R_); p(75, "REFCLKO_N3", "WIFI_REFCLK_N", "output", R_)
p(5, "DWNRST_L1", "NIC1_PERST_N", "output", R_)
p(6, "DWNRST_L2", "NIC2_PERST_N", "output", R_)
p(7, "DWNRST_L3", "WIFI_PERST_N", "output", R_)
assert len({x[0] for x in P}) == 129, len({x[0] for x in P})
part("U3", "PI7C9X2G404SL", "PI7C9X2G404SL", "Package_QFP:LQFP-128-1EP_14x14mm_P0.4mm_EP7x7mm",
     "Diodes PI7C9X2G404SLBFDEX", P, at=(170, 60), verify=True,
     desc="PCIe Gen 2 packet switch: port 0 up (Pi), ports 1-3 down")

c = Col(260, 40)
R(c, "1.43k 1%", "SW_REXT", "GND", "REXT")
R(c, "475R 1%", "SW_IREF", "GND", "IREF (refclk output current)")
for t in ("SW_TEST1", "SW_TEST2"): R(c, "5.1k", "+3V3", t)
for t in ("SW_TEST3", "SW_TEST4", "SW_TEST5", "SW_TEST6"): R(c, "330R", t, "GND")
R(c, "330R", "SW_SCAN_EN", "GND", "VERIFY strap")
R(c, "5.1k", "+3V3", "SW_SLOTCLK", "Common clock: downstream uses the switch's refclk")
R(c, "5.1k", "+3V3", "SW_SMBCLK")
R(c, "5.1k", "+3V3", "SW_SMBDATA")
R(c, "330R", "SW_TMS", "GND", "JTAG unused")
R(c, "330R", "SW_TRST", "GND")
R(c, "330R", "SW_PRSNT", "GND", "Devices always present. VERIFY polarity")
# refclk: Pi clock into the buffer, buffered clock 0 back into the PHY input (AC-coupled)
C(c, "100nF", "SW_CLKO0_P", "SW_REFCLK_IN_P", desc="Refclk AC coupling (datasheet 3.1)")
C(c, "100nF", "SW_CLKO0_N", "SW_REFCLK_IN_N")
# HCSL output terminations, 49.9R to GND at each REFCLKO leg. VERIFY against datasheet.
for net in ("SW_CLKO0_P", "SW_CLKO0_N", "NIC1_REFCLK_P", "NIC1_REFCLK_N", "NIC2_REFCLK_P",
            "NIC2_REFCLK_N", "WIFI_REFCLK_P", "WIFI_REFCLK_N"):
    R(c, "49.9R 1%", net, "GND")

c = Col(300, 40)
# PCIe TX AC-coupling caps: every transmitter on this board (M.2 cards carry their own)
for a, b in [("SW_TX0_P", "PI_RX_P"), ("SW_TX0_N", "PI_RX_N"),
             ("SW_TX1_P", "NIC1_RX_P"), ("SW_TX1_N", "NIC1_RX_N"),
             ("SW_TX2_P", "NIC2_RX_P"), ("SW_TX2_N", "NIC2_RX_N"),
             ("SW_TX3_P", "WIFI_RX_P"), ("SW_TX3_N", "WIFI_RX_N")]:
    C(c, "100nF", a, b, desc="PCIe TX AC coupling")
# decoupling
for _ in range(9): C(c, "100nF", "+1V0")
C(c, "10uF", "+1V0", fp=C0603)
for _ in range(2): C(c, "100nF", "+1V0", desc="VDDCAUX")
for _ in range(5): C(c, "100nF", "+1V0_A")
for _ in range(6): C(c, "100nF", "+3V3")
for _ in range(4): C(c, "100nF", "+3V3_A")
C(c, "10uF", "+3V3", fp=C0603)


# =========================================================================== U4/U5: RTL8125BG
def nic(n, at, px):
    global SHEET
    SHEET = f"nic{n}"
    N = f"NIC{n}"
    pins = [
        ("1", "ISOLATEB", "input", "L", f"{N}_ISOLATE"),
        ("2", "LANWAKEB", "output", "L", f"{N}_WAKE"),
        ("3", "GPIO", "bidirectional", "L", None),
        ("4", "NC/VDDREG", "passive", "L", None),
        ("5", "NC/VDDREG", "passive", "L", None),
        ("6", "ENSWREG", "input", "L", "GND"),
        ("7", "NC/REG_OUT", "passive", "L", None),
        ("8", "DVDD10", "power_in", "L", "+1V0"),
        ("28", "DVDD10", "power_in", "L", "+1V0"),
        ("47", "DVDD10", "power_in", "L", "+1V0"),
        ("11", "AVDD10", "power_in", "L", "+1V0_A"),
        ("16", "AVDD10", "power_in", "L", "+1V0_A"),
        ("22", "AVDD10", "power_in", "L", "+1V0_A"),
        ("37", "EVDD10", "power_in", "L", "+1V0_A"),
        ("15", "AVDD33", "power_in", "L", "+3V3_A"),
        ("19", "AVDD33", "power_in", "L", "+3V3_A"),
        ("33", "AVDD33", "power_in", "L", "+3V3_A"),
        ("34", "AVDD33_XTAL", "power_in", "L", "+3V3_A"),
        ("43", "EVDD33", "power_in", "L", "+3V3_A"),
        ("29", "DVDD33", "power_in", "L", "+3V3"),
        ("46", "DVDD33", "power_in", "L", "+3V3"),
        ("40", "GNDTX", "power_in", "L", "GND"),
        ("49", "EPAD", "power_in", "L", "GND"),
        ("10", "CKXTAL1", "input", "L", f"{N}_XI"),
        ("9", "CKXTAL2", "output", "L", f"{N}_XO"),
        ("12", "RSET", "passive", "L", f"{N}_RSET"),
        ("41", "HSIP", "input", "R", f"{N}_RX_P"),
        ("42", "HSIN", "input", "R", f"{N}_RX_N"),
        ("38", "HSOP", "output", "R", f"{N}_TXC_P"),
        ("39", "HSON", "output", "R", f"{N}_TXC_N"),
        ("44", "REFCLK_P", "input", "R", f"{N}_REFCLK_P"),
        ("45", "REFCLK_N", "input", "R", f"{N}_REFCLK_N"),
        ("36", "PERSTB", "input", "R", f"{N}_PERST_N"),
        ("48", "CLKREQB", "bidirectional", "R", f"{N}_CLKREQ"),
        ("13", "MDIP0", "bidirectional", "R", f"{N}_MDI0_P"),
        ("14", "MDIN0", "bidirectional", "R", f"{N}_MDI0_N"),
        ("17", "MDIP1", "bidirectional", "R", f"{N}_MDI1_P"),
        ("18", "MDIN1", "bidirectional", "R", f"{N}_MDI1_N"),
        ("20", "MDIP2", "bidirectional", "R", f"{N}_MDI2_P"),
        ("21", "MDIN2", "bidirectional", "R", f"{N}_MDI2_N"),
        ("23", "MDIP3", "bidirectional", "R", f"{N}_MDI3_P"),
        ("24", "MDIN3", "bidirectional", "R", f"{N}_MDI3_N"),
        ("26", "LED0", "output", "R", f"{N}_LED_LINK"),
        ("27", "LED1", "output", "R", f"{N}_LED_ACT"),
        ("25", "LED2/EEDO", "output", "R", None),
        ("35", "LED3", "output", "R", None),
        ("30", "EEDI/SDA", "bidirectional", "R", None),
        ("31", "EECS/SCL", "bidirectional", "R", None),
        ("32", "EEPROM_SEL", "input", "R", None),
    ]
    assert len({q[0] for q in pins}) == 49
    part(f"U{3 + n}", "RTL8125BG", "RTL8125BG-CG", "Package_DFN_QFN:QFN-48-1EP_6x6mm_P0.4mm_EP4.6x4.6mm",
         "Realtek RTL8125BG-CG", pins, at=at, verify=True, desc=f"2.5 GbE MAC/PHY, switch port {n}")
    c = Col(px, at[1] - 20)
    C(c, "100nF", f"{N}_TXC_P", f"{N}_TX_P", desc="PCIe TX AC coupling")
    C(c, "100nF", f"{N}_TXC_N", f"{N}_TX_N")
    R(c, "2.49k 1%", f"{N}_RSET", "GND", "RSET")
    R(c, "10k", "+3V3", f"{N}_ISOLATE")
    R(c, "10k", "+3V3", f"{N}_WAKE")
    R(c, "10k", "+3V3", f"{N}_CLKREQ", "Unused: clock always on")
    part(ref("Y"), "XTAL", "25MHz", "Crystal:Crystal_SMD_3225-4Pin_3.2x2.5mm", "Abracon ABM8-25.000MHZ-B2-T (VERIFY load)",
         [("1", "1", "passive", "L", f"{N}_XI"), ("3", "3", "passive", "R", f"{N}_XO"),
          ("2", "GND", "passive", "R", "GND"), ("4", "GND", "passive", "R", "GND")], (c.x, c.y)); c.y += 12.7
    C(c, "27pF", f"{N}_XI", desc="Crystal load (Radxa Taco ref.)")
    C(c, "27pF", f"{N}_XO")
    for _ in range(4): C(c, "100nF", "+1V0")
    C(c, "10uF", "+1V0", fp=C0603)
    for _ in range(4): C(c, "100nF", "+1V0_A")
    for _ in range(5): C(c, "100nF", "+3V3_A")
    for _ in range(2): C(c, "100nF", "+3V3")
    C(c, "10uF", "+3V3_A", fp=C0603)
    # RJ45 LED resistors (Realtek LED pins sink current)
    R(c, "510R", "+3V3", f"{N}_LEDA_LINK")
    R(c, "510R", "+3V3", f"{N}_LEDA_ACT")


nic(1, (420, 60), 500)
nic(2, (420, 200), 540)

# =========================================================================== J3: 1x2 ganged RJ45 (side by side)
SHEET = "io"
jp = []
for side, n in (("A", 1), ("B", 2)):   # port A (next to the Pi's USB ports) = NIC1, port B = NIC2
    N = f"NIC{n}"
    base = 0 if side == "A" else 20
    for i, (s, pin_off) in enumerate([("MX0+", 1), ("MX0-", 2), ("MX1+", 3), ("MX1-", 4),
                                       ("MX2+", 5), ("MX2-", 6), ("MX3+", 7), ("MX3-", 8)]):
        pair = i // 2
        jp.append((str(base + pin_off), f"{side}_{s}", "passive", "L", f"{N}_MDI{pair}_{'P' if s.endswith('+') else 'N'}"))
    jp.append((str(base + 9), f"{side}_CT", "passive", "L", f"{N}_CT"))
    jp.append((str(base + 11), f"{side}_LED1_A", "passive", "R", f"{N}_LEDA_LINK"))
    jp.append((str(base + 12), f"{side}_LED1_K", "passive", "R", f"{N}_LED_LINK"))
    jp.append((str(base + 13), f"{side}_LED2_A", "passive", "R", f"{N}_LEDA_ACT"))
    jp.append((str(base + 14), f"{side}_LED2_K", "passive", "R", f"{N}_LED_ACT"))
jp.append(("SH", "SHIELD", "passive", "R", "GND"))
part("J3", "RJ45_1X2_MAG", "RJ45 1x2 ganged, magnetics, 2.5G", "Roam:RJ45_1x2_Ganged_Magnetics",
     "TBD: 2.5GBASE-T rated 1x2 ganged jack with LEDs (pin numbers are placeholders)", jp, at=(640, 120), verify=True,
     desc="1x2 side-by-side RJ45 with integrated 2.5G magnetics")
c = Col(700, 100)
C(c, "100nF", "NIC1_CT", desc="Magnetics centre tap (Realtek voltage-mode PHY: cap only)")
C(c, "100nF", "NIC2_CT")

# =========================================================================== J4: M.2 E-key
mk = []
supply = {2: "+3V3", 4: "+3V3", 72: "+3V3", 74: "+3V3"}
gnd = {1, 7, 18, 33, 39, 45, 51, 57, 63, 69, 75}
sig = {35: ("PETp0", "WIFI_TX_P", "R"), 37: ("PETn0", "WIFI_TX_N", "R"),
       41: ("PERp0", "WIFI_RX_P", "R"), 43: ("PERn0", "WIFI_RX_N", "R"),
       47: ("REFCLKp0", "WIFI_REFCLK_P", "R"), 49: ("REFCLKn0", "WIFI_REFCLK_N", "R"),
       52: ("PERST0#", "WIFI_PERST_N", "R"), 53: ("CLKREQ0#", "WIFI_CLKREQ", "R"),
       55: ("PEWAKE0#", "WIFI_WAKE", "R"), 54: ("W_DISABLE2#", "WIFI_WDIS", "R"),
       56: ("W_DISABLE1#", "WIFI_WDIS", "R")}
for pin in range(1, 76):
    if 24 <= pin <= 31:
        continue                     # key E
    if pin in supply:
        mk.append((str(pin), "3.3V", "power_in", "L", supply[pin]))
    elif pin in gnd:
        mk.append((str(pin), "GND", "power_in", "L", "GND"))
    elif pin in sig:
        nm, net, sd = sig[pin]
        mk.append((str(pin), nm, "passive", sd, net))
    else:
        mk.append((str(pin), f"P{pin}", "passive", "R", None))
mk.append(("MP", "MP", "passive", "L", "GND"))
part("J4", "M2_EKEY", "M.2 E-key socket", "Connector_PCBEdge:M.2_E-Key_TE_2199230-4", "TE 2199230-4 (VERIFY height)", mk,
     at=(640, 260), desc="M.2 2230 E-key (Wi-Fi card, PCIe only; USB/SDIO pins unused)")
c = Col(720, 240)
R(c, "10k", "+3V3", "WIFI_CLKREQ", "Unused: clock always on")
R(c, "10k", "+3V3", "WIFI_WAKE", "Not tied to DET_WAKE: a low there at boot stops the Pi probing PCIe")
R(c, "10k", "+3V3", "WIFI_WDIS", "Radios enabled")
for _ in range(2): C(c, "22uF", "+3V3", fp=C0805, desc="M.2 bulk (card peaks near 2 A)")
for _ in range(2): C(c, "100nF", "+3V3")

notes.append(("root", "Roam PCIe I/O board  |  Pi 5 PCIe -> PI7C9X2G404SL switch -> 2x RTL8125BG 2.5 GbE + M.2 E-key Wi-Fi  |  "
              "Parts marked VERIFY in their description: check pin numbers against the manufacturer datasheet before layout."))
notes.append(("root", "Nets connect by label name. PCIe lanes: 85 ohm diff (switch/NIC), 90 ohm on the FFC side; AC caps at each transmitter; "
              "keep each pair matched within 0.1 mm and refclk pairs within 0.25 mm. 4-layer stack: SIG/GND/PWR/SIG."))


# =========================================================================== writer
# One root sheet with five sub-sheets. All nets are global labels, so a net name means
# the same net on every sheet. Parts are laid out automatically: ICs in a row along the
# top, passives in columns below/right of them.
def esc(s):
    return s.replace('"', '\\"')


def is_small(pt):
    return len(pt["pins"]) <= 2 and pt["sym"] in ("R", "C", "L", "LED")


def sym_geom(pins):
    nl = sum(1 for q in pins if q[3] == "L")
    nr = sum(1 for q in pins if q[3] == "R")
    rows = max(nl, nr, 1)
    lw = max([len(q[1]) for q in pins if q[3] == "L"] + [0])
    rw = max([len(q[1]) for q in pins if q[3] == "R"] + [0])
    w = max(10.16, round(((lw + rw) * 1.0 + 6) / G) * G)
    h = (rows + 1) * G
    return w, h


def pin_local(pt):
    """Pin end positions in symbol coordinates (y up)."""
    pins = pt["pins"]
    if pt["sym"] == "PWR_FLAG":
        return [(0, 0)]
    if is_small(pt):
        return [(-5.08 if q[3] == "L" else 5.08, 0) for q in pins]
    w, h = sym_geom(pins)
    top = h / 2
    out, li, ri = [], 0, 0
    for q in pins:
        if q[3] == "L":
            y = top - G * (li + 1); li += 1; x = -w / 2 - 2.54
        else:
            y = top - G * (ri + 1); ri += 1; x = w / 2 + 2.54
        out.append((x, round(y / 1.27) * 1.27))
    return out


def lib_symbol(pt):
    name = pt["sym"]
    pins = pt["pins"]
    hdr = f'(symbol "roam:{name}" (in_bom yes) (on_board yes)'
    if name == "PWR_FLAG":
        hdr = f'(symbol "roam:{name}" (power) (in_bom no) (on_board no)'
    out = [hdr,
           f'(property "Reference" "{"#FLG" if name == "PWR_FLAG" else pt["ref"].rstrip("0123456789")}" (at 0 0 0) (effects (font (size 1.27 1.27))))',
           f'(property "Value" "{esc(name)}" (at 0 0 0) (effects (font (size 1.27 1.27))))',
           '(property "Footprint" "" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))',
           '(property "Datasheet" "" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))']
    if name == "PWR_FLAG":
        out.append(f'(symbol "{name}_0_1" (polyline (pts (xy 0 0) (xy 0 1.27) (xy -1.016 1.905) (xy 0 2.54) (xy 1.016 1.905) (xy 0 1.27)) (stroke (width 0) (type default)) (fill (type none))))')
        out.append(f'(symbol "{name}_1_1" (pin power_out line (at 0 0 90) (length 0) hide (name "pwr" (effects (font (size 1.27 1.27)))) (number "1" (effects (font (size 1.27 1.27))))))')
        out.append(")")
        return "\n".join(out)
    if is_small(pt):
        if name == "C":
            body = ('(polyline (pts (xy -0.508 1.524) (xy -0.508 -1.524)) (stroke (width 0.3) (type default)) (fill (type none))) '
                    '(polyline (pts (xy 0.508 1.524) (xy 0.508 -1.524)) (stroke (width 0.3) (type default)) (fill (type none))) '
                    '(polyline (pts (xy -2.54 0) (xy -0.508 0)) (stroke (width 0) (type default)) (fill (type none))) '
                    '(polyline (pts (xy 0.508 0) (xy 2.54 0)) (stroke (width 0) (type default)) (fill (type none)))')
        elif name == "LED":
            body = ('(polyline (pts (xy -1.27 1.27) (xy -1.27 -1.27) (xy 1.27 0) (xy -1.27 1.27)) (stroke (width 0.254) (type default)) (fill (type none))) '
                    '(polyline (pts (xy 1.27 1.27) (xy 1.27 -1.27)) (stroke (width 0.254) (type default)) (fill (type none))) '
                    '(polyline (pts (xy -2.54 0) (xy 2.54 0)) (stroke (width 0) (type default)) (fill (type none)))')
        elif name == "L":
            body = ('(arc (start -2.54 0) (mid -1.905 0.635) (end -1.27 0) (stroke (width 0.254) (type default)) (fill (type none))) '
                    '(arc (start -1.27 0) (mid -0.635 0.635) (end 0 0) (stroke (width 0.254) (type default)) (fill (type none))) '
                    '(arc (start 0 0) (mid 0.635 0.635) (end 1.27 0) (stroke (width 0.254) (type default)) (fill (type none))) '
                    '(arc (start 1.27 0) (mid 1.905 0.635) (end 2.54 0) (stroke (width 0.254) (type default)) (fill (type none)))')
        else:
            body = '(rectangle (start -2.54 0.889) (end 2.54 -0.889) (stroke (width 0.254) (type default)) (fill (type none)))'
        out.append(f'(symbol "{name}_0_1" {body})')
        pl = []
        for q, (x, y) in zip(pins, pin_local(pt)):
            ang = 0 if q[3] == "L" else 180
            pl.append(f'(pin {q[2]} line (at {x} {y} {ang}) (length 2.54) (name "{esc(q[1])}" (effects (font (size 1.27 1.27)))) (number "{q[0]}" (effects (font (size 1.27 1.27)))))')
        out.append(f'(symbol "{name}_1_1" ' + " ".join(pl) + ")")
        out.insert(1, "(pin_names (offset 0) hide) (pin_numbers hide)")
        out.append(")")
        return "\n".join(out)
    w, h = sym_geom(pins)
    out.append(f'(symbol "{name}_0_1" (rectangle (start {-w/2} {h/2}) (end {w/2} {-h/2}) (stroke (width 0.254) (type default)) (fill (type background))))')
    pl = []
    for q, (x, y) in zip(pins, pin_local(pt)):
        ang = 0 if q[3] == "L" else 180
        pl.append(f'(pin {q[2]} line (at {x} {y:.2f} {ang}) (length 2.54) (name "{esc(q[1])}" (effects (font (size 1.016 1.016)))) (number "{q[0]}" (effects (font (size 1.016 1.016)))))')
    out.append(f'(symbol "{name}_1_1" ' + " ".join(pl) + ")")
    out.append(")")
    return "\n".join(out)


def snap(v):
    return round(v / 2.54) * 2.54


# ---- automatic layout per sheet
LEFT, TOP = 50.8, 63.5
for sh, _ in SHEETS:
    ps = [pt for pt in parts if pt["sheet"] == sh]
    big = [pt for pt in ps if not is_small(pt) and pt["sym"] != "PWR_FLAG"]
    small = [pt for pt in ps if is_small(pt)]
    flags = [pt for pt in ps if pt["sym"] == "PWR_FLAG"]
    x = LEFT
    max_h = 0
    for pt in big:
        w, h = sym_geom(pt["pins"])
        lw = max([len(q[4] or "") for q in pt["pins"] if q[3] == "L"] + [0]) * 1.1 + 6
        rw = max([len(q[4] or "") for q in pt["pins"] if q[3] == "R"] + [0]) * 1.1 + 6
        x += lw + w / 2
        pt["at"] = (snap(x), snap(TOP + h / 2))
        x += w / 2 + rw + 10
        max_h = max(max_h, h)
    # passives: columns of up to 24 below the ICs (or beside them when the sheet is tall)
    col_x = LEFT + 20 if max_h < 150 else x + 20
    y0 = TOP + max_h + 25 if max_h < 150 else TOP
    y = y0
    for i, pt in enumerate(small):
        pt["at"] = (snap(col_x), snap(y))
        y += 7.62
        if (i + 1) % 24 == 0:
            y = y0
            col_x += 95
    for i, pt in enumerate(flags):
        pt["at"] = (snap(col_x + 60), snap(y0 + i * 10))
    pt_sheet_w = max([pt["at"][0] for pt in ps] + [0])


root_items = []
sheet_uuid = {sh: str(uuid.uuid5(uuid.NAMESPACE_URL, f"roam-pcie-sheet-{sh}")) for sh, _ in SHEETS}
sheet_file_uuid = {sh: str(uuid.uuid5(uuid.NAMESPACE_URL, f"roam-pcie-sheetfile-{sh}")) for sh, _ in SHEETS}


def gl(net, x, y, left):
    ang = 180 if left else 0
    just = "right" if left else "left"
    return (f'(global_label "{esc(net)}" (shape passive) (at {x} {y} {ang}) (fields_autoplaced) '
            f'(effects (font (size 1.016 1.016)) (justify {just})) (uuid {uid()}) '
            f'(property "Intersheetrefs" "${{INTERSHEET_REFS}}" (at {x} {y} 0) (effects (font (size 1.016 1.016)) hide)))')


for page, (sh, title) in enumerate(SHEETS, start=2):
    lib = {}
    items = []
    for pt in [q for q in parts if q["sheet"] == sh]:
        if pt["sym"] not in lib:
            lib[pt["sym"]] = lib_symbol(pt)
        X, Y = pt["at"]
        is_flag = pt["sym"] == "PWR_FLAG"
        if is_small(pt):
            ry, vy = Y - 2.54, Y + 2.54
        elif is_flag:
            ry, vy = Y + 3.81, Y + 5.08
        else:
            h = sym_geom(pt["pins"])[1]
            ry, vy = Y - h / 2 - 1.27, Y + h / 2 + 2.54
        hide = " hide" if is_flag else ""
        props = [
            f'(property "Reference" "{pt["ref"]}" (at {X} {ry} 0) (effects (font (size 1.27 1.27)){hide}))',
            f'(property "Value" "{esc(pt["value"])}" (at {X} {vy} 0) (effects (font (size 1.27 1.27)){hide}))',
            f'(property "Footprint" "{pt["fp"]}" (at {X} {Y} 0) (effects (font (size 1.27 1.27)) hide))',
            f'(property "Datasheet" "" (at {X} {Y} 0) (effects (font (size 1.27 1.27)) hide))',
            f'(property "MPN" "{esc(pt["mpn"])}" (at {X} {Y} 0) (effects (font (size 1.27 1.27)) hide))',
        ]
        if pt["desc"]:
            props.append(f'(property "Description" "{esc(pt["desc"])}" (at {X} {Y} 0) (effects (font (size 1.27 1.27)) hide))')
        pin_uuids = " ".join(f'(pin "{q[0]}" (uuid {uid()}))' for q in pt["pins"])
        items.append(f'(symbol (lib_id "roam:{pt["sym"]}") (at {X} {Y} 0) (unit 1) (in_bom {"no" if is_flag else "yes"}) '
                     f'(on_board {"no" if is_flag else "yes"}) (dnp {"yes" if "DNP" in pt["value"] else "no"}) (uuid {uid()}) '
                     + " ".join(props) + " " + pin_uuids
                     + f' (instances (project "{PROJECT}" (path "/{ROOT_UUID}/{sheet_uuid[sh]}" (reference "{pt["ref"]}") (unit 1)))))')
        for q, (lx, ly) in zip(pt["pins"], pin_local(pt)):
            px, py = round(X + lx, 2), round(Y - ly, 2)
            if q[4] is None:
                items.append(f'(no_connect (at {px} {py}) (uuid {uid()}))')
            elif is_flag:
                items.append(gl(q[4], px, py, False))
            else:
                items.append(gl(q[4], px, py, q[3] == "L"))
    # IC notes listed under the page title
    big_notes = [q for q in parts if q["sheet"] == sh and not is_small(q) and q["sym"] != "PWR_FLAG" and q["desc"]]
    for i, pt in enumerate(big_notes):
        items.append(f'(text "{esc(pt["ref"] + ": " + pt["desc"] + ("  (pin numbers: VERIFY against the datasheet)" if pt["verify"] else ""))}" '
                     f'(at 20 {32 + i * 4} 0) (effects (font (size 1.8 1.8)) (justify left bottom)) (uuid {uid()}))')
    # passive descriptions as small text beside the part
    for pt in [q for q in parts if q["sheet"] == sh and is_small(q) and q["desc"]]:
        X, Y = pt["at"]
        items.append(f'(text "{esc(pt["desc"])}" (at {X + 30} {Y + 0.6} 0) (effects (font (size 1 1)) (justify left bottom)) (uuid {uid()}))')
    items.append(f'(text "{esc(title)}" (at 20 25 0) (effects (font (size 3 3) bold) (justify left bottom)) (uuid {uid()}))')
    doc = [f'(kicad_sch (version 20230121) (generator eeschema) (uuid {sheet_file_uuid[sh]}) (paper "A2")',
           f'(title_block (title "Roam PCIe I/O board: {esc(title)}") (rev "0.1") (comment 1 "Generated by gen_schematic.py; not yet built or tested"))',
           "(lib_symbols", *lib.values(), ")", *items, ")"]
    with open(os.path.join(HERE, f"{sh}.kicad_sch"), "w") as f:
        f.write("\n".join(doc) + "\n")
    # sheet symbol on the root page
    sx, sy = 30 + (page - 2) * 60, 60
    root_items.append(
        f'(sheet (at {sx} {sy}) (size 50 25) (fields_autoplaced) (stroke (width 0.1524) (type solid)) (fill (color 0 0 0 0.0000)) '
        f'(uuid {sheet_uuid[sh]}) '
        f'(property "Sheetname" "{esc(title)}" (at {sx} {sy - 0.7} 0) (effects (font (size 1.27 1.27)) (justify left bottom))) '
        f'(property "Sheetfile" "{sh}.kicad_sch" (at {sx} {sy + 25.6} 0) (effects (font (size 1.27 1.27)) (justify left top))) '
        f'(instances (project "{PROJECT}" (path "/{ROOT_UUID}" (page "{page}")))))')

for i, (_, t) in enumerate(notes):
    root_items.append(f'(text "{esc(t)}" (at 30 {110 + i * 8} 0) (effects (font (size 2 2)) (justify left bottom)) (uuid {uid()}))')
root_items.append(f'(text "Roam PCIe I/O board" (at 30 35 0) (effects (font (size 4 4) bold) (justify left bottom)) (uuid {uid()}))')

root = [f'(kicad_sch (version 20230121) (generator eeschema) (uuid {ROOT_UUID}) (paper "A3")',
        '(title_block (title "Roam PCIe I/O board") (rev "0.1") (comment 1 "Pi 5 PCIe switch + 2x 2.5 GbE + M.2 E-key Wi-Fi") (comment 2 "Generated by gen_schematic.py; not yet built or tested"))',
        "(lib_symbols)", *root_items,
        '(sheet_instances (path "/" (page "1")))', ")"]
with open(os.path.join(HERE, f"{PROJECT}.kicad_sch"), "w") as f:
    f.write("\n".join(root) + "\n")

with open(os.path.join(HERE, f"{PROJECT}.kicad_pro"), "w") as f:
    f.write('{"meta": {"filename": "%s.kicad_pro", "version": 1}}\n' % PROJECT)

groups = {}
for pt in parts:
    if pt["sym"] == "PWR_FLAG":
        continue
    groups.setdefault((pt["value"], pt["fp"], pt["mpn"]), []).append(pt["ref"])


def refkey(r):
    import re
    m = re.match(r"([A-Z#]+)(\d+)", r)
    return (m.group(1), int(m.group(2))) if m else (r, 0)


with open(os.path.join(HERE, "bom.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["Qty", "References", "Value", "Footprint", "MPN / example"])
    for (v, fp, mpn), refs in sorted(groups.items(), key=lambda kv: refkey(sorted(kv[1], key=refkey)[0])):
        refs = sorted(refs, key=refkey)
        w.writerow([len(refs), " ".join(refs), v, fp, mpn])
print(f"{len(parts)} symbols, {sum(len(p['pins']) for p in parts)} pins, {len(groups)} BOM lines")
