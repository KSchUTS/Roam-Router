// Roam dual-Pi router case, v1
// Houses a Raspberry Pi 5 (router, with an M.2 E-key Wi-Fi HAT) and a
// Raspberry Pi 4 (apps / second box) side by side, plus two USB 3 to
// 2.5 GbE adapters whose RJ45 sockets show through the front wall. The Pi 5's
// own Ethernet port is brought to the front with a keystone coupler.
//
// Render one part at a time:
//   openscad -D 'part="base"' -o base.stl roam_case.scad
//   openscad -D 'part="lid"'  -o lid.stl  roam_case.scad
//   part="assembly" shows both with ghost boards (preview only).
//
// Anything marked GUESS was not measured on real hardware. Check it with
// calipers (or a test print of the wall) before the full print.
//
// World axes: X = width (left to right, seen from the front),
// Y = depth (front wall at Y=0, rear wall at the back), Z = up.
// The origin is the inside front-left corner, on top of the floor.

/* [Part] */
part = "assembly";          // [assembly, base, lid, both_flat]

/* [Shell] */
wall      = 2.4;            // side wall thickness
floor_t   = 2.4;            // base floor thickness
lid_t     = 2.4;            // lid plate thickness
corner_r  = 4;              // outside corner radius
lip_h     = 3;              // lid locating lip depth
lip_gap   = 0.3;            // lid lip clearance per side (printer fit)

/* [Board layout] */
pi_l      = 85;             // Pi 4 / Pi 5 board length (port end at x=85)
pi_w      = 56;             // board width (USB-C / HDMI edge at y=0)
pcb_t     = 1.6;
standoff_h = 5;             // board underside above the floor
side_clr  = 1.0;            // board edge to side wall
mid_gap   = 14;             // gap between the boards (lid post lives here)
rear_gap  = 2.5;            // board end to rear wall. GUESS: Pi 4 jacks overhang about 2-3 mm
bay_d     = 66;             // front bay: NIC adapters, cables, keystone backs
inner_h   = 36;             // floor top to lid underside

/* [Pi 5 HAT and Wi-Fi] */
hat_gap   = 16;             // GUESS: PCB top to HAT underside (Active Cooler fits under 16 mm)
hat_t     = 1.6;
card_h    = 4;              // M.2 2230 card + screw head above the HAT

/* [Fasteners] */
standoff_d    = 6;
standoff_hole = 2.2;        // M2.5 self-tapping into plastic; 3.6 for M2.5 heat-set inserts
post_w        = 8;          // lid screw posts
post_hole     = 2.6;        // M3 self-tapping into plastic; 4.0 for M3 heat-set inserts
lid_screw     = 3.4;        // M3 clearance in the lid
lid_head      = 6.2;        // M3 head counterbore
feet_d        = 10.5;       // stick-on rubber feet recess
feet_depth    = 0.8;

/* [USB NIC adapters] */
nic_l     = 62;             // GUESS: adapter body, RJ45 face to cable end (lies front to back)
nic_w     = 24;             // GUESS
nic_h     = 17;             // GUESS
nic_gap   = 4;              // between the two adapters
nic_jack_z = 8.5;           // GUESS: RJ45 socket centre above the adapter's underside
nic_jack_w = 17;            // front-wall opening per adapter (RJ45 plug overmold + clearance)
nic_jack_h = 15;
nic_floor = 1.2;            // adapters sit on two rails this high

/* [Front panel: keystones] */
ks_count  = 1;              // keystones, left to right; the first lines up with the Pi 5 Ethernet jack
ks_w      = 14.9;           // GUESS: common keystone cutout 14.5-15.0 wide
ks_h      = 16.5;           // GUESS: common keystone cutout 16.0-16.8 tall
ks_panel  = 1.6;            // wall thickness keystones snap into (1.4-2.0 mm typical)
ks_pitch  = 17;
ks_z      = 15;             // centre height of the keystones above the floor

