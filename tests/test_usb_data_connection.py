"""USB automation requires host enumeration on a physically attached port."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class UsbDataConnectionTests(unittest.TestCase):
    def test_usb_auto_enable_and_mtp(self):
        bash = shutil.which("bash") if os.name != "nt" else r"C:\Program Files\Git\bin\bash.exe"
        if not bash or not Path(bash).exists():
            self.skipTest("Bash unavailable")

        rules = (ROOT / "module/usb-rules.sh").read_text(encoding="utf-8")
        rules = rules.replace("ram=/dev/smart_adb_runtime", 'ram="$PWD"')
        fixture = r"""
state="$PWD"
now=100
"""
        mocks = r"""
dumpsys() {
    printf 'device_manager={\n  connected=%s\n  configured=%s\n}\nport_manager={\n  connected=%s\n}\n' "$gadget" "$gadget" "$attached"
}
gadget=$1
attached=$2
udc=$3
allowed=$4
usb_udc_enumerated() { [ "$udc" = true ]; }
trusted_key() { [ "$allowed" = true ]; }
read_value() { if [ "$1" = usb_mode ]; then echo trusted; elif [ -f "$1" ]; then cat "$1"; fi; }
setting() { case "$1" in usb_auto_mtp|usb_auto_off) echo 1;; *) echo "$2";; esac; }
save() { printf '%s\n' "$2" > "$1"; }
usb_current() { if [ -f usb_state ]; then cat usb_state; else echo 0; fi; }
usb_set() { printf 'ADB=%s\n' "$1"; printf '%s\n' "$1" > usb_state; }
unlocked() { return 0; }
svc() {
    if [ "$2" = setFunctions ]; then printf 'mtp\n' > mtp_requested; fi
}
getprop() { printf 'mtp\n'; }
channel_context() { return 1; }
usb_mode() { echo trusted; }
usb_rules
[ ! -e mtp_requested ] || printf 'MTP\n'
"""
        cases = (
            ("quick swap", ("false", "true", "false", "true"), []),
            ("revoked during pause", ("true", "true", "false", "false"), []),
            ("charger", ("false", "true", "false", "true"), []),
            ("confirmed data and trusted key", ("true", "true", "false", "true"), ["ADB=1", "MTP"]),
            ("confirmed data without trusted authorized key", ("true", "true", "false", "false"), ["MTP"]),
            ("UDC enumeration fallback", ("false", "true", "true", "true"), ["ADB=1", "MTP"]),
            ("stale gadget state after unplug", ("true", "false", "true", "true"), ["ADB=0"]),
        )
        for label, args, expected in cases:
            with self.subTest(case=label):
                try:
                    temporary = tempfile.TemporaryDirectory(prefix="smart-adb-usb-", dir="T:/GPT-Temp")
                except OSError:
                    work = ROOT / "work"
                    work.mkdir(exist_ok=True)
                    temporary = tempfile.TemporaryDirectory(prefix="smart-adb-usb-", dir=work)
                with temporary as folder:
                    if label in ("quick swap", "revoked during pause"):
                        for flag in ("owned_pause","usb_data_seen","mtp_done"):
                            (Path(folder) / flag).touch()
                        (Path(folder) / "usb_link").write_text("true\n")
                    if label == "stale gadget state after unplug":
                        (Path(folder) / "usb_link").write_text("true\n")
                        (Path(folder) / "usb_state").write_text("1\n")
                    result = subprocess.run(
                        [bash, "-s", "--", *args], input=fixture + rules + "\n" + mocks, encoding="utf-8",
                        cwd=folder, check=False, text=True, capture_output=True,
                    )
                    self.assertEqual(result.returncode,0,result.stderr)
                    self.assertEqual(result.stdout.splitlines(), expected)
