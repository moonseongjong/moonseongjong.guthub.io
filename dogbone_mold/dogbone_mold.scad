// 인장시편(dog-bone) 몰드 — 단위 mm
// 시편: 전장 60, 그립 10x15, 전이부 5, 게이지 30xW, 두께 depth
// 전이부 = 직선 경사. 길이 Lt=5 고정 → 경사각 = atan(((그립폭-게이지폭)/2) / Lt)
//   W=5 → 45°, W=2 → 약 52.4°. 전장 60 / 게이지 30 / 그립 10 유지

depth   = 2;    // 시편 두께 = 캐비티 깊이
W       = 5;    // 게이지 폭
base    = 3;    // 바닥 두께. 0 = 바닥 없는 관통 프레임(유리판 위에 올려 사용)
margin  = 10;   // 캐비티 둘레 벽 폭
n       = 1;    // 캐비티 개수
gap     = 8;    // 캐비티 사이 간격
corner  = 1;    // 그립 바깥 모서리 R (도면의 둥근 모서리)
fillet  = 0;    // 경사-게이지 만나는 안쪽 모서리 R. >0이면 응력집중 감소, 대신 균일폭 구간이 약간 짧아짐
$fn = 96;

Wg = 15; Lg = 10; Lt = 5; Lgauge = 30;
L = 2*Lg + 2*Lt + Lgauge; // 60
echo(taper_angle_deg = atan(((Wg - W)/2) / Lt));

module dogbone2d() {
  offset(r = -fillet) offset(delta = fillet) union() {
    // 그립 2개 (바깥 모서리 R=corner, 안쪽 면은 각지게)
    for (s = [-1, 1]) {
      translate([s*(L/2 - Lg/2), 0]) offset(r = corner) square([Lg - 2*corner, Wg - 2*corner], center = true);
      translate([s*(L/2 - Lg + corner), 0]) square([2*corner, Wg], center = true);
      // 직선 경사 전이부
      hull() {
        translate([s*(L/2 - Lg), 0]) square([0.01, Wg], center = true);
        translate([s*Lgauge/2, 0]) square([0.01, W], center = true);
      }
    }
    square([Lgauge, W], center = true);
  }
}

Ltot = L + 2*margin;
Wtot = n*Wg + (n-1)*gap + 2*margin;

difference() {
  translate([-Ltot/2, -Wtot/2, 0]) cube([Ltot, Wtot, base + depth]);
  for (i = [0:n-1])
    translate([0, -Wtot/2 + margin + Wg/2 + i*(Wg + gap), base])
      linear_extrude(depth + 1) dogbone2d();
}