/* [Antennas] */
antenna_mount = "lid";      // [lid, rear]
ant_hole  = 6.6;            // RP-SMA bulkhead (1/4-36 thread, 6.35 mm)

/* [Cooling] */
fan40     = true;           // 40 mm fan in the lid over the Pi 4
fan_pitch = 32;             // 40 mm fan screw spacing
slot_w    = 2.2;
slot_pitch = 4.4;

/* [Labels] */
label     = "ROAM";

$fn = 40;
eps = 0.01;
sink = 0.5;   // floor features start this far inside the floor so they fuse with it

// ---------------------------------------------------------------- derived
inner_w = side_clr + pi_w + mid_gap + pi_w + side_clr;
inner_d = bay_d + pi_l + rear_gap;
outer_w = inner_w + 2*wall;
outer_d = inner_d + 2*wall;
base_h  = floor_t + inner_h;          // base walls go all the way up; lid is a flat plate
pcb_top = standoff_h + pcb_t;

pi_holes = [[3.5,3.5],[61.5,3.5],[3.5,52.5],[61.5,52.5]];

// Pi 5: rotated so its Ethernet/USB end faces the front bay and its
// USB-C/HDMI edge faces the left wall. microSD ends up at the rear wall.
module pi5_place() { translate([side_clr, inner_d-rear_gap, standoff_h]) rotate([0,0,-90]) children(); }
// Pi 4: rotated the other way so its Ethernet/USB end is at the rear wall
// and its USB-C/HDMI edge faces the right wall. microSD is inside (lid off).
module pi4_place() { translate([inner_w-side_clr, inner_d-rear_gap-pi_l, standoff_h]) rotate([0,0,90]) children(); }

// Pi edge connectors, board coordinates, from the official mechanical drawings.
// [centre x, width, height] along the y=0 edge.  GUESS within about 0.5 mm.
pi5_usbc  = 11.2;   pi5_hdmi = [25.8, 39.2];
pi4_usbc  = 11.2;   pi4_hdmi = [26.0, 39.5];
// Pi 4 rear end (x=85): [centre y, width, height above PCB]
pi4_rear  = [[9.0,13.5,16.0],[27.0,13.5,16.0],[45.75,16.0,13.5]];

// Three posts: the front-left corner is taken by the keystone and its patch
// cable, so the lid lip holds that corner.
lid_posts = [
    [pi5_x(pi_w) + 1, post_w/2],                            // front middle, between the USB plugs and the NICs
    [inner_w-post_w/2, post_w/2],                           // front right
    [inner_w/2, inner_d-post_w/2],                          // rear middle (between the boards)
];

