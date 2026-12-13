"""Run with Python 3.10 or newer. No third-party packages required."""
import getpass
from http.client import HTTPException
import json
import os
import re
import secrets
import sys
import time
from datetime import datetime, timezone, timedelta
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from app import handle, HELP, KEYS
from ledger import backup, connect

try:
    BAGHDAD = ZoneInfo("Asia/Baghdad")
except ZoneInfoNotFoundError:
    BAGHDAD = timezone(timedelta(hours=3))

class Telegram:
    def __init__(self, token):
        self.url = "https://api.telegram.org/bot" + token + "/"

    def call(self, method, document=None, **params):
        if document:
            name, data = document
            boundary = secrets.token_hex(20)
            parts = []
            for key, value in params.items():
                parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode())
            parts += [f'--{boundary}\r\nContent-Disposition: form-data; name="document"; filename="{name}"\r\nContent-Type: application/octet-stream\r\n\r\n'.encode(),
                      data, f"\r\n--{boundary}--\r\n".encode()]
            body = b"".join(parts)
            mime = "multipart/form-data; boundary=" + boundary
        else:
            body = json.dumps(params).encode()
            mime = "application/json"
        req = Request(self.url + method, body, {"Content-Type":mime})
        with urlopen(req, timeout=55) as response:
            result = json.load(response)
        if not result["ok"]:
            raise OSError("Telegram API error")
        return result["result"]

    def send(self, chat, text, files):
        self.call("sendMessage", chat_id=chat, text=text, reply_markup={"keyboard":KEYS,"resize_keyboard":True})
        for file in files:
            self.call("sendDocument", chat_id=chat, document=file)

def save_private(path, value):
    temp = path.with_suffix(".new")
    temp.write_text(str(value), encoding="utf-8")
    temp.replace(path)

def private_user(message):
    sender = message.get("from",{})
    chat = message.get("chat",{})
    if (chat.get("type") == "private" and not sender.get("is_bot") and
            sender.get("id") == chat.get("id") and chat.get("id") and "text" in message):
        return sender["id"]
    return None

def local_day(message):
    return datetime.fromtimestamp(message["date"], BAGHDAD).date()

class PersonalBot:
    def __init__(self, folder, api):
        self.folder = folder
        self.api = api
        self.identity = folder / "owner"
        self.owner = None
        if self.identity.exists():
            self.owner = int(self.identity.read_text().strip())
            if self.owner <= 0:
                raise SystemExit("Invalid owner file.")
        elif (folder / "floosi.sqlite3").exists() or (folder / "backups").exists():
            raise SystemExit("Missing owner file. Restore the original owner before opening this ledger.")
        self.db = None
        if self.owner:
            if not (folder / "floosi.sqlite3").exists() and (folder / "backups").exists():
                raise SystemExit("Missing ledger. Restore a backup before continuing.")
            self.db = connect(folder / "floosi.sqlite3")
        else:
            self.renew_code()

    def renew_code(self):
        self.code = secrets.token_hex(6)
        self.expires = time.monotonic()+600
        print("Send this to your bot in a PRIVATE chat within 10 minutes:",flush=True)
        print("/start " + self.code,flush=True)

    def receive(self, msg):
        user = private_user(msg)
        if user is None:
            return
        if self.owner is None:
            if time.monotonic() >= self.expires:
                self.renew_code()
                return
            if not secrets.compare_digest(msg["text"].strip().encode(), ("/start "+self.code).encode()):
                return
            save_private(self.identity, user)
            self.owner = user
            self.code = None
            self.db = connect(self.folder / "floosi.sqlite3")
            self.api.send(user, "🔒 تم ربط حسابك وحدك.\n"+HELP, [])
            return
        if self.owner != user:
            return
        reply, files = handle(self.db, msg["message_id"], msg["text"], local_day(msg))
        self.api.send(user, reply, files)

    def snapshot(self):
        if self.db is not None:
            today = datetime.now(BAGHDAD).date()
            if not (self.folder / "backups" / f"floosi-{today}.sqlite3").exists():
                backup(self.db, self.folder, today)

def run(pair_only=False):
    os.umask(0o077)
    folder = Path(os.getenv("FLOOSI_DATA") or Path(__file__).resolve().parent/"data")
    folder.mkdir(mode=0o700,parents=True,exist_ok=True)
    token_path = folder/"token"
    token = os.getenv("TELEGRAM_BOT_TOKEN") or (token_path.read_text().strip() if token_path.exists() else "")
    interactive = not token
    if interactive:
        token = getpass.getpass("Paste BotFather token (hidden): ").strip()
    if not re.fullmatch(r"[0-9]+:[a-zA-Z0-9_-]{20,}",token):
        raise SystemExit("Invalid token format.")
    api = Telegram(token)
    try:
        profile = api.call("getMe")
    except HTTPError as exc:
        raise SystemExit(f"Telegram HTTP {exc.code}. Check the bot token.") from None
    except (OSError, ValueError):
        raise SystemExit("Cannot connect to Telegram. Check connection and restart.") from None
    if interactive:
        save_private(token_path,token)
    print("https://t.me/" + profile["username"],flush=True)
    bot = PersonalBot(folder,api)
    if pair_only and bot.owner is not None:
        bot.db.close()
        return
    offset = None
    while True:
        try:
            if bot.owner is None and time.monotonic() >= bot.expires:
                bot.renew_code()
            bot.snapshot()
            params = {"timeout":30, "allowed_updates":["message"]}
            if offset is not None:
                params["offset"] = offset
            updates = api.call("getUpdates",**params)
            for update in updates:
                try:
                    bot.receive(update.get("message",{}))
                    if pair_only and bot.owner is not None:
                        bot.db.close()
                        return
                except HTTPError as exc:
                    if exc.code not in (400,403,413):
                        raise
                    print(f"Delivery failed (HTTP {exc.code}). Check /recent before re-entering.",file=sys.stderr)
                offset = update["update_id"]+1
        except HTTPError as exc:
            if exc.code in (401,404,409):
                raise SystemExit(f"HTTP {exc.code}. Check token, webhook and other running instances.") from None
            print(f"Telegram HTTP {exc.code}, retrying.",file=sys.stderr)
            time.sleep(30)
        except (URLError, TimeoutError, ConnectionError, ValueError, HTTPException):
            print("Connection interrupted. Retrying.",file=sys.stderr)
            time.sleep(5)

if __name__ == "__main__":
    try:
        run()
    except KeyboardInterrupt:
        print("Stopped.")
