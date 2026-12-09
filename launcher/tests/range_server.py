"""Local HTTP fixture with strict Range responses for launcher CI."""
import argparse
import http.server
import re
import shutil
import threading
import time
from pathlib import Path

class Handler(http.server.SimpleHTTPRequestHandler):
    stalled = set()
    lock = threading.Lock()
    def send_head(self):
        value = self.headers.get("Range")
        if not value:
            self.remaining = None
            return super().send_head()
        path = Path(self.translate_path(self.path))
        if not path.is_file():
            self.send_error(404)
            return None
        total = path.stat().st_size
        match = re.fullmatch(r"bytes=(\d+)-(\d+)", value)
        if not match:
            self.send_error(416)
            return None
        first, last = map(int, match.groups())
        if not 0 <= first <= last < total:
            self.send_error(416)
            return None
        f = path.open("rb")
        f.seek(first)
        self.remaining = last-first+1
        self.send_response(206)
        self.send_header("Content-Length", str(self.remaining))
        self.send_header("Content-Range", f"bytes {first}-{last}/{total}")
        self.end_headers()
        # Simulate one stalled non-probe segment on the large fixture.
        if total > 8388608 and first == 0 and last > 0:
            key = (str(path), first, last)
            with self.lock:
                stall = key not in self.stalled
                self.stalled.add(key)
            if stall:
                time.sleep(2.5)
        return f

    def copyfile(self, source, outputfile):
        if self.remaining is None:
            return shutil.copyfileobj(source, outputfile)
        while self.remaining:
            block = source.read(min(262144, self.remaining))
            if not block:
                break
            outputfile.write(block)
            self.remaining -= len(block)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("port", type=int)
    parser.add_argument("directory")
    args = parser.parse_args()
    from functools import partial
    http.server.ThreadingHTTPServer(("127.0.0.1", args.port), partial(Handler, directory=args.directory)).serve_forever()
