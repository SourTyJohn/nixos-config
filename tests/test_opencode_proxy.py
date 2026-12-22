import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / ".check-opencode-proxy.sh"
STUB = r"""#!/usr/bin/env python3
import json
import os
from pathlib import Path
import subprocess
import sys
import time

root = Path(os.environ["TEST_ROOT"])
name = Path(sys.argv[0]).name
args = sys.argv[1:]
mode = os.environ["TEST_MODE"]
with (root / "events").open("a") as stream:
    stream.write(json.dumps([name, *args]) + "\n")

if name == "curl":
    sys.exit("Network health requests are forbidden")
elif name == "ss":
    counter = root / "listener-counter"
    count = int(counter.read_text()) if counter.exists() else 0
    counter.write_text(str(count + 1))
    unavailable = mode == "offline" or (
        mode in ("recover", "local-loss", "freeze-failure", "interrupt")
        and count >= 1
        and (mode not in ("recover", "local-loss") or count < 4)
    )
    if not unavailable:
        print("LISTEN 0 4096 127.0.0.1:10808 0.0.0.0:*")
elif name == "systemctl":
    action = args[1]
    if action == "is-active":
        sys.exit(0 if (root / "active").exists() else 3)
    if action == "freeze":
        if mode == "freeze-failure":
            sys.exit(1)
        (root / "paused").touch()
    if action == "thaw":
        (root / "paused").unlink(missing_ok=True)
    if action == "stop":
        (root / "stopped").touch()
        (root / "active").unlink(missing_ok=True)
elif name == "systemd-run":
    (root / "active").touch()
    binary = next(i for i, arg in enumerate(args) if not arg.startswith("--"))
    result = subprocess.run(args[binary:])
    (root / "active").unlink(missing_ok=True)
    sys.exit(result.returncode)
elif name == "opencode":
    if mode == "exit":
        sys.exit(17)
    if mode in ("recover", "freeze-failure", "interrupt", "local-loss"):
        deadline = time.monotonic() + 8
        while not (root / "recovered").exists() and not (root / "stopped").exists():
            if time.monotonic() > deadline:
                sys.exit(99)
            time.sleep(0.02)
elif name == "notify-send":
    if "restored" in args[-1]:
        (root / "recovered").touch()
elif name == "sleep":
    time.sleep(0.02)
"""


class ProxyLauncherTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="opencode-proxy-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for name in ("curl", "ss", "systemctl", "systemd-run", "opencode", "notify-send", "sleep"):
            path = self.root / name
            path.write_text(STUB)
            path.chmod(0o755)
        self.env = dict(
            os.environ,
            PATH=f"{self.root}:{os.environ['PATH']}",
            TEST_ROOT=str(self.root),
            OPENCODE_BINARY=str(self.root / "opencode"),
            PROXY_URL="http://127.0.0.1:10808",
        )

    def events(self, name):
        path = self.root / "events"
        events = [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []
        return [event[1:] for event in events if event[0] == name]

    def tearDown(self):
        self.assertFalse(self.events("curl"), "Health checks must remain local")

    def run_launcher(self, mode, *args):
        return subprocess.run(
            ["bash", "-euo", "pipefail", str(SCRIPT), *args],
            env=dict(self.env, TEST_MODE=mode),
            capture_output=True, text=True, timeout=10,
        )

    def test_unavailable_proxy_refuses_start_and_notifies(self):
        result = self.run_launcher("offline")
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.events("opencode"))
        self.assertIn("Proxy unavailable", self.events("notify-send")[0][-1])
        self.assertEqual(self.events("ss")[0], [
            "-H", "-ltn",
            "sport = :10808 and ( src 127.0.0.1 or src 0.0.0.0 or src [::] )",
        ])

    def test_local_checks_run_every_quarter_second(self):
        result = self.run_launcher("local-loss")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertGreaterEqual(len(self.events("ss")), 5)
        self.assertTrue(self.events("sleep"))
        self.assertTrue(all(args == ["0.25"] for args in self.events("sleep")))
        self.assertIn("restored", self.events("notify-send")[-1][-1])

    def test_loss_freezes_once_and_recovery_resumes(self):
        result = self.run_launcher("recover", "run", "hello world")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.events("opencode"), [["--standalone", "run", "hello world"]])
        actions = [event[1] for event in self.events("systemctl")]
        self.assertEqual(actions.count("freeze"), 1)
        self.assertLess(actions.index("freeze"), actions.index("thaw"))
        messages = [event[-1] for event in self.events("notify-send")]
        self.assertEqual(len(messages), 2)
        self.assertIn("paused", messages[0])
        self.assertIn("restored", messages[1])
        self.assertFalse((self.root / "active").exists())

    def test_freeze_failure_stops_scope(self):
        result = self.run_launcher("freeze-failure")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((self.root / "stopped").exists())
        self.assertIn("Unable to pause", self.events("notify-send")[0][-1])

    def test_preserves_exit_status(self):
        self.assertEqual(self.run_launcher("exit").returncode, 17)

    def test_help_does_not_require_proxy(self):
        self.assertEqual(self.run_launcher("offline", "--help").returncode, 0)
        self.assertFalse(self.events("ss"))
        self.assertEqual(self.events("opencode"), [["--help"]])

    def test_rejects_external_servers(self):
        result = self.run_launcher("offline", "--server=http://localhost:4096")
        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.events("opencode"))

    def test_rejects_unmanaged_servers(self):
        for command in ("service", "serve", "pair"):
            with self.subTest(command=command):
                self.assertEqual(self.run_launcher("offline", command).returncode, 1)
        self.assertFalse(self.events("opencode"))

    def test_interrupt_cleans_up_frozen_scope(self):
        process = subprocess.Popen(
            ["bash", "-euo", "pipefail", str(SCRIPT)],
            env=dict(self.env, TEST_MODE="interrupt"),
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        try:
            deadline = time.monotonic() + 5
            while not (self.root / "paused").exists():
                self.assertIsNone(process.poll())
                self.assertLess(time.monotonic(), deadline)
                time.sleep(0.02)
            process.terminate()
            process.communicate(timeout=5)
            self.assertEqual(process.returncode, 143)
            self.assertFalse((self.root / "paused").exists())
            self.assertFalse((self.root / "active").exists())
        finally:
            if process.poll() is None:
                process.kill()
                process.communicate()


if __name__ == "__main__":
    unittest.main()
