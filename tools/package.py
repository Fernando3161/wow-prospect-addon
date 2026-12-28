"""Build and check the standalone Forever ZIP. Run from the repository root."""

import hashlib
import re
import tempfile
import zipfile
from pathlib import Path


ADDON = Path("WoWProspect")
TOC = "WoWProspect.toc"
MODULES = (
    "Diagnostics.lua", "Snapshots.lua", "Scanner.lua", "Planner.lua", "Market.lua",
    "Viewer.lua", "Preview.lua", "QueueCheck.lua", "Panel.lua", "Main.lua",
)


def build():
    manifest = (ADDON / TOC).read_text(encoding="utf-8").splitlines()
    versions = [line for line in manifest if line.startswith("## Version:")]
    if len(versions) != 1 or not re.fullmatch(r"## Version: \d+\.\d+\.\d+(?:-[\w.-]+)?", versions[0]):
        raise ValueError("Invalid addon version")
    version = versions[0].split()[-1]
    for field in ("Interface: 16001", "Author: Fernando Penaherrera", "SavedVariables: WoWProspectDB",
                  "OptionalDeps: TradeSkillMaster, TradeSkillMaster_AppHelper"):
        prefix = "## " + field.split(":")[0] + ":"
        if [line for line in manifest if line.startswith(prefix)] != ["## " + field]:
            raise ValueError("Expected " + field)
    if tuple(line for line in manifest if line and not line.startswith("#")) != MODULES:
        raise ValueError("Check the Forever load order before packaging")

    files = {}
    for name in (TOC, *MODULES):
        source = ADDON / name
        if source.resolve().parent != ADDON.absolute() or source.is_symlink():
            raise ValueError(f"Unexpected file location for {source}")
        files[source.as_posix()] = source.read_bytes().replace(b"\r\n", b"\n")

    license_text = Path("LICENSE").read_text(encoding="utf-8").strip().encode()
    if not license_text or license_text not in files["WoWProspect/Main.lua"]:
        raise ValueError("The distributed license must match LICENSE")

    out = Path("dist") / f"WoWProspect-{version}.zip"
    out.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as tmp:
        candidate = Path(tmp) / out.name
        with zipfile.ZipFile(candidate, "w") as archive:
            for name, data in files.items():
                info = zipfile.ZipInfo(name)
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
        with zipfile.ZipFile(candidate) as archive:
            if archive.namelist() != list(files) or archive.testzip() is not None:
                raise ValueError("Unexpected archive contents")
            stage = Path(tmp) / "stage"
            archive.extractall(stage)
            for name, data in files.items():
                if (stage / name).read_bytes() != data:
                    raise ValueError(f"Extraction mismatch for {name}")
        if out.exists() and out.read_bytes() != candidate.read_bytes():
            raise FileExistsError(f"Refusing to overwrite a different build at {out}")
        if not out.exists():
            candidate.rename(out)
    digest = hashlib.sha256(out.read_bytes()).hexdigest()
    out.with_suffix(".zip.sha256").write_bytes(f"{digest}  {out.name}\n".encode("ascii"))
    print(out, len(files), "files, SHA-256", digest)
    return out


if __name__ == "__main__":
    build()
