"""スタックチャン（stackchan-mcp gateway）への口。母艦で動かす。

- 温湿度: スタックチャンの Grove Port A に挿した ENV III（SHT30, 0x44）を、
  gateway の i2c_write / i2c_read で読む。ファームの書き換えは要らない
- 話す: gateway の say。文頭の絵文字が顔と声の感情になる（😊 😢 😲 😳 🤔）
  既定は gateway の既定の声（いまは VOICEVOX）。REPTILES_VOICE=irodori で Ono_Anna（uni2 の Qwen3-TTS）。
  指定した声で失敗したら VOICEVOX で言い直す
- 聞く: gateway の listen。beat mode がマイクを使っていたら、聞く間だけ止めて戻す

gateway の URL は STACKCHAN_GATEWAY（既定 http://127.0.0.1:8767/mcp）。
mcp パッケージが要るので、stackchan-lab の .venv の python で動かす。
"""
import asyncio, contextlib, json, os, sys, pathlib

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sensor_hub import crc8  # noqa: E402

GATEWAY = os.environ.get("STACKCHAN_GATEWAY", "http://127.0.0.1:8767/mcp")
VOICE = os.environ.get("REPTILES_VOICE") or None  # None = gateway の既定


class Link:
    """async with Link() as s: await s.read_env() / s.say(...) / s.listen(...)"""

    async def __aenter__(self):
        from mcp import ClientSession
        from mcp.client.streamable_http import streamablehttp_client
        self._stack = contextlib.AsyncExitStack()
        read, write, _ = await self._stack.enter_async_context(streamablehttp_client(GATEWAY))
        self._s = await self._stack.enter_async_context(ClientSession(read, write))
        await self._s.initialize()
        return self

    async def __aexit__(self, *exc):
        await self._stack.aclose()

    async def call(self, name, **args):
        r = await self._s.call_tool(name, args)
        text = r.content[0].text if r.content else "{}"
        try:
            out = json.loads(text)
        except ValueError:
            out = {"error": text}
        if r.isError and "error" not in out:
            out["error"] = text
        return out

    async def read_env(self, addr=0x44):
        w = await self.call("i2c_write", addr=addr, bytes=[0x24, 0x00])  # 単発・高精度
        if not w.get("ok"):
            raise IOError(f"i2c_write: {w.get('error')}")
        await asyncio.sleep(0.03)
        r = await self.call("i2c_read", addr=addr, n_bytes=6)
        if not r.get("ok"):
            raise IOError(f"i2c_read: {r.get('error')}")
        b = bytes(r["bytes"])
        if crc8(b[0:2]) != b[2] or crc8(b[3:5]) != b[5]:
            raise IOError("SHT30 CRC 不一致")
        t = -45 + 175 * ((b[0] << 8) | b[1]) / 65535
        h = 100 * ((b[3] << 8) | b[4]) / 65535
        return round(t, 2), round(h, 1)

    async def say(self, text, voice=None):
        """話す。使えた声の名前を返す。両方だめなら IOError。"""
        voice = voice or VOICE
        r = await self.call("say", text=text, **({"voice": voice} if voice else {}))
        if r.get("engine") and not r.get("error"):
            return r["engine"]
        if voice and voice != "voicevox":  # 声の橋や uni2 が落ちていても、知らせは落とさない
            r2 = await self.call("say", text=text, voice="voicevox")
            if r2.get("engine") and not r2.get("error"):
                return "voicevox(代わり)"
            raise IOError(f"say: {r.get('error')} / voicevox: {r2.get('error')}")
        raise IOError(f"say: {r.get('error')}")

    async def listen(self, duration_ms=4000):
        """聞き取った文字列を返す。beat mode が動いていたら、その間だけ止める。"""
        snap = await self.call("beat_meta_snapshot")
        paused = bool(snap.get("active"))
        if paused:
            await self.call("beat_mode_stop")
        try:
            r = await self.call("listen", duration_ms=duration_ms, motion="face-only")
        finally:
            if paused:
                await self.call("beat_mode_start", sensitivity=snap.get("sensitivity", 0.5))
        if r.get("error"):
            raise IOError(f"listen: {r['error']}")
        return (r.get("text") or r.get("transcript") or "").strip()


def read_env(addr=0x44):
    async def go():
        async with Link() as s:
            return await s.read_env(addr)
    return asyncio.run(go())


def say(text, voice=None):
    async def go():
        async with Link() as s:
            return await s.say(text, voice)
    return asyncio.run(go())


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["--say"]:
        print(say(" ".join(a[1:])))
    else:
        print(*read_env())
