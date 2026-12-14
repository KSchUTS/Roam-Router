// Roam router case for Raspberry Pi 5, v3
// Everything extra hangs off the Pi 5's single PCIe connector through a PCIe switch:
//
//   Pi 5 PCIe FFC -> PCIe switch HAT (Waveshare PCIe TO 4-CH HAT, ASM1184e), on top of the Pi
//        |-- FFC -> 2.5 GbE board A (Waveshare PCIe TO 2.5G ETH Board (C), RTL8125)
//        |-- FFC -> 2.5 GbE board B (same), stacked above board A
//        |-- FFC -> M.2 E-key HAT (Waveshare PCIe TO M.2 E KEY HAT+) with an MT7922 Wi-Fi card
//        '-- spare
//
// The two 2.5 GbE boards stand beside the Pi on its right, stacked, so their
// RJ45 jacks come out of the front wall right next to the Pi's USB ports:
//
//   front wall, left to right:  [Pi Ethernet] [USB 3] [USB 2] [2.5G B over 2.5G A]
//
// Render one part at a time:
//   openscad -D 'part="base"' -o base.stl roam_case.scad
//   openscad -D 'part="lid"'  -o lid.stl  roam_case.scad
//   part="assembly" shows both with see-through stand-ins (F5 preview).
//
// Anything marked GUESS was not measured on real hardware.
// World axes: X = width (left to right, seen from the front), Y = depth (front wall
// at Y=0), Z = up. Origin: inside front-left corner, on top of the floor.

/* [Part] */
part = "assembly";          // [assembly, base, lid]

/* [Shell] */
wall      = 2.4;
floor_t   = 2.4;
lid_t     = 2.4;
corner_r  = 2;              // small, so the corner screw holes stay inside the wall
lip_h     = 3;
lip_gap   = 0.3;

/* [Pi 5] */
pi_l      = 85;             // port end at board x=85
pi_w      = 56;             // USB-C / HDMI edge at board y=0
pcb_t     = 1.6;
standoff_h = 5;
side_clr  = 1.0;            // board to left wall
front_gap = 1.0;            // board's port end to front wall (the jacks stick out about 2.5 mm into the wall)
rear_gap  = 2.5;            // board's microSD end to rear wall

/* [HAT stack on the Pi] */
hat1_gap  = 16;             // GUESS: Pi top to switch HAT underside (Active Cooler fits under 16 mm)
hat2_gap  = 12;             // GUESS: switch HAT top to E-key HAT underside (FFC connectors fit)
hat_t     = 1.6;
hat_l     = 65;             // HAT length from the microSD end (both Waveshare HATs are about 65 x 56.5)
card_h    = 4;              // M.2 2230 card + screw above the E-key HAT

/* [2.5 GbE boards beside the Pi] */
eth_l     = 85;             // Waveshare PCIe TO 2.5G ETH Board (C): 85 x 37.5 mm PCB
eth_w     = 37.5;
eth_gap   = 3;              // Pi edge to the boards
eth_stack = 18;             // GUESS: board A top to board B underside (M2.5 x 18 standoffs; jack is about 13.5 tall)
eth_jack_off = 18.75;       // GUESS: RJ45 centre from the board edge nearest the Pi
eth_jack_w = 16;
eth_jack_h = 13.5;
eth_holes = [[3.5,3.5],[81.5,3.5],[3.5,34],[81.5,34]];   // GUESS: board x along its length from the RJ45 end, y across

/* [Cooling] */
fan40     = true;           // 40 mm fan on the right wall, blowing out
fan_d     = 11;             // room for the fan inside the right wall
fan_pitch = 32;
slot_w    = 2.2;
slot_pitch = 4.4;

/* [Fasteners] */
standoff_d    = 6;
standoff_hole = 2.2;        // M2.5 self-tapping; 3.6 for heat-set inserts
post_d        = 8;          // lid screw bosses in the corners
post_hole     = 2.6;        // M3 self-tapping; 4.0 for heat-set inserts
post_len      = 12;         // bosses hang from the top so they clear the boards
lid_screw     = 3.4;
lid_head      = 6.2;
feet_d        = 10.5;
feet_depth    = 0.8;

/* [Antennas and label] */
ant_hole  = 6.6;            // RP-SMA bulkhead (6.35 mm thread)
label     = "ROAM";

$fn = 40;
eps = 0.01;
sink = 0.5;

