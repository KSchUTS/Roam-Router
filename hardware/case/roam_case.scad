// Roam router case, v2
// One case for EITHER a Raspberry Pi 5 or a Raspberry Pi 4 (same board size
// and mounting holes). The board sits inside, set back from the front wall,
// so none of its own Ethernet/USB jacks need a cutout. That is what lets one
// case fit both boards: the Pi 4 and Pi 5 have those jacks in a different order.
//
// Front panel, left to right:
//   keystone  -> the Pi's own Ethernet port (short patch cable inside)
//   keystone  -> one of the Pi's USB ports (USB-A keystone, for phone tethering)
//   NIC A, NIC B -> RJ45 sockets of two USB 3 to 2.5 GbE adapters inside
// Dedicated Wi-Fi:
//   Pi 5: M.2 E-key HAT on top of the board with an MT7922 card (room is kept for it)
//   Pi 4 (no PCIe): a USB Wi-Fi adapter in the Wi-Fi bay behind the NIC adapters
//   Either way the antennas go through two holes in the lid.
//
// Render one part at a time:
//   openscad -D 'part="base"' -o base.stl roam_case.scad
//   openscad -D 'part="lid"'  -o lid.stl  roam_case.scad
//   part="assembly" shows both with see-through stand-ins (F5 preview).
//   board="pi4" or "pi5" only changes the stand-ins; the printed parts are the same.
//
// Anything marked GUESS was not measured on real hardware.
//
// World axes: X = width (left to right, seen from the front),
// Y = depth (front wall at Y=0), Z = up. Origin: inside front-left corner, on the floor.

/* [Part] */
part  = "assembly";         // [assembly, base, lid]
board = "pi5";              // [pi5, pi4]  stand-ins only

/* [Shell] */
wall      = 2.4;
floor_t   = 2.4;
lid_t     = 2.4;
corner_r  = 4;
lip_h     = 3;              // lid locating lip depth
lip_gap   = 0.3;            // lid lip clearance per side

/* [Board] */
pi_l      = 85;             // port end at board x=85
pi_w      = 56;             // USB-C / HDMI edge at board y=0
pcb_t     = 1.6;
standoff_h = 5;
side_clr  = 1.0;            // board edge to left wall
rear_gap  = 2.5;            // board's microSD end to rear wall (card sticks out about 2.5 mm)
bay_d     = 64;             // front bay: keystone backs, patch and USB plugs
inner_h   = 36;             // floor top to lid underside

/* [Pi 5 HAT and Wi-Fi card] */
hat_gap   = 16;             // GUESS: board top to HAT underside (Active Cooler fits under it)
hat_t     = 1.6;
card_h    = 4;

/* [USB NIC adapters] */
nic_l     = 62;             // GUESS: adapter body, RJ45 face to cable end (lies front to back)
nic_w     = 24;             // GUESS
nic_h     = 17;             // GUESS
nic_gap   = 4;
nic_jack_z = 8.5;           // GUESS: RJ45 socket centre above the adapter's underside
nic_jack_w = 17;            // front opening per adapter
nic_jack_h = 15;
nic_floor = 1.2;            // adapters sit on rails this high
cable_gap = 5;              // between the board and the adapters, for cables

/* [Wi-Fi bay (USB adapter for a Pi 4)] */
wifi_bay  = true;           // zip-tie anchors behind the NIC adapters

/* [Front panel keystones] */
ks_count  = 2;              // Ethernet + USB-A; set 1 for Ethernet only
ks_w      = 14.9;           // GUESS: common keystone cutout 14.5-15.0
ks_h      = 16.5;           // GUESS: 16.0-16.8
ks_panel  = 1.6;            // keystones snap into 1.4-2.0 mm panels
ks_pitch  = 18;
ks_z      = 15;

/* [Fasteners] */
standoff_d    = 6;
standoff_hole = 2.2;        // M2.5 self-tapping; 3.6 for M2.5 heat-set inserts
post_w        = 8;
post_hole     = 2.6;        // M3 self-tapping; 4.0 for M3 heat-set inserts
lid_screw     = 3.4;
lid_head      = 6.2;
feet_d        = 10.5;
feet_depth    = 0.8;

/* [Antennas and cooling] */
ant_hole  = 6.6;            // RP-SMA bulkhead (6.35 mm thread)
fan40     = true;           // 40 mm exhaust fan in the lid over the NIC / Wi-Fi side
fan_pitch = 32;
slot_w    = 2.2;
slot_pitch = 4.4;

