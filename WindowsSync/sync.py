"""Durable SagaLog v2 sync with coordinated, offline character deletion."""

import hashlib
import http.client
import json
import os
import re
import sqlite3
import tempfile
import threading
import urllib.error
import urllib.parse
import urllib.request
import uuid
from copy import deepcopy
from pathlib import Path
from typing import Any, Callable

from lua_data import LuaDataError, array, json_data, literal, read_saved

GUID = re.compile(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\Z")
TYPES = {"text", "quest", "item", "item_name", "legacy", "boss", "rep", "prof", "level"}
CANONICAL = {"syncId", "type", "text", "details", "tags", "done", "completedAt"}
FIELDS = ("characterId", "type", "text", "details", "tags", "payload", "location", "done", "completedAt")


class SyncError(ValueError):
    pass


class ApiError(SyncError):
    def __init__(self, status: int, code: str, response: dict):
        super().__init__(f"API HTTP {status}: {code}")
        self.status, self.code, self.response = status, code, response


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise SyncError("API redirects are not allowed; configure the final HTTPS URL")


class Api:
    def __init__(self, base: str, connection: str = "", token: str = ""):
        parsed = urllib.parse.urlsplit(base)
        if (parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password
                or parsed.query or parsed.fragment):
            raise SyncError("An HTTPS API base URL without credentials/query/fragment is required")
        if connection and not GUID.fullmatch(connection):
            raise SyncError("Invalid connection GUID")
        if token and not re.fullmatch(r"[A-Za-z0-9_-]{43,128}", token):
            raise SyncError("Invalid device token")
        self.base, self.connection, self.token = base.rstrip("/"), connection, token
        self.opener = urllib.request.build_opener(NoRedirect())

    def call(self, method: str, route: str, body: dict | None = None, *, pairing: bool = False) -> dict:
        if not pairing and (not self.connection or not self.token):
            raise SyncError("A paired device and connection are required")
        path = "/sagalog/pairing/redeem" if pairing else f"/sagalog/{self.connection}/v2/{route}"
        data = None if body is None else json.dumps(body, ensure_ascii=False, allow_nan=False).encode("utf-8")
        if data is not None and len(data) > 1_000_000:
            raise SyncError("API request exceeds 1 MB")
        headers = {"Accept": "application/json", "Content-Type": "application/json",
                   "User-Agent": "SagaLogSync/1.0"}
        if not pairing:
            headers["Authorization"] = f"Bearer {self.token}"
        request = urllib.request.Request(self.base + path, data=data, headers=headers, method=method)
        try:
            with self.opener.open(request, timeout=20) as response:
                raw = response.read(16 * 1024 * 1024 + 1)
        except urllib.error.HTTPError as error:
            raw = error.read(64 * 1024)
            try:
                response = json.loads(raw)
                code = response["error"]["code"]
                if not isinstance(code, str) or not re.fullmatch(r"[A-Z_]{1,80}", code):
                    raise ValueError("Invalid error code")
            except (ValueError, KeyError, TypeError):
                raise SyncError(f"API HTTP {error.code}: invalid error response") from None
            raise ApiError(error.code, code, response) from None
        except (urllib.error.URLError, http.client.HTTPException, TimeoutError, OSError):
            raise SyncError("API unreachable or TLS verification failed; changes remain queued") from None
        if len(raw) > 16 * 1024 * 1024:
            raise SyncError("API response exceeds 16 MiB")
        result = json.loads(raw)
        if not isinstance(result, dict):
            raise SyncError("API response must be an object")
        return result


def atomic_write(path: Path, source: str) -> None:
    data = source.encode("ascii")
    if len(data) > 16 * 1024 * 1024:
        raise SyncError("Import inbox exceeds 16 MiB")
    descriptor, temporary = tempfile.mkstemp(prefix=".sagalog-", suffix=".tmp", dir=path.parent)
    try:
        with os.fdopen(descriptor, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


class Store:
    def __init__(self, path: Path, binding: dict):
        self.db = sqlite3.connect(path)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.execute("PRAGMA synchronous=FULL")
        self.db.execute("CREATE TABLE IF NOT EXISTS state (id INTEGER PRIMARY KEY CHECK(id=1), body TEXT NOT NULL)")
        row = self.db.execute("SELECT body FROM state WHERE id=1").fetchone()
        self.state = json.loads(row[0]) if row else {
            "binding": binding, "base": {}, "outbox": None, "pending": None,
            "charactersHash": None, "conflict": None, "ackThrough": 0,
            "deletionActions": {},
        }
        self.state.setdefault("deletionActions", {})
        if self.state["binding"] != binding:
            self.db.close()
            raise SyncError("Local queue belongs to another account, device or installation")

    def save(self) -> None:
        with self.db:
            self.db.execute("INSERT OR REPLACE INTO state(id,body) VALUES(1,?)",
                            (json.dumps(self.state, ensure_ascii=False, allow_nan=False),))

    def close(self) -> None:
        self.db.close()


def content(task: dict) -> dict:
    return {key: task[key] for key in FIELDS}


def addon_task(task: dict) -> dict:
    raw = deepcopy(task["payload"])
    raw.update(syncId=task["id"], type=task["type"], text=task["text"], details=task["details"],
               tags=task["tags"], done=task["done"])
    raw.pop("completedAt", None)
    if task["completedAt"] is not None:
        raw["completedAt"] = task["completedAt"]
    return raw


def validate_remote(task: Any) -> dict:
    if not isinstance(task, dict) or set(FIELDS + ("id", "revision", "deleted")) - set(task):
        raise SyncError("Incomplete task from API")
    if (not isinstance(task["id"], str) or not GUID.fullmatch(task["id"])
            or not isinstance(task["characterId"], str) or not GUID.fullmatch(task["characterId"])
            or type(task["revision"]) is not int or task["revision"] < 1
            or type(task["deleted"]) is not bool or not isinstance(task["type"], str) or task["type"] not in TYPES
            or not isinstance(task["payload"], dict)
            or not isinstance(task["text"], str) or not task["text"].strip() or len(task["text"]) > 2000
            or not isinstance(task["details"], str) or len(task["details"]) > 2000
            or not isinstance(task["tags"], list) or not all(isinstance(tag, str) and tag.strip() for tag in task["tags"])
            or type(task["done"]) is not bool or task["location"] not in ("active", "history")
            or (task["location"] == "history" and not task["done"])
            or (task["completedAt"] is not None and (
                not isinstance(task["completedAt"], str) or not task["completedAt"].strip() or len(task["completedAt"]) > 32))):
        raise SyncError("Invalid task from API")
    payload = task["payload"]
    def positive(value: Any) -> bool:
        return type(value) is int and 0 < value <= 2147483647

    def text(value: Any, limit: int) -> bool:
        return isinstance(value, str) and bool(value.strip()) and len(value) <= limit

    valid = {
        "text": lambda: True,
        "quest": lambda: positive(payload.get("id")),
        "legacy": lambda: positive(payload.get("id")),
        "item": lambda: positive(payload.get("id")) and positive(payload.get("count")),
        "item_name": lambda: text(payload.get("name"), 2000) and positive(payload.get("count")),
        "level": lambda: positive(payload.get("level")),
        "prof": lambda: text(payload.get("prof"), 200) and positive(payload.get("rank")),
        "rep": lambda: (positive(payload.get("faction")) or text(payload.get("faction"), 200))
            and type(payload.get("standing")) is int and 1 <= payload["standing"] <= 8,
        "boss": lambda: positive(payload.get("npcID")) or (
            isinstance(payload.get("npcID"), list) and 1 <= len(payload["npcID"]) <= 100
            and all(positive(value) for value in payload["npcID"])),
    }
    if not valid[task["type"]]() or len(json.dumps(payload).encode()) > 65536:
        raise SyncError("Invalid type-specific task payload from API")
    return task


def local_snapshot(db: dict, character_ids: dict[str, str]) -> tuple[dict, dict]:
    tasks, raw_tasks = {}, {}
    for char_key, character in db["chars"].items():
        if not isinstance(character, dict) or char_key not in character_ids:
            raise SyncError("Character mapping incomplete; refusing partial synchronization")
        for location in ("active", "history"):
            for raw in array(character[location]):
                if not isinstance(raw, dict):
                    raise SyncError("Invalid addon task")
                if raw.get("type") == "auto_buff":
                    continue
                sync_id = raw.get("syncId")
                if not isinstance(sync_id, str) or not GUID.fullmatch(sync_id) or sync_id in tasks:
                    raise SyncError("Missing or duplicate task syncId; update addon and /reload")
                if raw.get("type") not in TYPES or not isinstance(raw.get("text"), str):
                    raise SyncError("Unsupported addon task type or missing text")
                tags = array(raw["tags"]) if "tags" in raw else ([raw["tag"]] if raw.get("tag") else [])
                tasks[sync_id] = dict(
                    characterId=character_ids[char_key], type=raw["type"], text=raw["text"],
                    details=raw.get("details", ""), tags=tags,
                    payload=json_data({key: value for key, value in raw.items() if key not in CANONICAL}),
                    location=location, done=raw.get("done", False), completedAt=raw.get("completedAt"),
                )
                raw_tasks[sync_id] = {"task": json_data(raw), "location": location, "charKey": char_key}
    return tasks, raw_tasks


class Engine:
    def __init__(self, api: Api, store: Store, saved: Path, inbox: Path, account_id: str,
                 stop: threading.Event | None = None, wow_running: Callable[[], bool] | None = None):
        self.api, self.store = api, store
        self.saved, self.inbox, self.account_id = saved, inbox, account_id
        self.stop = stop
        self.wow_running = wow_running

    def check_stopping(self) -> None:
        if self.stop and self.stop.is_set():
            raise SyncError("Companion is stopping; unfinished changes remain queued")

    def write_inbox(self, inbox: dict) -> None:
        atomic_write(self.inbox, "local _, ns = ...\nns.SyncInbox = " + literal(inbox) + "\n")

    def character_deletions(self) -> list[dict]:
        result, cursor = [], None
        seen = set()
        while True:
            self.check_stopping()
            response = self.api.call("GET", "character-deletions" + (f"?cursor={cursor}" if cursor else ""))
            if not isinstance(response.get("deletions"), list):
                raise SyncError("Invalid API character deletion list")
            for deletion in response["deletions"]:
                if not isinstance(deletion, dict):
                    raise SyncError("Invalid API character deletion entry")
                deletion_id, character_id = deletion.get("id"), deletion.get("characterId")
                guid, legacy_key = deletion.get("guid"), deletion.get("legacyKey")
                if (not isinstance(deletion_id, str) or not GUID.fullmatch(deletion_id)
                        or deletion_id in seen or not isinstance(character_id, str) or not GUID.fullmatch(character_id)
                        or (guid is None) == (legacy_key is None)
                        or (guid is not None and (not isinstance(guid, str) or not guid or len(guid) > 128))
                        or (legacy_key is not None and (not isinstance(legacy_key, str) or not legacy_key
                                                       or len(legacy_key) > 191))
                        or type(deletion.get("barrierSequence")) is not int or deletion["barrierSequence"] < 0
                        or any(deletion.get(field) is not None and not isinstance(deletion[field], str)
                               for field in ("applyingAt", "preparedAt", "completedAt"))):
                    raise SyncError("Invalid API character deletion data")
                seen.add(deletion_id)
                result.append(deletion)
            following = response.get("nextCursor")
            if following is None:
                break
            if not isinstance(following, str) or not GUID.fullmatch(following) or following == cursor:
                raise SyncError("Invalid API character deletion cursor")
            cursor = following
        return result

    @staticmethod
    def deletion_character_key(deletion: dict, db: dict) -> str | None:
        matches = []
        for key, character in db["chars"].items():
            if not isinstance(key, str) or not isinstance(character, dict):
                raise SyncError("Invalid character data")
            if deletion["guid"] is not None:
                matched = character.get("guid") == deletion["guid"]
            else:
                matched = not character.get("guid") and key == deletion["legacyKey"]
            if matched:
                matches.append(key)
        if len(matches) > 1:
            raise SyncError("Character deletion identity is ambiguous; no character was changed")
        return matches[0] if matches else None

    def characters(self, db: dict, excluded_keys: set[str] | None = None) -> dict[str, str]:
        excluded_keys = excluded_keys or set()
        entries = []
        for key, char in db["chars"].items():
            if not isinstance(key, str) or not isinstance(char, dict):
                raise SyncError("Invalid character data")
            first_name, last_name = char.get("firstName"), char.get("lastName")
            if first_name is not None and last_name is not None:
                if (not isinstance(first_name, str) or not first_name.strip() or len(first_name) > 80
                        or not isinstance(last_name, str) or not last_name.strip() or len(last_name) > 80):
                    raise SyncError("Invalid first or last name in SavedVariables")
                first_name, last_name = first_name.strip(), last_name.strip()
                name = f"{first_name} {last_name}"
            else:
                first_name = last_name = None
                name = char.get("name", key)
            if not isinstance(name, str) or not name.strip() or len(name) > 160:
                raise SyncError("Invalid character name in SavedVariables")
            class_name = char.get("className") or char.get("class")
            if class_name is not None and (
                    not isinstance(class_name, str) or not class_name.strip() or len(class_name) > 80):
                raise SyncError("Invalid character class in SavedVariables")
            level = char.get("level")
            if level is not None and (type(level) is not int or not 1 <= level <= 65535):
                raise SyncError("Invalid character level in SavedVariables")
            faction, race = char.get("faction"), char.get("race")
            for field, value in (("faction", faction), ("race", race)):
                if value is not None and (
                        not isinstance(value, str) or not value.strip() or len(value.strip()) > 80):
                    raise SyncError(f"Invalid character {field} in SavedVariables")
            if key in excluded_keys:
                continue
            entries.append({
                "guid": char.get("guid"),
                "legacyKey": None if char.get("guid") else key,
                "name": name.strip(),
                "firstname": first_name,
                "lastname": last_name,
                "class": class_name.strip() if class_name is not None else None,
                "level": level,
                "faction": faction.strip() if faction is not None else None,
                "race": race.strip() if race is not None else None,
                "ruleset": None,
                "consented": True,
            })
        digest = hashlib.sha256(json.dumps(entries, sort_keys=True).encode()).hexdigest()
        if digest != self.store.state["charactersHash"]:
            for offset in range(0, len(entries), 100):
                self.check_stopping()
                self.api.call("POST", "characters", {"characters": entries[offset:offset + 100]})
            self.store.state["charactersHash"] = digest
            self.store.save()
        result, cursor = {}, None
        while True:
            self.check_stopping()
            response = self.api.call("GET", "characters" + (f"?cursor={cursor}" if cursor else ""))
            if not isinstance(response.get("characters"), list):
                raise SyncError("Invalid API character list")
            for char in response["characters"]:
                if not isinstance(char, dict):
                    raise SyncError("Invalid API character entry")
                key = char["guid"] or char["legacyKey"]
                if key in result or not GUID.fullmatch(char["id"]):
                    raise SyncError("Duplicate or invalid API character mapping")
                result[key] = char["id"]
            following = response["nextCursor"]
            if following is None:
                break
            if not isinstance(following, str) or not GUID.fullmatch(following) or following == cursor:
                raise SyncError("Invalid API character cursor")
            cursor = following
        # An explicitly selected account may not import another installation's characters.
        return {key: value for key, value in result.items() if key in db["chars"]}

    @staticmethod
    def character_fingerprint(db: dict, char_key: str, character_id: str, base: dict) -> str:
        deleted = db.get("syncDeleted", {})
        if not isinstance(deleted, dict):
            raise SyncError("Invalid addon deletion records")
        tombstones = sorted(
            (sync_id, value) for sync_id, value in deleted.items()
            if sync_id in base and base[sync_id].get("characterId") == character_id
        )
        snapshot = {"character": db["chars"].get(char_key), "tombstones": tombstones}
        encoded = json.dumps(snapshot, ensure_ascii=False, sort_keys=True, allow_nan=False).encode("utf-8")
        return hashlib.sha256(encoded).hexdigest()

    def check_character_deletion_edits(self, deletion: dict, char_key: str, character_id: str,
                                       local: dict, db: dict) -> None:
        state = self.store.state
        action = state["deletionActions"].get(deletion["id"])
        if action and action.get("characterId") != character_id:
            raise SyncError("Character deletion no longer matches its saved identity")
        if char_key is None:
            if not action or action.get("phase") not in ("removing", "removed"):
                raise SyncError("Character deletion mapping is unavailable; stop and verify the character manually")
            return
        base = state["base"]
        deleted = db.get("syncDeleted", {})
        if not isinstance(deleted, dict):
            raise SyncError("Invalid addon deletion records")
        if any(sync_id not in base for sync_id, marked in deleted.items() if marked is True):
            raise SyncError("Unattributed local task deletions exist; synchronize or resolve them before character deletion")
        for sync_id, task in local.items():
            if task["characterId"] != character_id:
                continue
            previous = base.get(sync_id)
            if previous is None or previous["deleted"] or content(previous) != task:
                raise SyncError("Character has unsent task edits; cancel deletion, synchronize them, then retry")
        for sync_id, previous in base.items():
            if (previous["characterId"] == character_id and not previous["deleted"]
                    and sync_id not in local and deleted.get(sync_id) is True):
                raise SyncError("Character has unsent task deletions; cancel deletion, synchronize them, then retry")
        outbox = state.get("outbox")
        if outbox:
            previous = base.get(outbox["taskId"])
            task = outbox.get("task")
            if ((previous and previous["characterId"] == character_id)
                    or (task and task["characterId"] == character_id)):
                raise SyncError("Character has a queued task write; cancel deletion and synchronize it first")
        conflict = state.get("conflict")
        if conflict:
            previous = base.get(conflict["taskId"])
            request_task = conflict.get("request", {}).get("task")
            if ((previous and previous["characterId"] == character_id)
                    or (request_task and request_task["characterId"] == character_id)):
                raise SyncError("Character has an unresolved task conflict; resolve it before deletion")

    def apply_character_deletion(self, deletion: dict, char_key: str, action: dict) -> str:
        if self.wow_running is None:
            raise SyncError("Character deletion requires a verified WoW process check")
        if self.wow_running():
            return "Charakterloeschung wartet: WoW vollstaendig schliessen; SavedVariables bleiben unveraendert."

        source_bytes = self.saved.read_bytes()
        db = read_saved(self.saved)
        if self.saved.read_bytes() != source_bytes:
            raise SyncError("SavedVariables changed during character deletion; backup was not created")
        current_key = self.deletion_character_key(deletion, db)
        if current_key is None:
            if action.get("phase") == "removing" and action.get("resultHash"):
                if hashlib.sha256(source_bytes).hexdigest() != action["resultHash"]:
                    raise SyncError("Character deletion recovery found unexpected SavedVariables; backup preserved")
                action["phase"] = "removed"
                self.store.save()
                return "Charakter lokal entfernt; Bestaetigung wird gesendet."
            if action.get("phase") == "removed":
                return "Charakter lokal entfernt; Bestaetigung wird gesendet."
            raise SyncError("Character deletion target disappeared before removal; backup preserved")
        if current_key != char_key:
            raise SyncError("Character deletion identity changed; no character was modified")
        expected = action.get("snapshotHash")
        if not expected or self.character_fingerprint(db, char_key, deletion["characterId"],
                                                       self.store.state["base"]) != expected:
            raise SyncError("Character changed after deletion preparation; local data was preserved")

        backup = self.saved.with_name(self.saved.name + f".character-deletion-{deletion['id']}.bak")
        if backup.exists():
            if backup.read_bytes() != source_bytes:
                raise SyncError("Character deletion backup already exists with different contents")
        else:
            with backup.open("xb") as stream:
                stream.write(source_bytes)
                stream.flush()
                os.fsync(stream.fileno())

        updated = deepcopy(db)
        character = updated["chars"].pop(char_key)
        task_ids = set()
        for location in ("active", "history"):
            for task in array(character[location]):
                sync_id = task.get("syncId") if isinstance(task, dict) else None
                if isinstance(sync_id, str):
                    task_ids.add(sync_id)
        task_ids.update(
            sync_id for sync_id, task in self.store.state["base"].items()
            if task["characterId"] == deletion["characterId"]
        )
        if isinstance(updated.get("syncDeleted"), dict):
            for sync_id in task_ids:
                updated["syncDeleted"].pop(sync_id, None)

        source = "SagaLogDB = " + literal(updated) + "\n"
        result_hash = hashlib.sha256(source.encode("ascii")).hexdigest()
        action.update(phase="removing", resultHash=result_hash, backup=str(backup))
        self.store.save()
        if self.wow_running() or self.saved.read_bytes() != source_bytes:
            raise SyncError("WoW or SavedVariables changed during deletion; no file was replaced")
        atomic_write(self.saved, source)
        if self.deletion_character_key(deletion, read_saved(self.saved)) is not None:
            raise SyncError("Character deletion did not persist; backup preserved")
        if self.wow_running():
            raise SyncError("WoW started while character deletion was being saved; completion is deferred")
        for sync_id, task in list(self.store.state["base"].items()):
            if task["characterId"] == deletion["characterId"]:
                del self.store.state["base"][sync_id]
        action["phase"] = "removed"
        self.store.save()
        return f"Charakter entfernt; Sicherung: {backup}"

    def process_character_deletions(self, deletions: list[dict], deletion_keys: dict[str, str | None],
                                    db: dict, local: dict, characters: dict[str, str]) -> str | None:
        state = self.store.state
        actions = state["deletionActions"]
        active_ids = {deletion["id"] for deletion in deletions}
        for deletion_id in list(actions):
            if deletion_id in active_ids:
                continue
            action = actions[deletion_id]
            if action.get("phase") in ("removing", "removed"):
                if self.deletion_character_key(action, db) is not None:
                    raise SyncError("Completed character deletion is present again locally; stop and inspect the backup")
            del actions[deletion_id]
            state["base"] = {
                sync_id: task for sync_id, task in state["base"].items()
                if task["characterId"] != action.get("characterId")
            } if action.get("phase") in ("removing", "removed") else state["base"]
            self.store.save()

        for deletion in deletions:
            self.check_stopping()
            deletion_id = deletion["id"]
            action = actions.get(deletion_id)
            char_key = deletion_keys[deletion_id]
            if deletion["completedAt"] is not None:
                if (not action or action.get("phase") not in ("removing", "removed")
                        or char_key is not None):
                    raise SyncError("Server reports character deletion complete before local persistence")
                continue
            if char_key is None and (not action or action.get("phase") not in ("removing", "removed")):
                raise SyncError("Character deletion mapping is unavailable; stop and verify the character manually")
            if action is None:
                if deletion["preparedAt"] is not None or deletion["applyingAt"] is not None:
                    raise SyncError("Deletion was prepared without a local safety checkpoint; preserve the queue and ask for help")
                action = actions[deletion_id] = {
                    "characterId": deletion["characterId"], "charKey": char_key,
                    "guid": deletion["guid"], "legacyKey": deletion["legacyKey"], "phase": "new",
                }
                state["deletionActions"] = actions
                self.store.save()
            if action.get("characterId") != deletion["characterId"] or (
                    action.get("guid") != deletion["guid"] or action.get("legacyKey") != deletion["legacyKey"]
                    or (char_key is not None and action.get("charKey") != char_key)):
                raise SyncError("Character deletion identity changed; no character was modified")
            if action.get("phase") == "removed" and char_key is not None:
                raise SyncError("Character reappeared after deletion; preserve the backup and inspect SavedVariables")
            self.check_character_deletion_edits(deletion, char_key, deletion["characterId"], local, db)

            if deletion["applyingAt"] is None:
                if action.get("phase") in ("removing", "removed"):
                    raise SyncError("Character deletion was cancelled after local removal; preserve the backup")
                if char_key is None or characters.get(char_key) != deletion["characterId"]:
                    raise SyncError("Character deletion identity could not be verified against the server")
                fingerprint = self.character_fingerprint(db, char_key, deletion["characterId"], state["base"])
                if action.get("snapshotHash") and action["snapshotHash"] != fingerprint:
                    raise SyncError("Character changed after deletion preparation; local data was preserved")
                if "prepareRequestId" not in action:
                    action.update(snapshotHash=fingerprint, prepareRequestId=str(uuid.uuid4()))
                    self.store.save()
                if deletion["preparedAt"] is None:
                    try:
                        response = self.api.call(
                            "POST", f"character-deletions/{deletion_id}/prepare",
                            {"requestId": action["prepareRequestId"], "prepared": True},
                        )
                    except ApiError as error:
                        if error.status == 409 and error.code == "DELETION_SYNC_REQUIRED":
                            return "Charakterloeschung wartet: fruehere Webaenderungen werden zuerst synchronisiert."
                        raise
                    if type(response.get("finalized")) is not bool:
                        raise SyncError("Invalid character deletion preparation response")
                return "Charakterloeschung vorbereitet; warte auf die uebrigen Geraete."

            if not action.get("snapshotHash") or not action.get("prepareRequestId"):
                raise SyncError("Deletion is applying without a local safety checkpoint; no data was changed")
            if action.get("phase") not in ("removing", "removed"):
                result = self.apply_character_deletion(deletion, char_key, action)
                if action.get("phase") != "removed":
                    return result
            if not action.get("completeRequestId"):
                action["completeRequestId"] = str(uuid.uuid4())
                self.store.save()
            try:
                response = self.api.call(
                    "POST", f"character-deletions/{deletion_id}/complete",
                    {"requestId": action["completeRequestId"], "persisted": True},
                )
            except ApiError as error:
                if error.status == 404 and error.code == "DELETION_NOT_FOUND":
                    del actions[deletion_id]
                    self.store.save()
                    return "Charakterlöschung serverseitig abgeschlossen."
                raise
            if type(response.get("finalized")) is not bool:
                raise SyncError("Invalid character deletion completion response")
            action["phase"] = "removed"
            action["completed"] = True
            self.store.save()
            return ("Charakterloeschung abgeschlossen."
                    if response["finalized"] else "Charakter lokal entfernt; warte auf Bestaetigung der uebrigen Geraete.")
        return None

    def flush_outbox(self) -> None:
        state = self.store.state
        request = state["outbox"]
        if request is None:
            return
        try:
            task = validate_remote(self.api.call("POST", "tasks", request)["task"])
        except ApiError as error:
            if error.code != "SYNC_CONFLICT":
                raise
            state["conflict"] = {"taskId": request["taskId"], "request": request,
                                 "conflictId": error.response["conflictId"]}
            state["outbox"] = None
            self.store.save()
            raise SyncError("Sync conflict: resolve it on the website; no local task was overwritten") from None
        if task["id"] != request["taskId"]:
            raise SyncError("API returned another task for the pending request")
        state["base"][task["id"]] = task
        state["outbox"] = None
        self.store.save()

    def cycle(self) -> str:
        self.check_stopping()
        db = read_saved(self.saved)
        if (type(db.get("schemaVersion")) is not int or db["schemaVersion"] < 2
                or db.get("syncAccountId") != self.account_id or not isinstance(db.get("chars"), dict)):
            raise SyncError("Wrong account or outdated/incomplete SavedVariables; update addon and /reload")
        if db.get("syncConnectionId") != self.api.connection:
            raise SyncError("Enable this connection in the addon and /reload: /sagalogsync " + self.api.connection)
        for character in db["chars"].values():
            if not isinstance(character, dict) or "active" not in character or "history" not in character:
                raise SyncError("Incomplete SavedVariables character; synchronization stopped")
        state = self.store.state
        pending = state["pending"]
        if pending:
            receipt = db.get("syncReceipt", {})
            if not isinstance(receipt, dict):
                raise SyncError("Invalid persisted import receipt")
            if pending["inbox"]["entries"] and receipt.get("batchId") != pending["inbox"]["batchId"]:
                self.write_inbox(pending["inbox"])
                return "Webaenderungen bereit: /reload, danach nochmals /reload oder ausloggen."
            if pending["inbox"]["entries"] and receipt.get("accepted") is not True:
                self.write_inbox({})
                state["pending"] = None
                self.store.save()
                raise SyncError("Import wegen lokaler Aenderungen abgebrochen; erneuter Abgleich folgt.")
            if pending["inbox"]["entries"] and receipt.get("through") != pending["inbox"]["through"]:
                raise SyncError("Invalid persisted import confirmation")
            # The receipt is read from disk, never inferred from an inbox write.
            self.api.call("POST", "ack", {"through": pending["inbox"]["through"], "persisted": True})
            state["ackThrough"] = pending["inbox"]["through"]
            for task in pending["tasks"]:
                previous = state["base"].get(task["id"])
                if previous is None or previous["revision"] <= task["revision"]:
                    state["base"][task["id"]] = task
            state["pending"] = None
            self.store.save()
            self.write_inbox({})
        deletions = self.character_deletions()
        deletion_keys = {}
        excluded_keys = set()
        for deletion in deletions:
            char_key = self.deletion_character_key(deletion, db)
            action = state["deletionActions"].get(deletion["id"])
            if char_key is None and (not action or action.get("phase") not in ("removing", "removed")):
                raise SyncError("Character deletion mapping is unavailable; stop and verify the character manually")
            deletion_keys[deletion["id"]] = char_key
            if char_key is not None:
                excluded_keys.add(char_key)
        characters = self.characters(db, excluded_keys)
        local, raw = local_snapshot(db, characters)
        deleted = db.get("syncDeleted", {})
        if not isinstance(deleted, dict):
            raise SyncError("Invalid addon deletion records")
        for deletion in deletions:
            char_key = deletion_keys[deletion["id"]]
            if char_key is not None and characters.get(char_key) != deletion["characterId"]:
                raise SyncError("Character deletion identity could not be verified against the server")
            self.check_character_deletion_edits(
                deletion, char_key, deletion["characterId"], local, db,
            )
        self.flush_outbox()
        conflict = state["conflict"]
        if conflict and conflict.get("resolution") and state["ackThrough"] >= conflict["sequence"]:
            state["conflict"] = conflict = None
            self.store.save()
        if conflict:
            request = conflict["request"]
            imported = state["base"].get(conflict["taskId"])
            resolution_imported = (conflict.get("resolution") and imported
                                   and imported["revision"] >= conflict["resolution"]["revision"])
            if not resolution_imported and local.get(conflict["taskId"]) != request.get("task"):
                updated = dict(request, requestId=str(uuid.uuid4()), deleted=conflict["taskId"] not in local)
                updated.pop("task", None)
                if not updated["deleted"]:
                    updated["task"] = local[conflict["taskId"]]
                state["outbox"] = updated
                self.store.save()
                self.flush_outbox()
            if not conflict.get("resolution"):
                status = self.api.call("GET", "conflicts/" + conflict["conflictId"])
                if status.get("resolved") is not True:
                    raise SyncError("Sync conflict pending: resolve it on the website before continuing")
                conflict["resolution"] = validate_remote(status["task"])
                conflict["sequence"] = status["sequence"]
            if (conflict["resolution"]["id"] != conflict["taskId"]
                    or type(conflict["sequence"]) is not int or conflict["sequence"] < 1):
                raise SyncError("Invalid API conflict resolution")
            self.store.save()
        if not conflict:
            for sync_id in sorted(set(local) | set(deleted)):
                self.check_stopping()
                previous = state["base"].get(sync_id)
                is_deleted = sync_id not in local
                if is_deleted and (previous is None or previous["deleted"]):
                    continue
                if not is_deleted and previous and not previous["deleted"] and content(previous) == local[sync_id]:
                    continue
                request = dict(requestId=str(uuid.uuid4()), taskId=sync_id,
                               baseRevision=previous["revision"] if previous else 0, deleted=is_deleted)
                if not is_deleted:
                    request["task"] = local[sync_id]
                state["outbox"] = request
                self.store.save()
                self.flush_outbox()
        response = self.api.call("GET", "changes")
        through = response["through"]
        if type(through) is not int or through < 0 or not isinstance(response["changes"], list):
            raise SyncError("Invalid API change stream")
        latest, sequences, sequence = {}, {}, response["acknowledgedThrough"]
        for change in response["changes"]:
            if type(change["sequence"]) is not int or change["sequence"] <= sequence:
                raise SyncError("API changes are not strictly ordered")
            sequence = change["sequence"]
            task = validate_remote(change["task"])
            latest[task["id"]], sequences[task["id"]] = task, sequence
        if sequence != through:
            raise SyncError("API change watermark mismatch")
        if conflict and conflict["taskId"] in latest:
            task_id = conflict["taskId"]
            if latest[task_id]["revision"] < conflict["resolution"]["revision"]:
                latest[task_id] = conflict["resolution"]
        if not latest:
            message = self.process_character_deletions(deletions, deletion_keys, db, local, characters)
            return message or "Synchronisiert. Warte auf gespeicherte Addon- oder Webaenderungen."
        reverse = {value: key for key, value in characters.items()}
        entries = []
        for sync_id, task in latest.items():
            previous = state["base"].get(sync_id)
            if previous and previous["revision"] >= task["revision"]:
                continue
            if task["characterId"] not in reverse:
                raise SyncError("Web task belongs to a character not present in the selected account")
            current = raw.get(sync_id)
            entries.append(dict(
                id=sync_id, charKey=reverse[task["characterId"]], deleted=task["deleted"],
                location=task["location"], task=addon_task(task),
                expected=current["task"] if current else None,
                expectedLocation=current["location"] if current else None,
            ))
        inbox = dict(version=2, accountId=self.account_id, connectionId=self.api.connection,
                     batchId=str(uuid.uuid4()), through=through, entries=entries)
        state["pending"] = {"inbox": inbox, "tasks": list(latest.values())}
        self.store.save()
        if not entries:
            # All records are echoes of this device's already persisted uploads.
            self.api.call("POST", "ack", {"through": through, "persisted": True})
            state["ackThrough"] = through
            state["pending"] = None
            self.store.save()
            message = self.process_character_deletions(deletions, deletion_keys, db, local, characters)
            return message or "Addon-Aenderungen uebertragen und bestaetigt."
        self.write_inbox(inbox)
        return "Webaenderungen bereit: /reload, danach nochmals /reload oder ausloggen."
