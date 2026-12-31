import http.server
import json
import os
import re
import socketserver
import threading
import time
import urllib.error
import urllib.request
from urllib.parse import unquote, urlparse

HOST = os.environ.get("HOST", "127.0.0.1")
PORT = int(os.environ.get("PORT", "8080"))
CORS_ORIGIN = os.environ.get("CORS_ORIGIN", "*")
PUBLIC_MODE = os.environ.get("PUBLIC_MODE", "true").strip().lower() not in (
    "0",
    "false",
    "no",
)
FIREBASE_PROJECT_ID = os.environ.get(
    "FIREBASE_PROJECT_ID", "peakmomentum-194c9"
).strip()
GEMINI_MODEL = (
    os.environ.get("GEMINI_MODEL", "gemini-3.5-flash-lite").strip()
    or "gemini-3.5-flash-lite"
)
if not re.fullmatch(r"[a-zA-Z0-9._-]+", GEMINI_MODEL):
    raise ValueError("Invalid GEMINI_MODEL value")

GEMINI_COACH_URL = (
    f"https://generativelanguage.googleapis.com/v1beta/models/"
    f"{GEMINI_MODEL}:generateContent"
)
GEMINI_TIMEOUT_SECS = 60

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.environ.get("DATA_DIR", os.path.join(ROOT_DIR, "backend"))
DATA_FILE = os.path.join(DATA_DIR, "habits.json")
FLUTTER_WEB_DIR = os.path.join(ROOT_DIR, "mobile", "build", "web")
_HABITS_MAX_BYTES = 1 * 1024 * 1024  # 1 MB
_COACH_MAX_BYTES = 64 * 1024  # 64 KB
_MAX_AUTH_HEADER_BYTES = 8192
_HABITS_LOCK = threading.Lock()

if not PUBLIC_MODE:
    os.makedirs(DATA_DIR, exist_ok=True)

COACH_SYSTEM_INSTRUCTION = (
    "You are Peak Coach, a direct, punchy, motivating habit coach inside the PeakMomentum app. "
    "Max 3 sentences. Use the user's data when helpful. Never give medical or mental-health diagnoses. "
    "If the user seems in crisis or talks about self-harm, respond with care and suggest talking to a "
    "trusted person or a local helpline."
)
_COACH_RATE_LOCK = threading.Lock()
_COACH_RATE_LOG = {}
_COACH_MAX_PER_HOUR = max(1, int(os.environ.get("COACH_MAX_PER_HOUR", "30")))

_AUTH_REQUEST_LOCK = threading.Lock()
_AUTH_REQUEST = None


class AuthServiceUnavailable(Exception):
    """Raised when Firebase ID token verification cannot run (missing lib or cert fetch error)."""


class InvalidAuthToken(Exception):
    """Raised when a caller provides a missing, malformed, expired, or invalid Firebase ID token."""


def _get_auth_request():
    global _AUTH_REQUEST
    with _AUTH_REQUEST_LOCK:
        if _AUTH_REQUEST is None:
            import requests
            from google.auth.transport import requests as google_requests

            _AUTH_REQUEST = google_requests.Request(session=requests.Session())
        return _AUTH_REQUEST


def verify_firebase_id_token(token):
    """Cryptographically verifies a Firebase Auth ID token and returns the user's UID."""
    if not FIREBASE_PROJECT_ID:
        raise AuthServiceUnavailable("FIREBASE_PROJECT_ID is not configured")
    try:
        from google.auth import exceptions as google_auth_exceptions
        from google.oauth2 import id_token as google_id_token
    except ImportError as e:
        raise AuthServiceUnavailable(f"google-auth unavailable: {e}") from e

    try:
        claims = google_id_token.verify_firebase_token(
            token,
            _get_auth_request(),
            audience=FIREBASE_PROJECT_ID,
        )
    except ValueError as e:
        raise InvalidAuthToken(str(e)) from e
    except google_auth_exceptions.TransportError as e:
        raise AuthServiceUnavailable(f"Failed to fetch Firebase certs: {e}") from e
    except Exception as e:
        raise InvalidAuthToken(f"Token verification failed: {e}") from e

    if not isinstance(claims, dict):
        raise InvalidAuthToken("Invalid token claims")
    uid = claims.get("sub") or claims.get("user_id")
    if not isinstance(uid, str) or not uid.strip() or len(uid) > 128:
        raise InvalidAuthToken("Token missing valid user ID")
    return uid.strip()


