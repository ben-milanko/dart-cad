"""Export the public source from a reviewed commit, without its history."""
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
dest = Path(sys.argv[1]).resolve()
dest.mkdir(parents=True, exist_ok=False)

# Only Git objects at HEAD. No developer notes, real drawings, credentials,
# release tooling, local build trees or untracked files.
include = [
    ".github/workflows/desktop-packages.yml",
    ".github/workflows/linux-flatpak.yml",
    ".fvmrc", ".gitignore", "LICENSE", "NOTICE", "README.md", "pubspec.yaml",
    "pubspec.lock", "doc/i18n.md", "doc/banner.png", "packages", "app",
]
def git(*args):
    return subprocess.check_output(["git", *args], cwd=root)

for record in git("ls-tree", "-rz", "HEAD", "--", *include).split(b"\0"):
    if not record:
        continue
    fields, name = record.decode().split("\t", 1)
    mode, kind, sha = fields.split()
    path = Path(name)
    if name.startswith(("app/fastlane/", "app/release-notes/", "app/store-listing.md")):
        continue
    if kind != "blob" or mode not in {"100644", "100755"}:
        raise ValueError(name)
    if path.suffix.lower() in {".dwg", ".dxf", ".dgn", ".pdf", ".p8", ".p12", ".jks", ".pem", ".keystore", ".mobileprovision"}:
        raise ValueError(name)
    target = dest / path
    target.parent.mkdir(exist_ok=True, parents=True)
    target.write_bytes(git("cat-file", "blob", sha))
    if mode == "100755":
        target.chmod(0o755)
