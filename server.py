import http.server
import socketserver
import json
import os
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime
from urllib.parse import parse_qs, unquote, urlparse

HOST = os.environ.get("HOST", "127.0.0.1")
PORT = int(os.environ.get("PORT", "8080"))
CORS_ORIGIN = os.environ.get("CORS_ORIGIN", "*")
ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.environ.get("DATA_DIR", os.path.join(ROOT_DIR, "backend"))
DATA_FILE = os.path.join(DATA_DIR, "habits.json")
FLUTTER_WEB_DIR = os.path.join(ROOT_DIR, "mobile", "build", "web")
_HABITS_MAX_BYTES = 1 * 1024 * 1024  # 1 MB
_COACH_MAX_BYTES = 64 * 1024  # 64 KB
_HABITS_LOCK = threading.Lock()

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


class PeakMomentumHandler(http.server.SimpleHTTPRequestHandler):
    @staticmethod
    def _is_within_dir(base_dir, target_path):
        base_real = os.path.realpath(base_dir)
        target_real = os.path.realpath(target_path)
        try:
            return os.path.commonpath([base_real, target_real]) == base_real
        except ValueError:
            return False

    @staticmethod
    def _is_blocked_static_path(raw_path):
        clean = unquote(raw_path.split("?", 1)[0].split("#", 1)[0])
        parts = [p for p in clean.replace("\\", "/").split("/") if p]
        if not parts:
            return False
        if any(p.startswith(".") for p in parts):
            return True
        if parts[0].lower() == "backend":
            return True
        return False

    def translate_path(self, path):
        clean_path = unquote(path.split("?", 1)[0].split("#", 1)[0])
        if clean_path == "/flutter" or clean_path == "/flutter/":
            return os.path.join(FLUTTER_WEB_DIR, "index.html")
        if clean_path.startswith("/flutter/"):
            subpath = clean_path[len("/flutter/"):].replace("\\", "/")
            candidate = os.path.join(FLUTTER_WEB_DIR, subpath.lstrip("/").replace("/", os.sep))
            if not self._is_within_dir(FLUTTER_WEB_DIR, candidate):
                return os.path.join(FLUTTER_WEB_DIR, "__blocked_traversal__")
            return candidate
        return super().translate_path(path)

    def _send_json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body)

    def _read_json_body(self, max_bytes=None):
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            raise ValueError("Invalid Content-Length")
        if length < 0:
            raise ValueError("Invalid Content-Length")
        if max_bytes is not None and length > max_bytes:
            raise OverflowError("Request body too large")
        raw = self.rfile.read(length) if length > 0 else b"{}"
        return json.loads(raw.decode("utf-8"))

    def do_OPTIONS(self):
        self.send_response(200)
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def _check_static_allowed(self, parsed_path):
        if self._is_blocked_static_path(parsed_path):
            self.send_error(403, "Forbidden")
            return False
        clean_path = unquote(parsed_path)
        if clean_path.startswith("/flutter/"):
            subpath = clean_path[len("/flutter/"):].replace("\\", "/")
            candidate = os.path.join(FLUTTER_WEB_DIR, subpath.lstrip("/").replace("/", os.sep))
            if not self._is_within_dir(FLUTTER_WEB_DIR, candidate):
                self.send_error(403, "Forbidden")
                return False
            # Block dotfiles inside /flutter/ too
            parts = [p for p in subpath.split("/") if p]
            if any(p.startswith(".") for p in parts):
                self.send_error(403, "Forbidden")
                return False
        return True

    def do_HEAD(self):
        parsed = urlparse(self.path)
        if parsed.path in ("/api/habits", "/api/health", "/api/coach/status"):
            return super().do_HEAD()
        if not self._check_static_allowed(parsed.path):
            return
        return super().do_HEAD()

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

        if not self._check_static_allowed(parsed.path):
            return

        return super().do_GET()

    def do_POST(self):
        parsed = urlparse(self.path)

        if parsed.path == "/api/habits":
            try:
                raw_len = self.headers.get("Content-Length", "0")
                length = int(raw_len)
            except ValueError:
                self._send_json(400, {"error": "Invalid Content-Length"})
                return
            if length < 0:
                self._send_json(400, {"error": "Invalid Content-Length"})
                return
            if length > _HABITS_MAX_BYTES:
                self._send_json(413, {"error": "Request body too large"})
                return
            try:
                post_data = self.rfile.read(length)
                habits = json.loads(post_data.decode("utf-8"))
                if not isinstance(habits, list):
                    self._send_json(400, {"error": "Habits payload must be a JSON array"})
                    return
                with _HABITS_LOCK:
                    tmp_file = f"{DATA_FILE}.tmp"
                    with open(tmp_file, "w", encoding="utf-8") as f:
                        json.dump(habits, f, indent=2)
                    os.replace(tmp_file, DATA_FILE)
                self._send_json(200, {"ok": True})
            except Exception as e:
                self._send_json(400, {"error": f"Invalid JSON: {e}"})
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
            payload = self._read_json_body(max_bytes=_COACH_MAX_BYTES)
        except OverflowError:
            self._send_json(413, {"error": "Request body too large"})
            return
        except Exception as e:
            self._send_json(400, {"error": f"Invalid JSON: {e}"})
            return

        if not isinstance(payload, dict):
            self._send_json(400, {"error": "Request body must be a JSON object"})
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
            "generationConfig": {
                "maxOutputTokens": 250,
                "temperature": 0.8,
                "thinkingConfig": {"thinkingBudget": 0},
            },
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
        self.send_header("Access-Control-Allow-Origin", CORS_ORIGIN)
        super().end_headers()


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    with ThreadingServer((HOST, PORT), PeakMomentumHandler) as httpd:
        print(f"Serving PeakMomentum Web + Flutter on http://{HOST}:{PORT}", flush=True)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")
            httpd.server_close()
