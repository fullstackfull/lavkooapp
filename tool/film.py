#!/usr/bin/env python3
"""A short film of one movement of the app, and a strip of its pictures.

The app is held open by `test/served_world/the_app_is_driven_on_a_computer.dart`. Its clock goes slower while it is filmed, so that
every frame is drawn and photographed at its own moment, and the film plays at the speed of the app:

    tool/film.py --port 8509 --to films gate-opens '{"tap": {"text": "Sign in"}}' --frames 45

What is done is given as the order `film` of that driver takes it: "tap", "go" or "back". Needs ffmpeg.
"""

import argparse
import json
import pathlib
import subprocess
import tempfile
import urllib.request


def ask(port: int, order: dict) -> None:
    request = urllib.request.Request(
        f"http://127.0.0.1:{port}/film",
        data=json.dumps(order).encode(),
        headers={"Content-Type": "application/json"},
    )
    direct = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    with direct.open(request, timeout=600) as answer:
        said = json.load(answer)
    if "failed" in said:
        raise SystemExit(said["failed"])


def ffmpeg(*words: str) -> None:
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", *words], check=True)


def main() -> None:
    told = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    told.add_argument("name")
    told.add_argument("act", type=json.loads)
    told.add_argument("--port", type=int, required=True)
    told.add_argument("--to", type=pathlib.Path, required=True)
    told.add_argument("--fps", type=int, choices=(30, 60), default=30)
    told.add_argument("--frames", type=int, default=36)
    told.add_argument("--slow", type=int, default=12, help="how many times slower the app goes meanwhile")
    told.add_argument("--ratio", type=float, default=1.5, help="pixels of the film for one of the screen")
    told.add_argument("--rest", type=float, default=0.8, help="seconds the last picture stays")
    film = told.parse_args()
    film.to.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as folder:
        ask(film.port, {
            **film.act,
            "to": folder,
            "frames": film.frames,
            "every": round(1000 / film.fps),
            "slow": film.slow,
            "ratio": film.ratio,
        })
        pictures = f"{folder}/%03d.png"
        ffmpeg("-framerate", str(film.fps), "-i", pictures,
               "-vf", f"tpad=stop_mode=clone:stop_duration={film.rest},pad=ceil(iw/2)*2:ceil(ih/2)*2",
               "-c:v", "libx264", "-crf", "21", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
               str(film.to / f"{film.name}.mp4"))
        every = max(1, film.frames // 8)
        ffmpeg("-i", pictures, "-vf", f"select=not(mod(n\\,{every})),scale=240:-1,tile=8x1:padding=8",
               "-frames:v", "1", "-q:v", "3", str(film.to / f"{film.name}.jpg"))


if __name__ == "__main__":
    main()
