import os
from pathlib import Path
import subprocess
import tempfile
import unittest

HOLD = Path(__file__).resolve().parents[1] / "linux/setup/pacman/.nvidia-hold.sh"

# Answers the three pacman queries the script makes, from the environment.
PACMAN = """#!/bin/bash
case "$1" in
    -Qq) printf '%s\\n' $INSTALLED ;;
    -Q) [[ " $INSTALLED " == *" $2 "* ]] && echo "$2 $HAVE" ;;
    -Si) echo "Version         : $NEXT" ;;
esac
"""
VERCMP = """#!/bin/bash
[[ "$1" == "$2" ]] && echo 0 && exit
[[ "$(printf '%s\\n' "$1" "$2" | sort -V | tail -1)" == "$1" ]] && echo 1 || echo -1
"""


class NvidiaHoldTest(unittest.TestCase):
    def hold(self, have, next, installed):
        with tempfile.TemporaryDirectory() as bin:
            for name, body in (("pacman", PACMAN), ("vercmp", VERCMP)):
                Path(bin, name).write_text(body)
                Path(bin, name).chmod(0o755)
            env = dict(os.environ, PATH=f"{bin}:{os.environ['PATH']}",
                       HAVE=have, NEXT=next, INSTALLED=installed)
            run = subprocess.run(["bash", HOLD], env=env, capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, run.stderr)
        return run.stdout.strip()

    def test_new_driver_holds_driver_and_its_kernels(self):
        out = self.hold("580.196.11-3", "580.201.02-1",
                        "firefox linux-cachyos linux-cachyos-headers linux-firmware-nvidia "
                        "linux-cachyos-nvidia-580xx lib32-nvidia-580xx-utils nvidia-580xx-utils")
        self.assertTrue(out.startswith("--ignore="))
        self.assertCountEqual(out.removeprefix("--ignore=").split(","), [
            "linux-cachyos", "linux-cachyos-headers", "linux-cachyos-nvidia-580xx",
            "lib32-nvidia-580xx-utils", "nvidia-580xx-utils",
        ])

    def test_same_driver_repackaged_holds_nothing(self):
        self.assertEqual("", self.hold("580.196.11-3", "580.196.11-4",
                                       "linux-cachyos linux-cachyos-nvidia-580xx nvidia-580xx-utils"))

    def test_other_driver_holds_nothing(self):
        self.assertEqual("", self.hold("620.85.02-2", "620.90.01-1", "linux-cachyos nvidia-utils"))


if __name__ == "__main__":
    unittest.main()
