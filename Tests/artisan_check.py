"""Optional check using the TC4 method from a local Artisan source tree."""
import sys, time
import subprocess
from pathlib import Path
from unittest.mock import MagicMock
import serial
sys.path.insert(0, str(Path(sys.argv[1]).resolve() / 'src'))
from artisanlib.comm import serialport

mock = '--mock' in sys.argv
with subprocess.Popen(['build/mock-app-tests' if mock else 'build/app-tests'] + (['--trace'] if '--trace' in sys.argv and not mock else []), stdout=subprocess.PIPE, text=True) as proc:
    path = proc.stdout.readline().strip()
    assert path.endswith('/Roaster' if mock else '/Simulator')
    p = object.__new__(serialport)
    p.aw = MagicMock()
    p.aw.ser = p
    p.aw.seriallogflag = False
    p.aw.qmc.device = 19
    p.aw.qmc.extradevices = []
    p.aw.qmc.mode = 'C'
    p.COMsemaphore = MagicMock()
    p.COMsemaphore.available.return_value = 0
    p.platf = 'Darwin'
    p.comport = path
    p.arduinoETChannel, p.arduinoBTChannel, p.arduinoATChannel = '2', '1', 'None'
    p.ArduinoFILT = [0]*4
    p.ArduinoIsInitialized = 0
    p._tc4_retry_armed = False
    p.baudrate, p.bytesize, p.parity, p.stopbits, p.timeout = 115200, 8, 'N', 1, 0.6
    p.SP = serial.Serial()
    for cycle in range(3):
        if cycle: time.sleep(0.15)
        try:
            for i in range(3):
                values = p.ARDUINOTC4temperature()
                print(values)
                assert all(20 < t < 25 for t in values)
            assert p.ArduinoIsInitialized == 1
            p.aw.qmc.adderror.assert_not_called()
        finally:
            p.closeport()
    if '--trace' in sys.argv and not mock:
        print(proc.stdout.read())
    assert proc.wait(timeout=3) == 0
