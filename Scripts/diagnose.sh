#!/bin/bash
# Prints everything needed to debug "paste doesn't work" reports.
APP="${1:-/Applications/ClipVault.app}"
echo "== Running ClipVault processes =="
ps -axo pid,lstart,command | grep "[C]lipVault.app/Contents/MacOS" || echo "(none)"
echo; echo "== Installed app: $APP =="
plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist" 2>/dev/null | sed 's/^/version: /'
plutil -extract CFBundleVersion raw "$APP/Contents/Info.plist" 2>/dev/null | sed 's/^/build:   /'
codesign -dvv "$APP" 2>&1 | grep -E "^(Authority|Signature|TeamIdentifier)" | sed 's/^/sig:     /'
codesign -d -r- "$APP" 2>&1 | grep designated | sed 's/^/req:     /'
echo; echo "== Last 60 min of ClipVault + Sparkle log (Accessibility status is logged at launch and on each paste) =="
log show --last 60m --style compact --predicate 'subsystem == "com.clipvault.app" OR subsystem == "org.sparkle-project.Sparkle"' 2>/dev/null | grep -v "^Timestamp" | tail -30
echo
echo "If 'Accessibility trusted: false' although System Settings shows ClipVault enabled, the grant"
echo "belongs to an older build. Fix: Settings → General → 'Repair Permission…' in ClipVault, or run:"
echo "    tccutil reset Accessibility com.clipvault.app"
echo "then paste once and switch ClipVault on in System Settings → Privacy & Security → Accessibility."
