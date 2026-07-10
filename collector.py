import json
import hashlib
import sqlite3
import time
import threading
import signal
import sys
from datetime import datetime
from playwright.sync_api import sync_playwright

GAME_URL = "https://launchdigi-z387t73p-alt54.click/GamesLaunch/Launch?gameid=37512&playMode=demo&deviceType=2&lang=TR&operatorId=885D9469&mainDomain=grandpashabet8237.com"
GAME_CHANNEL = "nft-aviatrix-global-v1.game"
PARTICIPANTS_CHANNEL = "nft-aviatrix-global-v1.participants"
WS_HOST = "hangar-mtves.xyz"

DB_PATH = "launchdigi_history.db"

# --- DB setup ---
conn = sqlite3.connect(DB_PATH, check_same_thread=False)
db_lock = threading.Lock()
cursor = conn.cursor()
cursor.executescript('''
    CREATE TABLE IF NOT EXISTS rounds (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
        game_id TEXT,
        outcome_id TEXT,
        seed TEXT,
        seed_hash TEXT,
        crash_odds REAL,
        hash_verified INTEGER,
        finish_ts TEXT
    );
    CREATE TABLE IF NOT EXISTS violations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        detected_at DATETIME DEFAULT CURRENT_TIMESTAMP,
        outcome_id TEXT,
        bet_id TEXT,
        bet_amount REAL,
        currency TEXT,
        cashout_odds REAL,
        crash_odds REAL,
        bet_created_at TEXT,
        seconds_after_finish REAL
    );
''')
conn.commit()

# --- Shared state (thread-safe via lock) ---
state_lock = threading.Lock()
round_info = {}   # outcomeId -> {crash_odds, seed, seed_hash, finish_epoch, game_id}
seen_bets = {}    # outcomeId -> {betId: last_status}
seen_game_ids = set()

# Heartbeat: updated by WS thread, checked by watchdog thread
last_ws_activity = time.time()


def iso_to_epoch(ts):
    try:
        ts = ts.replace("Z", "+00:00")
        from datetime import datetime, timezone
        return datetime.fromisoformat(ts).timestamp()
    except Exception:
        return None


def handle_finish(game_id, ts, outcome_id, outcomes):
    if not outcomes:
        return
    o = outcomes[0]
    oid = o.get("outcomeId")
    seed = o.get("seed", "")
    seed_hash = o.get("seedHash", "")
    crash_odds = o.get("odds")

    if not oid:
        return

    with state_lock:
        if game_id in seen_game_ids:
            return
        seen_game_ids.add(game_id)

        verified = None
        if seed and seed_hash:
            expected = hashlib.sha256(seed.encode()).hexdigest()
            verified = 1 if expected == seed_hash else 0

        finish_epoch = iso_to_epoch(ts) if ts else None
        round_info[oid] = {
            "crash_odds": crash_odds,
            "seed": seed,
            "seed_hash": seed_hash,
            "finish_epoch": finish_epoch,
            "game_id": game_id,
        }
        seen_bets.setdefault(oid, {})

        v = "OK" if verified == 1 else ("FAIL" if verified == 0 else "?")
        print(f"[TUR] game={game_id} | crash={crash_odds}x | hash={v}")

        with db_lock:
            cursor.execute(
                "INSERT INTO rounds (game_id, outcome_id, seed, seed_hash, crash_odds, hash_verified, finish_ts) VALUES (?,?,?,?,?,?,?)",
                (game_id, oid, seed, seed_hash, crash_odds, verified, ts),
            )
            conn.commit()

        # Memory trim
        if len(round_info) > 30:
            oldest = list(round_info.keys())[0]
            round_info.pop(oldest, None)
            seen_bets.pop(oldest, None)


def handle_participants_event(oid, participants):
    if not oid:
        return

    with state_lock:
        bucket = seen_bets.setdefault(oid, {})
        info = round_info.get(oid)

        for p in participants:
            bet_id = p.get("betId")
            status = p.get("status")
            odds = p.get("odds")
            if bet_id is None:
                continue

            prev_status = bucket.get(bet_id)
            bucket[bet_id] = status

            # Only act on transition TO STATUS_CASHOUT (not re-broadcasts)
            if status == "STATUS_CASHOUT" and prev_status != "STATUS_CASHOUT":
                if info and odds is not None and info["crash_odds"] is not None:
                    if odds > info["crash_odds"]:
                        # VIOLATION: cashout above crash point
                        created_at = p.get("createdAt", "")
                        now_epoch = time.time()
                        secs_after = None
                        if info["finish_epoch"]:
                            secs_after = now_epoch - info["finish_epoch"]
                        print(
                            f"[!!! IHLAL !!!] oid={oid} bet={bet_id} "
                            f"cashout={odds}x > crash={info['crash_odds']}x "
                            f"secs_after={secs_after:.3f}s"
                        )
                        with db_lock:
                            cursor.execute(
                                """INSERT INTO violations
                                   (outcome_id, bet_id, bet_amount, currency, cashout_odds, crash_odds, bet_created_at, seconds_after_finish)
                                   VALUES (?,?,?,?,?,?,?,?)""",
                                (
                                    oid, bet_id,
                                    p.get("amount"), p.get("currency"),
                                    odds, info["crash_odds"],
                                    created_at, secs_after,
                                ),
                            )
                            conn.commit()


