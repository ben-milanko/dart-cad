#!/usr/bin/env python3
"""Check the DartCAD site's SEO basics and links, and build sitemap.xml.

Source-only (stdlib, no network). From the repository root:

    python3 tool/site/seo.py                  # check pages, links, robots, sitemap
    python3 tool/site/seo.py --write-sitemap  # regenerate site/sitemap.xml

Checks: every indexable page has one https://dart-cad.com canonical that its
clean URL serves, a title, a description, one H1 and matching og:url; local
links, fragments and assets resolve; every indexable page is reachable from
the home page; robots.txt allows the pages and names the sitemap; the
sitemap lists exactly the indexable pages; the 404 page is noindex and only
uses root-absolute links. lastmod is each page's latest Git commit date
(today for an uncommitted page).
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from datetime import date
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import urljoin, urlsplit
import xml.etree.ElementTree as ET

ORIGIN = "https://dart-cad.com"
HOSTS = {"dart-cad.com", "www.dart-cad.com"}
NS = "http://www.sitemaps.org/schemas/sitemap/0.9"
SITE = Path(__file__).resolve().parents[2] / "site"


class Page(HTMLParser):
    def __init__(self, text):
        super().__init__()
        self.in_head = self.in_title = False
        self.title = self.description = self.robots = self.og_url = ""
        self.canonicals, self.links, self.assets, self.ids = [], [], [], set()
        self.h1 = 0
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        a = {k: v or "" for k, v in attrs}
        if "id" in a:
            self.ids.add(a["id"])
        if tag == "head":
            self.in_head = True
        if tag == "title":
            self.in_title = True
        if tag == "h1":
            self.h1 += 1
        if tag == "meta":
            name = a.get("name", "").lower()
            if name == "description":
                self.description = a.get("content", "")
            if name == "robots":
                self.robots += " " + a.get("content", "")
            if a.get("property") == "og:url":
                self.og_url = a.get("content", "")
            if a.get("property") in ("og:image",) or name == "twitter:image":
                self.assets.append(a.get("content", ""))
        if tag == "link":
            rel = a.get("rel", "").split()
            if "canonical" in rel:
                self.canonicals.append(a.get("href", ""))
            elif not {"preconnect", "dns-prefetch"} & set(rel):
                self.assets.append(a.get("href", ""))
        if tag in ("img", "script", "source") and a.get("src"):
            self.assets.append(a["src"])
        if tag == "a" and a.get("href"):
            self.links.append(a["href"])

    def handle_endtag(self, tag):
        if tag == "head":
            self.in_head = False
        if tag == "title":
            self.in_title = False

    def handle_data(self, data):
        if self.in_title:
            self.title += data


class Site:
    def __init__(self, root=SITE):
        self.root = Path(root).resolve()
        self.errors = []
        hosting = json.loads((self.root / "firebase.json").read_text())["hosting"]
        self.expect(hosting.get("cleanUrls") is True, "firebase.json: cleanUrls must be true")
        self.expect(hosting.get("trailingSlash") is False, "firebase.json: trailingSlash must be false")
        self.ignore = hosting.get("ignore", [])
        self.parsed = {}   # file -> Page
        self.pages = {}    # canonical url -> file
        for path in sorted(self.root.rglob("*.html")):
            if not self.published(path):
                continue
            page = Page(path.read_text(encoding="utf-8"))
            self.parsed[path] = page
            label = path.relative_to(self.root).as_posix()
            if re.search(r"\bnoindex\b", page.robots):
                self.expect(not page.canonicals, f"{label}: noindex page must not declare a canonical")
                continue
            self.expect(len(page.canonicals) == 1, f"{label}: needs exactly one canonical")
            if not page.canonicals:
                continue
            url = page.canonicals[0]
            want = ORIGIN + ("/" if label == "index.html" else "/" + label[:-5])
            self.expect(url == want, f"{label}: canonical {url!r} should be {want!r}")
            self.expect(page.og_url in ("", url), f"{label}: og:url {page.og_url!r} != canonical")
            self.expect(page.title.strip() and page.description.strip(), f"{label}: missing title or description")
            self.expect(page.h1 == 1, f"{label}: needs exactly one <h1> (has {page.h1})")
            self.expect(len(page.title) <= 75, f"{label}: title longer than 75 characters")
            self.expect(len(page.description) <= 200, f"{label}: description longer than 200 characters")
            self.pages[url] = path
        self.expect(ORIGIN + "/" in self.pages, "home page must be indexable")
        nf = self.root / "404.html"
        self.expect(nf.exists(), "404.html is missing")
        if nf.exists():
            p = self.parsed[nf]
            self.expect("noindex" in p.robots, "404.html must be noindex")
            for ref in p.links + p.assets:
                self.expect(not urlsplit(ref).scheme == "" or ref.startswith(("/", "#", "mailto:")),
                            f"404.html: relative link {ref!r} breaks at nested paths; use a root-absolute one")
        self.check_links()
        self.check_robots()

    def expect(self, ok, message):
        if not ok:
            self.errors.append(message)

    def published(self, path):
        rel = path.relative_to(self.root).as_posix()
        if any(part.startswith(".") for part in rel.split("/")):
            return False
        from fnmatch import fnmatchcase
        return not any(fnmatchcase(rel, pat) for pat in self.ignore)

    def resolve(self, base_file, ref):
        """A local reference as (file or None, fragment), or None for external."""
        rel = base_file.relative_to(self.root).as_posix()
        base = ORIGIN + "/" + ("" if rel == "index.html" else rel.removesuffix(".html"))
        parts = urlsplit(urljoin(base, ref))
        if parts.scheme not in ("http", "https") or parts.hostname not in HOSTS:
            return None
        path = parts.path
        if path in ("", "/"):
            target = self.root / "index.html"
        else:
            target = self.root / path.lstrip("/")
            if not target.suffix and (self.root / (path.lstrip("/") + ".html")).exists():
                target = self.root / (path.lstrip("/") + ".html")
        return (target if target.is_file() and self.published(target) else None), parts.fragment, parts

    def check_links(self):
        edges = {}
        for path, page in self.parsed.items():
            label = path.relative_to(self.root).as_posix()
            out = edges.setdefault(path, set())
            for ref in page.links:
                r = self.resolve(path, ref)
                if r is None:
                    continue
                target, frag, parts = r
                self.expect(target is not None, f"{label}: broken link {ref!r}")
                if target is None:
                    continue
                self.expect(parts.hostname == "dart-cad.com" or not ref.startswith("http"),
                            f"{label}: link uses the www host: {ref!r}")
                self.expect(not parts.path.endswith(".html"), f"{label}: link to {ref!r} should use the clean URL")
                if target.suffix == ".html":
                    out.add(target)
                    if frag:
                        self.expect(frag in self.parsed[target].ids, f"{label}: {ref!r}: no id {frag!r} on the target")
            for ref in page.assets:
                r = self.resolve(path, ref)
                if r is not None:
                    self.expect(r[0] is not None, f"{label}: missing asset {ref!r}")
        # Reachability from the home page.
        home = self.root / "index.html"
        seen, queue = set(), [home]
        while queue:
            p = queue.pop()
            if p not in seen:
                seen.add(p)
                queue.extend(edges.get(p, ()))
        for url, path in self.pages.items():
            self.expect(path in seen, f"{url} is not linked from the home page")

    def check_robots(self):
        text = (self.root / "robots.txt").read_text()
        self.expect(f"Sitemap: {ORIGIN}/sitemap.xml" in text, "robots.txt must name the sitemap")
        for line in text.splitlines():
            field, _, value = line.partition(":")
            if field.strip().lower() == "disallow" and value.strip():
                for url in self.pages:
                    self.expect(not urlsplit(url).path.startswith(value.strip()), f"robots.txt blocks {url}")

    def sitemap(self):
        ET.register_namespace("", NS)
        root = ET.Element(f"{{{NS}}}urlset")
        repo = self.root.parent
        for url, path in sorted(self.pages.items()):
            rel = path.relative_to(repo).as_posix()
            stamp = ""
            try:
                dirty = subprocess.check_output(["git", "status", "--porcelain", "--", rel], cwd=repo, text=True)
                if not dirty:
                    stamp = subprocess.check_output(["git", "log", "-1", "--format=%cs", "--", rel],
                                                    cwd=repo, text=True).strip()
            except (OSError, subprocess.CalledProcessError):
                pass
            entry = ET.SubElement(root, f"{{{NS}}}url")
            ET.SubElement(entry, f"{{{NS}}}loc").text = url
            ET.SubElement(entry, f"{{{NS}}}lastmod").text = stamp or date.today().isoformat()
        ET.indent(root, space="  ")
        return ET.tostring(root, encoding="utf-8", xml_declaration=True) + b"\n"

    def check_sitemap(self):
        path = self.root / "sitemap.xml"
        if not path.exists():
            self.errors.append("sitemap.xml is missing; run with --write-sitemap")
            return
        locs = {e.text for e in ET.parse(path).getroot().iter(f"{{{NS}}}loc")}
        self.expect(locs == set(self.pages),
                    f"sitemap.xml is stale (has {sorted(locs)}, pages are {sorted(self.pages)}); run with --write-sitemap")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--write-sitemap", action="store_true", help="regenerate site/sitemap.xml")
    args = parser.parse_args()
    site = Site()
    if args.write_sitemap:
        (site.root / "sitemap.xml").write_bytes(site.sitemap())
        print("[ok] wrote sitemap.xml")
    site.check_sitemap()
    if site.errors:
        for e in site.errors:
            print("[fail]", e, file=sys.stderr)
        return 1
    print(f"[ok] {len(site.pages)} indexable pages, {len(site.parsed)} HTML files: "
          "canonicals, metadata, links, fragments, assets, reachability, robots, sitemap")
    return 0


if __name__ == "__main__":
    sys.exit(main())