// ---------------------------------------------------------------- helpers
module rounded_box(w, d, h, r) {
    hull() for (x=[r, w-r], y=[r, d-r]) translate([x,y,0]) cylinder(r=r, h=h);
}
module slots(w, d, along_x=true) {
    // grille of slots filling a w x d rectangle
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
// opening through a side wall, given in wall-local terms
module wall_hole_x(x_wall, y, z, w, h) {          // hole in a wall at constant X
    translate([x_wall - wall - 1, y - w/2, z - h/2]) cube([wall*2 + 2, w, h]);
}
module wall_hole_y(y_wall, x, z, w, h) {          // hole in a wall at constant Y
    translate([x - w/2, y_wall - wall - 1, z - h/2]) cube([w, wall*2 + 2, h]);
}

// world position of a Pi 5 / Pi 4 edge feature (board x along the edge)
function pi5_edge_y(bx) = inner_d - rear_gap - bx;           // on the left wall
function pi4_edge_y(bx) = inner_d - rear_gap - pi_l + bx;    // on the right wall
function pi4_rear_x(by) = inner_w - side_clr - by;           // on the rear wall
function pi5_x(by) = side_clr + by;

// first keystone straight in front of the Pi 5 Ethernet jack, more to its right
function ks_x(i) = pi5_x(10.2) + i*ks_pitch;
// the two NIC adapters sit in front of the Pi 4, left of the front-right lid post
function nic_x(i) = inner_w - post_w - 2 - (2-i)*nic_w - (1-i)*nic_gap;

ant_pos = antenna_mount == "lid"
    ? [[12, 30], [inner_w - 12, 48]]                          // above the bay, about 105 mm apart
    : [[pi4_rear_x(pi_w) + 8, base_h - floor_t - 7], [pi4_rear_x(0) - 8, base_h - floor_t - 7]];

// ---------------------------------------------------------------- base
module base() {
    difference() {
        union() {
            translate([-wall, -wall, -floor_t]) difference() {
                rounded_box(outer_w, outer_d, base_h, corner_r);
                translate([wall, wall, floor_t]) cube([inner_w, inner_d, base_h]);
            }
            // board standoffs
            for (h = pi_holes) {
                pi5_place() translate([h[0], h[1], -standoff_h - sink]) cylinder(d=standoff_d, h=standoff_h + sink);
                pi4_place() translate([h[0], h[1], -standoff_h - sink]) cylinder(d=standoff_d, h=standoff_h + sink);
            }
            // lid screw posts
            for (p = lid_posts) translate([p[0]-post_w/2, p[1]-post_w/2, -sink])
                cube([post_w, post_w, inner_h + sink - eps]);
            translate([0, 0, -sink]) nic_cradle();
        }
        // standoff holes (through the floor so inserts can be pressed from below if wanted)
        for (h = pi_holes) {
            pi5_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
            pi4_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        }
        // lid screw holes
        for (p = lid_posts) translate([p[0], p[1], inner_h - 12]) cylinder(d=post_hole, h=13);

        // --- left wall: Pi 5 power and HDMI
        wall_hole_x(0, pi5_edge_y(pi5_usbc), pcb_top + 1.6, 13, 8);           // USB-C plug overmold
        hull() for (bx = pi5_hdmi) wall_hole_x(0, pi5_edge_y(bx), pcb_top + 1.7, 12, 8); // 2x micro HDMI
        // --- right wall: Pi 4 power and HDMI
        wall_hole_x(inner_w + wall, pi4_edge_y(pi4_usbc), pcb_top + 1.6, 13, 8);
        hull() for (bx = pi4_hdmi) wall_hole_x(inner_w + wall, pi4_edge_y(bx), pcb_top + 1.7, 12, 8);

        // --- rear wall: Pi 4 Ethernet + USB (one opening per jack, 0.8 mm clearance)
        for (j = pi4_rear) wall_hole_y(inner_d + wall, pi4_rear_x(j[0]), pcb_top + j[2]/2, j[1] + 1.6, j[2] + 1.6);
        // --- rear wall: Pi 5 microSD slot with a finger notch
        wall_hole_y(inner_d + wall, pi5_x(28), standoff_h - 1.2, 16, 4);
        translate([pi5_x(28), inner_d + wall + 0.5, standoff_h - 1.2]) rotate([90,0,0]) cylinder(d=12, h=wall);

        // --- front wall: keystones (thin the wall from inside to ks_panel around each)
        for (i = [0:ks_count-1]) {
            wall_hole_y(-wall, ks_x(i), ks_z, ks_w, ks_h);
            translate([ks_x(i) - (ks_w+5)/2, -wall + ks_panel, ks_z - (ks_h+8)/2]) cube([ks_w+5, wall, ks_h+8]);
        }
        // --- front wall: RJ45 openings for the NIC adapters
        for (i = [0:1]) wall_hole_y(-wall, nic_x(i) + nic_w/2, nic_floor + nic_jack_z, nic_jack_w, nic_jack_h);
        // --- front wall: vent band above the adapters
        translate([nic_x(0), -wall/2, nic_floor + nic_h + 4]) rotate([90,0,0])
            slots(2*nic_w + nic_gap, 8, true);

        // --- rear antennas (only when antenna_mount = "rear")
        if (antenna_mount == "rear") for (a = ant_pos)
            translate([a[0], inner_d - 1, a[1]]) rotate([-90,0,0]) cylinder(d=ant_hole, h=wall + 2);

        // --- floor intake slots under each board
        pi5_place() translate([14, 10, -standoff_h - floor_t/2]) slots(44, 36, false);
        pi4_place() translate([14, 10, -standoff_h - floor_t/2]) slots(44, 36, false);
        // --- side vents, low on the walls beside the Pi 5 Active Cooler and over the Pi 4
        translate([-wall/2, pi5_edge_y(80), inner_h - 9]) rotate([90,0,90]) slots(26, 5, true);
        translate([inner_w + wall/2, pi4_edge_y(55), inner_h - 9]) rotate([90,0,90]) slots(26, 5, true);
        // --- rubber feet recesses
        for (x = [10, inner_w - 10], y = [10, inner_d - 10])
            translate([x, y, -floor_t - eps]) cylinder(d=feet_d, h=feet_depth);
    }
}

// rails and zip-tie anchors for the two USB NIC adapters, RJ45 end against the front wall
module nic_cradle() {
    for (i = [0:1]) {
        // two rails under each adapter
        for (dx = [3, nic_w - 6]) translate([nic_x(i) + dx, 2, 0]) cube([3, nic_l - 4, nic_floor + sink]);
        // low rear stop: stays under the Pi 4's microSD card, which overhangs here
        translate([nic_x(i) + 4, nic_l + 0.6, 0]) cube([nic_w - 8, 2, 2.5 + sink]);
    }
    // zip-tie anchors between and beside the adapters, half way back
    for (x = [nic_x(0) - 6, nic_x(1) - nic_gap/2 - 2.5, nic_x(1) + nic_w + 1]) translate([x, nic_l/2 - 7, 0]) difference() {
        cube([5, 14, 4 + sink]);
        translate([-1, 4.5, 1.2 + sink]) cube([7, 5, 1.8]);
    }
}

// ---------------------------------------------------------------- lid
module lid() {
    difference() {
        union() {
            translate([-wall, -wall, 0]) rounded_box(outer_w, outer_d, lid_t, corner_r);
            // locating lip that drops inside the walls
            translate([lip_gap, lip_gap, -lip_h]) difference() {
                cube([inner_w - 2*lip_gap, inner_d - 2*lip_gap, lip_h]);
                translate([1.6, 1.6, -1]) cube([inner_w - 2*lip_gap - 3.2, inner_d - 2*lip_gap - 3.2, lip_h + 2]);
            }
        }
        // lip notches around the screw posts
        for (p = lid_posts) translate([p[0] - post_w/2 - 0.5, p[1] - post_w/2 - 0.5, -lip_h - 1])
            cube([post_w + 1, post_w + 1, lip_h + 1]);
        // screws, counterbored from the top
        for (p = lid_posts) translate([p[0], p[1], -lip_h - 1]) {
            cylinder(d=lid_screw, h=lid_t + lip_h + 2);
            translate([0, 0, lip_h + 1 + lid_t - 1.6]) cylinder(d=lid_head, h=3);
        }
        // exhaust grille over the Pi 5 HAT / Active Cooler
        pi5_place() translate([12, 8, lid_t/2 - standoff_h]) slots(56, 40, false);
        // 40 mm fan over the Pi 4, or a plain grille
        if (fan40) pi4_place() translate([pi_l/2, pi_w/2, -standoff_h]) {
            for (r = [6, 11, 16]) difference() {          // ring grille, bridged by 4 spokes
                cylinder(r=r + 1.6, h=10, center=true);
                cylinder(r=r - 1.6, h=11, center=true);
            }
            cylinder(r=3.2, h=10, center=true);
            for (x=[-1,1], y=[-1,1]) translate([x*fan_pitch/2, y*fan_pitch/2, 0]) cylinder(d=3.4, h=10, center=true);
        } else pi4_place() translate([12, 8, lid_t/2 - standoff_h]) slots(56, 40, false);
        // antenna bulkheads in the lid
        if (antenna_mount == "lid") for (a = ant_pos) translate([a[0], a[1], -lip_h - 1]) cylinder(d=ant_hole, h=lid_t + lip_h + 2);
        // label
        if (len(label) > 0) translate([nic_x(0) + nic_w + nic_gap/2, 18, lid_t - 0.6])
            linear_extrude(1) text(label, size=8, halign="center", valign="center", font="Liberation Sans:style=Bold");
    }
    // spokes holding the fan grille rings
    if (fan40) pi4_place() translate([pi_l/2, pi_w/2, -standoff_h]) intersection() {
        cylinder(r=18, h=lid_t);
        union() for (a=[45, 135]) rotate([0,0,a]) translate([-20, -0.8, 0]) cube([40, 1.6, lid_t]);
    }
}

// ---------------------------------------------------------------- ghosts (preview only)
module ghost_pi(is5) {
    color("green", 0.6) difference() {
        hull() for (x=[3,pi_l-3], y=[3,pi_w-3]) translate([x,y,0]) cylinder(r=3, h=pcb_t);
        for (h = pi_holes) translate([h[0], h[1], -1]) cylinder(d=2.7, h=4);
    }
    // Ethernet/USB end
    color("silver", 0.7) for (j = is5 ? [[10.2,16,13.5],[29.1,13.5,16],[47,13.5,16]] : pi4_rear)
        translate([pi_l - 21 + 2.5, j[0] - j[1]/2, pcb_t]) cube([21, j[1], j[2]]);
    // USB-C, HDMI
    color("silver", 0.7) for (bx = concat([is5 ? pi5_usbc : pi4_usbc], is5 ? pi5_hdmi : pi4_hdmi))
        translate([bx - 4.5, -1, pcb_t]) cube([9, 7.5, 3.3]);
    // GPIO header
    color("black", 0.7) translate([7.1, pi_w - 3.5 - 2.5, pcb_t]) cube([51, 5, 8.5]);
    if (is5) {
        color("dimgray", 0.6) translate([18, 12, pcb_t]) cube([40, 34, 10]);        // Active Cooler, GUESS
        color("royalblue", 0.5) translate([0, 0, pcb_t + hat_gap]) cube([65, pi_w, hat_t]); // E-key HAT, GUESS size
        color("gold", 0.6) translate([20, 15, pcb_t + hat_gap + hat_t]) cube([30, 22, 2.5]); // M.2 2230 card
    } else {
        color("dimgray", 0.6) translate([26, 20, pcb_t]) cube([16, 16, 10]);        // heatsink
    }
}
module ghosts() {
    %pi5_place() ghost_pi(true);
    %pi4_place() ghost_pi(false);
    // two USB 3 to 2.5 GbE adapters
    %for (i=[0:1]) color("white", 0.6) translate([nic_x(i), 0.3, nic_floor]) cube([nic_w, nic_l, nic_h]);
    // keystones, GUESS 15 x 22 x 25 deep
    %for (i=[0:ks_count-1]) translate([ks_x(i) - 7.5, -wall + ks_panel, ks_z - 11]) cube([15, 26, 22]);
    if (fan40) %pi4_place() translate([pi_l/2 - 20, pi_w/2 - 20, inner_h - standoff_h - 10]) cube([40, 40, 10]);
}

// ---------------------------------------------------------------- output
if (part == "base") {
    base();
} else if (part == "lid") {
    translate([0, 0, lid_t]) rotate([180, 0, 0]) lid();   // print top-side down
} else if (part == "both_flat") {
    base();
    translate([outer_w + 10, 0, lid_t]) rotate([180,0,0]) translate([-inner_w, -inner_d, 0]) lid();
} else {
    base();
    ghosts();
    translate([0, 0, inner_h + 40]) lid();   // lid lifted to show the inside
}
