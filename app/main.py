import os, time
from datetime import datetime, timezone
import httpx
from fastapi import FastAPI
from fastapi.responses import HTMLResponse, JSONResponse

app = FastAPI(title="OpsBoard")
CHECKS = [c.strip() for c in os.getenv("CHECKS", "https://example.com").split(",") if c.strip()]
ENV = os.getenv("ENV", "dev")

def check(url: str):
    start = time.time()
    try:
        r = httpx.get(url, timeout=3.0, follow_redirects=True)
        ms = int((time.time() - start) * 1000)
        return {"url": url, "up": r.status_code < 400, "code": r.status_code, "ms": ms}
    except Exception as exc:
        ms = int((time.time() - start) * 1000)
        return {"url": url, "up": False, "code": type(exc).__name__, "ms": ms}

@app.get("/healthz")
def healthz():
    return {"status": "ok"}

@app.get("/readyz")
def readyz():
    return {"status": "ready", "env": ENV}

@app.get("/api/status")
def api_status():
    return {"checked_at": datetime.now(timezone.utc).isoformat(), "results": [check(u) for u in CHECKS]}

@app.get("/", response_class=HTMLResponse)
def index():
    results = [check(u) for u in CHECKS]
    rows = "".join(
        f"<tr><td>{r['url']}</td><td class='{'up' if r['up'] else 'down'}'>"
        f"{'UP' if r['up'] else 'DOWN'}</td><td>{r['code']}</td><td>{r['ms']} ms</td></tr>"
        for r in results
    )
    down = sum(1 for r in results if not r["up"])
    banner = "ALL SYSTEMS UP (v2)" if down == 0 else f"{down} SERVICE(S) DOWN"
    return f"""<!doctype html>
<html><head><meta charset="utf-8"><title>OpsBoard</title>
<style>
body{{font-family:system-ui,sans-serif;margin:40px;background:#0f172a;color:#e6edf3}}
h1{{font-size:22px}} .ok{{color:#7ee787}} .bad{{color:#ff9b8a}}
table{{border-collapse:collapse;margin-top:18px;width:100%;max-width:760px}}
td,th{{border-bottom:1px solid #24384f;padding:8px;text-align:left}}
.up{{color:#7ee787}} .down{{color:#ff9b8a}}
.meta{{color:#8fa6bd;font-size:13px}}
</style></head><body>
<h1>OpsBoard <span class="{'ok' if down==0 else 'bad'}">[{banner}]</span></h1>
<table><tr><th>target</th><th>state</th><th>code</th><th>latency</th></tr>{rows}</table>
<p class="meta">env: {ENV} &middot; checked at {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M:%SZ')}</p>
</body></html>"""
