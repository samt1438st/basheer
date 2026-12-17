"""
مراقب الجهات المانحة
--------------------
يفحص صفحة كل جهة مانحة (watch_url) ويبحث عن عبارات إعلان فتح التقديم.
عند تحوّل حالة جهة إلى "مفتوح" يرسل إشعاراً فورياً عبر Firebase لكل من:
  - تابع هذه الجهة (موضوع donor_<id>)
  - فعّل التنبيه العام (موضوع all_donors)
ثم يحدّث ملف data/donors.json الذي يقرأه التطبيق.

تعديل يدوي: ضع "manual_status": "open" لأي جهة في الملف وسيُرسل التنبيه في أول تشغيل.
متغيرات البيئة:
  FIREBASE_SERVICE_ACCOUNT  محتوى ملف حساب الخدمة (JSON) من Firebase
  DRY_RUN=1                 فحص فقط بدون إرسال إشعارات

منع التنبيهات الخاطئة:
  في أول فحص لكل جهة تُحفظ العبارات الموجودة أصلاً في الصفحة كـ"خط أساس"
  (مثل زر "سجل الآن" الثابت)، فلا يُرسل تنبيه إلا عند ظهور إعلان جديد فعلاً.
تذكير الإغلاق:
  إذا وضعت "deadline": "2027-01-31" لجهة مفتوحة، يُرسل تذكير قبل الإغلاق بـ 3 أيام.
الاستهداف:
  تصل البشارة لمتابعي الجهة، ومشتركي "كل الإعلانات"، والجمعيات العاملة في مجالات الجهة (sectors).
منصات الرصد (aggregators):
  تُفحص صفحات منصات إعلانات المنح، ويُبحث فيها عن اسم كل جهة وأسمائها البديلة (aliases)
  قرب عبارات الفتح. هكذا تُرصد الجهات التي ليس لها موقع مُراقَب، ويصبح لغيرها مصدر ثانٍ.
سجل الدورات:
  يُحفظ تاريخ كل فتح وإغلاق في "cycles" ليعرض التطبيق "متى تفتح عادة".
"""
from __future__ import annotations

import html
import json
import os
import re
import time
import sys
from datetime import date, datetime, timezone
from pathlib import Path

import requests

DATA = Path(__file__).resolve().parent.parent / "data" / "donors.json"
ALL_TOPIC = "all_donors"

OPEN_PATTERNS = [
    r"بدء استقبال", r"بدأ استقبال", r"نبدأ استقبال", r"يبدأ استقبال",
    r"استقبال (?:طلبات|الطلبات|المشاريع|مقترحات)",
    r"فتح باب (?:التقديم|الترشح|استقبال)", r"باب التقديم مفتوح",
    r"التقديم متاح", r"قدّ?م الآن", r"سجّ?ل الآن",
    r"دورة المنح", r"إطلاق (?:برنامج|مسار) المنح",
    r"applications? (?:are )?open", r"apply now", r"call for proposals",
]
CLOSED_PATTERNS = [
    r"إغلاق باب (?:التقديم|الترشح)", r"انتهى (?:التقديم|استقبال)",
    r"أغلق(?:ت)? (?:باب )?التقديم", r"التقديم مغلق", r"لا يوجد تقديم",
    r"applications? (?:are )?closed",
]
OPEN_RE = re.compile("|".join(OPEN_PATTERNS), re.IGNORECASE)
CLOSED_RE = re.compile("|".join(CLOSED_PATTERNS), re.IGNORECASE)

HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                  "(KHTML, like Gecko) Chrome/131.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language": "ar,en;q=0.8",
}


def page_text(url: str) -> str:
    for attempt in range(2):  # محاولة ثانية عند انقطاع مؤقت أو خطأ خادم
        try:
            r = requests.get(url, headers=HEADERS, timeout=25)
            if r.status_code < 500:
                break
        except requests.ConnectionError:
            if attempt:
                raise
        time.sleep(3)
    r.raise_for_status()
    r.encoding = r.apparent_encoding or "utf-8"
    t = re.sub(r"(?is)<(script|style|noscript)[^>]*>.*?</\1>", " ", r.text)
    t = re.sub(r"(?s)<[^>]+>", " ", t)
    return re.sub(r"\s+", " ", html.unescape(t))


def _norm(t: str) -> str:
    """يزيل الأرقام والتشكيل حتى لا تُعد التواريخ المتغيرة إعلاناً جديداً."""
    t = re.sub(r"[0-9٠-٩]+", "", t)
    t = re.sub(r"[\u064B-\u0652\u0640]", "", t)
    return re.sub(r"\s+", " ", t).strip()


