# RoastBridge 0.1.7 alpha

An independent macOS serial bridge for testing TC4 clients. The application opens in Simulator mode. No Bluetooth access is needed for simulation. The Bluetooth transport is experimental, unverified with live control traffic, and unsuitable for production roasting.

## Download

For macOS 14 or newer on Apple Silicon and Intel. Under GitHub Releases, choose the universal ZIP containing **RoastBridge.app** or the DMG. Move the app to Applications. Source archives do not contain the built app.

**Experimental alpha. On Skywalker Delta, Artisan ON can start preheating immediately.** Start in Simulator with the roaster powered off. The simulator and live bridge use separate port paths. Verify the selected path before pressing ON.

## Test without hardware

1. Keep the physical roaster powered off. Back up your Artisan settings before changing ports.
2. Open RoastBridge and click **Start simulator**, then **Copy path**.
3. In Artisan select the Arduino TC4 device. Under **Config → Port → ET/BT**, paste the path into the editable **Comm Port** field and confirm. Use 115200 baud, 8N1. The path may not appear in the dropdown.
4. Click **ON** in Artisan. Check for simulated ET and BT near 23 and 22 °C and increasing byte counts. These are synthetic data. The simulator emulates a subset of TC4 and ignores control commands.
5. Click **OFF**. The simulator stays available on the same path. Click **ON** again to resume, or **Stop simulator** in RoastBridge to remove the port. Restore your original settings when finished.

## Traffic log

Enable **Log serial data** before ON to inspect the last 500 chunks in memory. Start with Simulator. Copy log exports the trace to your clipboard. Clear removes the in-app trace. Each new bridge session clears it too. Arrows label the serial client side, not confirmed radio delivery. One chunk can contain partial or multiple commands. Control bytes are escaped.

## Experimental Bluetooth transport

Switching to Bluetooth lists paired devices with a unique cached Serial Port Profile channel. Pick a device explicitly. The bridge never automatically selects a device, pairs, sends a test command or retries. The live path differs from the simulator path. A live session waits up to 90 seconds for a client. Connect arms the port. The first client data opens Bluetooth. Closing the client releases Bluetooth and arms the same path again for 90 seconds. Wait for Waiting for Artisan before reopening. Each new client sending data can activate the machine. Disconnect disarms the port. A connection error or unexpected link loss ends the session without retry or replay.

**A serial command, including a temperature request, may start heating or move the drum.** Never use this build unattended. The bridge forwards arbitrary client bytes. Any local process running as you could open the live port. Do not rely on the bridge to stop heat or control cooling. Disconnect closes communication only. Use the physical controls and follow the manufacturer's shutdown and cooling instructions. Do not operate two clients at once.

## Limitations

- Two consecutive RFCOMM connections were observed on one Delta using 0.1.2. The operator reported automatic startup both times. Fault recovery and physical shutdown behavior remain unverified.
- A successful Bluetooth connection does not validate the temperature data. The connection step can block the UI while macOS waits. Byte counts reflect local serial traffic, not confirmed remote execution.
- A pseudoterminal is polled every 15 ms. Rapid close/reopen may be missed. After a crash do not use an old port link. Start a fresh session and confirm its mode and path first.
- Local builds use an ad hoc signature by default. macOS may block downloads without Developer ID signing and notarization. No connection to a cloud service is required.

## Build and tests

Use a Mac with Xcode and Swift. Run `./build.sh` to build for both architectures and macOS 14+. The app is in `build/RoastBridge.app`. Run `./package.sh` to produce a ZIP, a disk image and SHA-256 checksums. Set DEVELOPER_ID and NOTARY_PROFILE to use a Developer ID Application certificate and an existing Keychain notarytool profile. Keep credentials outside the repository.

Run `PYTHON=/path/to/python ./test.sh` with pySerial installed. The tests use real pseudoterminals and synthetic readings. For an optional integration check after those tests, use the Python environment of a local Artisan checkout:

```sh
/path/to/artisan/.venv/bin/python Tests/artisan_check.py /path/to/artisan
```

Artisan is a separate project. This prototype is not an official Artisan product.


## Support RoastBridge

If RoastBridge makes your roasting routine easier, [buy me a coffee](https://buymeacoffee.com/lukis). Support is optional. The app opens the page in your browser. After contributing, choose **I donated** in the reminder to reduce its frequency. From the second reminder, **Don’t show again** permanently disables reminders on this Mac. The main coffee button stays available. The app stores this preference locally and does not verify payments.
