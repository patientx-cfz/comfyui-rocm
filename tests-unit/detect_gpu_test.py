import runpy
import subprocess
import sys

import pytest

import detect_gpu


def gpu(name, dev):
    return {"name": name, "pnp_id": f"PCI\\VEN_1002&DEV_{dev}&SUBSYS_00000000&REV_C1\\0"}


RX_6600 = gpu("AMD Radeon RX 6600", "73FF")
RX_6700_XT = gpu("AMD Radeon RX 6700 XT", "73DF")
RX_6900_XT = gpu("AMD Radeon RX 6900 XT", "73BF")
RX_9070_XT = gpu("AMD Radeon RX 9070 XT", "7550")
IGPU_780M = gpu("AMD Radeon(TM) Graphics", "15BF")
UNKNOWN_IGPU = gpu("AMD Radeon(TM) Graphics", "13C0")


@pytest.fixture
def detect(monkeypatch):
    def run(*gpus):
        monkeypatch.setattr(detect_gpu, "detect_gpu_wmic", lambda: list(gpus))
        monkeypatch.setattr(detect_gpu, "detect_gpu_powershell", lambda: [])
        return detect_gpu.detect_gpus()
    return run


@pytest.mark.parametrize("gpus, expected", [
    ([], []),
    ([UNKNOWN_IGPU], []),
    ([RX_6700_XT], ["gfx1031"]),
    ([IGPU_780M], ["gfx1103"]),
    ([RX_6700_XT, RX_6700_XT], ["gfx1031"]),
    ([RX_6700_XT, RX_6600], ["gfx1031", "gfx1032"]),
    ([RX_6600, RX_6700_XT], ["gfx1032", "gfx1031"]),
    ([RX_6700_XT, RX_6600, RX_6700_XT], ["gfx1031", "gfx1032"]),
    ([RX_6900_XT, RX_9070_XT], ["gfx1030", "gfx1201"]),
    ([IGPU_780M, RX_9070_XT], ["gfx1201"]),
    ([RX_6600, RX_9070_XT, UNKNOWN_IGPU], ["gfx1032", "gfx1201"]),
])
def test_detected_architectures(detect, gpus, expected):
    assert detect(*gpus) == expected


def test_hip_visible_devices_does_not_filter(detect, monkeypatch):
    # HIP enumerates GPUs in a different order than Windows, so its indices
    # cannot be applied to this list.
    monkeypatch.setenv("HIP_VISIBLE_DEVICES", "1")
    assert detect(RX_6900_XT, RX_9070_XT) == ["gfx1030", "gfx1201"]


def test_unsupported_primary_stops_detection(detect, monkeypatch):
    monkeypatch.setitem(detect_gpu.PCI_DEV_TO_GFX, "73ff", ("gfx1032", "Navi 23", False))
    assert detect(RX_6600, RX_6700_XT) == []


def test_unsupported_additional_gpu_is_skipped(detect, monkeypatch):
    monkeypatch.setitem(detect_gpu.PCI_DEV_TO_GFX, "73ff", ("gfx1032", "Navi 23", False))
    assert detect(RX_6700_XT, RX_6600) == ["gfx1031"]


@pytest.mark.parametrize("args, expected", [([], "gfx1031\n"), (["--all"], "gfx1031 gfx1032\n")])
def test_stdout_is_a_single_line(monkeypatch, capsys, args, expected):
    csv = "\n".join(["Node,Name,PNPDeviceID"] + [f"PC,{g['name']},{g['pnp_id']}" for g in (RX_6700_XT, RX_6600)])
    monkeypatch.setattr(subprocess, "run", lambda *a, **k: subprocess.CompletedProcess(a, 0, stdout=csv, stderr=""))
    monkeypatch.setattr(sys, "argv", ["detect_gpu.py", *args])
    with pytest.raises(SystemExit) as exit_info:
        runpy.run_path(detect_gpu.__file__, run_name="__main__")
    assert exit_info.value.code == 0
    assert capsys.readouterr().out == expected
