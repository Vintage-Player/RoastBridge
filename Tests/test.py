from pathlib import Path
import subprocess, sys, time
import serial

mock = sys.argv[1].endswith("mock-app-tests")
def check():
    with subprocess.Popen([sys.argv[1]], stdout=subprocess.PIPE, text=True) as proc:
        path = proc.stdout.readline().strip()
        assert path.endswith("/Roaster" if mock else "/Simulator"), path
        for cycle in range((3 if sys.argv[1].endswith("app-tests") else 1)):
            if cycle: time.sleep(0.15)
            with serial.Serial(path, 115200, timeout=0.6, exclusive=True) as sp:
                for cmd in (b"CHAN;2100\n", b"UNITS;C\n", b"FILT;0,0,0,0\n"):
                    sp.write(cmd)
                    assert sp.readline() == b"#OK\r\n"
                for _ in range(3):
                    sp.write(b"READ\n")
                    row = sp.readline().decode().strip().split(",")
                    assert len(row) == 8 and 20 < float(row[2]) < 25
        assert proc.wait(timeout=2) == 0
        assert not Path(path).is_symlink()
for _ in range(3):
    check()
print("PASS: serial responses, client close and cleanup")

if mock:
    for mode in ("loss", "fail", "delay"):
        with subprocess.Popen([sys.argv[1], mode], stdout=subprocess.PIPE, text=True) as proc:
            path = proc.stdout.readline().strip()
            assert path.endswith("/Roaster")
            with serial.Serial(path, 115200, timeout=0.6, exclusive=True) as sp:
                sp.write(b"READ\n")
                time.sleep(0.1)
            assert proc.wait(timeout=2) == 0
            assert not Path(path).is_symlink()
    print("PASS: link loss, open error and close while connecting")
