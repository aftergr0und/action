"""Builds the browser version and packs it for itch.io.

    python tools/build_web.py [output.zip]

Needs Godot 4.8 with its export templates (Editor > Manage Export Templates).
Set GODOT to the executable if it is neither on the PATH nor where run_game.bat looks.
"""
import os, pathlib, shutil, subprocess, sys, tempfile, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
WINDOWS = pathlib.Path.home() / "Godot/4.8-stable/Godot_v4.8-stable_win64_console.exe"


def godot(*args):
    exe = os.environ.get("GODOT") or shutil.which("godot") or str(WINDOWS)
    done = subprocess.run([exe, "--headless", "--path", str(GAME), *args],
                          capture_output=True, text=True, encoding="utf-8", errors="replace")
    if done.returncode or "SCRIPT ERROR" in done.stdout + done.stderr:
        sys.exit(done.stdout[-3000:] + done.stderr[-3000:])


def main():
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "build/the-boss-web.zip").resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    godot("--import")
    godot("--script", "web/bake.gd")
    with tempfile.TemporaryDirectory() as folder:
        godot("--export-release", "Web", str(pathlib.Path(folder) / "index.html"))
        files = sorted(pathlib.Path(folder).iterdir())
        if not {"index.html", "index.wasm", "index.pck"} <= {f.name for f in files}:
            sys.exit("export is incomplete: are the 4.8 export templates installed?")
        # itch.io wants index.html at the top of the zip.
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for f in files:
                z.write(f, f.name)
    print(f"{out}  {out.stat().st_size / 1e6:.1f} MB")


main()
