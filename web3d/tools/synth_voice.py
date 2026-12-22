import asyncio, json, os, sys
import edge_tts

VOICE = "zh-CN-XiaoxiaoNeural"
RATE = "-2%"
PITCH = "+4Hz"

async def synth_one(job, sem, ok, fail):
    path = job["file"]
    if os.path.exists(path) and os.path.getsize(path) > 2000 and "--force" not in sys.argv:
        ok.append(job["name"]); return
    async with sem:
        for attempt in range(4):
            try:
                c = edge_tts.Communicate(job["text"], VOICE, rate=RATE, pitch=PITCH)
                await c.save(path)
                if os.path.getsize(path) > 2000:
                    ok.append(job["name"]); return
            except Exception as e:
                if attempt == 3:
                    fail.append((job["name"], repr(e)[:120]))
                await asyncio.sleep(0.8 * (attempt + 1))

async def main():
    jobs = json.load(open(sys.argv[1]))
    sem = asyncio.Semaphore(3)
    ok, fail = [], []
    await asyncio.gather(*[synth_one(j, sem, ok, fail) for j in jobs])
    print(f"synth ok={len(ok)} fail={len(fail)}")
    for name, err in fail:
        print("FAIL", name, err)
    if fail: sys.exit(1)

asyncio.run(main())