def on_ws_frame(payload):
    global last_ws_activity
    try:
        data = json.loads(payload)
    except Exception:
        return

    push = data.get("push")
    if not push:
        return

    last_ws_activity = time.time()

    channel = push.get("channel")
    pub_data = push.get("pub", {}).get("data", {})

    if channel == GAME_CHANNEL:
        evt = pub_data.get("gameUpdateRunEvent")
        if evt and evt.get("state") == "GAME_STATE_FINISH":
            handle_finish(
                evt.get("gameId"),
                evt.get("ts"),
                None,
                evt.get("outcomes"),
            )
        return

    if channel == PARTICIPANTS_CHANNEL:
        pevt = pub_data.get("topParticipantsEvent")
        if pevt and pevt.get("participants"):
            first = pevt["participants"][0]
            oid = first.get("outcomeId")
            handle_participants_event(oid, pevt["participants"])
        return


def attach_ws_listener(ws):
    if WS_HOST not in ws.url:
        return
    print(f"[OK] WebSocket yakalandi: {ws.url}")

    def on_frame_received(frame_data):
        if isinstance(frame_data, str):
            for line in frame_data.splitlines():
                line = line.strip()
                if line:
                    on_ws_frame(line)

    ws.on("framereceived", on_frame_received)
    ws.on("close", lambda: print("[!] WS kapandi"))


# --- Watchdog thread: kills process if WS goes silent > 4 min ---
def watchdog():
    SILENCE_LIMIT = 240  # seconds
    while True:
        time.sleep(30)
        silence = time.time() - last_ws_activity
        if silence > SILENCE_LIMIT:
            print(f"[WATCHDOG] {silence:.0f}sn sessizlik — yeniden baslatiliyor...")
            # SIGTERM to self triggers KeyboardInterrupt in main thread
            import os
            os.kill(os.getpid(), signal.SIGTERM)


def status_check():
    """Periyodik durum raporu"""
    while True:
        time.sleep(60)
        with db_lock:
            cursor.execute("SELECT COUNT(*) FROM rounds")
            r = cursor.fetchone()[0]
            cursor.execute("SELECT COUNT(*) FROM violations")
            v = cursor.fetchone()[0]
        silence = time.time() - last_ws_activity
        print(f"[DURUM] {r} tur | {v} ihlal | son aktivite {silence:.0f}sn once")


def main():
    print("Launchdigi/Aviatrix Pasif Collector")
    print("(Hicbir cashout/bahis islemi yapilmiyor — sadece gozlem)")

    threading.Thread(target=watchdog, daemon=True).start()
    threading.Thread(target=status_check, daemon=True).start()

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(
            user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
            locale="tr-TR",
        )
        page = context.new_page()
        page.on("websocket", attach_ws_listener)

        print(f"[i] Sayfaya gidiliyor: {GAME_URL}")
        page.goto(GAME_URL, timeout=60000)
        page.wait_for_timeout(5000)

        try:
            page.mouse.click(639, 810)
            page.wait_for_timeout(1200)
        except Exception:
            pass

        print("[OK] Sayfa yuklendi, veri bekleniyor...")

        # Ana dongu: Python time.sleep kullan (Playwright'a bagimli degil)
        STALL_LIMIT = 6   # 6 x 30s = 3dk sessizlikte sayfa yenile
        stall_windows = 0
        last_count = 0

        while True:
            time.sleep(30)  # Python sleep — Playwright dondugunda da calismaya devam eder

            with db_lock:
                cursor.execute("SELECT COUNT(*) FROM rounds")
                current = cursor.fetchone()[0]

            if current == last_count:
                stall_windows += 1
                print(f"[i] 30sn yeni tur yok ({stall_windows}/{STALL_LIMIT})")
                if stall_windows >= STALL_LIMIT:
                    print("[!] Uzun sure veri yok — sayfa yenileniyor...")
                    try:
                        page.reload(timeout=30000)
                        page.wait_for_timeout(5000)
                        try:
                            page.mouse.click(639, 810)
                            page.wait_for_timeout(1200)
                        except Exception:
                            pass
                        print("[OK] Sayfa yenilendi")
                    except Exception as e:
                        print(f"[HATA] Yenileme basarisiz: {e}")
                    stall_windows = 0
            else:
                stall_windows = 0
                print(f"[OK] Aktif: {current} tur toplandi")

            last_count = current


if __name__ == "__main__":
    main()
