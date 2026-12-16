#!/usr/bin/env python3
"""Offline review reel. Does not read, overwrite or import any game media."""
import argparse
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

os.environ["OPENBLAS_NUM_THREADS"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"

from ink import Ink
from press import payout
from central import powerhouse, core
from outposts import wake
from score import record

FPS = 24
LENGTH = 14.5
SHOTS = (
    (0., payout, ()),
    (2.50, powerhouse, ()),
    (4.25, core, ()),
    (6.75, powerhouse, (True,)),
    (8.25, wake, ()),
    (10.75, wake, (True,)),
)


def frame(width, height, time):
    drawing = Ink(width, height)
    for start, draw, args in reversed(SHOTS):
        if time >= start:
            draw(drawing, time-start, *args)
            break
    drawing.dust(time)
    drawing.finish_frame(time, LENGTH)
    return drawing.sheet


def export(output, audio, tall):
    w, h = (720,1280) if tall else (1280,720)
    name = "Vertical" if tall else "Horizontal"
    destination = output / f"Central-{name}.mp4"
    print(f"Rendering {destination}", flush=True)
    command = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-threads", "1",
        "-filter_threads", "1", "-f", "rawvideo", "-pixel_format", "bgra",
        "-s", f"{w}x{h}", "-framerate", str(FPS), "-i", "-", "-i", str(audio),
        "-pix_fmt", "yuv420p", "-c:v", "libx264", "-threads", "2",
        "-preset", "medium", "-crf", "17", "-movflags", "+faststart",
        "-c:a", "aac", "-b:a", "160k", str(destination),
    ]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as encoder:
        for index in range(round(LENGTH*FPS)):
            sheet = frame(w, h, index/FPS)
            encoder.stdin.write(sheet.get_data())
    if encoder.returncode:
        raise subprocess.CalledProcessError(encoder.returncode, command)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("output", type=Path, help="directory for the two review MP4s")
    cli.add_argument("--only", choices=["horizontal", "vertical"])
    args = cli.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as tmp:
        audio_file = Path(tmp) / "foley.wav"
        record(audio_file, LENGTH)
        for orientation in ("horizontal", "vertical"):
            if not args.only or orientation == args.only:
                export(args.output, audio_file, orientation == "vertical")
