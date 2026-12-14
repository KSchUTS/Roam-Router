// Roam PCIe I/O board outline (mm). Board x runs back from the RJ45 end, y from the
// edge that faces the Pi. Export the outline for KiCad's Edge.Cuts layer:
//   openscad -D 'show="outline"' -o board_outline.dxf board_outline.scad
// The "placement" view adds the main parts for reference (not exported).
show = "placement";     // [outline, placement]
L = 85; W = 40; r = 2;
holes = [[23,3.5],[81.5,3.5],[3.5,36.5],[81.5,36.5]];    // M2.5, 2.7 mm drill, 6 mm keep-out
$fn = 48;

module outline() {
    difference() {
        hull() for (x=[r, L-r], y=[r, W-r]) translate([x,y]) circle(r=r);
        for (h = holes) translate(h) circle(d=2.7);
    }
}
module box(at, size, c, label) {
    color(c) translate(at) square(size);
    color("black") translate([at[0] + size[0]/2, at[1] + size[1]/2]) text(label, size=2.2, halign="center", valign="center");
}
if (show == "outline") outline();
else {
    color("darkgreen") linear_extrude(0.1) outline();
    translate([0,0,0.2]) {
        box([-2.5, 9.5 - 8], [22, 16], "silver", "RJ45 2x1");
        box([28, 4], [14, 14], "dimgray", "U3 switch");
        box([24, 22], [7, 7], "dimgray", "U4");
        box([24, 31], [7, 7], "dimgray", "U5");
        box([42, 10], [30, 22], "gold", "M.2 2230");
        box([76.5, 7], [5, 12], "white", "J1 FFC");
        box([76, 21], [6, 10], "white", "J2 5V");
        box([60, 33], [14, 5], "lightblue", "U1/U2 power");
        for (h = holes) color("red") translate(h) circle(d=6);
    }
}
