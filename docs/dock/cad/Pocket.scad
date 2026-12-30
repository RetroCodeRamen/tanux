// TanuX C1. Nominal pocket study only. Dimensions in millimetres.
// Positive Y points rearwards. Attachment holes face down at (+/-35,12/32).
// Bottom ports unavailable while seated. No live pack in the trial dock.
// Profile sampled by height from BitBuilt / Wesk GBC shell scan; see review.
// This is new parametric geometry. No mesh from the scan is included.
pad=0.5; // front and back each, no lateral pads
throat=79.5;
depth=28.5+2*pad;
tilt=12;
$fn=48;
curve=[[0,0],[5,0.07],[10,0.28],[15,0.67],[20,1.2],[25,1.92],[30,2.8],[33,3.43],[35,4.1],[36,4.65],[37,5.4],[38,6.4],[38.5,7.2],[39,8],[throat/2,9.1]];
outer=throat/2+3;
module lower(points,y1,y2){
 translate([0,y2,0])rotate([90,0,0])linear_extrude(y2-y1)polygon(points);
}
module inner(){
 // Transverse curvature over a seat whose depth axis is normal to the back.
 lower(concat([[-outer,-17],[-outer,9.1]],
   [for(i=[len(curve)-1:-1:1])[-curve[i][0],curve[i][1]]],
   curve,[[outer,9.1],[outer,-17]]),-3,depth+4);
 // Low cheeks keep both controls and the high link connector exposed.
 for(side=[-1,1])scale([side,1,1]){
  translate([throat/2,-3,-1])cube([3,depth+7,20]);
  translate([16,-3,-1])cube([outer-16,3,13]);
  translate([29,depth,-1])cube([outer-29,4,76]);
 }
 // Rear window is through-cut around the door. The upper tie sits behind rails.
 translate([-30,depth+1.5,67])cube([60,2.5,8]);
}
module pocket(){
 difference(){
  intersection(){
   translate([0,7,12])rotate([-tilt,0,0])inner();
   translate([-50,0,0])cube([100,70,105]);
  }
  // M3 x 8 from inside the lid. Size blind pilots using actual material.
  for(x=[-35,35],y=[12,32])translate([x,y,-1])cylinder(d=2.55,h=7.5);
 }
}
pocket();
