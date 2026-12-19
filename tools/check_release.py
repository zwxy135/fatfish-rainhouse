"""Offline integrity check for a source checkout or extracted ZIP. Python 3.9+."""
import argparse
import hashlib
import json
import re
import struct
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def read_text(path):
    return path.read_text(encoding="utf-8")


def verify_assets(runtime):
    data = json.loads(read_text(ROOT / "tools/assets.json"))
    hashes = data["files"]
    expected = {p for p in runtime if p.endswith((".dat", ".texdata"))}
    require(expected == set(hashes), "asset list differs from runtime.files")
    for name, digest in hashes.items():
        actual = hashlib.sha256((SRC / name).read_bytes()).hexdigest()
        require(actual == digest, f"asset digest mismatch in {name}")

    for name, info in data["assembled"].items():
        require(not (SRC / name).exists(), f"local mesh would override parts of {name}")
        digest = hashlib.sha256()
        size = 0
        for i in range(info["parts"]):
            part = Path(name).with_suffix(f".{i:03d}.dat").name
            require(part in hashes, f"part {part} missing from manifest")
            raw = (SRC / part).read_bytes()
            digest.update(raw)
            size += len(raw)
        require(size == info["size"] and digest.hexdigest() == info["sha256"],
                f"reassembled mesh does not match {name}")
    for index in range(4):
        require(f"joint{index}.dat" in hashes and f"fish{index}.texdata" in hashes,
                f"missing resident model or texture {index}")
    print(f"Verified {len(hashes)} assets, {len(data['assembled'])} split meshes, 4 models")


def verify_audio():
    for name, version, count in (("fish_calls.dat", 9, 57), ("soundbank.dat", 8, 44)):
        data = (SRC / name).read_bytes()
        fmt, rate, total = struct.unpack_from("<III", data)
        require(fmt == version and total == count, f"bad header in {name}")
        pos, loops, ids = 12, set(), set()
        for _ in range(total):
            if fmt == 9:
                n, size = struct.unpack_from("<BI", data, pos)
                pos += 5
                loop = False
            else:
                n, channels, loop, size = struct.unpack_from("<BBBI", data, pos)
                pos += 7
                require(channels in (1, 2), "invalid channel count")
            label = data[pos:pos + n].decode("ascii")
            pos += n + size
            require(size and pos <= len(data) and label not in ids, f"bad clip in {name}")
            ids.add(label)
            if loop:
                loops.add(label)
        require(pos == len(data), f"extra data in {name}")
        if fmt == 9:
            index = json.loads(read_text(SRC / "call_index.json"))
            require(rate == index["rate"] and ids == set(index["adjust"]), "bad voice index")
            require(ids.issuperset(index["click"] + index["added"]), "missing voice clip")
        else:
            require(loops == {"rain", "pane", "air", "stove", "water", "draft", "clock", "sleep"},
                    "unexpected ambience layer")
            require(ids - loops == {f"{kind}{i}" for kind in ("wood", "rug", "stair", "plush", "cloth", "page", "bun", "button")
                                     for i in range(5 if kind in ("wood", "rug", "stair", "plush") else 4)},
                    "unexpected effect")
    print("Verified 57 calls, 8 ambience loops and 36 effects")


# Inspect the index offline, without querying or loading any user's credentials.
BINARY_MARKERS = (
    b"-----BEGIN ", b"sk-proj-",
    b"github_pat_", b"sk-", b"ghp_", b"gho_", b"ghs_", b"ghr_", b"ghu_",
    b":\\Users\\", b":/Users/", b"Authorization: Bearer ",
)
PRIVATE_TEXT = re.compile(
    r"(?i)(?:[a-z]:[\\/](?:Users|Program Files|Documents and Settings)[\\/]|"
    r"/(?:Users|home)/[^/\s]+/|-----BEGIN [A-Z ]*PRIVATE KEY-----|"
    r"gh[pousr]_[a-z0-9]{24,}|github_pat_[a-z0-9_]{42,}|\bsk-[a-z0-9_-]{18,}|"
    r"(?:AKIA|ASIA)[A-Z0-9]{16}\b|AIza[A-Za-z0-9_-]{35}|"
    r"[a-z0-9.%_+-]{1,64}@[a-z0-9.-]{1,190}\.[a-z]{2,25}\b|https?://[^/\s:]+:[^/\s]+@|"
    r"\bBearer\s+[a-z0-9_./=+-]{16,}|"
    r"(?:api[_-]?key|password|secret|token)[\"']?\s*[:=]\s*['\"][a-z0-9_./+=-]{12,})"
)


