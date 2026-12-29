"""End-to-end loopback test for NMU. Optional GODOT_EXE points to a specific engine."""
from pathlib import Path
import os
import shutil
import socket
import subprocess
import tempfile
import time

project = Path(__file__).resolve().parents[1]
where = os.environ.get("GODOT_EXE") or shutil.which("godot4") or shutil.which("godot")
if not where:
    where = next((p for p in (Path.home()/"Desktop"/"游戏引擎").rglob("Godot*stable_win64.exe") if p.is_file()), None)
if not where:
    raise SystemExit("Set GODOT_EXE to a Godot 4.7 x64 executable.")
with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
    if hasattr(socket, "SO_EXCLUSIVEADDRUSE"):
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
    try:
        sock.bind(("127.0.0.1", 26991))
    except OSError as exc:
        raise SystemExit(f"Local test port already busy, leaving existing processes untouched: {exc}")
folder = Path(tempfile.mkdtemp(prefix="nmu_lan_game_"))
print("Logs:",folder,flush=True)
def log(side):
    return (folder/f"{side}.log").read_text(encoding="utf8",errors="replace")
args = [str(where), "--headless", "--max-fps", "60", "--path", str(project), "--script","res://previews/lan_game.gd","--"]
children = {}
def launch(side):
    with (folder/f"{side}.log").open("wb") as out:
        children[side] = subprocess.Popen(args+[side],stdout=out,stderr=subprocess.STDOUT,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
try:
    limit = time.monotonic()+48
    launch("host")
    while "HOST_READY" not in log("host"):
        if children["host"].poll() is not None or time.monotonic()>limit-28:
            raise SystemExit("Host did not become ready")
        time.sleep(.1)
    launch("client")
    while any(c.poll() is None for c in children.values()):
        if time.monotonic()>limit:
            raise SystemExit("Timed out waiting for both test instances")
        if any(c.poll() not in (None,0) for c in children.values()):
            raise SystemExit("A test instance failed")
        time.sleep(.1)
    for side, child in children.items():
        output = log(side)
        if child.returncode or f"{side.upper()}_PASS" not in output or "ERROR:" in output:
            raise SystemExit(f"{side} failed")
    print("LAN_GAME_PASS")
finally:
    for side, child in children.items():
        if child.poll() is None:
            child.kill()
            child.wait(timeout=5)
        print(side,log(side)[:2600])