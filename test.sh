#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
"${PYTHON:-python3}" Tests/test_downloads.py
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
swiftc Sources/Releases.swift Tests/ReleaseTests.swift -o build/release-tests
build/release-tests
swiftc Sources/Support.swift Tests/SupportTests.swift -o build/support-tests
build/support-tests
swiftc Sources/Port.swift Tests/PortTests.swift -o build/port-tests
"${PYTHON:-python3}" Tests/test.py build/port-tests
swiftc -D TESTING Sources/*.swift Tests/AppTests.swift -o build/app-tests
"${PYTHON:-python3}" Tests/test.py build/app-tests
swiftc -D TESTING -D MOCK_RADIO Sources/Bridge.swift Sources/Port.swift Tests/FakeRadio.swift Tests/AppTests.swift -o build/mock-app-tests
"${PYTHON:-python3}" Tests/test.py build/mock-app-tests
