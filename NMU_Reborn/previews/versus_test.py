"""Real Godot/ENet PvP regression, with an ephemeral loopback port and no profile writes."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import shutil
import socket
import subprocess
import tempfile
import time


PROJECT = Path(__file__).resolve().parents[1]


def engine():
    path = os.environ.get("GODOT_EXE") or shutil.which("godot4") or shutil.which("godot")
    if not path:
        path = next((p for p in (Path.home() / "Desktop" / "游戏引擎").rglob(
            "Godot*stable_win64.exe") if p.is_file()), None)
    if not path:
        raise SystemExit("Set GODOT_EXE to Godot 4.7.x")
    return str(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--players", type=int, choices=(2, 3, 4), default=4)
    parser.add_argument("--park", action="store_true", help="Run the alternate Mulan map")
    parser.add_argument("--render", action="store_true", help="Capture rendered client views in previews/")
    options = parser.parse_args()
    folder = Path(tempfile.mkdtemp(prefix="nmu_versus_"))
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    if port == 26991:
        raise SystemExit("Refusing the normal game port")
    print("Isolated port", port, "logs", folder, flush=True)
    display = ["--position", "-2500,40", "--resolution", "1440x810"] if options.render else ["--headless"]
    launch = [engine(), *display, "--max-fps", "60", "--path", str(PROJECT),
              "--script", "res://previews/versus_game.gd", "--",
              str(port), str(options.players), folder.as_posix()]
    processes = {}
    deadline = time.monotonic() + 90

    def output(slot):
        return (folder / f"{slot}.log").read_text(encoding="utf8", errors="replace")

    def poll():
        for slot, process in processes.items():
            state = process.poll()
            if state not in (0, None) or "ERROR:" in output(slot):
                raise SystemExit(f"Scene {slot} failed")
        if time.monotonic() > deadline:
            raise SystemExit("Timed out waiting for scenes")
        time.sleep(.08)

    try:
        for slot in range(options.players):
            with (folder / f"{slot}.log").open("wb") as log:
                processes[slot] = subprocess.Popen(
                    [*launch, str(slot), "park" if options.park else "lake"], stdout=log, stderr=subprocess.STDOUT,
                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            while not (folder / f"joined_{slot}").exists():
                poll()
                if processes[slot].poll() is not None:
                    raise SystemExit(f"Scene {slot} exited before joining")
            print("Joined slot", slot, flush=True)
        while any(child.poll() is None for child in processes.values()):
            poll()
        for slot, process in processes.items():
            data = output(slot)
            if process.returncode != 0 or "ERROR:" in data or f"VERSUS_PASS {slot}" not in data:
                raise SystemExit(f"Scene {slot} did not pass")
        print("VERSUS_GAME_PASS", options.players, "players", "park" if options.park else "lake", flush=True)
    finally:
        for slot, process in processes.items():
            if process.poll() is None:
                process.kill()
                process.wait(timeout=5)
            print(f"--- SLOT {slot} ---\n{output(slot)[-4200:]}", flush=True)


if __name__ == "__main__":
    main()
