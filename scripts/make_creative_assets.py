#!/usr/bin/env python3
"""App Store 크리에이티브 자산(제품 페이지 헤더 · 검색 결과) 생성: HTML → 헤드리스 Chrome.

사용법: python3 scripts/make_creative_assets.py [언어 ...]     (없으면 전부)

자리
  docs/screenshots/creative/<스토어 로케일>/header.png   3840x1646  제품 페이지 맨 위
  docs/screenshots/creative/<스토어 로케일>/search.png   3840x2560  검색 결과 (없으면 스크린샷이 대신 보인다)

⚠️ 안전 영역 밖은 기기에 따라 잘린다. 글은 **반드시** 안전 영역 안에 둔다(배경 · 기기 그림은 넘쳐도 된다).
   수치는 Apple 공식 PSD 템플릿에서 잰 값이다(https://developer.apple.com/app-store/asset-best-practices/).
   아이폰에서 헤더는 가운데만 남고, 검색 결과는 약 385pt 폭으로 줄어 보인다. 그래서 글이 크다.

⚠️ 가격 · 할인 · 주소(URL) · 수상 · 다른 플랫폼 이름은 넣지 않는다(Apple 가이드).
"""
import shutil, subprocess, sys, pathlib, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / "docs" / "screenshots" / "raw" / "creative"
OUT = ROOT / "docs" / "screenshots" / "creative"
ICON = ROOT / "ThinkFlow" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# 앱 언어 코드 → App Store Connect 로케일 (make_marketing_screenshots.py 와 같다)
STORE = {"ko": "ko", "en": "en-US", "en-GB": "en-GB", "zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant", "ja": "ja", "ru": "ru", "es": "es-ES", "de": "de-DE", "fr": "fr-FR", "it": "it", "pt-BR": "pt-BR", "th": "th", "vi": "vi", "cs": "cs", "da": "da", "el": "el", "fi": "fi", "id": "id", "nb": "nb", "nl": "nl-NL", "pl": "pl", "sv": "sv-SE", "tr": "tr"}   # 스토어 로케일

# (가로, 세로, 안전 영역 left, top, right, bottom)
SPEC = {
    "header": (3840, 1646, (1097, 493, 2743, 1154)),
    "search": (3840, 2560, (836, 765, 3004, 1795)),
}

# 눈썹글 · 헤드라인 · 보조 문장은 검색 결과에 쓴다. 기기 화면(홈: 여기서 이어서 · 끊어둔 문장)과 같은 이야기다.
# 눈썹글은 검색어(생각기록)다.
SEARCH = {
    "ko": ("생각 기록", "끊긴 생각을<br>그대로 이어요", "멈춘 자리의 질문부터<br>다시 시작해요"),
    "en": ("thought journal", "Pick up your<br>paused thoughts", "Start again from the<br>question you left"),
    "en-GB": ("thought journal", "Pick up your<br>paused thoughts", "Start again from the<br>question you left"),
    "zh-Hans": ("思考笔记", "把中断的想法<br>原样接上", "从停下的那个问题<br>重新开始"),
    "zh-Hant": ("思考筆記", "把中斷的想法<br>原樣接上", "從停下的那個問題<br>重新開始"),
    "ja": ("思考ノート", "止まった考えを<br>そのまま続ける", "止まった場所の問いから<br>もう一度はじめる"),
    "ru": ('блокнот мыслей', 'Думайте дальше<br>с того же места', 'Начните с вопроса,<br>где остановились'),
    "es": ("diario de ideas", "Retoma tus ideas<br>donde las dejaste", "Empieza de nuevo desde<br>la pregunta que dejaste"),
    "de": ('Denktagebuch', 'Weiterdenken,<br>wo du warst', 'Starte bei der Frage,<br>die du offen ließt'),
    "fr": ('carnet de pensées', 'Reprenez le fil<br>de vos idées', 'Repartez de la question<br>laissée en suspens'),
    "it": ('diario dei pensieri', 'Riprendi il filo<br>dei pensieri', 'Riparti dalla domanda<br>che avevi lasciato'),
    "pt-BR": ("diário de ideias", "Retome suas ideias<br>de onde parou", "Recomece da pergunta<br>que você deixou"),
    "th": ("สมุดความคิด", "ต่อความคิดที่หยุดไว้<br>ได้ทันที", "เริ่มใหม่จากคำถามที่<br>ทิ้งไว้"),
    "vi": ("sổ suy nghĩ", "Nối tiếp suy nghĩ<br>ngay chỗ đã dừng", "Bắt đầu lại từ câu hỏi<br>bạn đã để lại"),
    "cs": ('zápisník myšlenek', 'Navažte tam,<br>kde jste skončili', 'Začněte otázkou,<br>kterou jste nechali'),
    "da": ('tankebog', 'Tænk videre,<br>hvor du slap', 'Start ved spørgsmålet,<br>du efterlod'),
    "el": ('ημερολόγιο σκέψεων', 'Συνέχισε<br>εκεί που έμεινες', 'Ξεκίνα από<br>την ερώτηση που άφησες'),
    "fi": ("ajatuspäiväkirja", "Jatka ajatuksia<br>siitä, mihin jäit", "Aloita uudelleen kysymyksestä,<br>jonka jätit"),
    "id": ('jurnal pikiran', 'Lanjutkan pikiran<br>yang terhenti', 'Mulai dari pertanyaan<br>yang kamu tinggalkan'),
    "nb": ("tankebok", "Fortsett tankene<br>der du slapp", "Start igjen ved spørsmålet<br>du la igjen"),
    "nl": ('denkboek', 'Denk verder<br>waar je stopte', 'Begin bij de vraag<br>die je achterliet'),
    "pl": ("dziennik myśli", "Kontynuuj myśli<br>od tego miejsca", "Zacznij od pytania,<br>które zostawiłeś"),
    "sv": ("tankebok", "Fortsätt tankarna<br>där du slutade", "Börja om vid frågan<br>du lämnade"),
    "tr": ('düşünce defteri', 'Kaldığın yerden<br>düşünmeye devam', 'Bıraktığın sorudan<br>yeniden başla'),
}

