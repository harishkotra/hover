#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/test
sdk="${HOVER_SDK:-$(xcrun --show-sdk-path)}"
if [[ -z "${HOVER_SDK:-}" && -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ]]; then
  sdk=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
fi
swiftc -module-cache-path build/cache -sdk "$sdk" -target "$(uname -m)-apple-macosx14.0" \
  Hover/Services/*.swift Hover/Models/*.swift Hover/ViewModels/*.swift \
  Hover/Views/{FloatingContentView,VisualEffectView}.swift Tests/Prompt.swift -o build/test/prompt
build/test/prompt
swiftc -module-cache-path build/cache Hover/Services/KeychainStore.swift Tests/main.swift -o build/test/keychain
build/test/keychain
