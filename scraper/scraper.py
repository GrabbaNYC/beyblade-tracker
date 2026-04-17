"""
Beyblade X Tournament Scraper
Pulls tournament results from World Beyblade Organization (WBO) forums
and writes them to Supabase.

Usage:
  pip install requests beautifulsoup4 supabase python-dotenv
  python scraper.py

Schedule with cron or a service like Railway / Render.
"""

import os
import re
import time
import logging
from datetime import datetime
from dataclasses import dataclass, field
from typing import Optional

import requests
from bs4 import BeautifulSoup
from supabase import create_client, Client
from dotenv import load_dotenv

load_dotenv()

logging.basicConfig(level=logging.INFO, format='%(asctime)s %(levelname)s %(message)s')
log = logging.getLogger(__name__)

SUPABASE_URL     = os.environ['SUPABASE_URL']
SUPABASE_KEY     = os.environ['SUPABASE_SERVICE_ROLE_KEY']  # service role — bypasses RLS

WBO_BASE         = 'https://worldbeyblade.org'
WBO_BX_FORUM     = f'{WBO_BASE}/Forum-Beyblade-X-Tournament-Results'
REQUEST_DELAY    = 2.0  # seconds between requests — be polite

HEADERS = {
    'User-Agent': (
        'Mozilla/5.0 (compatible; BeybladeTrackerBot/1.0; '
        '+https://github.com/yourusername/beyblade-tracker)'
    )
}


@dataclass
class TournamentData:
    name: str
    source_url: str
    event_date: Optional[str] = None
    location: Optional[str] = None
    results: list = field(default_factory=list)


@dataclass
class ResultData:
    place: Optional[int]
    player_name: Optional[str]
    blade: Optional[str]
    ratchet: Optional[str]
    bit: Optional[str]
    combo_label: Optional[str]


def get(url: str) -> Optional[BeautifulSoup]:
    """Fetch a URL and return a BeautifulSoup object, or None on failure."""
    try:
        resp = requests.get(url, headers=HEADERS, timeout=15)
        resp.raise_for_status()
        time.sleep(REQUEST_DELAY)
        return BeautifulSoup(resp.text, 'html.parser')
    except requests.RequestException as e:
        log.warning(f'Failed to fetch {url}: {e}')
        return None


def parse_combo(text: str) -> tuple[Optional[str], Optional[str], Optional[str]]:
    """
    Attempt to parse a combo string like 'Dran Sword 3-60F' into (blade, disc, driver).
    Beyblade X format: Blade Disc Driver — driver is usually a short suffix.
    Returns (None, None, None) if unparseable.
    """
    # Common disc patterns: number-number (e.g. 3-60, 5-60, 9-60)
    disc_pattern = re.compile(r'\b(\d+-\d+)\b')
    disc_match = disc_pattern.search(text)

    if not disc_match:
        return None, None, None

    disc = disc_match.group(1)
    before_disc = text[:disc_match.start()].strip()
    after_disc  = text[disc_match.end():].strip()

    # Driver is usually the word(s) after the disc
    driver = after_disc.split()[0] if after_disc.split() else None
    blade  = before_disc if before_disc else None

    return blade, disc, driver


def scrape_tournament_index(forum_url: str) -> list[str]:
    """Returns a list of thread URLs from the WBO tournament results forum."""
    soup = get(forum_url)
    if not soup:
        return []

    thread_links = []
    for a in soup.select('a[href*="/Thread-"]'):
        href = a.get('href', '')
        if href.startswith('/Thread-'):
            full = WBO_BASE + href
            if full not in thread_links:
                thread_links.append(full)

    log.info(f'Found {len(thread_links)} threads in index')
    return thread_links