# 헤더는 한 가지 약속: 어제 멈춘 생각을 오늘 그 자리에서 잇는다.
HEADER = {
    "ko": ("이어생각", "어제 멈춘 생각,<br>오늘 바로 이어서"),
    "en": ("ThinkFlow", "Yesterday’s thought,<br>picked up today"),
    "en-GB": ("ThinkFlow", "Yesterday’s thought,<br>picked up today"),
    "zh-Hans": ("ThinkFlow", "昨天停下的想法，<br>今天马上接着想"),
    "zh-Hant": ("ThinkFlow", "昨天停下的想法，<br>今天馬上接著想"),
    "ja": ("ThinkFlow", "昨日止めた考えを、<br>今日すぐ続きから"),
    "ru": ("ThinkFlow", "Вчерашняя мысль —<br>продолжение сегодня"),
    "es": ("ThinkFlow", "La idea de ayer,<br>hoy sin perder el hilo"),
    "de": ("ThinkFlow", "Der Gedanke von gestern,<br>heute fortgesetzt"),
    "fr": ("ThinkFlow", "L’idée d’hier,<br>reprise aujourd’hui"),
    "it": ("ThinkFlow", "Il pensiero di ieri,<br>ripreso oggi"),
    "pt-BR": ("ThinkFlow", "A ideia de ontem,<br>retomada hoje"),
    "th": ("ThinkFlow", "ความคิดเมื่อวาน<br>ต่อได้ตั้งแต่วันนี้"),
    "vi": ("ThinkFlow", "Suy nghĩ hôm qua,<br>nối tiếp hôm nay"),
    "cs": ("ThinkFlow", "Včerejší myšlenka,<br>dnes hned dál"),
    "da": ("ThinkFlow", "Gårsdagens tanke,<br>videre i dag"),
    "el": ("ThinkFlow", "Η χθεσινή σκέψη,<br>συνέχεια σήμερα"),
    "fi": ("ThinkFlow", "Eilinen ajatus,<br>jatkuu tänään"),
    "id": ("ThinkFlow", "Pikiran kemarin,<br>dilanjutkan hari ini"),
    "nb": ("ThinkFlow", "I går sin tanke,<br>videre i dag"),
    "nl": ("ThinkFlow", "De gedachte van gisteren,<br>vandaag verder"),
    "pl": ("ThinkFlow", "Wczorajsza myśl,<br>dziś dalej"),
    "sv": ("ThinkFlow", "Gårdagens tanke,<br>vidare i dag"),
    "tr": ("ThinkFlow", "Dünkü düşünce,<br>bugün devam"),
}

