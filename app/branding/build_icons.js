// 앱 아이콘, 스플래시, 알림 아이콘, 로고를 그린다. 먼지는 크기가 다른 큰 몽글몽글 덩어리 몇 개로 된 구름 몸에 타원 눈 두 개뿐이다.
// 실행: node branding/build_icons.js   (app 폴더에서. Edge 또는 Chrome이 있어야 한다)
// 1단계: SVG 원본을 branding/svg/에 쓴다. 2단계: 헤드리스 브라우저의 canvas로 크기별 PNG를 뽑아 android/res와 branding/png에 쓴다.
const fs = require('fs');
const path = require('path');
const os = require('os');
const { spawn, spawnSync } = require('child_process');

const APP = path.resolve(__dirname, '..');
const RES = path.join(APP, 'android', 'app', 'src', 'main', 'res');
const OUT_SVG = path.join(__dirname, 'svg');
const OUT_PNG = path.join(__dirname, 'png');
const FONT = path.join(APP, 'assets', 'fonts', 'Pretendard-Bold.otf');

const BRAND = '#5B4BEB'; // AppColors.primary
const INK = '#1F1F24';
const COLOR = { coral: '#FFA285', sky: '#9CC8FF', mint: '#8FE3C6' };

// 구름 몸: 가운데 원 하나에 크기가 제각각인 덩어리를 둘러 붙인다. [dx, dy, r]은 반지름 1 기준.
// 덩어리 크기와 간격을 일부러 고르지 않게 둬서 털이 일정한 레이스처럼 보이지 않게 한다.
const LOBES = [
  [0, 0.03, 0.8],
  [-0.48, -0.46, 0.46],
  [0.06, -0.64, 0.5],
  [0.52, -0.44, 0.34],
  [0.74, 0.02, 0.42],
  [0.5, 0.56, 0.48],
  [-0.1, 0.7, 0.38],
  [-0.6, 0.44, 0.42],
  [-0.78, -0.04, 0.32],
];
const r2 = (n) => Math.round(n * 100) / 100;
// rot: 덩어리 배치를 돌려 먼지마다 모양이 조금씩 다르게 한다.
function cloud(cx, cy, R, fill, { rot = 0, grow = 0 } = {}) {
  const a = (rot * Math.PI) / 180;
  return LOBES.map(([dx, dy, r]) => {
    const x = dx * Math.cos(a) - dy * Math.sin(a);
    const y = dx * Math.sin(a) + dy * Math.cos(a);
    return `<circle cx="${r2(cx + x * R)}" cy="${r2(cy + y * R)}" r="${r2(r * R + grow)}" fill="${fill}"/>`;
  }).join('');
}
// 눈: 살짝 기운 세로 타원 둘. (ex, ey)는 몸 중심에서 두 눈 가운데까지(반지름 1 기준), tilt는 기울기(도).
function eyes(cx, cy, R, fill, { ex = 0, ey = -0.12, gap = 0.36, tilt = 15, size = 1 } = {}) {
  const rx = 0.085 * R * size, ry = 0.125 * R * size;
  const mx = cx + ex * R, my = cy + ey * R;
  const t = (tilt * Math.PI) / 180;
  const ox = (gap / 2) * R * Math.cos(t), oy = (gap / 2) * R * Math.sin(t);
  return [[mx - ox, my - oy], [mx + ox, my + oy]].map(([x, y]) =>
    `<ellipse cx="${r2(x)}" cy="${r2(y)}" rx="${r2(rx)}" ry="${r2(ry)}" transform="rotate(${tilt} ${r2(x)} ${r2(y)})" fill="${fill}"/>`).join('');
}
// 먼지 하나. gapColor를 주면 몸 둘레에 그 색 테두리를 먼저 깔아 뒤 먼지와 떨어져 보이게 한다.
// mask=true면 흰 몸에 검은 눈(단색 아이콘의 알파 마스크용).
function dust(cx, cy, R, color, opt = {}) {
  const { rot = 0, gapColor = null, mask = false } = opt;
  const body = mask ? '#fff' : color;
  const eye = mask ? '#000' : INK;
  const gap = gapColor ? cloud(cx, cy, R, mask ? '#000' : gapColor, { rot, grow: R * 0.07 }) : '';
  return gap + cloud(cx, cy, R, body, { rot }) + eyes(cx, cy, R, eye, opt.eyes);
}

