"""Regressions for enabling automation after this boot skipped monitoring."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class AutomationResumeTests(unittest.TestCase):
    def run_config(self, key, value, runtime):
        shell = shutil.which("bash")
        if os.name == "nt":
            shell = r"C:\Program Files\Git\bin\bash.exe"
        if not shell or not Path(shell).exists():
            self.skipTest("Bash unavailable")
        code = (ROOT / "module/extra.sh").read_text(encoding="utf-8")
        branch = code[code.index("    config)"):code.index("    tcp)")]
        try:
            temporary = tempfile.TemporaryDirectory(prefix="smart-adb-resume-", dir="T:/GPT-Temp")
        except OSError:
            work = ROOT / "work"
            work.mkdir(exist_ok=True)
            temporary = tempfile.TemporaryDirectory(prefix="automation-resume-", dir=work)
        with temporary as folder:
            state = Path(folder)
            (state / "runtime_active").write_text(runtime + "\n")
            (state / "tcp_port").write_text("5555\n")
            (state / "paused_session").write_text("manual-session\n")
            header = r"""
set -eu
state="$PWD"
ram="$PWD"
save() { printf '%s\n' "$2" > "$state/$1"; }
read_value() { if [ -f "$state/$1" ]; then cat "$state/$1"; fi; }
setting() { value=$(read_value "$1"); printf '%s' "${value:-$2}"; }
tcp_apply() { printf '%s' "$1" > "$state/applied_tcp"; }
log_event() { printf '%s\n' "$1" >> "$state/events"; }
case "$1" in
"""
            subprocess.run(
                [shell, "-c", header + branch + "\nesac", "test", "config", key, value],
                cwd=folder, check=True, capture_output=True,
            )
            return {
                name: path.read_text(encoding="utf-8").strip()
                for name in ["runtime_active", "paused_session", key, "events", "applied_tcp"]
                if (path := state / name).exists()
            }

    def test_boot_enabled_resumes_this_boot(self):
        result = self.run_config("boot_start", "1", "0")
        self.assertEqual(result["runtime_active"], "1")
        self.assertIn("已恢復", result["events"])

    def test_wifi_enabled_resumes_this_boot(self):
        self.assertEqual(self.run_config("automatic", "1", "0")["runtime_active"], "1")

    def test_disable_boot_preserves_current_monitor(self):
        self.assertEqual(self.run_config("boot_start", "0", "1")["runtime_active"], "1")

    def test_disable_wifi_preserves_paused_runtime(self):
        self.assertEqual(self.run_config("automatic", "0", "0")["runtime_active"], "0")

    def test_resuming_restores_configured_tcp(self):
        result = self.run_config("boot_start", "1", "0")
        self.assertEqual(result["applied_tcp"], "5555")

    def test_disabling_boot_does_not_reconfigure_tcp(self):
        result = self.run_config("boot_start", "0", "1")
        self.assertNotIn("applied_tcp", result)

    def test_resume_preserves_explicit_session_pause(self):
        result = self.run_config("automatic", "1", "0")
        self.assertEqual(result["paused_session"], "manual-session")


if __name__ == "__main__":
    unittest.main()
