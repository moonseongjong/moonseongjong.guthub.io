// 인장시편(dog-bone) 몰드 — 단위 mm
// 시편: 전장 60, 그립 10x15, 전이부 5, 게이지 30xW, 두께 depth
// 전이부 = 직선 경사. 길이 Lt=5 고정 → 경사각 = atan(((그립폭-게이지폭)/2) / Lt)
//   W=5 → 45°, W=2 → 약 52.4°. 전장 60 / 게이지 30 / 그립 10 유지

depth   = 2;    // 시편 두께 = 캐비티 깊이
W       = 5;    // 게이지 폭
grip_t  = 0;    // 그립 두께 (0 = depth와 같음). depth보다 크면 그립만 아래로 더 깊게 (윗면은 평평 = 붓는 면)
base    = 6;    // 바닥 두께. 0 = 바닥 없는 관통 프레임(유리판 위에 올려 사용)
margin  = 15;   // 캐비티 둘레 벽 폭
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

// part: "one" = 일체형 / "base" = 분리형 바닥판 / "frame" = 분리형 틀 2조각 (중심선에서 반으로 나뉨)
// 분리형 탈형: 틀 반쪽들을 옆으로 벌려 떼어내면 시편은 바닥판 위에 그대로 남음 (시편을 잡아당기지 않음)
part  = "one";
peg_d = 4;      // 위치 핀 지름
clr   = 0.2;    // 핀 구멍 여유 (프린터에 따라 0.15~0.3 조정)
pegs  = [for (sx = [-1, 1], sy = [-1, 1]) [sx*(L/2 + margin/2), sy*(Wg/2 + margin/2)]];

module grips2d() intersection() { dogbone2d(); for (s = [-1, 1]) translate([s*(L/2 - Lg/2), 0]) square([Lg, Wg], center = true); }

module cavities(g = false) {
  for (i = [0:n-1])
    translate([0, -Wtot/2 + margin + Wg/2 + i*(Wg + gap)]) if (g) grips2d(); else dogbone2d();
}

gt = max(grip_t, depth);
assert(gt - depth < base, "그립 홈이 바닥판을 뚫음: grip_t < depth + base");

if (part == "one") difference() {
  translate([-Ltot/2, -Wtot/2, 0]) cube([Ltot, Wtot, base + depth]);
  translate([0, 0, base]) linear_extrude(depth + 1) cavities();
  translate([0, 0, base + depth - gt]) linear_extrude(gt) cavities(true);
}

if (part == "base") {
  difference() {
    translate([-Ltot/2, -Wtot/2, 0]) cube([Ltot, Wtot, base]);
    translate([0, 0, base - (gt - depth)]) linear_extrude(gt) cavities(true); // 그립 추가 두께용 홈
  }
  for (p = pegs) translate([p[0], p[1], base]) cylinder(d = peg_d, h = depth);
}

if (part == "frame") {
  assert(n == 1, "분리형은 캐비티 1개만 지원");
  // 출력용으로 두 조각을 y방향 5mm 띄워 배치. 조립 시 중심선에서 맞닿음
  for (sy = [-1, 1]) translate([0, sy*2.5, 0]) linear_extrude(depth) difference() {
    intersection() {
      translate([-Ltot/2, -Wtot/2]) square([Ltot, Wtot]);
      translate([-Ltot/2, sy > 0 ? 0 : -Wtot/2]) square([Ltot, Wtot/2]);
    }
    cavities();
    for (p = pegs) translate(p) circle(d = peg_d + 2*clr);
  }
}
