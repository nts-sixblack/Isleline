#!/bin/zsh
set -eu
cd "${0:A:h}/.."
scratch=$(mktemp -d "${TMPDIR:-/tmp}/isleline-check.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
xcrun swiftc -module-cache-path "$scratch/modules" Isleline/Domain.swift Isleline/ShelfStore.swift Tests/DomainChecks.swift -o "$scratch/checks"
"$scratch/checks"
plutil -lint Config/Info.plist Config/Isleline.entitlements Isleline/Resources/PrivacyInfo.xcprivacy Isleline/Resources/{en,vi}.lproj/Localizable.strings
