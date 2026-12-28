"""Send every page of the site's sitemaps to IndexNow (Bing, Yandex and others).

Content changes are reported by the site itself as they are published. This
script is for the first setup and for a deploy that changed many pages at once:

    python3 ops/indexnow/submit_sitemap.py            # sends
    python3 ops/indexnow/submit_sitemap.py --dry-run  # only counts
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections.abc import Callable
from html import unescape
from pathlib import Path
from urllib.request import Request, urlopen

CONFIG_PATH = Path(__file__).resolve().parents[2] / "services/web/lib/indexnow.json"
BATCH_SIZE = 10_000
MAX_SITEMAPS = 500
USER_AGENT = "iqro-indexnow/1.0"

Fetch = Callable[[str], str]


def fetch_text(url: str) -> str:
    request = Request(url, headers={"User-Agent": USER_AGENT})
    with urlopen(request, timeout=60) as response:
        return str(response.read().decode("utf-8"))


def sitemap_urls(origin: str, fetch: Fetch = fetch_text) -> list[str]:
    """Pages of every sitemap robots.txt names, nested indexes included."""

    robots = fetch(f"{origin}/robots.txt")
    queue = re.findall(r"(?im)^sitemap:\s*(\S+)", robots)
    seen: set[str] = set()
    pages: dict[str, None] = {}
    while queue:
        sitemap = queue.pop()
        if sitemap in seen or not sitemap.startswith(f"{origin}/"):
            continue
        if len(seen) >= MAX_SITEMAPS:
            raise RuntimeError("Too many sitemaps.")
        seen.add(sitemap)
        body = fetch(sitemap)
        locations = [unescape(item) for item in re.findall(r"<loc>([^<]+)</loc>", body)]
        if "<sitemapindex" in body:
            queue.extend(locations)
        else:
            pages.update(
                (item, None) for item in locations if item.startswith(f"{origin}/")
            )
    return list(pages)


def batches(urls: list[str], config: dict[str, str]) -> list[dict[str, object]]:
    origin = f"https://{config['host']}"
    return [
        {
            "host": config["host"],
            "key": config["key"],
            "keyLocation": f"{origin}/{config['key']}.txt",
            "urlList": urls[start : start + BATCH_SIZE],
        }
        for start in range(0, len(urls), BATCH_SIZE)
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    origin = f"https://{config['host']}"
    key = fetch_text(f"{origin}/{config['key']}.txt").strip()
    if key != config["key"]:
        print("The key file on the site does not match the key.", file=sys.stderr)
        return 1

    urls = sitemap_urls(origin)
    print(f"{len(urls)} pages found in the sitemaps.")
    if args.dry_run:
        return 0
    for payload in batches(urls, config):
        request = Request(
            config["endpoint"],
            data=json.dumps(payload).encode(),
            method="POST",
            headers={
                "Content-Type": "application/json; charset=utf-8",
                "User-Agent": USER_AGENT,
            },
        )
        with urlopen(request, timeout=60) as response:
            count = len(payload["urlList"])  # type: ignore[arg-type]
            print(f"IndexNow accepted {count} pages: HTTP {response.status}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
