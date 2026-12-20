"""Exercise the exact module policy with no Android state or network access."""
import os
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "module"


class SmartPolicyTests(unittest.TestCase):
    def run_shell(self, script):
        shell = r"C:\Program Files\Git\bin\bash.exe" if os.name == "nt" else shutil.which("bash")
        if not shell or not Path(shell).is_file():
            self.skipTest("Bash unavailable")
        result = subprocess.run([shell, "-s"], input="set -eu\n" + script, encoding="utf8",
                                capture_output=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.strip()

    def test_rollback(self):
        code = (ROOT / "extra.sh").read_text(encoding="utf8")
        code = code[code.index("tcp_switch()"):code.index("tcp_set()")]
        for old, expected in [("5555","TCP_RESTORED"), ("0","TCP_RESTORED"), ("9999","TCP_ROLLBACK_FAILED")]:
            log = self.run_shell(code + """
getprop(){ echo """ + old + """; }
tcp_apply(){ echo "$1"; [ "$1" = 5555 ] || [ "$1" = 0 ]; }
save(){ echo "$2"; }
log_event(){ :; }
if tcp_switch 45558; then exit 3; fi
""")
            self.assertEqual(log.splitlines(), ["45558", old, expected])

    def test_import_allowlist(self):
        code = (ROOT / "policy.sh").read_text(encoding="utf8")
        self.run_shell(code[code.index("validate_pref()"):code.index("policy_snapshot()")] + """
validate_pref app_rules 'com.example.game pause keep inherit'
validate_pref resume_delay 10
if validate_pref app_rules 'com.example.game pause keep on'; then exit 1; fi
if validate_pref app_rules 'com.example.game pause keep keep
com.example.game pause keep pause'; then exit 1; fi
for key in keys ssids ../keys tcp_port usb_mode boot_start; do
    if validate_pref "$key" 1; then exit 1; fi
done
""")

    def test_channel_overrides(self):
        code = (ROOT / "policy.sh").read_text(encoding="utf8")
        self.run_shell(code[code.index("channel_context()"):code.index("current_app()")].replace(
            'rm -f "$ram/delay_$1"', ':').replace('"$state/app_rules"', '<<< "$active_rules"') + """
setting(){ echo "$2"; }
pause_context(){ [ "$1" = game ]; }
active_rules='com.example.game keep pause inherit'
cached_app=com.example.game
if channel_context usb game; then exit 1; fi
channel_context tls off
channel_context tcp game
cached_app=''
result=0
channel_context tcp game || result=$?
[ "$result" = 2 ]
""")
