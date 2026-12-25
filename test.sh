#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
"${PYTHON:-python3}" Tests/test_downloads.py
minimum=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
swiftc -target "$(uname -m)-apple-macosx${minimum}" Sources/Releases.swift Tests/ReleaseTests.swift -o build/release-tests
build/release-tests
swiftc -target "$(uname -m)-apple-macosx${minimum}" Sources/Support.swift Tests/SupportTests.swift -o build/support-tests
build/support-tests
swiftc -target "$(uname -m)-apple-macosx${minimum}" Sources/Port.swift Tests/PortTests.swift -o build/port-tests
"${PYTHON:-python3}" Tests/test.py build/port-tests
swiftc -target "$(uname -m)-apple-macosx${minimum}" -D TESTING Sources/*.swift Tests/AppTests.swift -o build/app-tests
"${PYTHON:-python3}" Tests/test.py build/app-tests
swiftc -target "$(uname -m)-apple-macosx${minimum}" -D TESTING -D MOCK_RADIO Sources/Bridge.swift Sources/Port.swift Tests/FakeRadio.swift Tests/AppTests.swift -o build/mock-app-tests
"${PYTHON:-python3}" Tests/test.py build/mock-app-tests
swiftc -target "$(uname -m)-apple-macosx${minimum}" -D TESTING Sources/Bridge.swift Sources/ContentView.swift Sources/Port.swift Sources/Support.swift Sources/SupportPopup.swift Sources/WindowSizing.swift Sources/Releases.swift Tests/FakeRadio.swift Tests/WindowTests.swift -o build/window-tests
build/window-tests
