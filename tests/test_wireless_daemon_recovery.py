"""Check adbd recovery after USB teardown without changing transport policy."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class WirelessRecoveryTests(unittest.TestCase):
    def test_transport_policy(self):
        shell = shutil.which("bash")
        if os.name == "nt":
            shell = r"C:\Program Files\Git\bin\bash.exe"
        if not shell or not Path(shell).exists():
            self.skipTest("Bash unavailable")

        source = (ROOT / "module/extra.sh").read_text(encoding="utf-8")
        recovery = source[source.index("recover_wireless_daemon()"):source.index("remember_link()")]
        mocks = r"""
set -eu
ram=$1
shift
link_state=$1
state=$2
tls=$3
persistent=$4
live_tcp=$5
configured=$6
profile=$7
getprop() {
    case "$1" in
        init.svc.adbd) echo "$state" ;;
        persist.adb.tls_server.enable) echo "$persistent" ;;
        service.adb.tcp.port) echo "$live_tcp" ;;
    esac
}
settings() { echo "$tls"; }
setting() {
    case "$1" in
        tcp_port) echo "$configured" ;;
        last_tcp_port) echo 5555 ;;
    esac
}
setprop() { printf '%s\n' "$*"; }
log_event() { :; }
"""
        cases = (
            ("TLS only", ("connected", "stopped", "1", "1", "", "0", "default"), True),
            ("fixed TCP only", ("connected", "stopped", "0", "0", "5555", "5555", "default"), True),
            ("trusted network TCP profile", ("connected", "stopped", "0", "0", "5555", "0", "tcp"), True),
            ("no enabled channel", ("connected", "stopped", "0", "0", "0", "0", "default"), False),
            ("unowned TCP port", ("connected", "stopped", "0", "0", "5555", "0", "default"), False),
            ("TLS disable still in progress", ("connected", "stopped", "0", "1", "5555", "5555", "default"), False),
            ("Wi-Fi disconnected", ("disconnected", "stopped", "1", "1", "5555", "5555", "default"), False),
            ("daemon already running", ("connected", "running", "1", "1", "5555", "5555", "default"), False),
        )
        for label, args, expected in cases:
            with self.subTest(label=label):
                preferred = Path("T:/GPT-Temp")
                try:
                    temporary = tempfile.TemporaryDirectory(prefix="smart-adb-recovery-", dir=preferred)
                except OSError:
                    work = ROOT / "work"
                    work.mkdir(exist_ok=True)
                    temporary = tempfile.TemporaryDirectory(prefix="smart-adb-recovery-", dir=work)
                with temporary as folder:
                    result = subprocess.run(
                        [shell, "-c", mocks + recovery + "\nrecover_wireless_daemon\nrecover_wireless_daemon",
                         "recovery-test", Path(folder).as_posix(), *args],
                        check=True, capture_output=True, text=True,
                    )
                self.assertEqual(result.stdout.splitlines(), ["ctl.start adbd"] if expected else [])
