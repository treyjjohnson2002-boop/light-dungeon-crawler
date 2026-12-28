#!/usr/bin/env python3
"""
Local Wi-Fi server for launching Light Dungeon Crawler on your iPhone.

Usage:
  python3 tools/serve_iphone_lan.py              # serves builds/web on port 8080
  python3 tools/serve_iphone_lan.py --port 8443  # custom port
  python3 tools/serve_iphone_lan.py --coop       # add COOP/COEP headers (only if exported with Godot 4.2 threads)
"""

import argparse
import http.server
import mimetypes
import os
import socket
import socketserver
import sys

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_DIR = os.path.join(ROOT_DIR, "builds", "web")


def detect_lan_ip() -> str:
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("8.8.8.8", 80))
            return s.getsockname()[0]
    except OSError:
        return "127.0.0.1"


def make_handler(directory: str, enable_coop: bool):
    class GodotPWAHandler(http.server.SimpleHTTPRequestHandler):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=directory, **kwargs)

        def end_headers(self):
            self.send_header("Cache-Control", "no-cache")
            if enable_coop:
                self.send_header("Cross-Origin-Opener-Policy", "same-origin")
                self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
            super().end_headers()

    return GodotPWAHandler


def main() -> int:
    parser = argparse.ArgumentParser(description="Serve the iPhone PWA build over local Wi-Fi.")
    parser.add_argument("--dir", default=DEFAULT_DIR, help="Directory containing exported index.html")
    parser.add_argument("--port", type=int, default=8080, help="Port to listen on (default: 8080)")
    parser.add_argument(
        "--coop",
        action="store_true",
        help="Add COOP/COEP headers (needed only for threaded Godot 4.2 web exports over HTTPS)",
    )
    args = parser.parse_args()

    if not os.path.isfile(os.path.join(args.dir, "index.html")):
        print(f"Error: {os.path.join(args.dir, 'index.html')} not found.")
        print("Export the 'Web (iPhone PWA)' preset first (run ./tools/build_iphone_web.sh or Godot -> Project -> Export).")
        return 1

    mimetypes.add_type("application/wasm", ".wasm")
    mimetypes.add_type("application/octet-stream", ".pck")
    mimetypes.add_type("application/manifest+json", ".webmanifest")

    lan_ip = detect_lan_ip()
    url = f"http://{lan_ip}:{args.port}/"

    socketserver.TCPServer.allow_reuse_address = True
    handler = make_handler(args.dir, args.coop)
    with socketserver.TCPServer(("0.0.0.0", args.port), handler) as httpd:
        print("=" * 62)
        print("  Light Dungeon Crawler — iPhone Wi-Fi Launcher")
        print("=" * 62)
        print(f"  Serving:  {args.dir}")
        print(f"  iPhone:   {url}")
        print(f"  Local:    http://localhost:{args.port}/")
        print("-" * 62)
        print("  On your iPhone (same Wi-Fi):")
        print(f"    1. Open Safari and go to {url}")
        print("    2. Tap Share -> Add to Home Screen")
        print("    3. Launch from your Home Screen & rotate to Landscape!")
        print("=" * 62)
        print("  Press Ctrl+C to stop.")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nServer stopped.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
