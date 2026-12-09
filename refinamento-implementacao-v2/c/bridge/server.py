#!/usr/bin/env python3
"""
Ponte local burra: HTML → HTTP → Main CLI (--cli).
Não implementa regras BlaBlaCar; não chama .h de módulos.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "ui"
_CLI_NAME = "blablacar_cli.exe" if os.name == "nt" else "blablacar_cli"
HOST = "127.0.0.1"
PORT = 8765

_cli_proc: subprocess.Popen | None = None
_cli_lock = threading.RLock()


def cli_path() -> Path:
    env = os.environ.get("BLABLACAR_CLI")
    if env:
        return Path(env)
    for candidate in (ROOT / "out" / _CLI_NAME, ROOT / _CLI_NAME):
        if candidate.exists():
            return candidate
    return ROOT / "out" / _CLI_NAME


def ensure_cli() -> subprocess.Popen:
    """Assumes caller holds _cli_lock (or uses RLock)."""
    global _cli_proc
    if _cli_proc is not None and _cli_proc.poll() is None:
        return _cli_proc
    path = cli_path()
    if not path.exists():
        raise FileNotFoundError(
            f"CLI não encontrado: {path}. Compile com scripts/build.ps1 primeiro."
        )
    _cli_proc = subprocess.Popen(
        [str(path), "--cli"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        bufsize=1,
    )
    return _cli_proc


def call_op(op: str, args: list) -> dict:
    payload = json.dumps({"op": op, "args": args}, separators=(",", ":"))
    with _cli_lock:
        proc = ensure_cli()
        assert proc.stdin and proc.stdout
        proc.stdin.write(payload + "\n")
        proc.stdin.flush()
        line = proc.stdout.readline()
        if not line:
            raise RuntimeError("CLI encerrou sem resposta.")
        return json.loads(line)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))

    def _cors(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def _json(self, code: int, obj: dict) -> None:
        body = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self._cors()
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _file(self, path: Path, content_type: str) -> None:
        data = path.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self._cors()
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_GET(self) -> None:
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            self._file(UI_DIR / "index.html", "text/html; charset=utf-8")
            return
        if path == "/product.js":
            self._file(UI_DIR / "product.js", "application/javascript; charset=utf-8")
            return
        if path == "/styles.css":
            self._file(UI_DIR / "styles.css", "text/css; charset=utf-8")
            return
        if path == "/health":
            self._json(200, {"ok": True, "cli": str(cli_path())})
            return
        self._json(404, {"error": "not_found"})

    def do_POST(self) -> None:
        path = urlparse(self.path).path
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length else b"{}"
        try:
            body = json.loads(raw.decode("utf-8") or "{}")
        except json.JSONDecodeError:
            self._json(400, {"report": "failed", "error": "bad_json"})
            return

        if path == "/op":
            op = body.get("op")
            args = body.get("args", [])
            if not isinstance(op, str) or not isinstance(args, list):
                self._json(400, {"report": "failed", "error": "bad_request"})
                return
            try:
                result = call_op(op, args)
                self._json(200, result)
            except Exception as exc:  # noqa: BLE001 — ponte burra, devolve erro
                self._json(500, {"report": "failed", "error": str(exc)})
            return

        if path == "/reset":
            try:
                result = call_op("reset", [])
                self._json(200, result)
            except Exception as exc:  # noqa: BLE001
                self._json(500, {"report": "failed", "error": str(exc)})
            return

        self._json(404, {"error": "not_found"})


def main() -> None:
    if not UI_DIR.exists():
        print(f"UI não encontrada: {UI_DIR}", file=sys.stderr)
        sys.exit(1)
    print(f"UI: http://{HOST}:{PORT}/")
    print(f"CLI: {cli_path()}")
    print("A UI só chama o Main/CLI da fachada (burra).")
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nencerrando...")
    finally:
        global _cli_proc
        if _cli_proc and _cli_proc.poll() is None:
            _cli_proc.terminate()


if __name__ == "__main__":
    main()
