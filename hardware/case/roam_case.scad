// Roam router case for Raspberry Pi 5, v4: with the custom Roam PCIe I/O board
// (hardware/pcb). The board sits beside the Pi on its right and carries a PCIe switch,
// two RTL8125BG 2.5 GbE ports in a side-by-side 1x2 RJ45 jack, and an M.2 E-key Wi-Fi card.
// It connects to the Pi with one short PCIe FFC cable and a 4-wire 5 V cable.
//
//   front wall, left to right:  [Pi Ethernet] [USB 3] [USB 2] [2.5G A] [2.5G B]
//
// Render one part at a time:
//   openscad -D 'part="base"' -o base.stl roam_case.scad
//   openscad -D 'part="lid"'  -o lid.stl  roam_case.scad
//   part="assembly" shows both with see-through stand-ins (F5 preview).
//
// Anything marked GUESS was not measured on real hardware. The I/O board's outline,
// holes and jack position are this design's own (hardware/pcb/README.md), so they hold
// as long as the PCB is laid out to them.
// World axes: X = width (left to right, seen from the front), Y = depth (front wall
// at Y=0), Z = up. Origin: inside front-left corner, on top of the floor.

/* [Part] */
part = "assembly";          // [assembly, base, lid]

/* [Shell] */
wall      = 2.4;
floor_t   = 2.4;
lid_t     = 2.4;
corner_r  = 2;
lip_h     = 3;
lip_gap   = 0.3;

/* [Pi 5] */
pi_l      = 85;
pi_w      = 56;
pcb_t     = 1.6;
standoff_h = 5;
side_clr  = 1.0;
front_gap = 1.0;            // board port end to front wall (jacks stick out about 2.5 mm into the wall)
rear_gap  = 2.5;

/* [Roam PCIe I/O board] */
io_l      = 85;             // same length as the Pi
io_w      = 40;
io_gap    = 2;              // Pi edge to I/O board edge
io_holes  = [[23,3.5],[81.5,3.5],[3.5,36.5],[81.5,36.5]];   // board x from the jack end, y from the Pi side; must match hardware/pcb/board_outline.scad
rj_w      = 32.0;           // GUESS: 1x2 ganged RJ45 body width (two ports side by side)
rj_h      = 13.6;           // GUESS: 1x2 ganged RJ45 body height above the PCB
rj_y      = 17;             // jack centre from the board's Pi-side edge (1 mm in, as close to the USB ports as the layout allows)
m2_at     = [42, 10];       // M.2 2230 card position on the board (x from jack end, y from Pi side)

/* [Height] */
inner_h   = 32;             // Pi USB jacks top out about 23 mm above the floor; the lid fan needs 10 mm over the board

/* [Cooling] */
fan40     = true;           // 40 mm fan in the lid over the I/O board, blowing out
fan_pitch = 32;
slot_w    = 2.2;
slot_pitch = 4.4;

/* [Fasteners] */
standoff_d    = 6;
standoff_hole = 2.2;        // M2.5 self-tapping; 3.6 for heat-set inserts
post_d        = 8;
post_hole     = 2.6;        // M3 self-tapping; 4.0 for heat-set inserts
post_len      = 10;
lid_screw     = 3.4;
lid_head      = 6.2;
feet_d        = 10.5;
feet_depth    = 0.8;

/* [Antennas and label] */
ant_hole  = 6.6;
label     = "ROAM";

$fn = 40;
eps = 0.01;
sink = 0.5;

// ---------------------------------------------------------------- derived
pcb_top = standoff_h + pcb_t;
io_x0   = side_clr + pi_w + io_gap;
inner_w = io_x0 + io_w + 1;
inner_d = front_gap + pi_l + rear_gap;
outer_w = inner_w + 2*wall;
outer_d = inner_d + 2*wall;
base_h  = floor_t + inner_h;