// 셋이 오손도손: 민트가 뒤 가운데, 코랄과 하늘이 앞 양옆. 묶음 중심 약 (51, 44), 폭 약 92.
const TRIO_CENTER = [51, 44];
const TRIO_WIDTH = 92;
function trio(gapColor, mask = false) {
  return [
    dust(52, 30, 24, COLOR.mint, { rot: 8, mask, eyes: { ex: 0.02, ey: -0.05, tilt: 8, size: 1.25 } }),
    dust(28, 60, 21, COLOR.coral, { rot: -24, gapColor, mask, eyes: { ex: 0.1, ey: -0.08, tilt: -14, size: 1.25 } }),
    dust(74, 61, 21, COLOR.sky, { rot: 40, gapColor, mask, eyes: { ex: -0.05, ey: -0.02, tilt: 16, size: 1.25 } }),
  ].join('');
}
function place(content, cx, cy, width) {
  const s = width / TRIO_WIDTH;
  return `<g transform="translate(${cx} ${cy}) scale(${s}) translate(${-TRIO_CENTER[0]} ${-TRIO_CENTER[1]})">${content}</g>`;
}
// 앱 아이콘: 큰 민트 먼지 하나가 오른쪽 아래에서 빼꼼 들여다본다. 108 캔버스 기준.
function peek(mask = false) {
  return dust(80, 84, 42, COLOR.mint, { rot: 18, mask, eyes: { ex: -0.46, ey: -0.46, gap: 0.36, tilt: 24, size: 1.0 } });
}
const svg = (box, content) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${box} ${box}" width="${box * 4}" height="${box * 4}">${content}</svg>`;
// 단색(테마 아이콘, 알림 아이콘): 마스크로 눈을 뚫은 흰 실루엣.
function mono(box, content) {
  return svg(box, `<defs><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="${box}" height="${box}">${content}</mask></defs>` +
    `<rect width="${box}" height="${box}" fill="#fff" mask="url(#m)"/>`);
}
const zoom = (content, s, cx = 54, cy = 54) => `<g transform="translate(${cx} ${cy}) scale(${s}) translate(${-cx} ${-cy})">${content}</g>`;

const files = {
  // 적응형 아이콘 108dp: 가운데 72dp만 보이고, 지름 66dp 원 안은 어떤 모양 마스크에서도 보인다.
  foreground: svg(108, peek()),
  monochrome: mono(108, peek(true)),
  // 배경까지 구운 아이콘(둥근 사각형)과 스토어용 아이콘: 전체가 다 보이므로 1.5배로 키워 적응형과 같은 구도로 맞춘다.
  legacy: svg(108, `<clipPath id="c"><rect x="4" y="4" width="100" height="100" rx="24"/></clipPath><g clip-path="url(#c)"><rect width="108" height="108" fill="${BRAND}"/>${zoom(peek(), 1.4)}</g>`),
  store: svg(108, `<rect width="108" height="108" fill="${BRAND}"/>${zoom(peek(), 1.45)}`),
  // Android 12+ 스플래시 아이콘: 288dp 캔버스, 가운데 지름 192dp 원 안에 보인다.
  splash: svg(288, place(trio(BRAND), 144, 146, 176)),
  // 알림 아이콘 24dp: 먼지 하나 실루엣.
  notification: mono(24, dust(12, 12.6, 9.4, '#fff', { mask: true, eyes: { ey: -0.1, gap: 0.4, tilt: 0, size: 1.2 } })),
  // 로고 마크(배경 없음). mark는 보라 바탕용, mark_light는 흰 바탕용(틈 색만 다르다).
  mark: svg(100, place(trio(BRAND), 50, 50, 96)),
  mark_light: svg(100, place(trio('#FFFFFF'), 50, 50, 96)),
};
fs.mkdirSync(OUT_SVG, { recursive: true });
for (const [k, v] of Object.entries(files)) fs.writeFileSync(path.join(OUT_SVG, k + '.svg'), v);

// 크기별 PNG 목록. [svg 이름, 크기(px), 출력 경로, 옵션]
const D = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
const jobs = [];
for (const [d, m] of Object.entries(D)) {
  jobs.push(['foreground', 108 * m, `res:mipmap-${d}/ic_launcher_foreground.png`]);
  jobs.push(['monochrome', 108 * m, `res:mipmap-${d}/ic_launcher_monochrome.png`]);
  jobs.push(['legacy', 48 * m, `res:mipmap-${d}/ic_launcher.png`]);
  jobs.push(['splash', 288 * m, `res:drawable-${d}/splash_icon.png`]);
  jobs.push(['notification', 24 * m, `res:drawable-${d}/ic_notification.png`]);
  jobs.push(['logo_splash', 200 * m, `res:drawable-${d}/splash_logo.png`]);
}
jobs.push(['store', 512, 'png:icon_512.png']);
jobs.push(['store', 1024, 'png:icon_1024.png']);
jobs.push(['legacy', 1024, 'png:icon_rounded_1024.png']);
jobs.push(['logo_splash', 800, 'png:logo_white_800.png']);
jobs.push(['logo_brand', 800, 'png:logo_brand_800.png']);
jobs.push(['mark_light', 1024, 'png:mark_1024.png']); // 글자 없는 로고 마크(투명 바탕)

