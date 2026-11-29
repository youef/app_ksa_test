import requests
import json
import re
import os
import time
import hashlib

from bs4 import BeautifulSoup
from urllib.parse import urljoin, urlparse, urldefrag

ROOT = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(ROOT, "data")
LOGS = os.path.join(ROOT, "logs")

os.makedirs(DATA, exist_ok=True)
os.makedirs(LOGS, exist_ok=True)

with open(os.path.join(ROOT, "config.json"), encoding="utf-8") as f:
    CONFIG = json.load(f)

SESSION = requests.Session()
SESSION.headers.update({
    "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Version/17.0 Mobile/15E148 Safari/604.1"
})

SERIES_URL = CONFIG["series_url"]
SERIES_HOST = urlparse(SERIES_URL).netloc

results = {
    "project": "Alkarama Inspector",
    "series_url": SERIES_URL,
    "episodes": [],
    "summary": {},
    "errors": []
}

def log(message):
    print(message)
    with open(os.path.join(LOGS, "scan.log"), "a", encoding="utf-8") as f:
        f.write(message + "\n")

def get_page(url):
    try:
        response = SESSION.get(
            url,
            timeout=CONFIG["timeout"]
        )
        response.raise_for_status()

        if "text/html" not in response.headers.get("Content-Type", ""):
            return None

        return response.text

    except Exception as e:
        results["errors"].append({
            "url": url,
            "error": str(e)
        })
        return None

def clean_url(url, base):
    url = urljoin(base, url.strip())
    return urldefrag(url)[0]

def extract_episode_number(url):
    match = re.search(r'الحلقة[-\\s]*(\\d+)', url)
    if match:
        return int(match.group(1))

    match = re.search(r's(\\d+)e(\\d+)', url, re.I)
    if match:
        return int(match.group(2))

    return None

def find_episodes(html):
    soup = BeautifulSoup(html, "html.parser")
    found = {}

    for a in soup.find_all("a", href=True):
        url = clean_url(a["href"], SERIES_URL)
        parsed = urlparse(url)

        if parsed.netloc != SERIES_HOST:
            continue

        if "/episode/" not in parsed.path.lower():
            continue

        found[url] = {
            "url": url,
            "number": extract_episode_number(url),
            "title": a.get_text(" ", strip=True)
        }

    return sorted(
        found.values(),
        key=lambda x: (
            x["number"] is None,
            x["number"] or 0
        )
    )

def inspect_player(url):
    data = {
        "url": url,
        "host": urlparse(url).netloc,
        "status": None,
        "iframes": [],
        "scripts": [],
        "media_metadata": [],
        "player_metadata": [],
        "media_references": [],
        "error": None
    }

    html = get_page(url)

    if not html:
        data["error"] = "Unable to retrieve public player page"
        return data

    soup = BeautifulSoup(html, "html.parser")

    data["status"] = 200

    for iframe in soup.find_all("iframe"):
        src = iframe.get("src") or iframe.get("data-src")
        if src:
            data["iframes"].append(clean_url(src, url))

    for script in soup.find_all("script"):
        src = script.get("src")

        if src:
            data["scripts"].append(clean_url(src, url))

        content = script.string or script.get_text() or ""

        # Publicly declared playback metadata only; no credentials or decryption keys.
        for pattern in [
            r'"(?:title|file|type|label|language|quality)"\s*:\s*"([^"]+)"',
            r"'(?:title|file|type|label|language|quality)'\s*:\s*'([^']+)'"
        ]:
            for match in re.finditer(pattern, content, re.I):
                data["player_metadata"].append(match.group(0))

    for tag in soup.find_all(["video", "source"]):
        src = tag.get("src") or tag.get("data-src")
        if src:
            data["media_metadata"].append({
                "url": clean_url(src, url),
                "type": tag.get("type"),
                "label": tag.get("label")
            })

    # Detect media URLs explicitly present in public HTML.
    pattern = r'https?://[^"\'\s<>]+?\.(?:m3u8|mpd|mp4)(?:\?[^"\'\s<>]*)?'

    for match in re.findall(pattern, html, re.I):
        data["media_references"].append(match)

    data["iframes"] = list(dict.fromkeys(data["iframes"]))
    data["scripts"] = list(dict.fromkeys(data["scripts"]))
    data["media_references"] = list(dict.fromkeys(data["media_references"]))

    return data

def inspect_episode(episode, index):
    url = episode["url"]
    log(f"Inspecting episode {index}: {url}")

    html = get_page(url)

    result = {
        "episode_number": episode["number"],
        "title": episode["title"],
        "page_url": url,
        "page_status": bool(html),
        "players": [],
        "scripts": [],
        "media": [],
        "errors": []
    }

    if not html:
        result["errors"].append("Episode page unavailable")
        return result

    soup = BeautifulSoup(html, "html.parser")

    player_urls = []

    for tag in soup.find_all("iframe"):
        src = tag.get("src") or tag.get("data-src")

        if src:
            player_urls.append(clean_url(src, url))

    for tag in soup.find_all(["video", "source"]):
        src = tag.get("src") or tag.get("data-src")

        if src:
            result["media"].append({
                "url": clean_url(src, url),
                "kind": "declared_media_element",
                "type": tag.get("type")
            })

    for script in soup.find_all("script"):
        src = script.get("src")

        if src:
            result["scripts"].append(clean_url(src, url))

    if CONFIG["scan_players"]:
        for player_url in list(dict.fromkeys(player_urls)):
            if len(result["players"]) >= 10:
                break

            log("  Inspecting public player: " + player_url)

            player = inspect_player(player_url)
            result["players"].append(player)

            time.sleep(CONFIG["delay"])

    return result

def main():
    log("=== ALKARAMA INSPECTOR START ===")

    html = get_page(SERIES_URL)

    if not html:
        raise RuntimeError("Cannot access series page")

    episodes = find_episodes(html)
    episodes = episodes[:CONFIG["max_pages"]]

    log(f"Valid episode pages: {len(episodes)}")

    for index, episode in enumerate(episodes, 1):
        try:
            result = inspect_episode(episode, index)
            results["episodes"].append(result)
        except Exception as e:
            results["errors"].append({
                "episode": episode,
                "error": str(e)
            })

        time.sleep(CONFIG["delay"])

    results["summary"] = {
        "episodes_found": len(episodes),
        "episodes_scanned": len(results["episodes"]),
        "players_found": sum(
            len(x["players"]) for x in results["episodes"]
        ),
        "media_elements_found": sum(
            len(x["media"]) for x in results["episodes"]
        ),
        "errors": len(results["errors"])
    }

    output = os.path.join(DATA, "series_report.json")

    with open(output, "w", encoding="utf-8") as f:
        json.dump(results, f, ensure_ascii=False, indent=2)

    log("=== SCAN FINISHED ===")
    log(json.dumps(results["summary"], ensure_ascii=False, indent=2))
    log("JSON: " + output)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        log("Scan interrupted")
    except Exception as e:
        log("FATAL: " + str(e))