// ---------------------------------------------------------------- derived
pcb_top = standoff_h + pcb_t;
hat1_z  = pcb_top + hat1_gap;                   // switch HAT underside
hat2_z  = hat1_z + hat_t + hat2_gap;            // E-key HAT underside
inner_h = ceil(hat2_z + hat_t + card_h + 4);
eth_x0  = side_clr + pi_w + eth_gap;
inner_w = eth_x0 + eth_w + 1 + (fan40 ? fan_d : 0);
inner_d = front_gap + pi_l + rear_gap;
outer_w = inner_w + 2*wall;
outer_d = inner_d + 2*wall;
base_h  = floor_t + inner_h;

function bx(by) = side_clr + by;                        // Pi board y -> world X
function wy(bxx) = front_gap + pi_l - bxx;              // Pi board x -> world Y
eth_z = [standoff_h, standoff_h + pcb_t + eth_stack];   // undersides of board A and B

pi_holes = [[3.5,3.5],[61.5,3.5],[3.5,52.5],[61.5,52.5]];
pi_jacks = [[10.2,16,13.5],[29.1,13.5,16],[47,13.5,16]];  // Pi 5 port end: [board y, width, height]
usbc_x = 11.2;  hdmi_x = [25.8, 39.2];

module pi_place() { translate([side_clr, front_gap + pi_l, standoff_h]) rotate([0,0,-90]) children(); }
// ETH board: its x runs from the RJ45 end (front) backwards, y across from the Pi side
module eth_place(z) { translate([eth_x0, front_gap, z]) rotate([0,0,90]) mirror([0,1,0]) children(); }

corners = [[0,0],[inner_w,0],[0,inner_d],[inner_w,inner_d]];
function post_c(c) = [c[0] == 0 ? -0.6 : inner_w + 0.6, c[1] == 0 ? -0.6 : inner_d + 0.6];
ant_pos = [[12, 10], [eth_x0 + 26, inner_d - 12]];
fan_c = [inner_d/2, inner_h/2];                          // [world Y, Z] on the right wall

// ---------------------------------------------------------------- helpers
module rounded_box(w, d, h, r) { hull() for (x=[r, w-r], y=[r, d-r]) translate([x,y,0]) cylinder(r=r, h=h); }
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

