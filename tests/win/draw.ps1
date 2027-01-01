# Draws test photos, so that tests and pictures never need anybody's own: draw.ps1 FOLDER
param($dir)
Add-Type -AssemblyName System.Drawing
$w=2400; $h=1600
function C($r,$g,$b,$a=255){ [Drawing.Color]::FromArgb($a,$r,$g,$b) }
function Brush($c){ New-Object Drawing.SolidBrush $c }

function Lake($out,$sun) {
  $b=New-Object Drawing.Bitmap $w,$h; $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'
  $sky=New-Object Drawing.Rectangle 0,0,$w,1100
  $g.FillRectangle((New-Object Drawing.Drawing2D.LinearGradientBrush $sky,(C 62 104 160),(C 250 196 140),90),$sky)
  for($i=30;$i -gt 0;$i--){ $r=60+$i*16; $g.FillEllipse((Brush (C 255 226 170 9)),$sun-$r,760-$r,2*$r,2*$r) }
  $g.FillEllipse((Brush (C 255 240 210)),$sun-70,690,140,140)
  $k=0
  foreach($l in @(820,150,118,126,158),@(930,120,84,98,130),@(1050,95,56,78,92),@(1200,70,38,60,58)) {
    $k++; $pts=New-Object 'System.Collections.Generic.List[Drawing.Point]'
    for($x=0;$x -le $w;$x+=8) {
      $y=$l[0]-$l[1]*([Math]::Sin($x/(330-$k*35)+$k*1.7)+0.45*[Math]::Sin($x/(97+$k*11)+$k)+0.16*[Math]::Sin($x/23.0+$k*2))
      $pts.Add((New-Object Drawing.Point $x,([int]$y))) }
    $pts.Add((New-Object Drawing.Point $w,$h)); $pts.Add((New-Object Drawing.Point 0,$h))
    $g.FillPolygon((Brush (C $l[2] $l[3] $l[4])),$pts.ToArray()) }
  $water=New-Object Drawing.Rectangle 0,1330,$w,270
  $g.FillRectangle((New-Object Drawing.Drawing2D.LinearGradientBrush $water,(C 214 160 128),(C 54 78 108),90),$water)
  $rand=New-Object Random 5
  for($i=0;$i -lt 260;$i++){ $y=1335+$rand.Next(260); $x=$rand.Next($w); $g.FillRectangle((Brush (C 255 226 190 (20+$rand.Next(40)))),$x,$y,40+$rand.Next(200),3) }
  $g.Dispose(); $b.Save($out,[Drawing.Imaging.ImageFormat]::Jpeg); $b.Dispose()
}

# a tilted facade with converging lines
function House($out,$wall) {
  $b=New-Object Drawing.Bitmap $w,$h; $g=[Drawing.Graphics]::FromImage($b); $g.SmoothingMode='AntiAlias'
  $g.Clear((C 150 185 220)); $g.FillRectangle((Brush (C 96 120 84)),0,1380,$w,220)
  $a=4*[Math]::PI/180
  function P([double]$u,[double]$v) {
    $k=1/(1-0.28*($v-0.5)); $x=($u-0.5)*1700*$k; $y=($v-0.5)*1300*$k
    New-Object Drawing.PointF ([single]($x*[Math]::Cos($a)-$y*[Math]::Sin($a)+1200)),([single]($x*[Math]::Sin($a)+$y*[Math]::Cos($a)+800)) }
  function Q($u0,$v0,$u1,$v1,$c){ $g.FillPolygon((Brush $c),[Drawing.PointF[]]@((P $u0 $v0),(P $u1 $v0),(P $u1 $v1),(P $u0 $v1))) }
  Q 0 0 1 1 $wall
  for($r=0;$r -lt 6;$r++){ for($c=0;$c -lt 8;$c++){ $u=0.05+$c*0.1175; $v=0.05+$r*0.155
    Q ($u-0.008) ($v-0.01) ($u+0.078) ($v+0.11) (C 236 230 220)
    Q $u $v ($u+0.07) ($v+0.10) (C 58 72 92)
    Q ($u+0.033) $v ($u+0.037) ($v+0.10) (C 236 230 220) } }
  $g.Dispose(); $b.Save($out,[Drawing.Imaging.ImageFormat]::Jpeg); $b.Dispose()
}

House "$dir\house-1.jpg" (C 196 178 156); House "$dir\house-2.jpg" (C 190 150 128); House "$dir\house-3.jpg" (C 170 176 168)
Lake "$dir\lake-1.jpg" 1650; Lake "$dir\lake-2.jpg" 1100; Lake "$dir\lake-3.jpg" 620