function bx(by) = side_clr + by;
function wy(bxx) = front_gap + pi_l - bxx;

pi_holes = [[3.5,3.5],[61.5,3.5],[3.5,52.5],[61.5,52.5]];
pi_jacks = [[10.2,16,13.5],[29.1,13.5,16],[47,13.5,16]];
usbc_x = 11.2;  hdmi_x = [25.8, 39.2];

module pi_place() { translate([side_clr, front_gap + pi_l, standoff_h]) rotate([0,0,-90]) children(); }
// I/O board: x runs back from the jack end, y across from the Pi side
module io_place() { translate([io_x0, front_gap, standoff_h]) rotate([0,0,90]) mirror([0,1,0]) children(); }

corners = [[0,0],[inner_w,0],[0,inner_d],[inner_w,inner_d]];
function post_c(c) = [c[0] == 0 ? -0.6 : inner_w + 0.6, c[1] == 0 ? -0.6 : inner_d + 0.6];
ant_pos = [[12, 10], [io_x0 + io_w - 8, inner_d - 9]];  // front-left and rear-right, about 105 mm apart
fan_c = [io_x0 + io_w/2, front_gap + 46];       // clear of the RJ45 jack (front) and the rear antenna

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
            for (h = io_holes) io_place() translate([h[0], h[1], -standoff_h - sink]) cylinder(d=standoff_d, h=standoff_h + sink);
            intersection() {
                translate([-wall, -wall, -floor_t]) rounded_box(outer_w, outer_d, base_h, corner_r);
                for (c = corners) translate([post_c(c)[0], post_c(c)[1], inner_h - post_len]) {
                    cylinder(d=post_d, h=post_len - eps);
                    translate([0,0,-post_d/2]) cylinder(d1=0.5, d2=post_d, h=post_d/2);
                }
            }
        }
        for (h = pi_holes) pi_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        for (h = io_holes) io_place() translate([h[0], h[1], -standoff_h - floor_t - 1]) cylinder(d=standoff_hole, h=standoff_h + floor_t + 2);
        for (c = corners) translate([post_c(c)[0], post_c(c)[1], inner_h - 10]) cylinder(d=post_hole, h=11);

        // front wall: Pi 5 Ethernet + USB, then the two side-by-side 2.5 GbE jacks right beside them
        for (j = pi_jacks) wall_hole_y(-wall, bx(j[0]), pcb_top + j[2]/2, j[1] + 1.6, j[2] + 1.6);
        wall_hole_y(-wall, io_x0 + rj_y, pcb_top + rj_h/2, rj_w + 1.6, rj_h + 1.6);
        // left wall: USB-C power and micro HDMI
        wall_hole_x(0, wy(usbc_x), pcb_top + 1.6, 13, 8);
        hull() for (x = hdmi_x) wall_hole_x(0, wy(x), pcb_top + 1.7, 12, 8);
        // rear wall: microSD slot with a finger notch
        wall_hole_y(inner_d + wall, bx(28), standoff_h - 1.2, 16, 4);
        translate([bx(28), inner_d + wall + 0.5, standoff_h - 1.2]) rotate([90,0,0]) cylinder(d=12, h=wall);

        // intake: floor under both boards, both side walls high, rear wall
        pi_place() translate([14, 10, -standoff_h - floor_t/2]) slots(44, 36, false);
        translate([io_x0 + 8, 30, -floor_t/2]) slots(io_w - 16, 48, true);
        translate([-wall/2, 6, 17]) rotate([90,0,90]) slots(34, 10, true);
        translate([inner_w + wall/2, 30, 14]) rotate([90,0,90]) slots(50, 16, true);
        translate([bx(8), inner_d + wall/2, 16]) rotate([90,0,0]) slots(inner_w - 20, 14, true);
        for (x = [10, inner_w - 10], y = [10, inner_d - 10]) translate([x, y, -floor_t - eps]) cylinder(d=feet_d, h=feet_depth);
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
            translate([0, 0, -lip_h - 1]) cylinder(d=post_d + 1, h=lip_h + 1);
            translate([0, 0, -1]) cylinder(d=lid_screw, h=lid_t + 2);
            translate([0, 0, lid_t - 1.6]) cylinder(d=lid_head, h=3);
        }
        // grille over the Pi's Active Cooler
        pi_place() translate([14, 8, lid_t/2 - standoff_h]) slots(50, 40, false);
        // fan (or grille) over the I/O board
        if (fan40) translate([fan_c[0], fan_c[1], 0]) {
            for (r = [6, 11, 16]) difference() { cylinder(r=r + 1.6, h=10, center=true); cylinder(r=r - 1.6, h=11, center=true); }
            cylinder(r=3.2, h=10, center=true);
            for (a=[-1,1], b=[-1,1]) translate([a*fan_pitch/2, b*fan_pitch/2, 0]) cylinder(d=3.4, h=10, center=true);
        } else translate([io_x0 + 6, 36, lid_t/2]) slots(io_w - 12, 44, true);
        for (a = ant_pos) translate([a[0], a[1], -lip_h - 1]) cylinder(d=ant_hole, h=lid_t + lip_h + 2);
        if (len(label) > 0) translate([bx(pi_w/2) + 4, 9, lid_t - 0.6])
            linear_extrude(1) text(label, size=7, halign="center", valign="center", font="Liberation Sans:style=Bold");
    }
    if (fan40) translate([fan_c[0], fan_c[1], 0]) intersection() {
        cylinder(r=18, h=lid_t);
        union() for (a=[45,135]) rotate([0,0,a]) translate([-20, -0.8, 0]) cube([40, 1.6, lid_t]);
    }
}