// 로고(마크 + 글자)는 글꼴이 필요해서 canvas에서 직접 그린다.
const toData = (s) => 'data:image/svg+xml;base64,' + Buffer.from(s).toString('base64');
const script = `(async () => {
const svgs = ${JSON.stringify(Object.fromEntries(Object.entries(files).map(([k, v]) => [k, toData(v)])))};
const jobs = ${JSON.stringify(jobs)};
const load = (src) => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => no(new Error('이미지 로드 실패')); i.src = src; });
const font = new FontFace('Brand', 'url(data:font/otf;base64,${fs.readFileSync(FONT).toString('base64')})');
await font.load(); document.fonts.add(font);
const img = {}; for (const k in svgs) img[k] = await load(svgs[k]);
const out = {};
for (const [name, px, dest] of jobs) {
  const c = document.createElement('canvas'); c.width = c.height = Math.round(px);
  const g = c.getContext('2d'); g.imageSmoothingQuality = 'high';
  if (name.startsWith('logo_')) {
    // 마크 위, 글자 아래. 정사각형 안에 세로로 놓는다.
    const p = c.width;
    g.drawImage(name === 'logo_splash' ? img.mark : img.mark_light, p * 0.14, p * 0.0, p * 0.72, p * 0.72);
    g.fillStyle = name === 'logo_splash' ? '#FFFFFF' : '${BRAND}';
    g.font = (p * 0.15) + 'px Brand'; g.textAlign = 'center'; g.textBaseline = 'alphabetic';
    g.fillText('오손도손', p / 2, p * 0.9);
  } else {
    g.drawImage(img[name], 0, 0, c.width, c.height);
  }
  out[dest] = c.toDataURL('image/png');
}
return JSON.stringify(out);
})()`;

// 헤드리스 브라우저를 DevTools 프로토콜로 몰아 위 스크립트를 돌린다(Windows에서는 --dump-dom이 표준출력에 안 나온다).
async function render() {
  const browsers = [
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Google/Chrome/Application/chrome.exe',
  ];
  const browser = browsers.find((b) => fs.existsSync(b));
  if (!browser) throw new Error('Edge나 Chrome을 찾지 못했다');
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'icons-'));
  const port = 9300 + Math.floor(Math.random() * 500);
  const proc = spawn(browser, ['--headless', '--disable-gpu', '--no-first-run',
    `--user-data-dir=${path.join(tmp, 'prof')}`, `--remote-debugging-port=${port}`, 'about:blank'], { stdio: 'ignore' });
  try {
    let target;
    for (let i = 0; i < 50 && !target; i++) {
      await new Promise((r) => setTimeout(r, 200));
      try { target = (await (await fetch(`http://127.0.0.1:${port}/json/list`)).json()).find((t) => t.type === 'page'); } catch {}
    }
    if (!target) throw new Error('브라우저에 붙지 못했다');
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((ok, no) => { ws.onopen = ok; ws.onerror = no; });
    const res = await new Promise((ok) => {
      ws.onmessage = (e) => { const msg = JSON.parse(e.data); if (msg.id === 1) ok(msg); };
      ws.send(JSON.stringify({ id: 1, method: 'Runtime.evaluate', params: { expression: script, awaitPromise: true, returnByValue: true } }));
    });
    ws.close();
    if (res.result.exceptionDetails) throw new Error('렌더 실패: ' + JSON.stringify(res.result.exceptionDetails).slice(0, 500));
    return JSON.parse(res.result.result.value);
  } finally {
    // 브라우저는 자식 프로세스를 여럿 띄운다. 부모만 죽이면 남으므로 Windows에서는 트리째 끈다.
    if (process.platform === 'win32') {
      spawnSync('taskkill', ['/PID', String(proc.pid), '/T', '/F'], { stdio: 'ignore' });
      // 트리에서 떨어져 나간 자식도 있어서, 이번에 쓴 임시 프로필 폴더 이름으로 한 번 더 찾아 끈다.
      const tag = path.basename(tmp);
      spawnSync('powershell', ['-NoProfile', '-Command',
        `Get-CimInstance Win32_Process -Filter "Name like '%.exe'" | Where-Object { $_.CommandLine -like '*${tag}*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }`],
        { stdio: 'ignore' });
    }
    else proc.kill();
    await new Promise((r) => setTimeout(r, 500));
    try { fs.rmSync(tmp, { recursive: true, force: true, maxRetries: 5 }); } catch { /* 브라우저가 늦게 놓으면 임시 폴더는 남는다 */ }
  }
}

render().then((out) => {
  for (const [dest, url] of Object.entries(out)) {
    const [kind, rel] = dest.split(':');
    const file = path.join(kind === 'res' ? RES : OUT_PNG, rel);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, Buffer.from(url.split(',')[1], 'base64'));
  }
  console.log(`PNG ${Object.keys(out).length}개를 썼다`);
}).catch((e) => { console.error(e); process.exit(1); });
