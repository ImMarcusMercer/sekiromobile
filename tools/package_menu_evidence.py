"""Package actual Godot captures as a local comparison gallery and verification record."""
from pathlib import Path
import hashlib
import html
import json
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/menu_ui_evidence"


def main():
    baseline = sorted(path.stem for path in (OUT / "before").glob("*.png"))
    paired = [name for name in baseline if (OUT / "after" / (name + ".png")).exists()]
    checks = json.loads((ROOT / "builds/ci/checks/results.json").read_text())
    assert all(row["passed"] for row in checks)
    network = json.loads((ROOT / "builds/online/backend-result.json").read_text())
    assert network["passed"] and network["menu_tested"]
    layout = json.loads((OUT / "layout-checks.json").read_text())
    assert len(layout["checks"]) == 36 and all(row["graphical_capture"] for row in layout["checks"])
    sources = []
    for path in sorted((ROOT / "scripts/ui").rglob("*.gd")):
        sources.append({"file": path.relative_to(ROOT).as_posix(), "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
    result = {"date": "2026-12-04", "engine": "Godot 4.7.2 GL Compatibility", "host_gpu": "Intel Iris Xe",
              "profile": "Isolated evidence profile; 16 cleared stages, 257 credits, 525 XP; no owner save edits",
              "paired_screens": paired, "regressions": checks, "network": network,
              "responsive_cases": 36, "physical_android": "PENDING", "physical_controller": "PENDING",
              "video": {"file": "navigation-interactions.mp4", "frames": 806, "fps": 30,
                        "capture": "Scripted real Godot GUI input; MovieWriter fixed-step; normal-speed playback; not an Android performance benchmark"},
              "source_hashes": sources}
    result["final_ui_rechecks"] = []
    for name in ["menu-overhaul-final.log", "menu-layout-final.log"]:
        path = ROOT / "builds" / name
        log = path.read_text(encoding="utf-8-sig")
        passed = [line for line in log.splitlines() if line.startswith("PASS ")]
        assert passed and "SCRIPT ERROR" not in log
        result["final_ui_rechecks"].append({"log": name, "passed": passed,
                                             "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
    (OUT / "verification.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    (OUT / "regression-results.json").write_text(json.dumps(checks, indent=2) + "\n")
    (OUT / "network-result.json").write_text(json.dumps(network, indent=2) + "\n")
    cards = []
    for name in paired:
        caption = html.escape(name.replace("_", " ").title())
        cards.append(f'<section id="{name}"><h2>{caption}</h2><div class="pair"><figure><figcaption>Before</figcaption><a href="before/{name}.png"><img loading="lazy" src="before/{name}.png" alt="Before: {caption}"></a></figure><figure><figcaption>After</figcaption><a href="after/{name}.png"><img loading="lazy" src="after/{name}.png" alt="After: {caption}"></a></figure></div></section>')
    extra = "".join(f'<a href="after/{p.name}">{html.escape(p.stem.replace("_"," ").title())}</a>' for p in sorted((OUT / "after").glob("*.png")) if p.stem not in paired)
    mobile = "".join(f'<a href="responsive/{p.name}">{html.escape(p.stem)}</a>' for p in sorted((OUT / "responsive").glob("*.png")))
    page = '''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade · Menu overhaul review</title>
<style>:root{color-scheme:dark}*{box-sizing:border-box}body{margin:0;background:#080f12;color:#e9e5d9;font:16px/1.6 system-ui,sans-serif}main{max-width:1800px;margin:auto;padding:32px}header{padding:24px 0 36px;border-bottom:1px solid #48504b}h1,h2{font-family:Georgia,serif;font-weight:400;color:#d2bd8d}h1{font-size:40px;line-height:1.15;margin:10px 0}h2{font-size:28px}p{max-width:960px;color:#b4c0bd}.eyebrow{letter-spacing:.2em;color:#ba9d63}a{color:#d7bf84;text-underline-offset:4px}nav,.links{display:flex;gap:12px;flex-wrap:wrap}nav a,.links a{background:#142125;padding:9px 14px;border:1px solid #35433f;border-radius:5px;text-decoration:none}section{padding:22px 0 30px;border-bottom:1px solid #35403b}.pair{display:grid;grid-template-columns:1fr 1fr;gap:18px}figure{margin:0;min-width:0}figcaption{color:#a9b4b0;padding:0 0 8px}img{width:100%;display:block;border-radius:5px;border:1px solid #35433f}video{max-width:1100px;width:100%;background:#111;border:1px solid #48504b;border-radius:5px}.tag{display:inline-block;padding:5px 10px;background:#29302a;border-radius:4px;color:#dac58c;margin:5px 10px 5px 0}small{color:#a7b5af}@media(max-width:800px){main{padding:18px}.pair{grid-template-columns:1fr}h1{font-size:30px}}</style>
<main><header><div class="eyebrow">MORTAL BLADE: THE LAST OATH</div><h1>Space for the journey.</h1><p>Actual Godot menu overhaul · 4 December 2026. Screen-specific layouts, compact headers, fixed navigation, chapter progression, structured purchases and a complete loadout editor.</p><span class="tag">14 Godot regressions passed</span><span class="tag">36 responsive cases</span><span class="tag">Local online UI integration passed</span><p>All images are actual GL Compatibility captures. The demonstration profile is isolated from the owner's saves. Android cutouts, physical controller hardware, mobile frame times and thermals remain untested. This gallery is review evidence, not certification of production art quality.</p><nav><a href="../../MENU_UI_OVERHAUL.md">Implementation report</a><a href="verification.json">Verification</a><a href="#interaction">Interaction recording</a><a href="#responsive">Mobile-resolution captures</a></nav></header>
<section id="interaction"><h2>Navigation, selection and deliberate actions.</h2><video controls preload="metadata" src="navigation-interactions.mp4"></video><p>26.9 seconds at normal 30 FPS playback. Scripted gamepad accept and touch events drive the actual GUI: chapter/stage details, confirmation cancellation, quantity and purchase, Art equip, unowned character preview/rotation and graphics preset controls. MovieWriter uses a fixed cadence; this is not a real-time phone benchmark.</p></section>'''
    page += "".join(cards)
    page += '<section><h2>New purpose-built screens</h2><div class="links">' + extra + '</div></section>'
    page += '<section id="responsive"><h2>Six landscape sizes, six core screens.</h2><p>1280×720, 1920×1080, 1600×900, 1920×1200, 2400×1080 and 2340×1080. Open a capture for its original pixel size.</p><div class="links">' + mobile + '</div></section></main></html>'
    (OUT / "index.html").write_text(page, encoding="utf-8")
    print(f"Packaged {len(paired)} before/after pairs, {len(layout['checks'])} responsive cases and interaction recording")


if __name__ == "__main__":
    main()
