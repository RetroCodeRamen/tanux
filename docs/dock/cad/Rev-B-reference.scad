// TanuX Dock • C1 derived reference • millimetres • module library only
// 0,0 = front left at desk level. +Y goes toward rear connectors.
// Use Battery-study.scad for the revision C1 parts.
// Pilot openings show envelope positions only. Measure actual controls, connector
// flanges, cable boots, port cards, screw lengths and tolerances before machining.
part="none";
explode=0;
show_host=false;
W=190; D=140; H=34; seam=24; wall=3; corner=10;
clearance=3.4;  // M3 through holes, adjust for print process
angle=12;  // backrest angle from vertical
$fn=48;
pine="#174C41"; cream="#EADFC9"; dark="#303234"; copper="#AB633E";
module rr(x,y,z,w,d,h,r=2){
 translate([x,y,z])linear_extrude(h) hull()
 for(a=[r,w-r],b=[r,d-r]) translate([a,b]) circle(r=r);
}
module locs(){for(a=[10,W-10],b=[10,D-10])translate([a,b,0])children();}
module fix(){for(x=[-35,35],y=[12,32])translate([x,y,0])children();}
module tray(){
 difference(){
  union(){
   difference(){
    rr(0,0,0,W,D,seam,corner);
    rr(wall,wall,wall,W-2*wall,D-2*wall,seam,corner-wall);
   }
   locs()cylinder(d=11,h=seam);
  }
  locs()translate([0,0,-1])cylinder(d=clearance,h=seam+2);
  locs()translate([0,0,-1])cylinder(d=6.6,h=5);
  // front microSD, left cable port, right expansion
  translate([55,-1,10]) cube([22,wall+2,5]);
  translate([-1,88,8])cube([wall+2,20,12]);
  translate([W-wall-1,72,7])cube([wall+2,38,14]);
  // rear USB-C and D-sub reliefs, x from the left as seen from above
  translate([32,D-wall-1,10])cube([14,wall+2,7]);
  // DE-9 rectangular pilot only. Match cutout and mounting depth to part.
  translate([120.25,D-wall-1,7.75])cube([20.5,wall+2,11.5]);
  for(x=[130.5-12.495,130.5+12.495]) translate([x,D+1,13.5])rotate([90,0,0])cylinder(d=3.4,h=wall+2);
 }
}
module lid(){
 difference(){
  union(){
   difference(){
    rr(0,0,0,W,D,H-seam,corner);
    rr(wall,wall,-1,W-2*wall,D-2*wall,H-seam-wall+1,corner-wall);
   }
   locs()cylinder(d=11,h=H-seam);
  }
  locs()translate([0,0,-1])cylinder(d=clearance,h=H-seam+2);
  locs()translate([0,0,H-seam-2.7])cylinder(d=6.8,h=4,$fn=6);
  rr(23,15,-1,86,56,H-seam+2,1);
  translate([148,54,-1])cylinder(d=12,h=H-seam+2);
  for(x=[126,150])rr(x,16,-1,20,14,H-seam+2);
  for(x=[147:8:171])translate([x,100,-1])cylinder(d=3.2,h=H-seam+2);
  translate([W/2,79,-1])fix()cylinder(d=clearance,h=H-seam+2);
 }
}
// Legacy easel retired. The optional host is a dimension block only.
module cradle(){}
module mock(){
 // unscaled cosmetic keys within true module envelope
 color(dark)rr(24,16,27.7,84,54,6.3);
 for(i=[0:9],j=[0:4])color(i==9&&j==1?copper:"#555954")
 rr(26+i*8,18+j*10,H+1.2,7.1,8.5,1.6,1);
 color(pine)translate([148,54,H-.8])sphere(d=8);
 for(x=[127,151])color(pine)rr(x,17,H-1,18,12,3,2);
 for(x=[147:8:171])color(x==147?copper:pine)translate([x,100,H-1])cylinder(d=3,h=1.5);
 color(pine)translate([13,98,H])linear_extrude(.25)text("TanuX",size=7,font="Liberation Sans:style=Bold");
}
if(part=="tray")tray();
if(part=="lid")lid();
if(part=="cradle")cradle();
if(part=="assembly"){
 color(pine)tray();
 translate([0,0,explode]){
  color(cream)translate([0,0,seam])lid();
  mock();
  translate([W/2,79,H+explode]){
   color(cream)cradle();
   if(show_host)color([.2,.45,.36,.35])translate([0,38,11])rotate([-angle,0,0])translate([-39,-27.4,0])cube([78,27.4,133.5]);
  }
 }
}
