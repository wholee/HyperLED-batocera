"""Kodi Service Add-on entrypoint for LibreELEC x86_64 (service.hyperled).

Runs HyperLED's shared daemon in the background (with LAN Web UI on port 8095
and DRM/KMS + video overlay plane capture for Kodi DRM Prime playback) and
notifies ``/api/appliance_event`` on Kodi playback start/stop transitions.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import urllib.request
from pathlib import Path

try:
    import xbmc  # type: ignore[import-not-found]
    import xbmcaddon  # type: ignore[import-not-found]
    import xbmcvfs  # type: ignore[import-not-found]
except ImportError:
    xbmc = None  # type: ignore[assignment]
    xbmcaddon = None  # type: ignore[assignment]
    xbmcvfs = None  # type: ignore[assignment]


def _post_appliance_event(event: str, system: str = "", title: str = "") -> None:
    try:
        data = json.dumps({"event": event, "system": system, "rom": title}).encode("utf-8")
        req = urllib.request.Request(
            "http://127.0.0.1:8095/api/appliance_event",
            data=data,
            headers={"Content-Type": "application/json"},
        )
        urllib.request.urlopen(req, timeout=1.5).close()
    except Exception:
        pass


def main() -> int:
    addon_dir = Path(__file__).resolve().parent
    if xbmcaddon is not None and xbmcvfs is not None:
        addon = xbmcaddon.Addon("service.hyperled")
        profile_dir = Path(xbmcvfs.translatePath(addon.getAddonInfo("profile")))
    else:
        profile_dir = Path("/storage/.kodi/userdata/addon_data/service.hyperled")
    runtime_dir = profile_dir / "runtime"
    profile_dir.mkdir(parents=True, exist_ok=True)
    runtime_dir.mkdir(parents=True, exist_ok=True)
    try:
        os.chmod(runtime_dir, 0o700)
    except OSError:
        pass

    env = dict(os.environ)
    env["QT_QPA_PLATFORM"] = "offscreen"
    env["HYPERLED_WEB_HOST"] = "0.0.0.0"

    python_bin = shutil.which("python3") or "/usr/bin/python3"
    log_path = profile_dir / "hyperled.log"
    log_fh = open(log_path, "ab")
    proc = subprocess.Popen(
        [
            python_bin,
            str(addon_dir / "batocera.py"),
            "--plugin-dir", str(addon_dir),
            "--config-dir", str(profile_dir),
            "--runtime-dir", str(runtime_dir),
            "--web-host", "0.0.0.0",
        ],
        env=env,
        stdout=log_fh,
        stderr=subprocess.STDOUT,
    )

    if xbmc is None:
        try:
            return proc.wait()
        finally:
            log_fh.close()

    class _Player(xbmc.Player):  # type: ignore[misc]
        def onAVStarted(self) -> None:
            kind = "kodi-video" if self.isPlayingVideo() else "kodi-audio"
            _post_appliance_event("media-start", kind, "")

        def onPlayBackStopped(self) -> None:
            _post_appliance_event("media-stop")

        def onPlayBackEnded(self) -> None:
            _post_appliance_event("media-stop")

    monitor = xbmc.Monitor()
    _player = _Player()
    try:
        while not monitor.abortRequested():
            if proc.poll() is not None:
                xbmc.log(f"[service.hyperled] Daemon exited unexpectedly (rc={proc.returncode}); see {log_path}", xbmc.LOGERROR)
                break
            if monitor.waitForAbort(2.0):
                break
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8.0)
            except subprocess.TimeoutExpired:
                proc.kill()
        log_fh.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
