#!/usr/bin/env python3
"""Host-side helper for LoopUITests: the test process runs inside the simulator and cannot
run simctl, so it asks this server to reinstall Loop before each scenario.

usage: uitest-host.py <udid> <Loop.app> <port>
"""
import http.server, subprocess, sys, plistlib, os

udid, app, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
bundle_id = plistlib.load(open(os.path.join(app, "Info.plist"), "rb"))["CFBundleIdentifier"]


def simctl(*args):
    return subprocess.run(["xcrun", "simctl", *args], capture_output=True, text=True)


class Handler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path == "/reset":
            simctl("terminate", udid, bundle_id)
            simctl("uninstall", udid, bundle_id)
            r = simctl("install", udid, app)
            ok = r.returncode == 0
            self.send_response(200 if ok else 500)
            self.end_headers()
            self.wfile.write((bundle_id if ok else r.stderr).encode())
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, fmt, *args):
        sys.stderr.write("uitest-host: " + fmt % args + "\n")


http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