def find_matches(text: str) -> list[tuple[str, str]]:
    """كل مقاطع الإعلان في الصفحة: (بصمة، مقتطف).
    البصمة = العبارة نفسها + ترتيب تكرارها، فلا يتأثر بتغيّر النص المجاور،
    وظهور نفس العبارة مرة إضافية (إعلان جديد) يعطي بصمة جديدة."""
    out, count = [], {}
    for m in OPEN_RE.finditer(text):
        phrase = _norm(m.group()).lower()
        count[phrase] = count.get(phrase, 0) + 1
        s, e = max(0, m.start() - 80), min(len(text), m.end() + 120)
        out.append((f"{phrase}#{count[phrase]}", text[s:e].strip()))
    return out


def alias_windows(text: str, names: list[str], radius: int = 220) -> str:
    """المقاطع المحيطة بذكر الجهة في صفحة منصة رصد."""
    spans = []
    for n in names:
        if len(n) < 4:
            continue
        for m in re.finditer(re.escape(n), text):
            spans.append((max(0, m.start() - radius), min(len(text), m.end() + radius)))
    spans.sort()
    merged: list[list[int]] = []
    for a, b in spans:
        if merged and a <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], b)
        else:
            merged.append([a, b])
    return " … ".join(text[a:b] for a, b in merged)


def detect(text: str) -> tuple[str, str | None]:
    """للاختبار السريع: الحالة ومقتطف أول إعلان."""
    if CLOSED_RE.search(text):
        return "closed", None
    m = find_matches(text)
    return ("open", m[0][1]) if m else ("unknown", None)


def condition_for(donor: dict) -> str:
    """من يستقبل البشارة: متابعو الجهة + مشتركو "كل الإعلانات" + جمعيات مجالات الجهة.
    حد Firebase خمسة مواضيع في الشرط الواحد، لذا تُستخدم أول 3 مجالات للجهة."""
    topics = [f"donor_{donor['id']}", ALL_TOPIC]
    topics += [f"sector_{s}" for s in donor.get("sectors", [])[:3]]
    return " || ".join(f"'{t}' in topics" for t in topics)


class Fcm:
    def __init__(self, sa_json: str):
        from google.oauth2 import service_account
        from google.auth.transport.requests import Request

        info = json.loads(sa_json)
        self.project = info["project_id"]
        self.creds = service_account.Credentials.from_service_account_info(
            info, scopes=["https://www.googleapis.com/auth/firebase.messaging"])
        self._req = Request

    def send(self, donor: dict, title: str, body: str) -> None:
        self.creds.refresh(self._req())
        body = body[:180]
        msg = {
            "message": {
                # شرط واحد = إشعار واحد حتى لو كان المستخدم مشتركاً في عدة مواضيع.
                "condition": condition_for(donor),
                "notification": {"title": title, "body": body},
                "data": {"donor_id": donor["id"], "url": donor.get("apply_url") or donor.get("website") or donor.get("announcement_url", "")},
                "android": {"priority": "high", "notification": {
                    "sound": "default", "channel_id": "grants", "icon": "ic_notification",
                    "color": "#0B8F7A"}},
                "apns": {"payload": {"aps": {"sound": "default"}}},
            }
        }
        r = requests.post(
            f"https://fcm.googleapis.com/v1/projects/{self.project}/messages:send",
            headers={"Authorization": f"Bearer {self.creds.token}"},
            json=msg, timeout=20)
        r.raise_for_status()


def notify(fcm, history, d, kind, title, body, now) -> bool:
    print(f"🔔 {title} — {body[:80]}")
    if fcm:
        try:
            fcm.send(d, title, body)
        except Exception as e:
            print(f"❌ فشل الإرسال لـ {d['name']}: {e}")
            return False
    history.insert(0, {"donor_id": d["id"], "name": d["name"], "type": kind,
                       "text": body, "date": now})
    del history[50:]
    return True


