# RoastBridge development

## Traffic log

Enable **Log serial data** before ON to inspect the last 500 chunks in memory. Start with Simulator. Copy log exports the trace to your clipboard. Clear removes the in-app trace. Each new bridge session clears it too. Arrows label the serial client side, not confirmed radio delivery. One chunk can contain partial or multiple commands. Control bytes are escaped.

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

## Keeping the download button current

The Refresh Mac downloads workflow checks published releases, including previews, and commits only the marked README section on the default branch. It needs GitHub Actions enabled and permission to push README changes. Publish your files together with the release. Use tags such as v0.1.8-alpha or v1.0.0 and attach one universal RoastBridge DMG and optionally one ZIP. The highest supported version with a complete DMG wins. If you add files later, use Actions → Refresh Mac downloads → Run workflow. Pull the bot commit before your next push.

Run `python3 Tests/test_downloads.py` to test selection. The guide inside an offline disk image points back to the project for current downloads.
