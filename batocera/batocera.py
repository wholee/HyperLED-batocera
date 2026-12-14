#!/usr/bin/env python3
"""Batocera / Recalbox appliance runtime entrypoint for HyperLED.

Reads primary display selection from ``batocera.conf`` / ``recalbox.conf``
(ignoring secondary marquee ``global.videooutput2``), applies appliance-friendly
first-boot defaults (LAN Web UI on ``0.0.0.0``, autostart HyperHDR & bridge,
persistent runtime dir for ``hyperhdr.db`` while UNIX sockets stay in ``/tmp``),
and recovers any active EmulationStation game via ``http://127.0.0.1:1234/runningGame``.
"""

from __future__ import annotations

import argparse
import asyncio
import json
import os
import sys
import urllib.request
from pathlib import Path

_SCRIPT_DIR = Path(__file__).resolve().parent
for _cand in (_SCRIPT_DIR / "py_modules", _SCRIPT_DIR.parent / "py_modules"):
    if _cand.is_dir() and str(_cand) not in sys.path:
        sys.path.insert(0, str(_cand))

from hyperled.controller import HyperledController, run_standalone  # noqa: E402
from hyperled.runtime import RuntimeHost  # noqa: E402


def read_appliance_videooutput(conf_path: Path) -> str:
    """Read ``global.videooutput`` from ``batocera.conf`` or ``recalbox.conf``."""
    if not conf_path.is_file():
        return ""
    try:
        for raw_line in conf_path.read_text(encoding="utf-8", errors="replace").splitlines():
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            if key.strip() == "global.videooutput":
                clean = val.strip()
                if clean and clean.lower() != "auto":
                    return clean
    except OSError:
        pass
    return ""


def query_es_running_game(timeout: float = 1.5) -> dict:
    """Query EmulationStation's local ``:1234/runningGame`` endpoint if active."""
    try:
        with urllib.request.urlopen("http://127.0.0.1:1234/runningGame", timeout=timeout) as resp:
            if resp.status != 200:
                return {}
            data = json.loads(resp.read().decode("utf-8", errors="replace") or "{}")
            return data if isinstance(data, dict) else {}
    except Exception:
        return {}


class BatoceraController(HyperledController):
    """Appliance-tuned subclass applying Batocera/Recalbox defaults on first boot."""

    def __init__(self, host: RuntimeHost, *, appliance_conf: Path) -> None:
        self._appliance_conf = appliance_conf
        is_first_boot = not (host.settings_dir / "settings.json").exists()
        super().__init__(host)
        self._apply_appliance_defaults(is_first_boot=is_first_boot)

    def _apply_appliance_defaults(self, *, is_first_boot: bool = False) -> None:
        changed = False
        if is_first_boot:
            if not self.config.get("web_ui_lan_access", False):
                self.config["web_ui_lan_access"] = True
                changed = True
            if not self.config.get("autostart_hyperhdr", False):
                self.config["autostart_hyperhdr"] = True
                changed = True
            if not self.config.get("autostart_bridge", False):
                self.config["autostart_bridge"] = True
                changed = True
        if self.config.get("desktop_tray_icon", True):
            self.config["desktop_tray_icon"] = False
            changed = True
        if self.config.get("auto_check_updates", True):
            self.config["auto_check_updates"] = False
            changed = True
        if str(self.config.get("kms_monitor", "auto") or "auto") == "auto":
            primary_out = read_appliance_videooutput(self._appliance_conf)
            if primary_out:
                self.config["kms_monitor"] = primary_out
                changed = True
        if changed:
            self._save_config()

    async def _main(self) -> None:
        await super()._main()
        # Recover active EmulationStation game if service restarted mid-game
        running = await asyncio.to_thread(query_es_running_game)
        sys_name = str(running.get("system") or "").strip()
        rom_name = str(running.get("rom") or running.get("name") or "").strip()
        if sys_name:
            prof_id, _ = self.profiles_service.resolve_batocera_profile(sys_name, rom_name)
            try:
                await self.apply_game_profile(prof_id)
            except Exception as e:
                self.host.logger.debug(f"[HyperLED] Startup ES game profile recovery skipped: {e}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Run HyperLED on Batocera or Recalbox.")
    parser.add_argument("--plugin-dir", type=Path, default=Path("/userdata/system/hyperled"))
    parser.add_argument("--config-dir", type=Path, default=Path("/userdata/system/configs/hyperled"))
    parser.add_argument("--runtime-dir", type=Path, default=Path("/userdata/system/configs/hyperled/runtime"))
    parser.add_argument("--appliance-conf", type=Path, default=Path("/userdata/system/batocera.conf"))
    parser.add_argument("--web-host", default="0.0.0.0")
    args = parser.parse_args(argv)

    os.environ["HYPERLED_WEB_HOST"] = args.web_host
    os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

    host = RuntimeHost.from_standalone(
        plugin_dir=args.plugin_dir,
        settings_dir=args.config_dir,
        runtime_dir=args.runtime_dir,
        platform_mode="batocera",
    )
    controller = BatoceraController(host, appliance_conf=args.appliance_conf)
    return asyncio.run(run_standalone(host, controller=controller, watch_decky_takeover=False))


if __name__ == "__main__":
    raise SystemExit(main())
