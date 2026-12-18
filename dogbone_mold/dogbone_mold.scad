// 인장시편(dog-bone) 몰드 — 단위 mm
// 시편: 전장 60, 그립 10x15, 전이부 5, 게이지 30xW, 두께 depth
// 전이부(길이 Lt=5): arc=true면 게이지에 접하는 원호, 안 들어가면(감소량 > Lt) 1/4 타원. arc=false면 직선 경사
//   평면(폭 15→W)과 단면(두께 grip_t→depth) 모두 같은 규칙. 전장 60 / 게이지 30 / 그립 10 유지

depth   = 2;    // 시편 두께 = 캐비티 깊이
W       = 5;    // 게이지 폭
grip_t  = 0;    // 그립 두께 (0 = depth와 같음). depth보다 크면 그립만 아래로 더 깊게 (윗면은 평평 = 붓는 면)
base    = 6;    // 바닥 두께. 0 = 바닥 없는 관통 프레임(유리판 위에 올려 사용)
margin  = 15;   // 캐비티 둘레 벽 폭
n       = 1;    // 캐비티 개수
gap     = 8;    // 캐비티 사이 간격
corner  = 1;    // 그립 바깥 모서리 R (도면의 둥근 모서리)
arc     = true; // 전이부 곡선(원호). false = 직선 경사
fillet  = 0;    // 경사-게이지 만나는 안쪽 모서리 R. >0이면 응력집중 감소, 대신 균일폭 구간이 약간 짧아짐
$fn = 96;

Wg = 15; Lg = 10; Lt = 5; Lgauge = 30;
L = 2*Lg + 2*Lt + Lgauge; // 60

// 전이부 시작점에서 u만큼 갔을 때 줄어든 양 (끝에서 h). 원호는 시작점에서 접선
function off(u, h) = h <= 0 ? 0
  : (arc && h <= Lt) ? let(R = (Lt*Lt + h*h)/(2*h)) R - sqrt(max(R*R - u*u, 0))
  : arc ? h*(1 - sqrt(max(1 - (u/Lt)*(u/Lt), 0)))  // 원호가 안 들어가면 1/4 타원 (게이지에 접함)
  : h*u/Lt;
assert(abs(off(Lt, 5) - 5) < 1e-9 && off(0, 5) == 0 && abs(off(Lt, 6.5) - 6.5) < 1e-9);
function hw(x) = W/2 + off(min(max(abs(x) - Lgauge/2, 0), Lt), (Wg - W)/2);  // 반폭
xs = [for (i = [0:400]) -(Lgauge/2 + Lt) + i*(Lgauge + 2*Lt)/400];

module dogbone2d() {
  offset(r = -fillet) offset(delta = fillet) union() {
    // 그립 2개 (바깥 모서리 R=corner, 안쪽 면은 각지게)
    for (s = [-1, 1]) {
      translate([s*(L/2 - Lg/2), 0]) offset(r = corner) square([Lg - 2*corner, Wg - 2*corner], center = true);
      translate([s*(L/2 - Lg + corner), 0]) square([2*corner, Wg], center = true);
    }
    polygon(concat([for (x = xs) [x, hw(x)]], [for (i = [len(xs)-1:-1:0]) [xs[i], -hw(xs[i])]]));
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

module cavities() {
  for (i = [0:n-1])
    translate([0, -Wtot/2 + margin + Wg/2 + i*(Wg + gap)]) dogbone2d();
}

gt = max(grip_t, depth);
E  = gt - depth;  // 그립 추가 두께 (게이지 바닥 아래로)
// 게이지 바닥(z=0) 아래 추가 깊이: 게이지 0, 전이부 원호/경사, 그립 E
function ez(x) = off(min(max(abs(x) - Lgauge/2, 0), Lt), E);
module extra3d() if (E > 0) intersection() {
  translate([0, 0, -E]) linear_extrude(E + 0.01) cavities();
  rotate([90, 0, 0]) linear_extrude(Wtot + 2, center = true)
    polygon(concat([[-Ltot/2, 0.01]], [for (i = [0:400]) let(x = -L/2 - 1 + i*(L + 2)/400) [x, -ez(x)]], [[Ltot/2, 0.01]]));
}

assert(gt - depth < base, "그립 홈이 바닥판을 뚫음: grip_t < depth + base");

if (part == "one") difference() {
  translate([-Ltot/2, -Wtot/2, 0]) cube([Ltot, Wtot, base + depth]);
  translate([0, 0, base]) linear_extrude(depth + 1) cavities();
  translate([0, 0, base]) extra3d();
}

if (part == "base") {
  difference() {
    translate([-Ltot/2, -Wtot/2, 0]) cube([Ltot, Wtot, base]);
    translate([0, 0, base]) extra3d(); // 그립·전이부 추가 두께용 홈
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
