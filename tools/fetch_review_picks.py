#!/usr/bin/env python3
"""Zero-token CLI to pull co-founder 3-axis review picks & confirmed SFX swaps.

Pulls from `https://13-124-111-218.sslip.io`:
  1. Probes `GET /api/review-picks` first (native schema v2 endpoint).
  2. If 404/405/501, falls back to `GET /api/ideas` (`category == "review_pick_v2"` & `"review_comment"`).
  3. Merges latest record per `(founder, item)` by timestamp, prints a crisp
     Markdown action list grouped by `[❌ 교체]`, `[🔧 다듬기]`, and `[🔊 확정 교체음]`,
     and optionally writes the merged JSON snapshot via `--out`.

Usage:
  py tools/fetch_review_picks.py
  py tools/fetch_review_picks.py --out C:\\dev\\emped_ceo_relay\\review_picks_latest.json
  py tools/fetch_review_picks.py --self-test
"""

from __future__ import annotations

import argparse
import datetime
import http.server
import json
import socketserver
import sys
import tempfile
import threading
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple


DEFAULT_BASE_URL = "https://13-124-111-218.sslip.io"
KST = datetime.timezone(datetime.timedelta(hours=9))
FOUNDER_NAMES = {
    "junghyuk": "임정혁",
    "jungwon": "우정원",
}
CHOICE_KO = {
    "ok": "OK",
    "polish": "다듬기",
    "replace": "교체",
}
PROC_KO = {
    "approve_buy": "💳 구매 승인",
    "free_enough": "⏸ 무료로 충분",
    "pass": "❌ 패스",
    "purchased": "✅ 구매 완료",
}


def configure_utf8_stdio() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def normalize_choice(raw: Any) -> Optional[str]:
    val = str(raw or "").strip().lower()
    if val in ("ok", "adopt"):
        return "ok"
    if val in ("polish", "fix", "hold"):
        return "polish"
    if val in ("replace", "drop"):
        return "replace"
    return None


def normalize_proc_choice(raw: Any) -> Optional[str]:
    val = str(raw or "").strip().lower()
    if val in ("approve_buy", "free_enough", "pass", "purchased"):
        return val
    return None


def parse_ts_epoch(raw_ts: Any) -> float:
    txt = str(raw_ts or "").strip()
    if not txt:
        return 0.0
    if txt.endswith("Z"):
        txt = txt[:-1] + "+00:00"
    try:
        return datetime.datetime.fromisoformat(txt).timestamp()
    except ValueError:
        return 0.0