def main() -> int:
    data = json.loads(DATA.read_text(encoding="utf-8"))
    dry = os.environ.get("DRY_RUN") == "1"
    sa = os.environ.get("FIREBASE_SERVICE_ACCOUNT")
    fcm = Fcm(sa) if sa and not dry else None
    now = datetime.now(timezone.utc).isoformat(timespec="seconds")
    history = data.setdefault("history", [])

    # صفحات منصات الرصد تُجلب مرة واحدة لكل تشغيل.
    agg_texts: list[tuple[str, str]] = []
    for a in data.get("aggregators", []):
        try:
            agg_texts.append((a["url"], page_text(a["url"])))
            print(f"🔎 منصة رصد: {a['name']}")
        except Exception as e:
            print(f"⚠️  منصة رصد {a['name']}: {e}")

    for d in data["donors"]:
        prev = d.get("notified_status") or "unknown"
        new_snips: list[tuple[str, str]] = []

        if d.get("manual_status"):
            status = d["manual_status"]
            if status == "open" and prev != "open":
                new_snips = [("manual", d.get("announcement") or "")]
        else:
            sources: list[tuple[str, str, str]] = []  # (معرّف المصدر، الرابط، النص)
            own = d.get("watch_url") or d.get("website")
            if own:
                try:
                    sources.append(("own", own, page_text(own)))
                    d.pop("check_error", None)
                except Exception as e:
                    d["check_error"] = str(e)[:200]
                    print(f"⚠️  {d['name']}: {e}")
            names = [d["name"], *d.get("aliases", [])]
            for url, atext in agg_texts:
                w = alias_windows(atext, names)
                if w:
                    sources.append((f"agg:{url}", url, w))
            # كل مصدر (موقع الجهة أو منصة رصد) يُحفظ ما فيه خطاً أساسياً أول مرة يُقرأ
            # لهذه الجهة؛ فلا نبشّر بإعلان قديم، ولا يضيع إعلان جديد في مصدر قُرئ سابقاً.
            if "sources_seen" not in d:  # ترحيل من الصيغة السابقة
                d["sources_seen"] = ["own"] if ("baseline" in d and own) else []
                d["baseline"] = [k for k in d.get("baseline", []) if not k.startswith("agg")]
                d["seen"] = [k for k in d.get("seen", []) if not k.startswith("agg")]
            sources_seen = set(d["sources_seen"])
            d.setdefault("baseline", [])
            d.setdefault("seen", [])
            # منصة قُرئت بنجاح ولا ذكر للجهة فيها تُعدّ مقروءة: أول ذكر لاحق للجهة فيها جديد.
            loaded = {sid for sid, _, _ in sources} | {f"agg:{u}" for u, _ in agg_texts}
            d["sources_seen"] = sorted(sources_seen | loaded)
            if not sources:
                status = d.get("status", "unknown")
                if not own:
                    d["last_checked"] = now
                    print(f"· {d['name']}: لا ذكر في منصات الرصد")
                continue  # نبقي الحالة السابقة
            if own and not any(sid == "own" for sid, _, _ in sources) and prev == "open":
                continue  # تعذّر فتح موقع جهة مفتوحة: لا نغيّر حالتها بسبب عطل مؤقت
            text = " ".join(t for _, _, t in sources)
            matches, urls = [], {}
            for sid, url, t in sources:
                fresh = sid not in sources_seen
                for k, snip in find_matches(t):
                    key = k if sid == "own" else f"{sid}|{k}"
                    matches.append((key, snip))
                    urls[key] = url
                    if fresh:
                        d["baseline"].append(key)
            base, seen = set(d["baseline"]), set(d.get("seen", []))
            active = [(h, t) for h, t in matches if h not in base]
            new_snips = [(h, t) for h, t in active if h not in seen]
            if active:
                status = "open"
                d["announcement"] = active[0][1]
                d["announcement_url"] = urls[active[0][0]]
            elif CLOSED_RE.search(text):
                status = "closed"
            else:
                status = "unknown"
            d["seen"] = (list(seen | {h for h, _ in active}))[-40:]

        d["status"] = status
        d["last_checked"] = now
        if status != "open":
            d.pop("announcement", None)
            d.pop("announcement_url", None)

        # سجل الدورات: يُستخدم في التطبيق لتوقع موعد الفتح المعتاد.
        cycles = d.setdefault("cycles", [])
        if status == "open" and prev != "open":
            cycles.append({"opened": now})
            del cycles[:-12]
        elif status != "open" and prev == "open" and cycles and "closed" not in cycles[-1]:
            cycles[-1]["closed"] = now

        if status == "open" and new_snips:
            if prev != "open":
                d["opened_at"] = now
            body = new_snips[0][1] or "أعلنت عن بدء استقبال المشاريع، اضغط للتفاصيل"
            if not notify(fcm, history, d, "opened", f"🔔 {d['name']}", body, now):
                continue  # نعيد المحاولة في التشغيل القادم

        # تذكير قبل الإغلاق
        dl = d.get("deadline")
        if status == "open" and dl and d.get("reminder_sent") != dl:
            try:
                left = (date.fromisoformat(dl) - datetime.now(timezone.utc).date()).days
            except ValueError:
                left = None
            if left is not None and 0 <= left <= 3:
                when = {0: "اليوم", 1: "غداً", 2: "بعد يومين"}.get(left, f"بعد {left} أيام")
                if notify(fcm, history, d, "reminder", f"⏳ {d['name']}",
                          f"يُغلق باب التقديم {when} ({dl}). لا تفوّت الفرصة!", now):
                    d["reminder_sent"] = dl

        d["notified_status"] = status
        print(f"✓ {d['name']}: {status}")

    data.pop("aggregators_baselined", None)
    data["updated_at"] = now
    DATA.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
