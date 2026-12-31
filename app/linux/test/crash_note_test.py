"""Run each fatal signal in a separate child. No core file is needed."""
import getpass
import re
import resource
import signal
import subprocess
import sys
import tempfile
from pathlib import Path

resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
with tempfile.TemporaryDirectory(prefix="ExampleUser-") as root:
    drawing = Path(root, "confidential-drawing.dwg")
    drawing.write_bytes(b"AC1032\nprivate-document-marker\n".ljust(4096))
    for mode, sig in [("segv", signal.SIGSEGV), ("thread", signal.SIGSEGV),
                      ("abort", signal.SIGABRT)]:
        note = Path(root, mode)
        child = subprocess.run([sys.argv[1], mode, note, drawing], capture_output=True, timeout=10)
        assert child.returncode == -sig, (mode, child.returncode)
        assert child.stderr == b"chained", mode
        body = note.read_bytes()
        header = (b"DartCAD crash note 1\nApp: 0.1.2 (4), Snap\n"
                  b"System: Linux 6.8.1, x64\nGraphics: unknown\nStopped: " +
                  sig.name.encode() + b"\nWhere:")
        assert len(body) <= 4096 and body.startswith(header), mode
        assert re.fullmatch(
            rb"(?:\n(?:other|dartcad|[a-zA-Z0-9_.+-]{1,64}\.so(?:\.\d{1,4}){0,4})"
            rb"\+0x(?:0|[1-9a-f][0-9a-f]{0,7})){1,32}", body[len(header):]), mode
        if mode != "abort":
            assert body[len(header):].startswith(b"\ndartcad+0x")
        for secret in (str(drawing), drawing.name, getpass.getuser(), "ExampleUser",
                       "private-stack-marker", "private-heap-marker", "private-document-marker"):
            for encoding in ("utf-8", "utf-16le", "utf-16be"):
                assert secret.encode(encoding) not in body, mode
        print(mode, sig.name, "passed")
