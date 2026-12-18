"""Resolve stable Linux downloads from the upstream release indexes."""
import json
import re
import platform
import sys
from subprocess import check_output


def get(url):
    return check_output(["curl", "-fsSL", "--retry", "3", url], text=True)


def newest(pattern, index):
    names = set(re.findall(pattern, get(index)))
    if not names:
        raise RuntimeError(f"No release in {index}")
    return max(names, key=lambda name: tuple(map(int, re.findall(r"[0-9]+", name))))


def resolve(component):
    if component == "emacs":
        print(newest(r'emacs-[0-9]+\.[1-9][0-9]?(?:\.[0-9]+)?\.tar\.xz',
                     "https://ftp.gnu.org/gnu/emacs/"))
    elif component == "jdtls":
        base = "https://download.eclipse.org/jdtls/milestones/"
        version = newest(r'/([0-9]+\.[0-9]+\.[0-9]+)', base)
        folder = base + version + "/"
        url = folder + newest(r'jdt-language-server-[0-9.]+-[0-9]+\.tar\.gz', folder)
        print(url, get(url + ".sha256").split()[0])
    elif component == "jdk":
        api = "https://api.adoptium.net/v3/"
        lts = json.loads(get(api + "info/available_releases"))["most_recent_lts"]
        machine = platform.machine().lower()
        arch = {"x86_64": "x64", "amd64": "x64", "arm64": "aarch64"}.get(machine, machine)
        assets = get(f"{api}assets/latest/{lts}/hotspot?architecture={arch}&image_type=jdk&os=linux&vendor=eclipse")
        builds = json.loads(assets)
        if not builds:
            raise RuntimeError(f"No Temurin LTS download for {arch}")
        package = builds[0]["binary"]["package"]
        print(package["link"], package["checksum"])
    else:
        raise ValueError(component)


if __name__ == "__main__":
    resolve(sys.argv[1])
