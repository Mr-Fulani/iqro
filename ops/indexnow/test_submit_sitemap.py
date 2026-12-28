from __future__ import annotations

import json
import unittest

from ops.indexnow.submit_sitemap import BATCH_SIZE, CONFIG_PATH, batches, sitemap_urls

ORIGIN = "https://iqro.forum"
PAGES = {
    f"{ORIGIN}/robots.txt": (
        f"User-Agent: *\nSitemap: {ORIGIN}/sitemap.xml\n"
        f"Sitemap: {ORIGIN}/sitemaps/quran/sitemap.xml\n"
        "Sitemap: https://elsewhere.example/sitemap.xml\n"
    ),
    f"{ORIGIN}/sitemap.xml": (
        f"<urlset><url><loc>{ORIGIN}/ru</loc></url>"
        f"<url><loc>{ORIGIN}/en/dua?a=1&amp;b=2</loc></url>"
        "<url><loc>https://elsewhere.example/x</loc></url></urlset>"
    ),
    f"{ORIGIN}/sitemaps/quran/sitemap.xml": (
        f"<sitemapindex><sitemap><loc>{ORIGIN}/sitemaps/quran/a/1/sitemap.xml</loc>"
        "</sitemap></sitemapindex>"
    ),
    f"{ORIGIN}/sitemaps/quran/a/1/sitemap.xml": (
        f"<urlset><url><loc>{ORIGIN}/ru/quran/a/surah/1</loc></url>"
        f"<url><loc>{ORIGIN}/ru</loc></url></urlset>"
    ),
}


class SubmitSitemapTest(unittest.TestCase):
    def test_walks_nested_sitemaps_of_the_site_only(self) -> None:
        urls = sitemap_urls(ORIGIN, PAGES.__getitem__)
        self.assertCountEqual(
            urls,
            [f"{ORIGIN}/ru", f"{ORIGIN}/en/dua?a=1&b=2", f"{ORIGIN}/ru/quran/a/surah/1"],
        )

    def test_batches_carry_the_key_and_its_location(self) -> None:
        config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
        urls = [f"{ORIGIN}/ru/{index}" for index in range(BATCH_SIZE + 1)]
        first, second = batches(urls, config)
        self.assertEqual(first["host"], "iqro.forum")
        self.assertEqual(first["keyLocation"], f"{ORIGIN}/{config['key']}.txt")
        self.assertEqual(len(first["urlList"]), BATCH_SIZE)  # type: ignore[arg-type]
        self.assertEqual(second["urlList"], [urls[-1]])

    def test_key_is_a_valid_indexnow_key(self) -> None:
        config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
        self.assertRegex(config["key"], r"^[A-Za-z0-9-]{8,128}$")


if __name__ == "__main__":
    unittest.main()
