// C1 engineering fit study. Only dummy and keepout are released to print.
// Units mm. Global +Y towards rear. Z0 at base underside. No real battery.
use <Rev-B-reference.scad>
use <Pocket.scad>
mode="view"; // [view,reserve,pack,interference,sd_overlap,trial_tray,bridge,lid_only,key_gap,button_check,seat_check]
sd_x=123;
$fn=48;
module reserve(){cube([88,75,14]);}
module bay(){translate([18,10,4])reserve();}
module pack(){cube([78,65,9.5]);}
// 3.5 mm board plus assumed socket/header clearance, 8 mm total.
module sd(){translate([sd_x-12.7,3,8]) cube([25.4,22.8,8]);}
module key(){translate([24,16,27.7])cube([84,54,6.3]);}
module left_button(){translate([126,16,19])cube([20,14,16]);} // depth to verify
module bolts(){for(x=[13,112],y=[34,62])translate([x,y,0])children();}
module base(){
 difference(){
  union(){
   tray();
   translate([54,0,9]) cube([24,3,7]);
   // The rails grow out of the floor outside the battery reserve.
   for(x=[13,112])translate([x-4.5,29,2.8])cube([9,39,20.9]);
  }
  translate([sd_x-11,-1,10]) cube([22,5,5]);
  bolts()translate([0,0,13])cylinder(d=2.05,h=12);
 }
}
module bridge(){
 // 4 mm solid deck. M2.5 flat heads flush, verify hole sizes in coupon.
 difference(){
  union(){
   translate([8.5,16,23.7])cube([108,54,4]);
   translate([26,13.5,23.7])cube([82,59,4]);
   // Four shallow lateral locators leave the edges free for cable routing.
   for(x=[21.5,108.5],y=[19,63])translate([x,y,27.5])cube([2,5,2]);
   for(x=[29,98],y=[13.5,70.5])translate([x,y,27.5])cube([6,2,2]);
  }
  bolts(){
    translate([0,0,23])cylinder(d=2.9,h=6);
    translate([0,0,26.5])cylinder(d1=2.9,d2=5.7,h=1.4);
  }
 }
}
module top(){translate([0,0,24])lid();}
module other(){
 top();key();bridge();left_button();
 for(x=[60,130],y=[91,111])translate([x,y,19])cylinder(d=9,h=15);
}
if(mode=="view"){
 color("#194c40")base();
 color("#e4a352",0.36)bay();
 color("#85888a")translate([23,15,6])pack();
 color("#b84127")sd();
 color("#dfcfad")bridge(); %key(); %left_button(); %top();
 color("#e6c995") translate([95,79,34])pocket();
}
if(mode=="reserve") reserve();
if(mode=="pack") pack();
if(mode=="trial_tray") base();
if(mode=="bridge") translate([-8.5,-13.5,-23.7])bridge();
if(mode=="lid_only")lid();
if(mode=="sd_overlap") intersection(){bay();sd();}
if(mode=="interference")intersection(){bay();union(){base();other();sd();}}
// In checks only, inset intended contact faces by 0.001 mm.
module key_test(){translate([0,0,0.001])key();}
if(mode=="key_gap") intersection(){bridge();union(){top();key_test();translate([0,0,-0.001])base();}}
if(mode=="button_check") intersection(){sd();union(){left_button();bridge();translate([0,-0.001,0])base();}}
if(mode=="seat_check") intersection(){key_test();union(){bridge();top();}}