def scrape_tournament_thread(url: str) -> Optional[TournamentData]:
    """Scrapes a single WBO tournament thread for results."""
    soup = get(url)
    if not soup:
        return None

    # Thread title is the tournament name
    title_el = soup.select_one('h1, .thread-title, .post-head h2')
    name = title_el.get_text(strip=True) if title_el else 'Unknown Tournament'

    # Try to find a date in the thread content
    date_str = None
    date_pattern = re.compile(
        r'\b(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4}|\w+ \d{1,2},?\s*\d{4})\b'
    )

    # Look for results in the first few posts
    results = []
    posts = soup.select('.post-message, .post_body, .postbit_message')

    for post in posts[:3]:  # Only first 3 posts — top post usually has results
        text = post.get_text('\n', strip=True)

        # Try to find date
        if not date_str:
            dm = date_pattern.search(text)
            if dm:
                date_str = dm.group(1)

        # Look for placement lines — common formats:
        # "1st - PlayerName - Dran Sword 3-60F"
        # "1. PlayerName (Dran Sword / 3-60 / Flat)"
        # "#1 PlayerName: Combo"
        place_pattern = re.compile(
            r'(?:^|\n)\s*(?:#?(\d+)(?:st|nd|rd|th)?[\.\-\):]?\s*)'
            r'([\w\s]+?)[\s\-–:]+(.+)',
            re.MULTILINE
        )

        for m in place_pattern.finditer(text):
            place_str   = m.group(1)
            player_name = m.group(2).strip()
            combo_text  = m.group(3).strip()

            try:
                place = int(place_str)
            except ValueError:
                place = None

            # Clean up combo text
            combo_label = combo_text[:120]  # truncate

            # Try to parse parts
            # Handle slash-separated format: Blade / Ratchet / Bit
            slash_parts = [p.strip() for p in combo_text.split('/')]
            if len(slash_parts) == 3:
                blade, ratchet, bit = slash_parts[0], slash_parts[1], slash_parts[2]
            else:
                blade, ratchet, bit = parse_combo(combo_text)

            results.append(ResultData(
                place=place,
                player_name=player_name if player_name else None,
                blade=blade,
                ratchet=ratchet,
                bit=bit,
                combo_label=combo_label,
            ))

        if results:
            break  # Found results in this post, stop

    if not results:
        log.info(f'No parseable results found in: {url}')
        return None

    # Normalise date string to YYYY-MM-DD
    normalized_date = None
    if date_str:
        try:
            for fmt in ('%m/%d/%Y', '%m-%d-%Y', '%B %d, %Y', '%B %d %Y',
                        '%m/%d/%y', '%m-%d-%y'):
                try:
                    normalized_date = datetime.strptime(date_str, fmt).strftime('%Y-%m-%d')
                    break
                except ValueError:
                    continue
        except Exception:
            pass

    return TournamentData(
        name=name,
        source_url=url,
        event_date=normalized_date,
        results=results,
    )


def upsert_tournament(supa: Client, t: TournamentData) -> Optional[str]:
    """Insert or skip a tournament; returns the tournament ID."""
    # Check if already scraped
    existing = supa.table('tournaments').select('id').eq('source_url', t.source_url).execute()
    if existing.data:
        log.info(f'Already have: {t.name}')
        return existing.data[0]['id']

    row = {
        'name': t.name,
        'source_url': t.source_url,
    }
    if t.event_date:
        row['event_date'] = t.event_date
    if t.location:
        row['location'] = t.location

    res = supa.table('tournaments').insert(row).execute()
    if not res.data:
        log.warning(f'Failed to insert tournament: {t.name}')
        return None

    tid = res.data[0]['id']
    log.info(f'Inserted tournament: {t.name} ({tid})')
    return tid


def upsert_results(supa: Client, tournament_id: str, results: list[ResultData]):
    """Insert results for a tournament."""
    rows = []
    for r in results:
        row = {'tournament_id': tournament_id}
        if r.place        is not None: row['place']       = r.place
        if r.player_name  is not None: row['player_name'] = r.player_name
        if r.blade        is not None: row['blade']       = r.blade
        if r.ratchet      is not None: row['ratchet']     = r.ratchet
        if r.bit          is not None: row['bit']         = r.bit
        if r.combo_label  is not None: row['combo_label'] = r.combo_label
        rows.append(row)

    if rows:
        supa.table('tournament_results').insert(rows).execute()
        log.info(f'  Inserted {len(rows)} results for tournament {tournament_id}')


def run():
    supa = create_client(SUPABASE_URL, SUPABASE_KEY)
    log.info('Starting scraper run')

    thread_urls = scrape_tournament_index(WBO_BX_FORUM)
    if not thread_urls:
        log.warning('No threads found — check forum URL or network')
        return

    for url in thread_urls[:30]:  # cap per run to avoid hammering the site
        tournament = scrape_tournament_thread(url)
        if not tournament:
            continue

        tid = upsert_tournament(supa, tournament)
        if tid and tournament.results:
            upsert_results(supa, tid, tournament.results)

    log.info('Scraper run complete')


if __name__ == '__main__':
    run()
