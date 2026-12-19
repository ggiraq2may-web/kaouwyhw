"""Personal, on-device Telethon client. All commands run on one asyncio loop."""

import asyncio
import json
import logging
import re

from media import MediaError, answer, offer_data
from telethon import TelegramClient, errors, events
from telethon import functions as F
from telethon import types as T
from telethon.sessions import StringSession

logging.getLogger("telethon").addHandler(logging.NullHandler())
SLOTS = 24


class Voice:
    def __init__(self, host):
        self.host = host
        self.client = None
        self.phone = self.phone_hash = None
        self.signed = False
        self.rooms = {}
        self.title = ""
        self.generation = 0
        self.call = None
        self.transport = None
        self.source = 0
        self.locked = False
        self.parts = {}
        self.slots = [0] * SLOTS
        self.revision = 0
        self.timer = None
        self.watch = None
        self.mic_revision = 0
        self.muted_by_user = True

    def send(self, event, **data):
        self.host.emit(json.dumps(dict(event=event, **data), ensure_ascii=False))

    def status(self, step, **info):
        self.send("auth", service="tg", step=step, **info)

    async def start(self, m):
        if self.client and self.signed:
            return await self.ready()
        if self.client and not self.signed:
            await self.client.disconnect()
            self.client = None
        if not self.client:
            session = self.host.load()
            self.client = TelegramClient(
                StringSession(session or ""),
                int(m["apiID"]),
                m["apiHash"],
                device_model="KroSecret for iPhone",
                app_version="1.0",
                system_version="iOS",
                connection_retries=2,
                request_retries=1,
                timeout=9,
                flood_sleep_threshold=0,
                receive_updates=True,
                entity_cache_limit=300,
            )
            self.client.add_event_handler(self.update, events.Raw)
        if not self.client.is_connected():
            await asyncio.wait_for(self.client.connect(), 20)
        if await self.client.is_user_authorized():
            return await self.ready()
        self.status("phone")

    async def login(self, step, value):
        if self.client is None or self.signed:
            return
        if step == "phone":
            number = re.sub(r"[\s()-]", "", value)
            if not re.fullmatch(r"\+[1-9][0-9]{6,14}", number):
                return self.status("phone", note="أدخل الرقم مع رمز الدولة مثل ‎+964.")
            self.phone = number
            reply = await self.client.send_code_request(number)
            self.phone_hash = reply.phone_code_hash
            self.status("code")
            return
        if step == "code":
            if not self.phone_hash:
                return self.status("phone")
            try:
                await self.client.sign_in(
                    phone=self.phone,
                    code=value.strip(),
                    phone_code_hash=self.phone_hash,
                )
            except errors.SessionPasswordNeededError:
                return self.status("password")
        elif step == "password":
            await self.client.sign_in(password=value)
        else:
            return
        await self.ready()

    async def ready(self):
        self.signed = True
        self.phone = self.phone_hash = None
        user = await self.client.get_me()
        if not self.host.save(self.client.session.save()):
            self.send(
                "notice", text="تعذّر حفظ الجلسة في Keychain. ستحتاج تسجيل الدخول مجددًا."
            )
        self.status("ready", name=user.first_name or user.username or "Telegram")
        await self.list_rooms()

    async def list_rooms(self):
        if not self.signed:
            return
        self.send("listing")
        rooms = {}
        # Only summary flags from dialogs. Never fetch message history.
        async for d in self.client.iter_dialogs(ignore_migrated=True):
            if not (d.is_group or d.is_channel):
                continue
            if not getattr(d.entity, "call_active", False):
                continue
            rooms[str(d.id)] = (d.entity, d.name or "Telegram")
        self.rooms = rooms
        self.send(
            "rooms",
            items=[
                {"id": key, "name": n, "channel": bool(getattr(e, "broadcast", False))}
                for key, (e, n) in rooms.items()
            ],
        )

    async def join(self, m):
        if not self.signed or m["room"] not in self.rooms:
            raise MediaError()
        await self.leave()
        self.generation = m["id"]
        entity, self.title = self.rooms[m["room"]]
        if isinstance(entity, T.Channel):
            full = await self.client(F.channels.GetFullChannelRequest(entity))
        else:
            full = await self.client(F.messages.GetFullChatRequest(entity.id))
        call = full.full_chat.call
        if not call:
            raise MediaError()
        group = await self.client(F.phone.GetGroupCallRequest(call=call, limit=100))
        if (
            not isinstance(group.call, T.GroupCall)
            or group.call.schedule_date
            or group.call.rtmp_stream
        ):
            raise MediaError()
        payload = offer_data(m["sdp"])
        self.call, self.source = call, payload["ssrc"]
        self.revision = 0
        self.muted_by_user = True
        self.merge(group.participants)
        reply = await self.client(
            F.phone.JoinGroupCallRequest(
                call=call,
                join_as=T.InputPeerSelf(),
                params=T.DataJSON(data=json.dumps(payload)),
                muted=True,
                video_stopped=True,
            )
        )
        for u in reply.updates:
            if isinstance(u, T.UpdateGroupCallConnection) and not u.presentation:
                self.transport = json.loads(u.params.data)
            if isinstance(u, T.UpdateGroupCallParticipants) and u.call.id == call.id:
                self.merge(u.participants)
        if not self.transport:
            raise MediaError()
        self.respond(m["sdp"])
        self.watch = asyncio.create_task(self.watch_room(self.generation))

    def respond(self, sdp):
        self.revision += 1
        description = answer(sdp, self.transport, self.slots, self.revision)
        self.send(
            "_answer",
            id=self.generation,
            sdp=description,
            title=self.title,
            locked=self.locked,
        )

    def merge(self, rows, *, snapshot_revision=None):
        for p in rows:
            if p.is_self or p.source == self.source:
                # A periodic snapshot can arrive after a new mic command or admin update.
                if snapshot_revision is not None and snapshot_revision != self.mic_revision:
                    continue
                self.mic_revision += 1
                self.locked = bool(p.muted and not p.can_self_unmute)
                if p.muted and not self.muted_by_user:
                    self.muted_by_user = True
                    self.send(
                        "_mute", id=self.generation, muted=True, locked=self.locked
                    )
                continue
            if p.left or not p.source or p.muted_by_you:
                self.parts.pop(p.source, None)
            else:
                self.parts[p.source] = bool(p.muted)
        live = sorted(self.parts, key=self.parts.get)[:SLOTS]
        new = [s if s in live else 0 for s in self.slots]
        for s in live:
            if s not in new:
                new[new.index(0)] = s
        changed = new != self.slots
        self.slots = new
        return changed

    def renegotiate(self):
        if self.timer:
            self.timer.cancel()
        self.timer = asyncio.get_running_loop().call_later(
            0.4, self.send_change, self.generation
        )

    def send_change(self, g):
        if self.transport and self.generation == g:
            self.send("_renegotiate", id=g)

    async def update(self, u):
        if not self.call:
            return
        if isinstance(u, T.UpdateGroupCallParticipants) and u.call.id == self.call.id:
            if any(
                p.is_self and p.left and p.source == self.source for p in u.participants
            ):
                self.send("_ended", id=self.generation)
                return
            if self.merge(u.participants):
                self.renegotiate()
            self.send(
                "participants",
                id=self.generation,
                count=len(self.parts),
                locked=self.locked,
            )
        elif (
            isinstance(u, T.UpdateGroupCall)
            and u.call.id == self.call.id
            and isinstance(u.call, T.GroupCallDiscarded)
        ):
            self.send("_ended", id=self.generation)

    async def watch_room(self, g):
        while self.generation == g and self.call:
            await asyncio.sleep(25)
            if self.generation != g or not self.call:
                return
            try:
                snapshot_revision = self.mic_revision
                group = await asyncio.wait_for(
                    self.client(F.phone.GetGroupCallRequest(self.call, 100)), 10
                )
                if not self.call or self.generation != g:
                    return
                if isinstance(group.call, T.GroupCallDiscarded):
                    self.send("_ended", id=g)
                    return
                if len(group.participants) < 100:
                    self.parts.clear()
                if self.merge(group.participants, snapshot_revision=snapshot_revision):
                    self.renegotiate()
                self.send(
                    "participants", id=g, count=len(self.parts), locked=self.locked
                )
            except (errors.GroupcallForbiddenError, errors.GroupcallInvalidError):
                self.send("_ended", id=g)
                return
            except Exception:
                continue

    async def mute(self, value, request=0):
        if not self.call:
            return
        if not value and self.locked:
            self.send("_mute", id=self.generation, muted=True, locked=True)
            return
        self.mic_revision += 1
        if value:
            self.muted_by_user = True
        reply = await self.client(
            F.phone.EditGroupCallParticipantRequest(
                self.call, T.InputPeerSelf(), muted=value
            )
        )
        self.mic_revision += 1
        refused = False
        for u in getattr(reply, "updates", []):
            if (
                isinstance(u, T.UpdateGroupCallParticipants)
                and u.call.id == self.call.id
            ):
                refused = refused or any(
                    (p.is_self or p.source == self.source) and p.muted
                    for p in u.participants
                )
                self.merge(u.participants)
        self.muted_by_user = bool(value or refused or self.locked)
        self.send(
            "_mute",
            id=self.generation,
            muted=self.muted_by_user,
            locked=self.locked,
            request=request,
        )

    async def leave(self):
        call, source = self.call, self.source
        self.call = self.transport = None
        self.parts.clear()
        self.slots = [0] * SLOTS
        self.source = 0
        self.locked = False
        self.muted_by_user = True
        if self.timer:
            self.timer.cancel()
        if self.watch:
            self.watch.cancel()
        self.watch = self.timer = None
        if call and source:
            try:
                await asyncio.wait_for(
                    self.client(F.phone.LeaveGroupCallRequest(call, source)), 6
                )
            except Exception:
                self.send(
                    "notice", text="توقّف الصوت محليًا وتعذّر تأكيد المغادرة من تيليجرام."
                )

    async def logout(self):
        await self.leave()
        ok = True
        if self.client:
            try:
                if self.signed:
                    ok = await asyncio.wait_for(self.client.log_out(), 10)
            except Exception:
                ok = False
            finally:
                await self.client.disconnect()
        if not self.host.save(""):
            self.send("notice", text="تعذّر مسح الجلسة من Keychain.")
        self.client = None
        self.rooms.clear()
        self.phone = self.phone_hash = None
        self.signed = False
        self.status("off")
        if not ok:
            self.send("notice", text="تحقّق من إغلاق جلسة KroSecret في أجهزة تيليجرام.")

    async def dispatch(self, m):
        a = m["action"]
        if a == "start":
            await self.start(m)
        elif a == "auth":
            await self.login(m["step"], m["value"])
        elif a == "refresh":
            await self.list_rooms()
        elif a == "logout":
            await self.logout()
        elif a == "offer":
            await self.join(m)
        elif m.get("id") == self.generation:
            if a == "leave":
                await self.leave()
            elif a == "mute":
                await self.mute(bool(m["muted"]), m.get("request", 0))
            elif a == "reoffer" and self.transport:
                self.respond(m["sdp"])
            elif a == "hand" and self.call:
                await self.client(
                    F.phone.EditGroupCallParticipantRequest(
                        self.call, T.InputPeerSelf(), raise_hand=True
                    )
                )
                self.send("notice", text="أرسلت طلب التحدّث إلى المشرف.")

    async def handle(self, m):
        try:
            await asyncio.wait_for(
                self.dispatch(m),
                75 if m["action"] in ("start", "auth", "refresh") else 28,
            )
        except errors.PhoneCodeInvalidError:
            self.status("code", note="الرمز غير صحيح.")
        except errors.PasswordHashInvalidError:
            self.status("password", note="كلمة المرور غير صحيحة.")
        except (errors.PhoneCodeExpiredError, errors.PhoneNumberInvalidError):
            self.status("phone", note="راجع رقمك واطلب رمزًا جديدًا.")
        except Exception as err:
            action = m["action"]
            if isinstance(err, errors.FloodWaitError):
                message = f"انتظر {err.seconds} ثانية قبل المحاولة مجددًا."
            elif isinstance(err, MediaError):
                message = "الروم غير متاح للمحادثة التفاعلية، أو يستخدم وضع البث."
            else:
                message = "تعذّرت العملية. راجع الاتصال وصلاحياتك وإعدادات التطبيق."
            if action in ("offer", "reoffer"):
                self.send("_ended", id=m["id"])
                await self.leave()
            elif action == "mute":
                self.send("_mute", id=self.generation, muted=True, locked=self.locked)
            if action in ("auth", "start", "refresh") and not self.signed:
                self.status("off")
            self.send("notice", text=message)


async def serve(host):
    client = Voice(host)
    while True:
        packet = host.pop()
        if packet:
            await client.handle(json.loads(packet))
            del packet
        else:
            await asyncio.sleep(0.05 if client.signed or client.client else 0.18)


def main():
    import _kro

    asyncio.run(serve(_kro))
