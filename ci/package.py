"""Build release archives from the Nimble manifest in a clean staging directory."""
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def output(*args, cwd=ROOT):
    return subprocess.check_output(args, cwd=cwd, text=True).strip()


def archive(folder, destination):
    destination.mkdir(parents=True, exist_ok=True)
    target = destination / (folder.name + ".tar.gz")
    with tarfile.open(target, "w:gz") as tar:
        tar.add(folder, arcname=folder.name)
    print(target, flush=True)


def stage_sources(folder, manifest):
    # installDirs contains shader, C, and Nim sources in the pinned submodule.
    # Only include tracked entries, even when packaging a developer checkout.
    paths = output("git", "ls-files", "--recurse-submodules", "--",
                   *manifest["installDirs"]).splitlines()
    paths.extend(f for f in manifest["installFiles"] if not f.startswith("lib/"))
    paths.append("nimformers.nimble")
    for name in sorted(set(paths)):
        dest = folder / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name, dest)


def test_runtime(folder, temp):
    for command in ("spectron-nexus", "spectron-train"):
        help_text = output(folder / "bin" / command, "--help", cwd=temp)
        if "Usage: " + command not in help_text:
            raise RuntimeError(f"Missing usage for {command}")
    library = folder / "lib"
    subprocess.run(["cc", "-std=c11", "-Wall", "-Wextra", "-Werror",
                    "-I", folder / "include", ROOT / "ci/smoke.c",
                    "-L", library, "-lnimformers", f"-Wl,-rpath,{library}",
                    "-o", temp / "smoke"], check=True)
    subprocess.run([temp / "smoke"], cwd=temp, check=True,
                   env={**os.environ, "NIMFORMERS_WORKER": str(library / "nimformers-worker")})


def build(temp):
    nimble = ["nimble", "--legacy", "-y", f"--nimbleDir:{temp / 'nimble'}"]
    manifest = json.loads(output(*nimble, "dump", "--json"))
    version = manifest["version"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError("Expected a numeric Nimble version (major.minor.patch)")
    # Every CI run publishes its own patch; nimformers.nimble owns major.minor.
    run = os.getenv("GITHUB_RUN_NUMBER")
    release = f"{version.rsplit('.', 1)[0]}.{run}" if run else version
    name = f"nimformers-{release}"
    os_name = {"Darwin": "macos", "Linux": "linux"}[platform.system()]
    arch = {"arm64": "arm64", "aarch64": "arm64", "x86_64": "x86_64"}[platform.machine()]
    source = temp / f"{name}-nimble"
    native = temp / f"{name}-{os_name}-{arch}"
    stage_sources(source, manifest)
    if release != version:
        # The staged package reports the published version, matching the release tag.
        nimble_file = source / "nimformers.nimble"
        nimble_file.write_text(
            re.sub(r'(?m)^(\s*version\s*=\s*)"[^"]+"', rf'\g<1>"{release}"',
                   nimble_file.read_text(encoding="utf-8")),
            encoding="utf-8")
    info = (
        "Based on https://github.com/byby-corp/nimformers-framework\n"
        f"Version {release}\n"
        f"Commit {output('git', 'rev-parse', 'HEAD')}\n"
        f"BybyLang {output('git', 'rev-parse', 'HEAD:vendor/bybylang')}\n"
    )
    (source / "BUILD.txt").write_text(info, encoding="utf-8")
    # Emit one portable source archive before any compile generates files.
    if os_name == "linux":
        archive(source, ROOT / "dist")

    # Test a real install outside Git. Both binaries and the header must come
    # from the installed package, not a library left in the checkout.
    subprocess.run([*nimble, "install"], cwd=source, check=True)
    installed = Path(output(*nimble, "path", "nimformers", cwd=temp))
    subprocess.run([*nimble, "buildSpectron"], cwd=source, check=True)
    for subdir in ("lib", "include", "bin"):
        (native / subdir).mkdir(parents=True)
    suffix = "dylib" if os_name == "macos" else "so"
    for filename in ("nimformers-worker", "libnimformers." + suffix):
        shutil.copy2(installed / "lib" / filename, native / "lib")
    for filename in ("spectron-nexus", "spectron-train"):
        shutil.copy2(source / "lib" / filename, native / "bin")
    shutil.copy2(installed / "include/nimformers.h", native / "include")
    shutil.copy2(source / "LICENSE", native)
    shutil.copy2(source / "vendor/bybylang/LICENSE", native / "LICENSE-BybyLang")
    shutil.copy2(source / "BUILD.txt", native)
    test_runtime(native, temp)
    archive(native, ROOT / "dist")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="nimformers-") as staging:
        build(Path(staging))