/* [Label] */
label     = "ROAM";

$fn = 40;
eps = 0.01;
sink = 0.5;                 // floor features start inside the floor so they fuse with it

// ---------------------------------------------------------------- derived
nic_x0  = side_clr + pi_w + cable_gap;              // left edge of NIC A
inner_w = nic_x0 + 2*nic_w + nic_gap + 7;              // 7 mm right of NIC B for a zip-tie anchor
inner_d = bay_d + pi_l + rear_gap;
outer_w = inner_w + 2*wall;
outer_d = inner_d + 2*wall;
base_h  = floor_t + inner_h;
pcb_top = standoff_h + pcb_t;

function nic_x(i) = nic_x0 + i*(nic_w + nic_gap);
function bx(by) = side_clr + by;                      // board y -> world X
function by_(bxx) = inner_d - rear_gap - bxx;         // board x -> world Y

pi_holes = [[3.5,3.5],[61.5,3.5],[3.5,52.5],[61.5,52.5]];
// y=0 edge connectors (board x), the same within 0.3 mm on Pi 4 and Pi 5
usbc_x = 11.2;  hdmi_x = [25.9, 39.4];

// Board turned so its Ethernet/USB end faces the front bay and its
// USB-C/HDMI edge faces the left wall; microSD at the rear wall.
module board_place() { translate([side_clr, inner_d - rear_gap, standoff_h]) rotate([0,0,-90]) children(); }

function ks_x(i) = bx(pi_w/2) - (ks_count-1)*ks_pitch/2 + i*ks_pitch;

lid_posts = [
    [post_w/2, post_w/2],                                   // front left
    [nic_x0 - post_w/2 - 0.5, post_w/2],                    // front, between keystones and NICs
    [inner_w - post_w/2, inner_d - post_w/2],               // rear right (Wi-Fi bay corner)
];
ant_pos = [[10, 40], [inner_w - 14, inner_d - 30]];         // about 130 mm apart
function fan_c() = [(nic_x0 + inner_w)/2, nic_l + 28];

// ---------------------------------------------------------------- helpers
module rounded_box(w, d, h, r) {
    hull() for (x=[r, w-r], y=[r, d-r]) translate([x,y,0]) cylinder(r=r, h=h);
}
module slots(w, d, along_x=true) {
    n = floor((along_x ? d : w) / slot_pitch);
    for (i=[0:n-1])
        if (along_x) translate([0, i*slot_pitch + (d-(n-1)*slot_pitch-slot_w)/2, 0]) hull() {
            translate([slot_w/2, slot_w/2, 0]) cylinder(d=slot_w, h=10, center=true);
            translate([w-slot_w/2, slot_w/2, 0]) cylinder(d=slot_w, h=10, center=true);
        }
        else translate([i*slot_pitch + (w-(n-1)*slot_pitch-slot_w)/2, 0, 0]) hull() {
            translate([slot_w/2, slot_w/2, 0]) cylinder(d=slot_w, h=10, center=true);
            translate([slot_w/2, d-slot_w/2, 0]) cylinder(d=slot_w, h=10, center=true);
        }
}
module wall_hole_x(x_wall, y, z, w, h) { translate([x_wall - wall - 1, y - w/2, z - h/2]) cube([wall*2 + 2, w, h]); }
module wall_hole_y(y_wall, x, z, w, h) { translate([x - w/2, y_wall - wall - 1, z - h/2]) cube([w, wall*2 + 2, h]); }
module anchor() { difference() { cube([5, 14, 4 + sink]); translate([-1, 4.5, 1.2 + sink]) cube([7, 5, 1.8]); } }