def _check_and_record_rate_limit(uid, now=None):
    """Sliding 1-hour per-user rate limit. Returns True if allowed, False if limited."""
    ts = time.time() if now is None else now
    with _COACH_RATE_LOCK:
        if len(_COACH_RATE_LOG) > 500:
            stale_keys = [
                k
                for k, vals in _COACH_RATE_LOG.items()
                if not vals or (ts - vals[-1] >= 3600)
            ]
            for k in stale_keys:
                _COACH_RATE_LOG.pop(k, None)

        timestamps = [t for t in _COACH_RATE_LOG.get(uid, []) if ts - t < 3600]
        if len(timestamps) >= _COACH_MAX_PER_HOUR:
            _COACH_RATE_LOG[uid] = timestamps
            return False
        timestamps.append(ts)
        _COACH_RATE_LOG[uid] = timestamps
        return True


def _build_gemini_payload(message, raw_history, ctx):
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

    # Always end with a user turn (required by Gemini 3.x+ models)
    contents.append({"role": "user", "parts": [{"text": user_text}]})

    if "2.5" in GEMINI_MODEL:
        generation_config = {
            "maxOutputTokens": 250,
            "temperature": 0.8,
            "thinkingConfig": {"thinkingBudget": 0},
        }
    else:
        # Gemini 3.5+ uses thinkingLevel and ignores custom temperature
        generation_config = {
            "maxOutputTokens": 512,
            "thinkingConfig": {"thinkingLevel": "MINIMAL"},
        }

    return {
        "systemInstruction": {"parts": [{"text": COACH_SYSTEM_INSTRUCTION}]},
        "contents": contents,
        "generationConfig": generation_config,
    }


def _extract_gemini_reply(resp_data):
    candidates = resp_data.get("candidates") or []
    if not candidates:
        return ""
    parts = ((candidates[0].get("content") or {}).get("parts")) or []
    return "".join(
        str(p.get("text", ""))
        for p in parts
        if isinstance(p, dict) and not p.get("thought")
    ).strip()