# ⚠️ 바탕 · 글자색은 앱 아이콘(짙은 남색 바탕에 빛나는 주황 실)과 AccentColor(어두운 바탕용 #FF8A45) 에서 왔다.
BASE_CSS = """
* { margin:0; padding:0; box-sizing:border-box; }
html,body { width:%(W)dpx; height:%(H)dpx; overflow:hidden; }
body { background:radial-gradient(ellipse at 50%% 40%%, #221a44 0%%, #15112c 55%%, #0d0b1e 100%%); position:relative;
  font-family:-apple-system, "SF Pro Display", "Apple SD Gothic Neo", sans-serif; }
.glow { position:absolute; border-radius:50%%; filter:blur(160px); pointer-events:none; }
.text { position:absolute; display:flex; flex-direction:column; justify-content:center; }
.eyebrow { font-weight:700; color:#FF8A45; letter-spacing:-0.01em; line-height:1.15; }
.headline { font-weight:800; color:#f4f2fb; letter-spacing:-0.03em; line-height:1.12; text-wrap:balance; }
.sub { font-weight:500; color:#a19cbf; letter-spacing:-0.01em; line-height:1.35; text-wrap:balance; }
/* 한국어는 낱말 중간에서 끊지 않는다. */
:lang(ko) .headline, :lang(ko) .sub, :lang(ko) .eyebrow { word-break:keep-all; }
.phone { position:absolute; background:#17151f; border:6px solid #3a3550; padding:40px; border-radius:190px;
  box-shadow: 0 60px 160px rgba(0,0,0,.6), 0 0 0 2px #24203a inset; }
.phone img { width:100%%; display:block; border-radius:152px; }
.thread { position:absolute; left:0; top:0; pointer-events:none; }
"""

# 글이 상자를 넘지 않을 때까지 줄인다. 잘리는 글은 없다 - 끝까지 안 맞으면 표시하고 멈춘다.
FIT_JS = """
<script>
// 문구에 적은 줄(<br>)보다 더 쪼개지면 "Rispondi / con un / tocco" 처럼 읽기가 끊긴다.
// 적은 줄 수를 지킬 때까지 줄인다.
function lines(el) {
  return Math.round(el.getBoundingClientRect().height / parseFloat(getComputedStyle(el).lineHeight));
}
function fit(box, el, max, min) {
  const want = el.querySelectorAll('br').length + 1;
  let size = max;
  el.style.fontSize = size + 'px';
  while (size > min && (box.scrollHeight > box.clientHeight + 1 || box.scrollWidth > box.clientWidth + 1 ||
         lines(el) > want)) {
    size -= 4; el.style.fontSize = size + 'px';
  }
  if (box.scrollHeight > box.clientHeight + 1 || box.scrollWidth > box.clientWidth + 1 || lines(el) > want)
    document.body.dataset.overflow = '1';
}
document.fonts.ready.then(() => {
  const box = document.querySelector('.text');
  const h = document.querySelector('.headline');
  fit(box, h, +h.dataset.max, +h.dataset.min);
  document.body.dataset.done = '1';
});
</script>
"""


def phone(img, left, top, width, rotate=0):
    return (f'<div class="phone" style="left:{left}px;top:{top}px;width:{width}px;'
            f'transform:rotate({rotate}deg)"><img src="{img}"></div>')


def thread_svg(W, H, d, dots):
    """아이콘의 빛나는 주황 실. 생각이 점에서 점으로 이어진다(장식이라 잘려도 된다)."""
    circles = "".join(f'<circle cx="{x}" cy="{y}" r="44" fill="#fff"/><circle cx="{x}" cy="{y}" r="24" fill="#E8590C"/>'
                      f'<circle cx="{x}" cy="{y}" r="9" fill="#fff"/>' for x, y in dots)
    return (f'<svg class="thread" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'<defs><filter id="g" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="28"/></filter></defs>'
            f'<path d="{d}" stroke="#FF7A1A" stroke-width="60" fill="none" opacity=".55" filter="url(#g)"/>'
            f'<path d="{d}" stroke="#FF8A2A" stroke-width="22" fill="none" stroke-linecap="round"/>'
            f'<g opacity=".95">{circles}</g></svg>')


# 크리에이티브 전용 캡처(raw/creative/<언어>/)가 없으면 스크린샷 원본(raw/<언어>/)을 쓴다.
# (2026-12-05: 옛 화면으로 찍힌 ko 전용 캡처를 지웠다 — 지금은 모든 언어가 스크린샷 원본을 쓴다)
FALLBACK = {"01-home.png": "01-home.png", "02-thread.png": "04-thread.png"}


def raw_shot(lang, name):
    p = RAW / lang / name
    if p.exists():
        return p
    p = RAW.parent / lang / FALLBACK[name]
    assert p.exists(), f"원본 없음: {p}"
    return p


