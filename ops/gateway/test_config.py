from __future__ import annotations

import re
import unittest
from pathlib import Path

CONFIG = Path(__file__).with_name("default.conf")
DOCKERFILE = Path(__file__).with_name("Dockerfile")
SECURITY_HEADERS = Path(__file__).with_name("security-headers.conf")
PRODUCTION_COMPOSE = CONFIG.parents[2] / "compose.production.yaml"
NEXT_CONFIG = CONFIG.parents[2] / "services" / "web" / "next.config.mjs"
PRODUCTION_CADDYFILE = CONFIG.parents[1] / "production" / "Caddyfile"
STAGING_CADDYFILE = CONFIG.parents[1] / "staging" / "Caddyfile"


def _font_sources(policy: str) -> set[str]:
    match = re.search(r"font-src ([^;\"]+)", policy)
    if match is None:
        raise AssertionError("font-src directive is missing")
    return set(match.group(1).split())


def _directive_sources(policy: str, directive: str) -> set[str]:
    match = re.search(rf"{directive} ([^;\"]+)", policy)
    if match is None:
        raise AssertionError(f"{directive} directive is missing")
    return set(match.group(1).split())


class GatewayConfigTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.config = CONFIG.read_text(encoding="utf-8")

    def test_docker_dns_refreshes_backend_and_web_upstreams(self) -> None:
        self.assertIn("resolver 127.0.0.11 valid=5s ipv6=off;", self.config)
        self.assertIn("zone quran_backend 64k;", self.config)
        self.assertIn("server backend:8000 resolve;", self.config)
        self.assertIn("zone quran_web 64k;", self.config)
        self.assertIn("server web:3000 resolve;", self.config)

    def test_idle_upstream_connections_fit_api_slots_and_close_first(self) -> None:
        dockerfile = DOCKERFILE.read_text(encoding="utf-8")
        compose = PRODUCTION_COMPOSE.read_text(encoding="utf-8")
        workers = int(re.search(r"worker_processes (\d+);", dockerfile).group(1))
        keepalive = int(re.search(r"upstream quran_backend \{[^}]*keepalive (\d+);", self.config).group(1))
        api_workers = int(re.search(r"GUNICORN_WORKERS: \$\{GUNICORN_WORKERS:-(\d+)\}", compose).group(1))
        api_slots = int(
            re.search(
                r"API_MAX_CONCURRENT_REQUESTS_PER_WORKER: \$\{API_MAX_CONCURRENT_REQUESTS_PER_WORKER:-(\d+)\}",
                compose,
            ).group(1)
        )
        self.assertLessEqual(workers * keepalive, api_workers * api_slots // 2)
        self.assertEqual(self.config.count("keepalive_timeout 4s;"), 2)

    def test_logs_go_to_docker_as_json_with_a_shared_request_id(self) -> None:
        dockerfile = DOCKERFILE.read_text(encoding="utf-8")
        self.assertIn("access_log /dev/stdout quran_json;", self.config)
        self.assertIn("log_format quran_json escape=json", self.config)
        for field in ("$request_time", "$upstream_cache_status", "$quran_request_id"):
            self.assertIn(field, self.config)
        self.assertIn("error_log /dev/stderr warn;", dockerfile)
        self.assertEqual(
            self.config.count("proxy_set_header X-Request-ID $quran_request_id;"),
            self.config.count("proxy_set_header Host $host;"),
        )

    def test_public_cache_is_bounded_and_varies_by_cors_and_representation(self) -> None:
        self.assertIn("keys_zone=quran_public_api:4m", self.config)
        self.assertIn("max_size=24m", self.config)
        self.assertIn("$http_origin|accept=$http_accept", self.config)
        self.assertIn("$quran_public_api_authorization_bypass", self.config)
        self.assertIn("$quran_public_api_cookie_bypass", self.config)
        self.assertIn("$quran_public_api_response_no_cache", self.config)
        self.assertIn("proxy_cache_lock on;", self.config)
        self.assertIn("proxy_cache_convert_head off;", self.config)

    def test_public_cache_has_authenticated_wildcard_purge(self) -> None:
        self.assertIn("nginx-mod-http-cache-purge", DOCKERFILE.read_text(encoding="utf-8"))
        self.assertIn("auth_request /internal/cache/purge-auth;", self.config)
        self.assertIn(
            "proxy_cache_purge PURGE purge_all from all;",
            self.config,
        )
        self.assertIn(
            "proxy_pass http://quran_backend/api/v1/internal/gateway-cache-purge-auth;",
            self.config,
        )
        self.assertIn("proxy_set_header X-Forwarded-Proto https;", self.config)
        self.assertIn(
            "DJANGO_ALLOWED_HOSTS: ${DJANGO_ALLOWED_HOSTS:?Set DJANGO_ALLOWED_HOSTS in the production env file},gateway,backend",
            PRODUCTION_COMPOSE.read_text(encoding="utf-8"),
        )

    def test_generic_api_proxy_remains_uncached(self) -> None:
        generic_api = self.config.split("location /api/ {", maxsplit=1)[1].split(
            "location /admin/ {", maxsplit=1
        )[0]
        self.assertNotIn("proxy_cache ", generic_api)

    def test_admin_surah_uploads_stream_to_a_disk_backed_backend(self) -> None:
        route = self.config.split(
            "location ~ ^/admin/audio/recitationedition/[^/]+/surahs/upload/$ {", maxsplit=1
        )[1].split("}", maxsplit=1)[0]
        self.assertIn("client_max_body_size 520m;", route)
        self.assertIn("proxy_request_buffering off;", route)
        self.assertIn("proxy_read_timeout 600s;", route)
        production_compose = PRODUCTION_COMPOSE.read_text(encoding="utf-8")
        self.assertIn("TMPDIR: /var/tmp/iqro-uploads", production_compose)
        self.assertIn("- backend-uploads:/var/tmp/iqro-uploads", production_compose)

    def test_admin_course_video_uploads_stream_to_a_disk_backed_backend(self) -> None:
        route = self.config.split(
            "location ~ ^/admin/courses/courselesson/[^/]+/video/(dubs/[a-z]+/)?upload/$ {",
            maxsplit=1,
        )[1].split("}", maxsplit=1)[0]
        self.assertIn("client_max_body_size 500m;", route)
        self.assertIn("proxy_request_buffering off;", route)
        self.assertIn("proxy_send_timeout 600s;", route)
        self.assertIn("proxy_read_timeout 600s;", route)
        self.assertIn("proxy_pass http://quran_backend;", route)
        self.assertIn("proxy_set_header X-Forwarded-Proto $quran_forwarded_proto;", route)
        # Both uploads go through it, and nothing else of the admin does.
        pattern = re.compile(r"^/admin/courses/courselesson/[^/]+/video/(dubs/[a-z]+/)?upload/$")
        lesson = "/admin/courses/courselesson/0192f0c4-7a3e-7d2b-9a51-3c1e2f4d5a6b"
        self.assertTrue(pattern.match(f"{lesson}/video/upload/"))
        self.assertTrue(pattern.match(f"{lesson}/video/dubs/en/upload/"))
        self.assertFalse(pattern.match(f"{lesson}/video/poster/"))
        self.assertFalse(pattern.match(f"{lesson}/change/"))

    def test_caddy_waits_for_admin_uploads_to_be_checked(self) -> None:
        pattern = re.compile(
            r"^/admin/(audio/recitationedition/[^/]+/surahs|courses/courselesson/[^/]+/video(/dubs/[a-z]+)?)/upload/$"
        )
        for caddyfile in (PRODUCTION_CADDYFILE, STAGING_CADDYFILE):
            config = caddyfile.read_text(encoding="utf-8")
            self.assertIn(f"@long_upload path_regexp {pattern.pattern}", config)
            route = config.split("reverse_proxy @long_upload gateway:8080 {", maxsplit=1)[1]
            self.assertIn("response_header_timeout 600s", route.split("}", maxsplit=1)[0])
        self.assertTrue(pattern.match("/admin/audio/recitationedition/abc/surahs/upload/"))
        self.assertTrue(pattern.match("/admin/courses/courselesson/abc/video/upload/"))
        self.assertTrue(pattern.match("/admin/courses/courselesson/abc/video/dubs/tr/upload/"))
        self.assertFalse(pattern.match("/admin/courses/courselesson/abc/video/poster/"))

    def test_large_uploads_have_writable_bounded_temp_storage(self) -> None:
        production_compose = PRODUCTION_COMPOSE.read_text(encoding="utf-8")
        self.assertIn("client_max_body_size 55m;", self.config)
        self.assertIn(
            "/var/lib/nginx/tmp:size=64m,mode=0750,uid=101,gid=102",
            production_compose,
        )

    def test_web_auth_namespace_is_routed_to_next_bff(self) -> None:
        web_auth_location = "location /api/web-auth/ {"
        generic_api_location = "location /api/ {"
        self.assertIn(web_auth_location, self.config)
        self.assertLess(
            self.config.index(web_auth_location),
            self.config.index(generic_api_location),
        )
        web_auth = self.config.split(web_auth_location, maxsplit=1)[1].split(
            generic_api_location, maxsplit=1
        )[0]
        self.assertIn("proxy_pass http://quran_web;", web_auth)
        self.assertNotIn("proxy_cache ", web_auth)

    def test_referral_short_links_reach_the_backend_uncached(self) -> None:
        # The backend builds short links as https://iqro.forum/r/<code>; without this
        # block they fell through to the site and answered 404.
        referral = self.config.split("location /r/ {", maxsplit=1)[1].split("}", maxsplit=1)[0]
        self.assertIn("proxy_pass http://quran_backend;", referral)
        self.assertIn("limit_req zone=quran_api_rate", referral)
        self.assertNotIn("proxy_cache ", referral)

    def test_quran_foundation_fonts_are_allowed_by_gateway_csp(self) -> None:
        security_headers = SECURITY_HEADERS.read_text(encoding="utf-8")
        self.assertIn(
            "font-src 'self' data: https://verses.quran.foundation",
            security_headers,
        )

    def test_gateway_font_sources_match_next_csp(self) -> None:
        # The gateway replaces the Next.js CSP, so every font host the web
        # client loads (including the Nastaleeq CDN) must be listed here too.
        gateway_sources = _font_sources(SECURITY_HEADERS.read_text(encoding="utf-8"))
        next_sources = _font_sources(NEXT_CONFIG.read_text(encoding="utf-8"))
        self.assertEqual(gateway_sources, next_sources)
        self.assertIn("https://static-cdn.tarteel.ai", gateway_sources)

    def test_gateway_allows_the_analytics_hosts_of_next_csp(self) -> None:
        # GA4 and Yandex Metrica load only after consent, but the gateway CSP
        # replaces the Next.js one, so it must allow the same hosts.
        policy = SECURITY_HEADERS.read_text(encoding="utf-8")
        hosts_block = re.search(r"const metricaHosts = \[([^\]]+)\]", NEXT_CONFIG.read_text(encoding="utf-8"))
        self.assertIsNotNone(hosts_block)
        hosts = re.findall(r'"([a-z.]+)"', hosts_block.group(1))
        self.assertIn("mc.yandex.ru", hosts)
        script = _directive_sources(policy, "script-src")
        frame = _directive_sources(policy, "frame-src")
        connect = _directive_sources(policy, "connect-src")
        self.assertTrue({"https://*.googletagmanager.com", "https://yastatic.net"} <= script)
        for host in hosts:
            self.assertIn(f"https://{host}", script)
            self.assertIn(f"https://{host}", frame)
            self.assertIn(f"wss://{host}", connect)
        self.assertIn("frame-ancestors 'none'", policy)

    def test_gateway_allows_google_sign_in_like_next_csp(self) -> None:
        next_config = NEXT_CONFIG.read_text(encoding="utf-8")
        source = re.search(r'const googleIdentitySource = "([^"]+)"', next_config)
        self.assertIsNotNone(source)
        gsi = source.group(1)
        policy = SECURITY_HEADERS.read_text(encoding="utf-8")
        self.assertIn(f"{gsi}client", _directive_sources(policy, "script-src"))
        self.assertIn(f"{gsi}style", _directive_sources(policy, "style-src"))
        self.assertIn(gsi, _directive_sources(policy, "frame-src"))
        # The GIS popup fallback needs its opener; both layers send the same COOP.
        self.assertIn('Cross-Origin-Opener-Policy "same-origin-allow-popups"', policy)
        self.assertIn('value: "same-origin-allow-popups"', next_config)

    def test_text_responses_are_compressed(self) -> None:
        self.assertIn("gzip on;", self.config)
        self.assertIn("gzip_proxied any;", self.config)
        self.assertIn("gzip_vary on;", self.config)
        gzip_types = self.config.split("gzip_types ", maxsplit=1)[1].split(";", maxsplit=1)[0]
        for media_type in ("application/json", "application/problem+json", "text/css"):
            self.assertIn(media_type, gzip_types.split())

    def test_api_and_web_are_rate_limited_per_forwarded_client(self) -> None:
        self.assertIn("map $http_x_forwarded_for $quran_client_address {", self.config)
        self.assertIn("limit_req_zone $quran_client_address zone=quran_api_rate:", self.config)
        self.assertIn("limit_req_zone $quran_client_address zone=quran_web_rate:", self.config)
        self.assertIn("limit_req_status 429;", self.config)
        for location in (
            "location ~ ^/api/v1/",
            "location /api/web-auth/ {",
            "location /api/ {",
        ):
            block = self.config.split(location, maxsplit=1)[1].split("location ", maxsplit=1)[0]
            self.assertIn("limit_req zone=quran_api_rate ", block, location)
        site = self.config.split("    location / {", maxsplit=1)[1]
        self.assertIn("limit_req zone=quran_web_rate ", site)


if __name__ == "__main__":
    unittest.main()
