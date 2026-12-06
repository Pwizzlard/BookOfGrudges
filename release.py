import json, os, re, subprocess, sys, zipfile
from pathlib import Path

here = Path(__file__).parent
toc = (here / "BookOfGrudges.toc").read_text(encoding="utf-8")
version = re.search(r"^## Version:\s*(\S+)", toc, re.M).group(1)
interface = int(re.search(r"^## Interface:\s*(\d+)", toc, re.M).group(1))
project = re.search(r"^## X-Curse-Project-ID:\s*(\d+)", toc, re.M)
title = f"Dawi Book of Grudges {version}"
tag = f"v{version}"
out = here / "dist"
out.mkdir(exist_ok=True)
zip_path = out / f"BookOfGrudges-{version}-forever.zip"
files = ["BookOfGrudges.toc", "Core.lua", "UI.lua", "Hooks.lua", "README.md", "LICENSE"] + [f"Media/{p.name}" for p in sorted((here / "Media").iterdir())]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for name in files:
        z.write(here / name, f"BookOfGrudges/{name}")
meta = out / "release.json"
meta.write_text(json.dumps({"releases": [{"name": "Dawi Book of Grudges", "version": tag, "filename": zip_path.name, "nolib": False,
                                          "metadata": [{"flavor": "forever", "interface": interface}]}]}, indent=1))
notes = sys.argv[1] if len(sys.argv) > 1 else title
if subprocess.run(["gh", "release", "view", tag], capture_output=True).returncode == 0:
    subprocess.check_call(["gh", "release", "upload", tag, str(zip_path), str(meta), "--clobber"])
else:
    subprocess.check_call(["gh", "release", "create", tag, str(zip_path), str(meta), "--title", title, "--notes", notes])
print(tag, zip_path.name)

def saved_token():
    import winreg
    try:
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as key:
            return winreg.QueryValueEx(key, "CF_API_TOKEN")[0]
    except OSError:
        return None


token = os.environ.get("CF_API_TOKEN") or saved_token()
if project and not token:
    print("CF_API_TOKEN isn't set, so CurseForge was skipped")
elif project:
    import httpx
    api, head = "https://wow.curseforge.com/api", {"X-Api-Token": token}
    game = f"{interface // 10000}.{interface // 100 % 100}.{interface % 100}"
    ids = [v["id"] for v in httpx.get(f"{api}/game/versions", headers=head, timeout=30).raise_for_status().json() if v["name"] == game]
    if len(ids) != 1:
        sys.exit(f"CurseForge has {len(ids)} game versions named {game}, so nothing was uploaded there")
    upload = {"changelog": notes, "changelogType": "markdown", "displayName": title, "gameVersions": ids, "releaseType": "release"}
    r = httpx.post(f"{api}/projects/{project.group(1)}/upload-file", headers=head, timeout=120,
                   data={"metadata": json.dumps(upload)}, files={"file": (zip_path.name, zip_path.read_bytes(), "application/zip")})
    print("CurseForge file", r.raise_for_status().json()["id"])