def load_catalog_lookups(repo_root: Path) -> Tuple[Dict[str, str], Dict[str, str]]:
    """Load local item title and SFX label maps from site/data/*.json (best-effort)."""
    titles: Dict[str, str] = {
        "v4_full_combat_10s": "HeroCraft v4 10초 실전투 풀 콤보 녹화",
        "hud_v4_neutral": "신규 개편 HUD · 평시 대칭 3D 초상화 (1080p)",
        "hud_v4_combo_5hit": "신규 개편 HUD · 5 HIT 콤보 & 피격 플래시 (1080p)",
        "pilot_01_combat_xray": "Remotion v2 9:16 릴스 파일럿 #01",
    }
    sfx_labels: Dict[str, str] = {}
    data_dir = repo_root / "site" / "data"

    matrix_path = data_dir / "move_matrix.json"
    if matrix_path.is_file():
        try:
            mdata = json.loads(matrix_path.read_text(encoding="utf-8"))
            body_map = {
                b.get("id"): b.get("engine_name") or b.get("tab_label") or b.get("id")
                for b in (mdata.get("bodies") or [])
                if isinstance(b, dict)
            }
            weapon_map = {
                w.get("id"): w.get("label") or w.get("id")
                for w in (mdata.get("weapons") or [])
                if isinstance(w, dict)
            }
            for c in mdata.get("clips") or []:
                if not isinstance(c, dict) or not c.get("id"):
                    continue
                b_lbl = body_map.get(c.get("body_id"), str(c.get("body_id", "")))
                w_lbl = weapon_map.get(c.get("weapon_id"), str(c.get("weapon_id", "")))
                t_lbl = c.get("title_ko") or c.get("cmd_role") or c.get("cmd_id") or c["id"]
                titles[str(c["id"])] = f"{b_lbl} · {w_lbl} · {t_lbl}"
        except (OSError, json.JSONDecodeError):
            pass

    sfx_path = data_dir / "sfx_audition.json"
    if sfx_path.is_file():
        try:
            sdata = json.loads(sfx_path.read_text(encoding="utf-8"))
            for it in sdata.get("items") or []:
                if not isinstance(it, dict) or not it.get("id"):
                    continue
                sid = str(it["id"])
                lbl = str(it.get("label") or sid)
                sfx_labels[sid] = lbl
                titles.setdefault(sid, lbl)
        except (OSError, json.JSONDecodeError):
            pass

    deck_path = data_dir / "review_deck.json"
    if deck_path.is_file():
        try:
            ddata = json.loads(deck_path.read_text(encoding="utf-8"))
            for section_key in ("motions", "vfx"):
                for it in ddata.get(section_key) or []:
                    if isinstance(it, dict) and it.get("id"):
                        titles[str(it["id"])] = str(it.get("title") or it["id"])
        except (OSError, json.JSONDecodeError):
            pass

    reels_path = data_dir / "reels_showcase.json"
    if reels_path.is_file():
        try:
            rdata = json.loads(reels_path.read_text(encoding="utf-8"))
            for it in rdata.get("items") or []:
                if isinstance(it, dict) and it.get("id"):
                    titles[str(it["id"])] = str(it.get("title") or it["id"])
        except (OSError, json.JSONDecodeError):
            pass

    proc_path = data_dir / "procurement.json"
    if proc_path.is_file():
        try:
            pdata = json.loads(proc_path.read_text(encoding="utf-8"))
            for it in pdata.get("items") or []:
                if isinstance(it, dict) and it.get("id"):
                    pid = str(it["id"])
                    price_disp = str(it.get("price_display") or "").strip()
                    base_title = str(it.get("title") or pid)
                    titles[pid] = f"{base_title} ({price_disp})" if price_disp else base_title
        except (OSError, json.JSONDecodeError):
            pass

    return titles, sfx_labels


def load_procurement_prices(repo_root: Path) -> Dict[str, float]:
    """Return item_id -> price_usd lookup from site/data/procurement.json."""
    prices: Dict[str, float] = {}
    proc_path = repo_root / "site" / "data" / "procurement.json"
    if proc_path.is_file():
        try:
            pdata = json.loads(proc_path.read_text(encoding="utf-8"))
            for it in pdata.get("items") or []:
                if isinstance(it, dict) and it.get("id"):
                    try:
                        prices[str(it["id"])] = float(it.get("price_usd") or 0.0)
                    except (TypeError, ValueError):
                        prices[str(it["id"])] = 0.0
        except (OSError, json.JSONDecodeError):
            pass
    return prices


def http_get_json(url: str, timeout: float = 8.0) -> Tuple[int, Optional[Dict[str, Any]]]:
    req = urllib.request.Request(url, headers={"Accept": "application/json"}, method="GET")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            data = json.loads(raw) if raw.strip() else {}
            return int(resp.status), data if isinstance(data, dict) else None
    except urllib.error.HTTPError as err:
        return int(err.code), None


def normalize_pick_record(raw: Dict[str, Any], fallback_ts: str = "") -> Optional[Dict[str, Any]]:
    founder = str(raw.get("founder") or "").strip().lower()
    if founder not in ("junghyuk", "jungwon"):
        return None
    item = str(raw.get("item") or "").strip()
    if not item:
        return None
    m = normalize_choice(raw.get("m") if "m" in raw else raw.get("motion"))
    vfx = normalize_choice(raw.get("vfx"))
    s = normalize_choice(raw.get("s") if "s" in raw else raw.get("sfx"))
    verdict = normalize_choice(raw.get("verdict"))
    proc = normalize_proc_choice(raw.get("proc"))
    sfx_pick = str(raw.get("sfx_pick") or raw.get("chosen_sfx") or "").strip()
    note = str(raw.get("note") or "").strip()
    ts = str(raw.get("ts") or fallback_ts or "").strip()

    out: Dict[str, Any] = {"v": 2, "founder": founder, "item": item, "ts": ts}
    if m:
        out["m"] = m
    if vfx:
        out["vfx"] = vfx
    if s:
        out["s"] = s
    if verdict:
        out["verdict"] = verdict
    if proc:
        out["proc"] = proc
    if sfx_pick:
        out["sfx_pick"] = sfx_pick
    if note:
        out["note"] = note
    return out


