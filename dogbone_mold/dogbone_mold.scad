// 인장시편(dog-bone) 몰드 — 단위 mm
// 시편: 전장 60, 그립 10x15, 전이부 5, 게이지 30x5, 두께 2
// 가정: 전이부 = 게이지에 접하는 사분원, R=(그립폭-게이지폭)/2. 게이지 길이 30은 고정, 전장은 R에 따라 변함

depth   = 2;    // 시편 두께 = 캐비티 깊이
W       = 5;    // 게이지 폭
base    = 3;    // 바닥 두께. 0 = 바닥 없는 관통 프레임(유리판 위에 올려 사용)
margin  = 10;   // 캐비티 둘레 벽 폭
n       = 1;    // 캐비티 개수
gap     = 8;    // 캐비티 사이 간격
corner  = 1;    // 그립 바깥 모서리 R (도면의 둥근 모서리)
$fn = 96;

Wg = 15; Lg = 10; Lgauge = 30;
R = (Wg - W)/2;          // 전이부 반경 = 전이부 길이
L = 2*Lg + 2*R + Lgauge; // W=5 → 60

module dogbone2d() {
  difference() {
    union() {
      // 그립 2개 (바깥 모서리 R=corner)
      for (x = [-L/2 + Lg/2, L/2 - Lg/2])
        translate([x, 0]) offset(r = corner) square([Lg - 2*corner, Wg - 2*corner], center = true);
      // 그립 안쪽 모서리는 각지게 (전이부와 이어지도록)
      for (s = [-1, 1]) translate([s*(L/2 - Lg), 0])
        square([2*corner, Wg], center = true);
      // 게이지 + 전이부 영역
      square([L - 2*Lg, Wg], center = true);
    }
    // 전이부 R5 필렛으로 깎기 (4곳)
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*(L/2 - Lg - R), sy*(W/2 + R)]) circle(r = R);
    // 게이지 바깥 영역 깎기
    for (sy = [-1, 1])
      translate([0, sy*(W/2 + Wg/2)]) square([L - 2*Lg - 2*R, Wg], center = true);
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
