import http.server
import socketserver
import json
import os
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime
from urllib.parse import parse_qs, urlparse

PORT = 8080
ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(ROOT_DIR, "backend")
DATA_FILE = os.path.join(DATA_DIR, "habits.json")
FAMILY_FILE = os.path.join(DATA_DIR, "family.json")
FLUTTER_WEB_DIR = os.path.join(ROOT_DIR, "mobile", "build", "web")

os.makedirs(DATA_DIR, exist_ok=True)

GEMINI_COACH_URL = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent"
COACH_SYSTEM_INSTRUCTION = (
    "You are Peak Coach, a direct, punchy, motivating habit coach inside the PeakMomentum app. "
    "Max 3 sentences. Use the user's data when helpful. Never give medical or mental-health diagnoses. "
    "If the user seems in crisis or talks about self-harm, respond with care and suggest talking to a "
    "trusted person or a local helpline."
)
_COACH_RATE_LOCK = threading.Lock()
_COACH_RATE_LOG = {}
_COACH_MAX_PER_HOUR = 30


def _load_family():
    if os.path.exists(FAMILY_FILE):
        try:
            with open(FAMILY_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
                if isinstance(data, dict):
                    return data
        except Exception:
            pass
    return {}


def _save_family(data):
    with open(FAMILY_FILE, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)


class PeakMomentumHandler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        clean_path = path.split("?", 1)[0].split("#", 1)[0]
        if clean_path == "/flutter" or clean_path == "/flutter/":
            return os.path.join(FLUTTER_WEB_DIR, "index.html")
        if clean_path.startswith("/flutter/"):
            subpath = clean_path[len("/flutter/"):]
            return os.path.join(FLUTTER_WEB_DIR, subpath.replace("/", os.sep))
        return super().translate_path(path)

    def _send_json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body)

    def _read_json_body(self):
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length > 0 else b"{}"
        return json.loads(raw.decode("utf-8"))

    def do_OPTIONS(self):
        self.send_response(200)
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/" or parsed.path == "/index.html":
            self.path = "/app.html"
            return super().do_GET()

        if parsed.path == "/flutter":
            self.send_response(301)
            self.send_header("Location", "/flutter/")
            self.end_headers()
            return

        if parsed.path == "/flutter/flutter_service_worker.js":
            sw_clear = (
                "self.addEventListener('install', () => self.skipWaiting());\n"
                "self.addEventListener('activate', (e) => {\n"
                "  e.waitUntil(caches.keys().then((keys) => Promise.all(keys.map((k) => caches.delete(k)))).then(() => self.registration.unregister()));\n"
                "});\n"
            ).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/javascript")
            self.end_headers()
            self.wfile.write(sw_clear)
            return

        if parsed.path == "/api/habits":
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            if os.path.exists(DATA_FILE):
                with open(DATA_FILE, "rb") as f:
                    self.wfile.write(f.read())
            else:
                self.wfile.write(b"[]")
            return

        if parsed.path == "/api/health":
            self._send_json(200, {"status": "healthy", "service": "PeakMomentum Sync Server"})
            return

        if parsed.path == "/api/coach/status":
            configured = bool(os.environ.get("GEMINI_API_KEY", "").strip())
            self._send_json(200, {"configured": configured})
            return

        if parsed.path == "/api/family":
            code = parse_qs(parsed.query).get("code", [""])[0].upper().strip()
            family = _load_family()
            if code and code in family:
                self._send_json(200, family[code])
            else:
                self._send_json(200, {"found": False, "error": "Family code not found"})
            return

        if parsed.path == "/api/family/encourage":
            code = parse_qs(parsed.query).get("code", [""])[0].upper().strip()
            family = _load_family()
            msgs = family.get(code, {}).get("messages", []) if code else []
            self._send_json(200, msgs)
            return

        return super().do_GET()

    def do_POST(self):
        parsed = urlparse(self.path)

        if parsed.path == "/api/habits":
            try:
                length = int(self.headers.get("Content-Length", "0"))
                post_data = self.rfile.read(length)
                with open(DATA_FILE, "wb") as f:
                    f.write(post_data)
                self._send_json(200, {"ok": True})
            except Exception as e:
                self._send_json(400, {"error": str(e)})
            return

        if parsed.path == "/api/family/sync":
            try:
                payload = self._read_json_body()
                code = str(payload.get("code", "")).upper().strip()
                if not code:
                    self._send_json(400, {"error": "Missing family code"})
                    return
                family = _load_family()
                existing_msgs = family.get(code, {}).get("messages", [])
                family[code] = {
                    "code": code,
                    "childName": payload.get("childName", "Child"),
                    "streak": int(payload.get("streak", 0)),
                    "score": int(payload.get("score", 0)),
                    "focusMins": int(payload.get("focusMins", 0)),
                    "habitsDone": int(payload.get("habitsDone", 0)),
                    "totalHabits": int(payload.get("totalHabits", 0)),
                    "blockedAttempts": int(payload.get("blockedAttempts", 0)),
                    "messages": existing_msgs,
                }
                _save_family(family)
                self._send_json(200, {"ok": True, "snapshot": family[code]})
            except Exception as e:
                self._send_json(400, {"error": str(e)})
            return

        if parsed.path == "/api/family/encourage":
            try:
                payload = self._read_json_body()
                code = str(payload.get("code", "")).upper().strip()
                message = str(payload.get("message", "")).strip()
                sender = str(payload.get("sender", "Parent")).strip() or "Parent"
                if not code or not message:
                    self._send_json(400, {"error": "Missing code or message"})
                    return
                family = _load_family()
                if code not in family:
                    family[code] = {
                        "code": code,
                        "childName": "Child",
                        "streak": 0,
                        "score": 0,
                        "focusMins": 0,
                        "habitsDone": 0,
                        "totalHabits": 0,
                        "blockedAttempts": 0,
                        "messages": [],
                    }
                msg_entry = {
                    "id": str(int(time.time() * 1000)),
                    "sender": sender,
                    "text": message,
                    "timestamp": datetime.now().strftime("%I:%M %p"),
                }
                family[code].setdefault("messages", []).insert(0, msg_entry)
                _save_family(family)
                self._send_json(200, {"ok": True, "message": msg_entry})
            except Exception as e:
                self._send_json(400, {"error": str(e)})
            return

        if parsed.path == "/api/coach":
            self._handle_coach()
            return

        self.send_error(404, "Not found")

    def _handle_coach(self):
        api_key = os.environ.get("GEMINI_API_KEY", "").strip()
        if not api_key:
            self._send_json(503, {"error": "Coach not configured"})
            return

        client_ip = self.client_address[0] if self.client_address else "unknown"
        now = time.time()
        with _COACH_RATE_LOCK:
            timestamps = [t for t in _COACH_RATE_LOG.get(client_ip, []) if now - t < 3600]
            if len(timestamps) >= _COACH_MAX_PER_HOUR:
                _COACH_RATE_LOG[client_ip] = timestamps
                self._send_json(429, {"error": "Rate limit exceeded"})
                return
            timestamps.append(now)
            _COACH_RATE_LOG[client_ip] = timestamps

        try:
            payload = self._read_json_body()
        except Exception as e:
            self._send_json(400, {"error": f"Invalid JSON: {e}"})
            return

        message = str(payload.get("message", "")).strip()
        if not message:
            self._send_json(400, {"error": "Missing message"})
            return

        raw_history = payload.get("history") or []
        if not isinstance(raw_history, list):
            raw_history = []
        trimmed_history = raw_history[-10:]

        contents = []
        for item in trimmed_history:
            if not isinstance(item, dict):
                continue
            role = "model" if item.get("role") == "model" else "user"
            text = str(item.get("text", "")).strip()
            if text:
                contents.append({"role": role, "parts": [{"text": text}]})

        ctx = payload.get("context") or {}
        if isinstance(ctx, dict) and ctx:
            habit_names = ", ".join(str(n) for n in (ctx.get("habitNames") or [])[:12])
            ctx_line = (
                f"[User context: streak={ctx.get('streak', 0)}d, "
                f"bestStreak={ctx.get('bestStreak', 0)}d, "
                f"habitsDone={ctx.get('habitsDone', 0)}/{ctx.get('habitsTotal', 0)}, "
                f"habits=[{habit_names}], "
                f"focusMinsToday={ctx.get('focusMinsToday', 0)}, "
                f"blockedAttempts={ctx.get('blockedAttempts', 0)}, "
                f"hourOfDay={ctx.get('hourOfDay', 12)}]\n"
            )
            user_text = ctx_line + message
        else:
            user_text = message

        contents.append({"role": "user", "parts": [{"text": user_text}]})

        req_body = json.dumps({
            "systemInstruction": {"parts": [{"text": COACH_SYSTEM_INSTRUCTION}]},
            "contents": contents,
            "generationConfig": {"maxOutputTokens": 250, "temperature": 0.8},
        }).encode("utf-8")

        req = urllib.request.Request(
            GEMINI_COACH_URL,
            data=req_body,
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": api_key,
            },
            method="POST",
        )

        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                resp_data = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            self._send_json(502, {"error": f"Upstream error ({e.code})"})
            return
        except Exception as e:
            self._send_json(504 if "timed out" in str(e).lower() else 502, {"error": "Failed to reach Gemini"})
            return

        candidates = resp_data.get("candidates") or []
        reply = ""
        if candidates:
            parts = ((candidates[0].get("content") or {}).get("parts")) or []
            reply = "".join(str(p.get("text", "")) for p in parts).strip()

        if not reply:
            self._send_json(502, {"error": "Empty reply from Gemini"})
            return

        self._send_json(200, {"reply": reply})

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        self.send_header("Access-Control-Allow-Origin", "*")
        super().end_headers()


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    with ThreadingServer(("", PORT), PeakMomentumHandler) as httpd:
        print(f"Serving PeakMomentum Web + Flutter on http://0.0.0.0:{PORT}", flush=True)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")
            httpd.server_close()
