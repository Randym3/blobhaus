"""Puts the page, the sounds, and dist/web/game.wasm together. build.sh runs this."""
import base64
import gzip
import json
import pathlib
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
PAGE, OUT, SOUNDS = ROOT / "Web", ROOT / "dist" / "web", ROOT / "dist" / "web-sounds"


def text(path):
    return base64.b64encode(path.read_bytes()).decode()


def make_mp3(job):
    """Every browser plays MP3. The Mac app's files are bigger, or don't play everywhere."""
    source, target, quality = job
    if not target.exists() or target.stat().st_mtime < source.stat().st_mtime:
        target.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", source, "-c:a", "libmp3lame", *quality, target], check=True)


def make_sounds():
    sounds = sorted((ROOT / "Resources/Sounds").glob("*.wav"))
    music = sorted((ROOT / "Resources/Music").glob("*.m4a"))
    jobs = [(path, SOUNDS / f"{path.stem}.mp3", ["-q:a", "4"]) for path in sounds]
    jobs += [(path, OUT / "music" / f"{path.stem}.mp3", ["-b:a", "96k"]) for path in music]
    with ThreadPoolExecutor() as workers:
        list(workers.map(make_mp3, jobs))
    # Sounds that are heard often have more than one file: hurt, hurt-2, hurt-3.
    variants = {}
    for path in sorted(sounds, key=lambda path: (len(path.stem), path.stem)):
        variants.setdefault(path.stem.split("-")[0], []).append(path.stem)
    rounds = json.loads((ROOT / "Resources/Music/rounds.json").read_text())
    # The short ones travel together, because 79 requests take a phone longer than one.
    files = {f"sounds/{path.stem}.mp3": text(SOUNDS / f"{path.stem}.mp3") for path in sounds}
    (OUT / "sounds.json").write_text(json.dumps({"sounds": variants, "rounds": rounds, "files": files}))


def make_page():
    size = (OUT / "game.wasm").stat().st_size
    page = (PAGE / "index.html").read_text().replace('<html lang="en">', f'<html lang="en" data-game-size="{size}">')
    (OUT / "index.html").write_text(page)
    for name in ["style.css", "painter.js", "sound.js", "saves.js", "controls.js", "game.js", "icon.png"]:
        (OUT / name).write_bytes((PAGE / name).read_bytes())
    return page


def make_single_file(page):
    """Everything inside one HTML file, for playing without a server."""
    icon = f'href="data:image/png;base64,{text(PAGE / "icon.png")}"'
    page = page.replace('<link rel="stylesheet" href="style.css">', f"<style>\n{(PAGE / 'style.css').read_text()}</style>")
    page = page.replace('href="icon.png"', icon)
    files = {str(path.relative_to(OUT)): text(path) for path in [OUT / "sounds.json", *OUT.glob("music/*.mp3")]}
    # A third of the size. Servers do the same by themselves.
    files["game.wasm.gz"] = base64.b64encode(gzip.compress((OUT / "game.wasm").read_bytes())).decode()
    page = page.replace("<script src=", f"<script>window.BLOBHAUS_FILES = {json.dumps(files)}</script>\n<script src=", 1)
    page = re.sub(r'<script src="(\w+\.js)"></script>', lambda match: f"<script>\n{(PAGE / match[1]).read_text()}</script>", page)
    (ROOT / "dist" / "Blobhaus.html").write_text(page)


if __name__ == "__main__":
    make_sounds()
    make_single_file(make_page())