// ---------------------------------------------------------------- base
module base() {
    difference() {
        union() {
            translate([-wall, -wall, -floor_t]) difference() {
                rounded_box(outer_w, outer_d, base_h, corner_r);
                translate([wall, wall, floor_t]) cube([inner_w, inner_d, base_h]);
            }
            for (h = pi_holes) board_place() translate([h[0], h[1], -standoff_h - sink]) cylinder(d=standoff_d, h=standoff_h + sink);
            for (p = lid_posts) translate([p[0]-post_w/2, p[1]-post_w/2, -sink]) cube([post_w, post_w, inner_h + sink - eps]);
            translate([0, 0, -sink]) cradles();
        }
        for (h = pi_holes) board_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        for (p = lid_posts) translate([p[0], p[1], inner_h - 12]) cylinder(d=post_hole, h=13);

        // left wall: USB-C power and the two micro HDMI ports
        wall_hole_x(0, by_(usbc_x), pcb_top + 1.6, 13, 8);
        hull() for (x = hdmi_x) wall_hole_x(0, by_(x), pcb_top + 1.7, 12, 8);
        // rear wall: microSD slot with a finger notch
        wall_hole_y(inner_d + wall, bx(28), standoff_h - 1.2, 16, 4);
        translate([bx(28), inner_d + wall + 0.5, standoff_h - 1.2]) rotate([90,0,0]) cylinder(d=12, h=wall);

        // front wall: keystones, in a pocket that thins the wall to ks_panel
        for (i = [0:ks_count-1]) {
            wall_hole_y(-wall, ks_x(i), ks_z, ks_w, ks_h);
            translate([ks_x(i) - (ks_w+3)/2, -wall + ks_panel, ks_z - (ks_h+8)/2]) cube([ks_w+3, wall, ks_h+8]);
        }
        // front wall: NIC RJ45 openings and a vent band above them
        for (i = [0:1]) wall_hole_y(-wall, nic_x(i) + nic_w/2, nic_floor + nic_jack_z, nic_jack_w, nic_jack_h);
        translate([nic_x(0), -wall/2, nic_floor + nic_h + 4]) rotate([90,0,0]) slots(2*nic_w + nic_gap, 8, true);

        // floor intake slots under the board and under the Wi-Fi bay
        board_place() translate([14, 10, -standoff_h - floor_t/2]) slots(44, 36, false);
        translate([nic_x0 + 4, nic_l + 10, -floor_t/2]) slots(inner_w - nic_x0 - 8, inner_d - nic_l - 24, true);
        // side vents: left wall above the HDMI ports (Active Cooler level), right wall at the Wi-Fi bay
        translate([-wall/2, by_(80), inner_h - 9]) rotate([90,0,90]) slots(30, 5, true);
        translate([inner_w + wall/2, nic_l + 12, inner_h - 9]) rotate([90,0,90]) slots(inner_d - nic_l - 30, 5, true);
        // rear vent band above the microSD slot
        translate([bx(6), inner_d + wall/2, 18]) rotate([90,0,0]) slots(pi_w - 12, 10, true);
        // rubber feet
        for (x = [10, inner_w - 10], y = [10, inner_d - 10])
            translate([x, y, -floor_t - eps]) cylinder(d=feet_d, h=feet_depth);
    }
}

module cradles() {
    // two rails under each NIC adapter, RJ45 end against the front wall
    for (i = [0:1]) for (dx = [3, nic_w - 6]) translate([nic_x(i) + dx, 2, 0]) cube([3, nic_l - 4, nic_floor + sink]);
    // zip-tie anchors either side of the adapters, a spacer block between them
    for (x = [nic_x(0) - 5.5, nic_x(1) + nic_w + 1]) translate([x, nic_l/2 - 7, 0]) anchor();
    translate([nic_x(1) - nic_gap/2 - 1.5, nic_l/2 - 7, 0]) cube([3, 14, 6 + sink]);
    // stop behind the adapters
    translate([nic_x(0) + 4, nic_l + 0.6, 0]) cube([2*nic_w + nic_gap - 8, 2, 4 + sink]);
    // Wi-Fi bay: two zip-tie anchors for a USB Wi-Fi adapter lying front to back
    if (wifi_bay) for (x = [nic_x0 + 7, inner_w - 12]) translate([x, nic_l + 30, 0]) anchor();
}