class PeakMomentumHandler(http.server.SimpleHTTPRequestHandler):
    server_version = "PeakMomentum"
    sys_version = ""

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
        if PUBLIC_MODE:
            return os.path.join(ROOT_DIR, "__disabled_public_mode__")
        clean_path = unquote(path.split("?", 1)[0].split("#", 1)[0])
        if clean_path == "/flutter" or clean_path == "/flutter/":
            return os.path.join(FLUTTER_WEB_DIR, "index.html")
        if clean_path.startswith("/flutter/"):
            subpath = clean_path[len("/flutter/"):].replace("\\", "/")
            candidate = os.path.join(
                FLUTTER_WEB_DIR, subpath.lstrip("/").replace("/", os.sep)
            )
            if not self._is_within_dir(FLUTTER_WEB_DIR, candidate):
                return os.path.join(FLUTTER_WEB_DIR, "__blocked_traversal__")
            return candidate
        return super().translate_path(path)

    def _send_json(self, status, payload, head_only=False):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if not head_only:
            self.wfile.write(body)

    def _send_not_found(self, head_only=False):
        self._send_json(404, {"error": "Not found"}, head_only=head_only)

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

    def _extract_bearer_token(self):
        auth_header = self.headers.get("Authorization", "")
        if not auth_header or len(auth_header) > _MAX_AUTH_HEADER_BYTES:
            return None
        parts = auth_header.strip().split(None, 1)
        if len(parts) != 2 or parts[0].lower() != "bearer":
            return None
        token = parts[1].strip()
        return token or None

    def _check_static_allowed(self, parsed_path):
        if PUBLIC_MODE:
            self._send_not_found()
            return False
        if self._is_blocked_static_path(parsed_path):
            self.send_error(403, "Forbidden")
            return False
        clean_path = unquote(parsed_path)
        if clean_path.startswith("/flutter/"):
            subpath = clean_path[len("/flutter/"):].replace("\\", "/")
            candidate = os.path.join(
                FLUTTER_WEB_DIR, subpath.lstrip("/").replace("/", os.sep)
            )
            if not self._is_within_dir(FLUTTER_WEB_DIR, candidate):
                self.send_error(403, "Forbidden")
                return False
            parts = [p for p in subpath.split("/") if p]
            if any(p.startswith(".") for p in parts):
                self.send_error(403, "Forbidden")
                return False
        return True

    def do_OPTIONS(self):
        parsed = urlparse(self.path)
        if PUBLIC_MODE and parsed.path not in (
            "/api/health",
            "/api/coach/status",
            "/api/coach",
        ):
            self._send_not_found()
            return
        self.send_response(204)
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header(
            "Access-Control-Allow-Headers", "Content-Type, Authorization"
        )
        self.end_headers()

    def do_HEAD(self):
        parsed = urlparse(self.path)
        if parsed.path == "/api/health":
            self._send_json(
                200,
                {"status": "healthy", "service": "PeakMomentum Coach API"},
                head_only=True,
            )
            return
        if parsed.path == "/api/coach/status":
            configured = bool(os.environ.get("GEMINI_API_KEY", "").strip())
            self._send_json(
                200,
                {"configured": configured, "authRequired": True},
                head_only=True,
            )
            return
        if PUBLIC_MODE:
            self._send_not_found(head_only=True)
            return
        if parsed.path == "/api/habits":
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            return
        if not self._check_static_allowed(parsed.path):
            return
        return super().do_HEAD()

    def do_GET(self):
        parsed = urlparse(self.path)
        if parsed.path == "/api/health":
            self._send_json(
                200, {"status": "healthy", "service": "PeakMomentum Coach API"}
            )
            return

        if parsed.path == "/api/coach/status":
            configured = bool(os.environ.get("GEMINI_API_KEY", "").strip())
            self._send_json(200, {"configured": configured, "authRequired": True})
            return

        # Public hosting exposes ONLY health check and coach API.
        if PUBLIC_MODE:
            self._send_not_found()
            return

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

        if not self._check_static_allowed(parsed.path):
            return

        return super().do_GET()

    def do_POST(self):
        parsed = urlparse(self.path)

        if parsed.path == "/api/coach":
            self._handle_coach()
            return

        if not PUBLIC_MODE and parsed.path == "/api/habits":
            self._handle_habits_post()
            return

        self._send_not_found()

    def _handle_habits_post(self):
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
                self._send_json(
                    400, {"error": "Habits payload must be a JSON array"}
                )
                return
            with _HABITS_LOCK:
                tmp_file = f"{DATA_FILE}.tmp"
                with open(tmp_file, "w", encoding="utf-8") as f:
                    json.dump(habits, f, indent=2)
                os.replace(tmp_file, DATA_FILE)
            self._send_json(200, {"ok": True})
        except Exception as e:
            self._send_json(400, {"error": f"Invalid JSON: {e}"})

    def _handle_coach(self):
        # 1. Require a valid Firebase ID token before reading body or touching quota
        token = self._extract_bearer_token()
        if not token:
            self._send_json(401, {"error": "Authentication required"})
            return

        try:
            uid = verify_firebase_id_token(token)
        except InvalidAuthToken:
            self._send_json(
                401, {"error": "Invalid or expired authentication token"}
            )
            return
        except AuthServiceUnavailable:
            self._send_json(
                503, {"error": "Authentication service temporarily unavailable"}
            )
            return

        # 2. Ensure Gemini API key is configured before consuming a rate-limit slot
        api_key = os.environ.get("GEMINI_API_KEY", "").strip()
        if not api_key:
            self._send_json(503, {"error": "Coach not configured"})
            return

        # 3. Validate JSON body before consuming a rate-limit slot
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

        # 4. Enforce per-user (Firebase UID) sliding hourly rate limit
        if not _check_and_record_rate_limit(uid):
            self._send_json(429, {"error": "Rate limit exceeded"})
            return

        req_body = json.dumps(
            _build_gemini_payload(
                message=message,
                raw_history=payload.get("history") or [],
                ctx=payload.get("context") or {},
            )
        ).encode("utf-8")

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
            with urllib.request.urlopen(req, timeout=GEMINI_TIMEOUT_SECS) as resp:
                resp_data = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            self._send_json(502, {"error": f"Upstream error ({e.code})"})
            return
        except Exception as e:
            self._send_json(
                504 if "timed out" in str(e).lower() else 502,
                {"error": "Failed to reach Gemini"},
            )
            return

        reply = _extract_gemini_reply(resp_data)
        if not reply:
            self._send_json(502, {"error": "Empty reply from Gemini"})
            return

        self._send_json(200, {"reply": reply})

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Access-Control-Allow-Origin", CORS_ORIGIN)
        super().end_headers()


class ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    mode = "public coach-only" if PUBLIC_MODE else "local dev"
    with ThreadingServer((HOST, PORT), PeakMomentumHandler) as httpd:
        print(
            f"PeakMomentum ({mode}, model={GEMINI_MODEL}) listening on http://{HOST}:{PORT}",
            flush=True,
        )
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")
            httpd.server_close()
