#!/bin/sh
# Creates a self-signed "MacPad Dev" code-signing identity in its own keychain, so rebuilds keep the
# same signature and macOS keeps the Accessibility grant. Run once. Safe to rerun.
set -e
NAME="MacPad Dev"
KC="$HOME/Library/Keychains/macpad-dev.keychain-db"
PASS=macpad-dev   # local throwaway keychain, nothing secret in it
if security find-identity -v -p codesigning 2>/dev/null | grep -q "$NAME"; then echo "'$NAME' already exists"; exit 0; fi
TMP=$(mktemp -d)
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -keyout "$TMP/key.pem" -out "$TMP/cert.pem" \
  -subj "/CN=$NAME" -addext "keyUsage=digitalSignature" -addext "extendedKeyUsage=codeSigning" -addext "basicConstraints=CA:false" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" -out "$TMP/id.p12" -passout pass:$PASS
[ -f "$KC" ] || security create-keychain -p "$PASS" "$KC"
security set-keychain-settings "$KC"   # no auto-lock
security unlock-keychain -p "$PASS" "$KC"
security list-keychains -d user -s "$HOME/Library/Keychains/login.keychain-db" "$KC"
security import "$TMP/id.p12" -k "$KC" -P "$PASS" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$PASS" "$KC" >/dev/null
# Trust it for code signing (user trust settings; macOS may ask for your password once).
security add-trusted-cert -r trustRoot -p codeSign -k "$KC" "$TMP/cert.pem"
rm -rf "$TMP"
security find-identity -v -p codesigning | grep "$NAME"
echo "Done. scripts/bundle.sh now signs with '$NAME'."