def check_public_file(name, data):
    def safe(text):
        require(not PRIVATE_TEXT.search(text), f"review possible private data in {name}")

    if name.endswith(".png") or re.fullmatch(r"src/sample\d+\.dat", name):
        require(data.startswith(b"\x89PNG\r\n\x1a\n"), f"bad screenshot or sample {name}")
        offset, last = 8, b""
        while offset + 12 <= len(data) and last != b"IEND":
            size, last = struct.unpack_from(">I4s", data, offset)
            require(last in (b"IHDR", b"PLTE", b"IDAT", b"IEND", b"sRGB", b"gAMA", b"cHRM", b"tRNS"),
                    f"unexpected image metadata in {name}")
            offset += 12 + size
        require(last == b"IEND" and offset == len(data), f"trailing data or incomplete image in {name}")
    elif name.endswith((".dat", ".texdata")):
        for marker in BINARY_MARKERS:
            pos = data.find(marker)
            while pos >= 0:
                safe(data[max(0, pos - 80):pos + 180].decode("latin-1"))
                pos = data.find(marker, pos + len(marker))
    else:
        safe(data.decode("utf-8"))
    if name == "src/gallery_demo.json":
        items = json.loads(data)["works"]
        require(all(not {"name", "zone", "created_at", "finished_at", "seconds"} & set(item)
                    for item in items), "demo art includes personal metadata")


def verify_tracked(runtime):
    # Check index bytes, including new files. Never print a matching credential.
    if not (ROOT / ".git").exists():
        raise ValueError("--tracked requires a Git checkout")

    def git(*args):
        return subprocess.check_output(["git", *args], cwd=ROOT)

    names = git("ls-files", "-z").decode("utf-8").strip("\0").split("\0")
    allowed = {"src/" + name for name in runtime}
    allowed.update("src/" + name + ".gd" for name in
                   "pack verify stress sim_check crowd_check resume_check meter telemetry seed_art".split())
    allowed.update({"LICENSE", "README.md", "ASSETS.md", "CONTRIBUTING.md", ".gitignore", ".gitattributes",
                    "bridge/paint_h3.py", "bridge/atelier.py", "tools/assets.json", "tools/runtime.files",
                    "tools/build_lighting.cmd"})
    require(allowed.issubset(names), "missing project files from the index")
    committed = {entry.split(b"\t", 1)[1].decode(): entry.split(b" ", 1)[0]
                 for entry in git("ls-files", "-sz").split(b"\0") if entry}
    for name in names:
        require(name in allowed or re.fullmatch(r"(tools/[A-Za-z0-9_]+\.(py|cpp)|docs/[A-Za-z0-9_-]+\.md|docs/images/[a-z0-9_]+\.png)", name),
                f"unexpected tracked file {name}")
        path = ROOT / name
        require(path.is_file() and not path.is_symlink(), f"not a regular file {name}")
        require(path.stat().st_size < 25 * 1024**2, f"large file {name}")
        require(committed.get(name) == b"100644", f"unexpected file mode in {name}")
        # Inspect the bytes that will actually be published, including binary
        # images and runtime assets. Never echo a match or a request header.
        content = git("show", ":" + name)
        check_public_file(name, content)
    require(not git("diff", "--name-only"), "unstaged changes would make results unreliable")
    print(f"Checked {len(names)} tracked files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tracked", action="store_true", help="also check staged files")
    args = parser.parse_args()
    names = (ROOT / "tools/runtime.files").read_text(encoding="utf-8").splitlines()
    require(names == sorted(set(names)), "runtime.files must be sorted and unique")
    runtime = set(names)
    for name in names:
        require(re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", name) and not name.startswith("track"),
                "unexpected runtime filename")
        file = SRC / name
        require(file.is_file() and not file.is_symlink(), f"missing {name}")
        if name.endswith(".json"):
            json.loads(read_text(file))
    verify_assets(runtime)
    verify_audio()
    if args.tracked:
        verify_tracked(runtime)
    print(f"OK. {len(names)} runtime files")


if __name__ == "__main__":
    main()