// ---------------------------------------------------------------- stand-ins (preview only)
module ghosts() {
    %pi_place() {
        color("green", 0.6) cube([pi_l, pi_w, pcb_t]);
        color("silver", 0.7) for (j = pi_jacks) translate([pi_l - 21 + 2.5, j[0] - j[1]/2, pcb_t]) cube([21, j[1], j[2]]);
        color("silver", 0.7) for (x = concat([usbc_x], hdmi_x)) translate([x - 4.5, -1, pcb_t]) cube([9, 7.5, 3.3]);
        color("dimgray", 0.6) translate([18, 12, pcb_t]) cube([40, 34, 10]);
        color("black", 0.7) translate([7.1, pi_w - 6, pcb_t]) cube([51, 5, 8.5]);    // GPIO header
    }
    %io_place() {
        color("navy", 0.6) cube([io_l, io_w, pcb_t]);
        color("silver", 0.7) translate([-2.5, rj_y - rj_w/2, pcb_t]) cube([22, rj_w, rj_h]);   // 1x2 RJ45
        color("black", 0.8) translate([28, 4, pcb_t]) cube([14, 14, 1.6]);                      // PCIe switch
        color("black", 0.8) for (y = [22, 31]) translate([24, y, pcb_t]) cube([6, 6, 1]);       // RTL8125BG x2
        color("gold", 0.6) translate([m2_at[0], m2_at[1], pcb_t + 2.5]) cube([30, 22, 1.5]);    // M.2 2230 card
        color("white", 0.8) translate([76.5, 7, pcb_t]) cube([5, 12, 3]);                        // PCIe FFC
        color("white", 0.8) translate([76, 21, pcb_t]) cube([6, 10, 6]);                        // 5 V in
    }
    if (fan40) %translate([fan_c[0] - 20, fan_c[1] - 20, inner_h - 10]) cube([40, 40, 10]);
}

// ---------------------------------------------------------------- output
if (part == "base") base();
else if (part == "lid") translate([0, 0, lid_t]) rotate([180, 0, 0]) lid();
else { base(); ghosts(); translate([0, 0, inner_h + 40]) lid(); }