// ---------------------------------------------------------------- lid
module lid() {
    difference() {
        union() {
            translate([-wall, -wall, 0]) rounded_box(outer_w, outer_d, lid_t, corner_r);
            translate([lip_gap, lip_gap, -lip_h]) difference() {
                cube([inner_w - 2*lip_gap, inner_d - 2*lip_gap, lip_h]);
                translate([1.6, 1.6, -1]) cube([inner_w - 2*lip_gap - 3.2, inner_d - 2*lip_gap - 3.2, lip_h + 2]);
            }
        }
        for (p = lid_posts) translate([p[0] - post_w/2 - 0.5, p[1] - post_w/2 - 0.5, -lip_h - 1]) cube([post_w + 1, post_w + 1, lip_h + 1]);
        for (p = lid_posts) translate([p[0], p[1], -lip_h - 1]) {
            cylinder(d=lid_screw, h=lid_t + lip_h + 2);
            translate([0, 0, lip_h + 1 + lid_t - 1.6]) cylinder(d=lid_head, h=3);
        }
        // grille over the board (Pi 5 Active Cooler / HAT, or Pi 4 heatsink)
        board_place() translate([10, 6, lid_t/2 - standoff_h]) slots(62, 44, false);
        // fan (or grille) over the NIC / Wi-Fi side
        if (fan40) translate([fan_c()[0], fan_c()[1], 0]) {
            for (r = [6, 11, 16]) difference() { cylinder(r=r + 1.6, h=10, center=true); cylinder(r=r - 1.6, h=11, center=true); }
            cylinder(r=3.2, h=10, center=true);
            for (x=[-1,1], y=[-1,1]) translate([x*fan_pitch/2, y*fan_pitch/2, 0]) cylinder(d=3.4, h=10, center=true);
        } else translate([nic_x0 + 6, nic_l + 4, lid_t/2]) slots(inner_w - nic_x0 - 12, 40, true);
        for (a = ant_pos) translate([a[0], a[1], -lip_h - 1]) cylinder(d=ant_hole, h=lid_t + lip_h + 2);
        if (len(label) > 0) translate([nic_x(0) + nic_w + nic_gap/2, 22, lid_t - 0.6])
            linear_extrude(1) text(label, size=8, halign="center", valign="center", font="Liberation Sans:style=Bold");
    }
    if (fan40) translate([fan_c()[0], fan_c()[1], 0]) intersection() {
        cylinder(r=18, h=lid_t);
        union() for (a=[45, 135]) rotate([0,0,a]) translate([-20, -0.8, 0]) cube([40, 1.6, lid_t]);
    }
}

// ---------------------------------------------------------------- stand-ins (preview only)
module ghost_board(is5) {
    color("green", 0.6) difference() {
        hull() for (x=[3,pi_l-3], y=[3,pi_w-3]) translate([x,y,0]) cylinder(r=3, h=pcb_t);
        for (h = pi_holes) translate([h[0], h[1], -1]) cylinder(d=2.7, h=4);
    }
    // Ethernet/USB end: Pi 5 order Eth, USB3, USB2; Pi 4 order USB2, USB3, Eth
    color("silver", 0.7) for (j = is5 ? [[10.2,16,13.5],[29.1,13.5,16],[47,13.5,16]]
                                      : [[9,13.5,16],[27,13.5,16],[45.75,16,13.5]])
        translate([pi_l - 21 + 2.5, j[0] - j[1]/2, pcb_t]) cube([21, j[1], j[2]]);
    color("silver", 0.7) for (x = concat([usbc_x], hdmi_x)) translate([x - 4.5, -1, pcb_t]) cube([9, 7.5, 3.3]);
    color("black", 0.7) translate([7.1, pi_w - 3.5 - 2.5, pcb_t]) cube([51, 5, 8.5]);
    if (is5) {
        color("dimgray", 0.6) translate([18, 12, pcb_t]) cube([40, 34, 10]);           // Active Cooler
        color("royalblue", 0.5) translate([0, 0, pcb_t + hat_gap]) cube([65, pi_w, hat_t]); // E-key HAT, GUESS size
        color("gold", 0.6) translate([20, 15, pcb_t + hat_gap + hat_t]) cube([30, 22, 2.5]);
    } else {
        color("dimgray", 0.6) translate([26, 20, pcb_t]) cube([16, 16, 10]);
    }
}
module ghosts() {
    %board_place() ghost_board(board == "pi5");
    %for (i=[0:1]) color("white", 0.6) translate([nic_x(i), 0.3, nic_floor]) cube([nic_w, nic_l, nic_h]);
    %for (i=[0:ks_count-1]) translate([ks_x(i) - 7.5, -wall + ks_panel, ks_z - 11]) cube([15, 26, 22]);
    if (board == "pi4") %color("red", 0.4) translate([nic_x0 + 12, nic_l + 8, 0]) cube([28, 80, 13]); // USB Wi-Fi adapter, GUESS
    if (fan40) %translate([fan_c()[0] - 20, fan_c()[1] - 20, inner_h - 10]) cube([40, 40, 10]);
}

// ---------------------------------------------------------------- output
if (part == "base") base();
else if (part == "lid") translate([0, 0, lid_t]) rotate([180, 0, 0]) lid();
else { base(); ghosts(); translate([0, 0, inner_h + 40]) lid(); }