def search_html(lang):
    W, H, (l, t, r, b) = SPEC["search"]
    eyebrow, headline, sub = SEARCH[lang]
    sw, sh = r - l, b - t
    col = int(sw * 0.56)
    # 기기는 안전 영역 오른쪽 몫에 서서, 위아래로 넘쳐 화면 밖까지 이어진다(기기 그림은 잘려도 된다).
    ph_w = 1040
    ph_left = l + col + int(sw * 0.04)
    img = raw_shot(lang, "01-home.png").as_uri()
    line = thread_svg(W, H, "M -100 2350 C 500 2250, 700 1950, 1100 2050 S 1700 2500, 2500 2250",
                      [(1100, 2050)])
    return f"""
<div class="glow" style="left:{ph_left - 300}px;top:500px;width:1700px;height:1700px;background:rgba(255,140,40,.16)"></div>
<div class="glow" style="left:{l - 700}px;top:{t - 500}px;width:1400px;height:1000px;background:rgba(120,90,255,.10)"></div>
{line}
{phone(img, ph_left, t - 360, ph_w, 0)}
<div class="text" style="left:{l}px;top:{t}px;width:{col}px;height:{sh}px">
  <div class="eyebrow" style="font-size:96px">{eyebrow}</div>
  <div class="headline" data-max="250" data-min="140" style="margin-top:36px">{headline}</div>
  <div class="sub" style="font-size:84px;margin-top:52px">{sub}</div>
</div>"""


def header_html(lang):
    W, H, (l, t, r, b) = SPEC["header"]
    eyebrow, headline = HEADER[lang]
    sw, sh = r - l, b - t
    left_img = raw_shot(lang, "02-thread.png").as_uri()
    right_img = raw_shot(lang, "01-home.png").as_uri()
    # 실은 안전 영역 위아래 바깥으로 지나가며 두 기기를 잇는다.
    line = thread_svg(W, H, "M -100 1450 C 600 1500, 900 1350, 1200 1420 S 1900 1580, 2300 1440 S 3200 1300, 3950 1380",
                      [(1200, 1420), (2650, 1395)])
    return f"""
<div class="glow" style="left:{l - 200}px;top:{t - 400}px;width:{sw + 400}px;height:{sh + 800}px;background:rgba(255,140,40,.12)"></div>
{line}
{phone(left_img, 300, 360, 640, -9)}
{phone(right_img, 2900, 360, 640, 9)}
<div class="text" style="left:{l}px;top:{t}px;width:{sw}px;height:{sh}px;align-items:center;text-align:center">
  <div class="eyebrow" style="font-size:76px">{eyebrow}</div>
  <div class="headline" data-max="210" data-min="110" style="margin-top:22px">{headline}</div>
</div>"""


def html_lang(lang):
    return {"zh-Hans": "zh-Hans", "zh-Hant": "zh-Hant"}.get(lang, lang)


def render(lang, kind):
    W, H, _ = SPEC[kind]
    body = search_html(lang) if kind == "search" else header_html(lang)
    page = (f'<!doctype html><html lang="{html_lang(lang)}"><head><meta charset="utf-8"><style>'
            f'{BASE_CSS % {"W": W, "H": H}}</style></head><body>{body}{FIT_JS}</body></html>')
    html_path = pathlib.Path(tempfile.gettempdir()) / f"thinkflow-creative-{lang}-{kind}.html"
    html_path.write_text(page, encoding="utf-8")
    # 글이 끝까지 안 맞으면 그림을 만들지 않는다(잘린 글이 스토어에 올라가는 것보다 낫다).
    dom = subprocess.run([CHROME, "--headless=new", "--dump-dom", f"--window-size={W},{H}",
                          "--force-device-scale-factor=1", "--disable-gpu", "--virtual-time-budget=3000",
                          html_path.as_uri()], capture_output=True, text=True, timeout=90).stdout
    if 'data-done="1"' not in dom:
        raise SystemExit(f"글 맞추기가 끝나지 않았다: {lang} {kind}")
    if 'data-overflow="1"' in dom:
        raise SystemExit(f"글이 안전 영역을 넘는다: {lang} {kind} - 문구를 줄일 것")
    out_dir = OUT / STORE.get(lang, lang)
    out_dir.mkdir(parents=True, exist_ok=True)
    out_png = out_dir / f"{kind}.png"
    # ⚠️ Chrome 은 가끔 아무것도 안 그리고 끝나거나 멈춘다. 세 번까지 한다.
    for _ in range(3):
        try:
            r = subprocess.run([CHROME, "--headless=new", f"--screenshot={out_png}",
                                f"--window-size={W},{H}", "--force-device-scale-factor=1",
                                "--hide-scrollbars", "--disable-gpu", "--virtual-time-budget=3000",
                                "--allow-file-access-from-files", html_path.as_uri()],
                               capture_output=True, timeout=90)
        except subprocess.TimeoutExpired:
            continue
        if r.returncode == 0:
            break
    else:
        raise SystemExit(f"Chrome 이 그리지 못했다: {out_png}")
    print(f"rendered {out_png}")


if __name__ == "__main__":
    langs = sys.argv[1:] or list(SEARCH)
    for lang in langs:
        if lang not in SEARCH:
            raise SystemExit(f"모르는 언어: {lang} (아는 것: {', '.join(SEARCH)})")
        for kind in ("header", "search"):
            render(lang, kind)