// ---------------------------------------------------------------- base
module base() {
    difference() {
        union() {
            translate([-wall, -wall, -floor_t]) difference() {
                rounded_box(outer_w, outer_d, base_h, corner_r);
                translate([wall, wall, floor_t]) cube([inner_w, inner_d, base_h]);
            }
            for (h = pi_holes) pi_place() translate([h[0], h[1], -standoff_h - sink]) cylinder(d=standoff_d, h=standoff_h + sink);
            for (h = eth_holes) eth_place(0) translate([h[0], h[1], -sink]) cylinder(d=standoff_d, h=standoff_h + sink);
            // lid bosses: hang from the top of each corner, with a 45 degree cone under them
            intersection() {
                translate([-wall, -wall, -floor_t]) rounded_box(outer_w, outer_d, base_h, corner_r);
                for (c = corners) translate([post_c(c)[0], post_c(c)[1], inner_h - post_len]) {
                    cylinder(d=post_d, h=post_len - eps);
                    translate([0,0,-post_d/2]) cylinder(d1=0.5, d2=post_d, h=post_d/2);
                }
            }
        }
        for (h = pi_holes) pi_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        for (h = eth_holes) eth_place(0) translate([h[0], h[1], -floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        for (c = corners) translate([post_c(c)[0], post_c(c)[1], inner_h - 10]) cylinder(d=post_hole, h=11);

        // front wall: Pi 5 Ethernet + USB, then the two 2.5 GbE jacks stacked beside them
        for (j = pi_jacks) wall_hole_y(-wall, bx(j[0]), pcb_top + j[2]/2, j[1] + 1.6, j[2] + 1.6);
        for (z = eth_z) wall_hole_y(-wall, eth_x0 + eth_jack_off, z + pcb_t + eth_jack_h/2, eth_jack_w + 1.6, eth_jack_h + 1.6);
        // left wall: USB-C power and micro HDMI
        wall_hole_x(0, wy(usbc_x), pcb_top + 1.6, 13, 8);
        hull() for (x = hdmi_x) wall_hole_x(0, wy(x), pcb_top + 1.7, 12, 8);
        // rear wall: microSD slot with a finger notch
        wall_hole_y(inner_d + wall, bx(28), standoff_h - 1.2, 16, 4);
        translate([bx(28), inner_d + wall + 0.5, standoff_h - 1.2]) rotate([90,0,0]) cylinder(d=12, h=wall);

        // right wall: 40 mm fan (exhaust) or a grille
        if (fan40) translate([inner_w + wall/2, fan_c[0], fan_c[1]]) rotate([0,90,0]) {
            for (r = [6, 11, 16]) difference() { cylinder(r=r + 1.6, h=10, center=true); cylinder(r=r - 1.6, h=11, center=true); }
            cylinder(r=3.2, h=10, center=true);
            for (a=[-1,1], b=[-1,1]) translate([a*fan_pitch/2, b*fan_pitch/2, 0]) cylinder(d=3.4, h=10, center=true);
        } else translate([inner_w + wall/2, 15, 8]) rotate([90,0,90]) slots(inner_d - 30, inner_h - 16, true);

        // intake: floor under the Pi and the 2.5 GbE boards, left wall high, rear wall
        pi_place() translate([14, 10, -standoff_h - floor_t/2]) slots(44, 36, false);
        translate([eth_x0 + 8, 18, -floor_t/2]) slots(eth_w - 16, 56, true);
        translate([-wall/2, 6, hat1_z - 2]) rotate([90,0,90]) slots(34, inner_h - hat1_z - 2, true);
        translate([bx(8), inner_d + wall/2, hat1_z - 4]) rotate([90,0,0]) slots(pi_w - 16, 14, true);
        // feet
        for (x = [10, inner_w - 10], y = [10, inner_d - 10]) translate([x, y, -floor_t - eps]) cylinder(d=feet_d, h=feet_depth);
    }
    // spokes across the fan rings
    if (fan40) translate([inner_w, fan_c[0], fan_c[1]]) rotate([0,90,0]) intersection() {
        cylinder(r=18, h=wall);
        union() for (a=[45,135]) rotate([0,0,a]) translate([-20, -0.8, 0]) cube([40, 1.6, wall]);
    }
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
        for (c = corners) translate([post_c(c)[0], post_c(c)[1], 0]) {
            translate([0, 0, -lip_h - 1]) cylinder(d=post_d + 1, h=lip_h + 1);       // lip clears the bosses
            translate([0, 0, -1]) cylinder(d=lid_screw, h=lid_t + 2);
            translate([0, 0, lid_t - 1.6]) cylinder(d=lid_head, h=3);
        }
        // grille over the HAT stack and over the 2.5 GbE boards
        pi_place() translate([8, 8, lid_t/2 - standoff_h]) slots(60, 40, false);
        translate([eth_x0 + 6, 20, lid_t/2]) slots(eth_w - 12, 60, true);
        for (a = ant_pos) translate([a[0], a[1], -lip_h - 1]) cylinder(d=ant_hole, h=lid_t + lip_h + 2);
        if (len(label) > 0) translate([bx(pi_w/2) + 4, 9, lid_t - 0.6])
            linear_extrude(1) text(label, size=7, halign="center", valign="center", font="Liberation Sans:style=Bold");
    }
}

// ---------------------------------------------------------------- stand-ins (preview only)
module ghosts() {
    %pi_place() {
        color("green", 0.6) cube([pi_l, pi_w, pcb_t]);
        color("silver", 0.7) for (j = pi_jacks) translate([pi_l - 21 + 2.5, j[0] - j[1]/2, pcb_t]) cube([21, j[1], j[2]]);
        color("silver", 0.7) for (x = concat([usbc_x], hdmi_x)) translate([x - 4.5, -1, pcb_t]) cube([9, 7.5, 3.3]);
        color("dimgray", 0.6) translate([18, 12, pcb_t]) cube([40, 34, 10]);                       // Active Cooler
        color("purple", 0.5) translate([0, 0, hat1_z - standoff_h]) cube([hat_l, pi_w, hat_t]);   // switch HAT
        color("royalblue", 0.5) translate([0, 0, hat2_z - standoff_h]) cube([hat_l, pi_w, hat_t]); // E-key HAT
        color("gold", 0.6) translate([20, 15, hat2_z - standoff_h + hat_t]) cube([30, 22, 2.5]);   // MT7922 card
    }
    for (z = eth_z) %eth_place(z) {
        color("teal", 0.6) cube([eth_l, eth_w, pcb_t]);
        color("silver", 0.7) translate([-2.5, eth_jack_off - eth_jack_w/2, pcb_t]) cube([21, eth_jack_w, eth_jack_h]);
    }
    if (fan40) %translate([inner_w - 10, fan_c[0] - 20, fan_c[1] - 20]) cube([10, 40, 40]);
}

// ---------------------------------------------------------------- output
if (part == "base") base();
else if (part == "lid") translate([0, 0, lid_t]) rotate([180, 0, 0]) lid();
else { base(); ghosts(); translate([0, 0, inner_h + 40]) lid(); }
