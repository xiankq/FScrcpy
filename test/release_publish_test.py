import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


PUBLISH = Path(__file__).resolve().parents[1] / "scripts/publish_release.sh"
MAIN_CI = PUBLISH.with_name("wait_for_main_ci.sh")
RERUN = PUBLISH.with_name("rerun_unassigned_jobs.sh")
TAG = "v0.1.0-preview.2"


class ReleasePublishTest(unittest.TestCase):
    def test_release_gate_waits_for_the_tagged_main_push(self):
        for results, accepted in (
            (["completed\tsuccess"], True),
            (["queued\t-", "in_progress\t-", "completed\tsuccess"], True),
            (["completed\tfailure"], False),
            (["completed\tcancelled"], False),
            (["missing\t-"], False),
        ):
            with self.subTest(results=results), tempfile.TemporaryDirectory() as temp:
                folder = Path(temp)
                (folder / "results").write_text("\n".join(results) + "\n")
                gh = folder / "gh"
                gh.write_text("""#!/usr/bin/env python3
from pathlib import Path
import sys

expected = {
    'repos/test/fscrcpy/actions/workflows/ci.yml/runs',
    'branch=main', 'event=push', 'head_sha=' + 'a' * 40,
}
assert expected <= set(sys.argv[1:])
fixture = Path("results")
result, *remaining = fixture.read_text().splitlines()
fixture.write_text("\\n".join(remaining))
print(result + "\\thttps://example.com/actions/runs/1")
""")
                sleep = folder / "sleep"
                sleep.write_text("#!/bin/sh\nexit 0\n")
                for command in (gh, sleep):
                    command.chmod(0o755)
                result = subprocess.run(
                    ["bash", MAIN_CI, "test/fscrcpy", "a" * 40],
                    cwd=folder,
                    env={**os.environ, "PATH": f"{folder}{os.pathsep}{os.environ['PATH']}"},
                    capture_output=True, text=True, timeout=10,
                )
                self.assertEqual(result.returncode == 0, accepted, result.stderr)
                self.assertEqual((folder / "results").read_text(), "")
                if accepted:
                    self.assertIn("Verified main CI", result.stdout)

    def test_reruns_only_jobs_that_never_got_a_runner(self):
        # 每次尝试列出未成功作业的「没分到机器」判断，空列表表示该次成功。
        for first, attempts, reruns, code in (
            (1, [["true"], ["true", "true"], []], 2, 0),
            (1, [["true", "false"]], 0, 0),
            (1, [["false"]], 0, 0),
            (7, [["true"], ["true"]], 1, 1),
        ):
            with self.subTest(first=first, attempts=attempts), tempfile.TemporaryDirectory() as temp:
                folder = Path(temp)
                (folder / "attempts.json").write_text(json.dumps(attempts))
                (folder / "state.json").write_text(json.dumps({"attempt": first, "first": first, "polls": 1}))
                gh = folder / "gh"
                gh.write_text("""#!/usr/bin/env python3
import json
from pathlib import Path
import sys

args = sys.argv[1:]
attempts = json.loads(Path("attempts.json").read_text())
store = Path("state.json")
state = json.loads(store.read_text())
run = "repos/test/fscrcpy/actions/runs/7"
failed = attempts[state["attempt"] - state["first"]]
if args[1] == run:
    if state["polls"]:
        state["polls"] -= 1
        print(f"in_progress\\t-\\t{state['attempt']}")
    else:
        print(f"completed\\t{'cancelled' if failed else 'success'}\\t{state['attempt']}")
elif args[1:4] == ["--method", "POST", run + "/rerun-failed-jobs"]:
    state |= {"attempt": state["attempt"] + 1, "polls": 1}
elif args[1:3] == ["--paginate", f"{run}/attempts/{state['attempt']}/jobs?per_page=100"]:
    for index in range(len(failed)):
        print(f"{index}\\tapple ({index})")
else:
    index = args[1].removeprefix("repos/test/fscrcpy/check-runs/").removesuffix("/annotations")
    print(failed[int(index)])
store.write_text(json.dumps(state))
""")
                sleep = folder / "sleep"
                sleep.write_text("#!/bin/sh\nexit 0\n")
                for command in (gh, sleep):
                    command.chmod(0o755)
                result = subprocess.run(
                    ["bash", RERUN, "test/fscrcpy", "7"],
                    cwd=folder,
                    env={**os.environ, "PATH": f"{folder}{os.pathsep}{os.environ['PATH']}"},
                    capture_output=True, text=True, timeout=20,
                )
                self.assertEqual(result.returncode, code, result.stdout + result.stderr)
                state = json.loads((folder / "state.json").read_text())
                self.assertEqual(state["attempt"] - first, reruns, result.stdout)

    def test_retry_reuses_matching_asset_and_checks_uploaded_digests(self):
        for corrupt in (False, True):
            with self.subTest(corrupt=corrupt), tempfile.TemporaryDirectory() as temp:
                folder = Path(temp)
                files = {"keep.apk": b"existing APK", "replace.apk": b"fresh APK"}
                for name, data in files.items():
                    (folder / name).write_bytes(data)
                digests = {name: hashlib.sha256(data).hexdigest() for name, data in files.items()}
                (folder / "SHA256SUMS").write_text(
                    "".join(f"{digest}  {name}\n" for name, digest in digests.items())
                )
                notes = folder / "notes.md"
                notes.write_text("Preview notes.\n")
                (folder / "assets.json").write_text(json.dumps([
                    {"name": "keep.apk", "state": "uploaded", "digest": f"sha256:{digests['keep.apk']}"},
                    {"name": "replace.apk", "state": "uploaded", "digest": "sha256:outdated"},
                ]))
                gh = folder / "gh"
                gh.write_text("""#!/usr/bin/env python3
import hashlib
import json
import os
from pathlib import Path
import sys

args = sys.argv[1:]
store = Path("assets.json")
assets = json.loads(store.read_text())
if args[:2] == ["api", "--paginate"]:
    print(json.dumps([{"tag_name": os.environ["GITHUB_REF_NAME"], "draft": True}]))
elif args[0] == "api":
    print(json.dumps(assets))
elif args[:2] == ["release", "view"]:
    print(7)
elif args[:2] == ["release", "upload"]:
    files = args[args.index("--clobber") + 1:]
    Path("uploaded").write_text("\\n".join(files))
    assets = [asset for asset in assets if asset["name"] not in files]
    for name in files:
        digest = hashlib.sha256(Path(name).read_bytes()).hexdigest()
        if name == "replace.apk" and os.environ["CORRUPT_UPLOAD"] == "true":
            digest = "wrong"
        assets.append({"name": name, "state": "uploaded", "digest": "sha256:" + digest})
    store.write_text(json.dumps(assets))
elif args[:2] == ["release", "edit"] and "--draft=false" in args:
    Path("published").touch()
""")
                gh.chmod(0o755)
                completed = subprocess.run(
                    ["bash", PUBLISH, folder, notes],
                    env={
                        **os.environ,
                        "PATH": f"{folder}{os.pathsep}{os.environ['PATH']}",
                        "GITHUB_REF_NAME": TAG,
                        "GITHUB_REPOSITORY": "test/fscrcpy",
                        "PREVIEW": "true",
                        "CORRUPT_UPLOAD": str(corrupt).lower(),
                    },
                    capture_output=True,
                    text=True,
                )
                details = completed.stdout + completed.stderr
                self.assertEqual(completed.returncode == 0, not corrupt, details)
                self.assertEqual((folder / "published").exists(), not corrupt, details)
                self.assertEqual(
                    set((folder / "uploaded").read_text().splitlines()),
                    {"replace.apk", "SHA256SUMS"},
                )
                if corrupt:
                    self.assertIn("ERROR [GitHub release/verify remote checksums]", details)
                    self.assertIn("Missing or mismatched: replace.apk", details)


if __name__ == "__main__":
    unittest.main()
