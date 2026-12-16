#!/usr/bin/env python3
"""Auto-rotate the internal screen, but only while the laptop is in tablet mode.

Tablet mode comes from the SW_TABLET_MODE switch (keyboard flipped back),
orientation from iio-sensor-proxy. The accelerometer is only claimed while in
tablet mode, so it isn't polled in laptop mode. Leaving tablet mode restores
the normal orientation. Started from hypr-user.lua.
"""
import array
import fcntl
import json
import subprocess
import sys

import evdev
from evdev import ecodes
from gi.repository import Gio, GLib

OUTPUT = "eDP-2"
# iio-sensor-proxy orientation -> Hyprland transform (0/90/180/270 degrees)
TRANSFORMS = {"normal": 0, "left-up": 1, "bottom-up": 2, "right-up": 3}
SW_BYTES = (ecodes.SW_MAX + 8) // 8
EVIOCGSW = 0x8000451B | (SW_BYTES << 16)  # ioctl: read current switch states


def log(msg):
    print(f"autorotate: {msg}", file=sys.stderr, flush=True)


def find_tablet_switch():
    for path in evdev.list_devices():
        dev = evdev.InputDevice(path)
        if ecodes.SW_TABLET_MODE in dev.capabilities().get(ecodes.EV_SW, []):
            return dev
        dev.close()
    sys.exit("autorotate: no input device with SW_TABLET_MODE found")


def set_transform(transform):
    monitors = json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"]))
    mon = next((m for m in monitors if m["name"] == OUTPUT), None)
    if mon is None:
        log(f"{OUTPUT} not found, skipping")
        return
    if mon["transform"] == transform:
        return
    lua = (
        f'hl.monitor({{output="{OUTPUT}", '
        f'mode="{mon["width"]}x{mon["height"]}@{mon["refreshRate"]:.3f}", '
        f'position="{mon["x"]}x{mon["y"]}", scale={mon["scale"]}, transform={transform}}}) '
        f"hl.config({{input={{touchdevice={{transform={transform}}}, "
        f"tablet={{transform={transform}}}}}}})"
    )
    result = subprocess.run(["hyprctl", "eval", lua], capture_output=True, text=True)
    if result.returncode != 0 or result.stdout.strip() != "ok":
        log(f"hyprctl eval failed: {result.stdout.strip()} {result.stderr.strip()}")
    else:
        log(f"transform -> {transform}")


class AutoRotate:
    def __init__(self):
        self.switch = find_tablet_switch()
        log(f"tablet switch: {self.switch.name} ({self.switch.path})")
        self.proxy = Gio.DBusProxy.new_for_bus_sync(
            Gio.BusType.SYSTEM, Gio.DBusProxyFlags.NONE, None,
            "net.hadess.SensorProxy", "/net/hadess/SensorProxy", "net.hadess.SensorProxy", None,
        )
        self.proxy.connect("g-properties-changed", self.on_props)
        self.claimed = False
        self.set_tablet(self.switch_on())
        GLib.io_add_watch(self.switch.fd, GLib.IO_IN, self.on_switch)

    def switch_on(self):
        buf = array.array("B", [0] * SW_BYTES)
        fcntl.ioctl(self.switch.fd, EVIOCGSW, buf, True)
        return bool(buf[ecodes.SW_TABLET_MODE // 8] & (1 << (ecodes.SW_TABLET_MODE % 8)))

    def set_tablet(self, on):
        log(f"tablet mode {'on' if on else 'off'}")
        if on and not self.claimed:
            self.proxy.call_sync("ClaimAccelerometer", None, Gio.DBusCallFlags.NONE, -1, None)
            self.claimed = True
            self.apply_orientation()
        elif not on:
            if self.claimed:
                self.proxy.call_sync("ReleaseAccelerometer", None, Gio.DBusCallFlags.NONE, -1, None)
                self.claimed = False
            set_transform(0)

    def apply_orientation(self):
        value = self.proxy.get_cached_property("AccelerometerOrientation")
        orientation = value.unpack() if value else "undefined"
        if orientation in TRANSFORMS:
            set_transform(TRANSFORMS[orientation])

    def on_props(self, _proxy, changed, _invalidated):
        if self.claimed and "AccelerometerOrientation" in changed.unpack():
            self.apply_orientation()

    def on_switch(self, _fd, _cond):
        for ev in self.switch.read():
            if ev.type == ecodes.EV_SW and ev.code == ecodes.SW_TABLET_MODE:
                self.set_tablet(bool(ev.value))
        return True


if __name__ == "__main__":
    AutoRotate()
    GLib.MainLoop().run()