def merge_picks_latest(records: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    merged: Dict[Tuple[str, str], Tuple[float, Dict[str, Any]]] = {}
    for rec in records:
        key = (rec["founder"], rec["item"])
        ep = parse_ts_epoch(rec.get("ts"))
        prev = merged.get(key)
        if prev is None or ep >= prev[0]:
            merged[key] = (ep, rec)
    result = [pair[1] for pair in merged.values()]
    result.sort(key=lambda r: (r["item"], r["founder"]))
    return result


def fetch_review_picks(
    base_url: str,
    *,
    founder_filter: str = "",
    timeout: float = 8.0,
) -> Dict[str, Any]:
    base = base_url.rstrip("/")
    raw_records: List[Dict[str, Any]] = []
    comments: List[Dict[str, Any]] = []
    transport = "native"

    status, data = http_get_json(f"{base}/api/review-picks", timeout=timeout)
    if status == 200 and data and isinstance(data.get("picks"), list):
        for raw_rec in data["picks"]:
            if isinstance(raw_rec, dict):
                norm = normalize_pick_record(raw_rec)
                if norm:
                    raw_records.append(norm)
        # Also try fetching review_comment entries best-effort
        try:
            st_i, data_i = http_get_json(f"{base}/api/ideas", timeout=timeout)
            if st_i == 200 and data_i and isinstance(data_i.get("ideas"), list):
                for idea in data_i["ideas"]:
                    if isinstance(idea, dict) and idea.get("category") == "review_comment":
                        comments.append(idea)
        except (urllib.error.URLError, OSError, json.JSONDecodeError):
            pass
    elif status in (404, 405, 501):
        transport = "ideas_fallback"
        st_i, data_i = http_get_json(f"{base}/api/ideas", timeout=timeout)
        if st_i != 200 or not data_i or not isinstance(data_i.get("ideas"), list):
            raise RuntimeError(f"GET {base}/api/ideas failed with HTTP {st_i}")
        for idea in data_i["ideas"]:
            if not isinstance(idea, dict):
                continue
            cat = str(idea.get("category") or "")
            if cat == "review_pick_v2":
                try:
                    parsed = json.loads(str(idea.get("text") or ""))
                except json.JSONDecodeError:
                    continue
                if isinstance(parsed, dict):
                    norm = normalize_pick_record(
                        parsed,
                        fallback_ts=str(idea.get("updated_at") or idea.get("created_at") or ""),
                    )
                    if norm:
                        raw_records.append(norm)
            elif cat == "review_comment":
                comments.append(idea)
    else:
        raise RuntimeError(f"GET {base}/api/review-picks failed with HTTP {status}")

    merged = merge_picks_latest(raw_records)
    f_clean = founder_filter.strip().lower()
    if f_clean in ("junghyuk", "jungwon"):
        merged = [r for r in merged if r["founder"] == f_clean]

    return {
        "schema_version": 2,
        "fetched_at": datetime.datetime.now(KST).isoformat(timespec="seconds"),
        "source_url": base,
        "transport": transport,
        "total": len(merged),
        "picks": merged,
        "comments": comments[:30],
    }


def format_markdown_report(
    snapshot: Dict[str, Any],
    titles: Dict[str, str],
    sfx_labels: Dict[str, str],
    proc_prices: Optional[Dict[str, float]] = None,
) -> str:
    picks: List[Dict[str, Any]] = snapshot.get("picks") or []
    comments: List[Dict[str, Any]] = snapshot.get("comments") or []
    price_map = proc_prices or {}

    replace_lines: List[str] = []
    polish_lines: List[str] = []
    sfx_lines: List[str] = []
    proc_lines: List[str] = []
    proc_approved_items: Dict[str, float] = {}
    proc_purchased_items: Dict[str, float] = {}
    ok_count = 0

    for rec in picks:
        f_name = FOUNDER_NAMES.get(rec["founder"], rec["founder"])
        item_id = rec["item"]
        title = titles.get(item_id, item_id)
        is_proc = bool(rec.get("proc")) or item_id.startswith("proc_")
        is_mtx = item_id.startswith("mtx_") or any(k in rec for k in ("m", "vfx", "s"))
        note_str = f" — 메모: {rec['note']}" if rec.get("note") else ""

        if is_proc:
            p_code = rec.get("proc") or ""
            p_lbl = PROC_KO.get(p_code, "검토 중")
            proc_lines.append(f"- [ ] [{title}] ({f_name}) {p_lbl}{note_str}")
            price_val = price_map.get(item_id, 0.0)
            if p_code == "approve_buy" and price_val > 0:
                proc_approved_items[item_id] = price_val
            elif p_code == "purchased" and price_val > 0:
                proc_purchased_items[item_id] = price_val
            continue

        if rec.get("sfx_pick"):
            sid = rec["sfx_pick"]
            slbl = sfx_labels.get(sid, sid)
            sfx_lines.append(
                f"- [ ] [{title}] ({f_name}) 확정 타격음: `{sid}` ({slbl}){note_str}"
            )

        if is_mtx:
            m_txt = CHOICE_KO.get(rec.get("m") or "", "미정")
            v_txt = CHOICE_KO.get(rec.get("vfx") or "", "미정")
            s_base = CHOICE_KO.get(rec.get("s") or "", "미정")
            s_txt = f"{s_base}(확정: {rec['sfx_pick']})" if rec.get("sfx_pick") else s_base
            line = f"- [ ] [{title}] ({f_name}) 모션:{m_txt} | VFX:{v_txt} | 소리:{s_txt}{note_str}"
            vals = [rec.get("m"), rec.get("vfx"), rec.get("s")]
        else:
            verdict_txt = CHOICE_KO.get(rec.get("verdict") or "", "미정")
            line = f"- [ ] [{title}] ({f_name}) 판정:{verdict_txt}{note_str}"
            vals = [rec.get("verdict")]

        if "replace" in vals:
            replace_lines.append(line)
        elif "polish" in vals or (rec.get("note") and "ok" not in vals):
            polish_lines.append(line)
        elif "ok" in vals:
            ok_count += 1

    lines = [
        f"# HeroCraft 시사·선정실 액션 리스트 ({snapshot.get('fetched_at', '')})",
        f"- 소스: `{snapshot.get('source_url', '')}` (`{snapshot.get('transport', '')}`) · 총 {len(picks)}건 · OK {ok_count}건 · 구매결재 {len(proc_lines)}건",
        "",
    ]
    if not replace_lines and not polish_lines and not sfx_lines and not proc_lines:
        lines.append("- 현재 `교체 / 다듬기 / 확정 타격음 / 에셋 구매 결재` 조치 항목이 없습니다.")
    else:
        if replace_lines:
            lines.extend(["## [❌ 교체]", *replace_lines, ""])
        if polish_lines:
            lines.extend(["## [🔧 다듬기]", *polish_lines, ""])
        if sfx_lines:
            lines.extend(["## [🔊 확정 교체음]", *sfx_lines, ""])
        if proc_lines:
            app_total = sum(proc_approved_items.values())
            pur_total = sum(proc_purchased_items.values())
            lines.append("## 🛒 에셋 구매 결재 현황")
            lines.append(
                f"- 구매 승인 합계: `${app_total:.2f}` ({len(proc_approved_items)}건) · 구매 완료 합계: `${pur_total:.2f}` ({len(proc_purchased_items)}건)"
            )
            lines.extend([*proc_lines, ""])

    if comments:
        lines.append("## [💬 공동창업자 코멘트]")
        for c in comments[:15]:
            author = c.get("author") or "공동창업자"
            kst = c.get("created_kst") or c.get("created_at") or ""
            txt = str(c.get("text") or "").strip()
            lines.append(f"- {author} ({kst}): {txt}")

    return "\n".join(lines).rstrip() + "\n"


def run_self_test(repo_root: Path) -> int:
    print("=== [fetch_review_picks.py --self-test] ===")
    titles, sfx_labels = load_catalog_lookups(repo_root)
    proc_prices = load_procurement_prices(repo_root)

    # Mock server supporting Mode A (/api/review-picks 200) & Mode B (/api/review-picks 404 -> /api/ideas fallback)
    mode_holder = {"mode": "native"}

    class MockHandler(http.server.BaseHTTPRequestHandler):
        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            return

        def _send(self, code: int, obj: Dict[str, Any]) -> None:
            raw = json.dumps(obj, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def do_GET(self) -> None:  # noqa: N802
            if self.path.startswith("/api/review-picks"):
                if mode_holder["mode"] == "native":
                    self._send(
                        200,
                        {
                            "ok": True,
                            "schema_version": 2,
                            "picks": [
                                {
                                    "v": 2,
                                    "founder": "junghyuk",
                                    "item": "mtx_agile_sword_xc",
                                    "m": "ok",
                                    "vfx": "polish",
                                    "s": "replace",
                                    "sfx_pick": "mat_blade_heavy_02",
                                    "note": "3타 검기 리본 약간 줄이기",
                                    "ts": "2026-12-06T11:00:00Z",
                                },
                                {
                                    "v": 2,
                                    "founder": "jungwon",
                                    "item": "mtx_agile_bare_ccc",
                                    "m": "ok",
                                    "vfx": "ok",
                                    "s": "ok",
                                    "ts": "2026-12-06T11:05:00Z",
                                },
                                {
                                    "v": 2,
                                    "founder": "junghyuk",
                                    "item": "proc_burnt_fish_kit",
                                    "proc": "approve_buy",
                                    "note": "Lite 화풍 통과, 풀키트 결제 승인",
                                    "ts": "2026-12-06T11:10:00Z",
                                },
                                {
                                    "v": 2,
                                    "founder": "jungwon",
                                    "item": "proc_kevin_melee_paid",
                                    "proc": "purchased",
                                    "note": "세일 $11.50 구매 완료",
                                    "ts": "2026-12-06T11:12:00Z",
                                },
                            ],
                        },
                    )
                    return
                self._send(404, {"error": "Not Found"})
                return

            if self.path.startswith("/api/ideas"):
                self._send(
                    200,
                    {
                        "ok": True,
                        "ideas": [
                            {
                                "id": "idea_old",
                                "author": "junghyuk",
                                "category": "review_pick_v2",
                                "text": json.dumps(
                                    {
                                        "v": 2,
                                        "founder": "junghyuk",
                                        "item": "mtx_agile_sword_xc",
                                        "m": "polish",
                                        "vfx": "polish",
                                        "s": "polish",
                                        "ts": "2026-12-06T10:00:00Z",
                                    },
                                    ensure_ascii=False,
                                ),
                            },
                            {
                                "id": "idea_new",
                                "author": "junghyuk",
                                "category": "review_pick_v2",
                                "text": json.dumps(
                                    {
                                        "v": 2,
                                        "founder": "junghyuk",
                                        "item": "mtx_agile_sword_xc",
                                        "m": "ok",
                                        "vfx": "polish",
                                        "s": "replace",
                                        "sfx_pick": "mat_blade_heavy_02",
                                        "note": "최신 판정 우선 병합 확인",
                                        "ts": "2026-12-06T11:30:00Z",
                                    },
                                    ensure_ascii=False,
                                ),
                            },
                            {
                                "id": "idea_proc_old",
                                "author": "junghyuk",
                                "category": "review_pick_v2",
                                "text": json.dumps(
                                    {
                                        "v": 2,
                                        "founder": "junghyuk",
                                        "item": "proc_burnt_fish_kit",
                                        "proc": "approve_buy",
                                        "ts": "2026-12-06T11:00:00Z",
                                    },
                                    ensure_ascii=False,
                                ),
                            },
                            {
                                "id": "idea_proc_new",
                                "author": "junghyuk",
                                "category": "review_pick_v2",
                                "text": json.dumps(
                                    {
                                        "v": 2,
                                        "founder": "junghyuk",
                                        "item": "proc_burnt_fish_kit",
                                        "proc": "purchased",
                                        "note": "결제 완료 영수증 저장",
                                        "ts": "2026-12-06T11:45:00Z",
                                    },
                                    ensure_ascii=False,
                                ),
                            },
                            {
                                "id": "idea_comment",
                                "author": "우정원 · 공동창업자",
                                "category": "review_comment",
                                "created_kst": "2026-12-06 20:10",
                                "text": "[기술 매트릭스] 0.5x 슬로모에서 발끝 접촉 확인 완료",
                            },
                        ],
                    },
                )
                return

            self._send(404, {"error": "Not Found"})

    class LocalServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
        daemon_threads = True

    srv = LocalServer(("127.0.0.1", 0), MockHandler)
    port = srv.server_address[1]
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    base = f"http://127.0.0.1:{port}"

    try:
        # 1) Native /api/review-picks test (including procurement approval & purchased)
        mode_holder["mode"] = "native"
        snap_native = fetch_review_picks(base)
        assert snap_native["transport"] == "native"
        assert snap_native["total"] == 4
        md_native = format_markdown_report(snap_native, titles, sfx_labels, proc_prices)
        assert "[❌ 교체]" in md_native and "mat_blade_heavy_02" in md_native
        assert "## 🛒 에셋 구매 결재 현황" in md_native
        assert "💳 구매 승인" in md_native and "✅ 구매 완료" in md_native
        assert "$9.99" in md_native and "$11.50" in md_native
        print("[PASS] 1. Native /api/review-picks pull, procurement summary & Markdown checklist")

        # 2) /api/ideas fallback + latest timestamp deduplication + procurement round-trip + --out JSON write
        mode_holder["mode"] = "ideas"
        snap_ideas = fetch_review_picks(base)
        assert snap_ideas["transport"] == "ideas_fallback"
        assert snap_ideas["total"] == 2
        by_item = {p["item"]: p for p in snap_ideas["picks"]}
        assert by_item["mtx_agile_sword_xc"]["s"] == "replace"
        assert by_item["mtx_agile_sword_xc"]["note"] == "최신 판정 우선 병합 확인"
        assert by_item["proc_burnt_fish_kit"]["proc"] == "purchased"
        assert by_item["proc_burnt_fish_kit"]["note"] == "결제 완료 영수증 저장"
        assert len(snap_ideas["comments"]) == 1
        md_ideas = format_markdown_report(snap_ideas, titles, sfx_labels, proc_prices)
        assert "[🔊 확정 교체음]" in md_ideas and "[💬 공동창업자 코멘트]" in md_ideas
        assert "## 🛒 에셋 구매 결재 현황" in md_ideas and "결제 완료 영수증 저장" in md_ideas

        with tempfile.TemporaryDirectory(prefix="fetch_review_picks_test_") as tmp_dir:
            out_path = Path(tmp_dir) / "review_picks_latest.json"
            out_path.write_text(json.dumps(snap_ideas, ensure_ascii=False, indent=2), encoding="utf-8")
            reloaded = json.loads(out_path.read_text(encoding="utf-8"))
            assert reloaded["total"] == 2
        print("[PASS] 2. /api/ideas review_pick_v2 fallback, procurement ts-dedup, and --out JSON write")
    finally:
        srv.shutdown()
        srv.server_close()

    print("=== FETCH_REVIEW_PICKS_SELF_TEST_PASS (EXIT=0) ===")
    return 0


def main(argv: Optional[List[str]] = None) -> int:
    configure_utf8_stdio()
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="BioForge × HeroCraft 시사·선정실 3축 평가 원격 풀(0-토큰 CLI)"
    )
    parser.add_argument(
        "--base-url",
        default=DEFAULT_BASE_URL,
        help=f"릴레이 서버 URL (기본값: {DEFAULT_BASE_URL})",
    )
    parser.add_argument(
        "--founder",
        default="",
        choices=("", "junghyuk", "jungwon"),
        help="특정 공동창업자 필터 (junghyuk | jungwon)",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="병합 결과를 저장할 JSON 경로 (예: C:\\dev\\emped_ceo_relay\\review_picks_latest.json)",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=8.0,
        help="HTTP 요청 타임아웃(초)",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="로컬 목 서버로 native 및 /api/ideas 폴백 병합 검증 후 종료",
    )
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test(repo_root)

    try:
        snapshot = fetch_review_picks(
            args.base_url,
            founder_filter=args.founder,
            timeout=args.timeout,
        )
    except Exception as err:
        print(f"[ERROR] 원격 시사·선정실 평가 불러오기 실패: {err}", file=sys.stderr)
        return 1

    if args.out is not None:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    titles, sfx_labels = load_catalog_lookups(repo_root)
    proc_prices = load_procurement_prices(repo_root)
    print(format_markdown_report(snapshot, titles, sfx_labels, proc_prices), end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
