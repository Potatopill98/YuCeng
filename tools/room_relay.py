"""Private four-player relay. Only the host and its own guests can exchange game frames.

Python 3.11+, websockets 15.0.1. See docs/guangzhou-relay.md. TLS is mandatory.
"""
import argparse
import asyncio
import os
import re
import secrets
import ssl
import string
import struct
from dataclasses import dataclass, field

from websockets.asyncio.server import serve
from websockets.exceptions import ConnectionClosed


MAX_ROOMS = 8
MAX_FRAME = 1454
TAGS = {"LC7", "FW09", "MS10"}
ALPHABET = string.ascii_uppercase + string.digits


@dataclass
class Peer:
    ws: object
    out: asyncio.Queue = field(default_factory=lambda: asyncio.Queue(maxsize=96))
    closing: bool = False

    def enqueue(self, data):
        if self.closing:
            return
        try:
            self.out.put_nowait(data)
        except asyncio.QueueFull:
            self.closing = True
            asyncio.create_task(self.ws.close(1013, "backlog"))

    async def send_loop(self):
        while True:
            await self.ws.send(await self.out.get())


@dataclass
class Room:
    tag: str
    key: str = field(default_factory=lambda: secrets.token_hex(16))
    members: dict = field(default_factory=dict)
    serial: int = 1


class Relay:
    def __init__(self, token):
        self.token = token
        self.rooms = {}
        self.connections = 0

    async def __call__(self, ws):
        if ws.request.path != "/room" or self.connections >= MAX_ROOMS * 6:
            await ws.close(1013, "unavailable")
            return
        self.connections += 1
        try:
            async with asyncio.timeout(5):
                login = await ws.recv()
            if not isinstance(login, str) or len(login) > 128 or not login.isascii():
                return
            parts = login.split()
            if len(parts) != 4 or parts[0] != "YC1" or not secrets.compare_digest(parts[1], self.token):
                await ws.send("ERR AUTH")
                return
            await self.join(Peer(ws), *parts[2:])
        except (ConnectionClosed, TimeoutError):
            pass
        finally:
            self.connections -= 1

    async def join(self, peer, action, value):
        if action == "HOST" and value in TAGS:
            if len(self.rooms) >= MAX_ROOMS:
                await peer.ws.send("ERR BUSY")
                return
            while True:
                code = "".join(secrets.choice(ALPHABET) for _ in range(8))
                if code not in self.rooms:
                    break
            room = self.rooms[code] = Room(value)
            slot = 1
        elif action == "JOIN" and value in self.rooms:
            code = value
            room = self.rooms[code]
            if len(room.members) >= 4:
                await peer.ws.send("ERR FULL")
                return
            room.serial += 1
            slot = room.serial
            room.members[1].enqueue(f"ENTER {slot}")
        else:
            await peer.ws.send("ERR MISSING")
            return
        room.members[slot] = peer
        peer.enqueue(f"OK {code} {room.tag} {room.key}")
        sending = asyncio.create_task(peer.send_loop())
        try:
            deadline = asyncio.get_running_loop().time() + 1
            budget = 420 if slot == 1 else 180
            while True:
                # A lone host legitimately sends no gameplay traffic.
                if slot == 1:
                    data = await peer.ws.recv()
                else:
                    data = await asyncio.wait_for(peer.ws.recv(), 18)
                now = asyncio.get_running_loop().time()
                if now >= deadline:
                    deadline = now + 1
                    budget = 420 if slot == 1 else 180
                budget -= 1
                if budget < 0 or not isinstance(data, bytes) or not (32 <= len(data) <= MAX_FRAME):
                    return
                dst = struct.unpack_from("<I", data)[0]
                if (slot == 1) == (dst == 1):
                    return
                other = room.members.get(dst)
                if other is not None:
                    other.enqueue(struct.pack("<I", slot) + data[4:])
        finally:
            room.members.pop(slot, None)
            sending.cancel()
            if slot == 1:
                self.rooms.pop(code, None)
                for guest in list(room.members.values()):
                    asyncio.create_task(guest.ws.close(1001, "host left"))
            elif 1 in room.members:
                room.members[1].enqueue(f"LEFT {slot}")
            await asyncio.gather(sending, return_exceptions=True)


async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8443)
    parser.add_argument("--cert", required=True)
    parser.add_argument("--key", required=True)
    args = parser.parse_args()
    secret = os.environ.get("YUCENG_ROOM_TOKEN", "")
    if not re.fullmatch(r"[A-Za-z0-9_-]{24,96}", secret):
        raise SystemExit("Set a private YUCENG_ROOM_TOKEN first")
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(args.cert, args.key)
    async with serve(Relay(secret), args.bind, args.port, ssl=ctx, origins=[None],
                     compression=None, max_size=MAX_FRAME, max_queue=32, write_limit=32768,
                     open_timeout=6, ping_interval=10, ping_timeout=22, close_timeout=2):
        print("ROOM_RELAY_READY", flush=True)
        await asyncio.Future()


if __name__ == "__main__":
    asyncio.run(main())
