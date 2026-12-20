#!/bin/zsh
# Store build of the Flutter app with the store ID pro.typefree.app (same-ID
# update over the Tauri 2.60.x app). Internal tracks only: Play «internal»,
# TestFlight group «Свои». The isolated candidate (default build) is untouched.
#
#   tool/store_build.sh android 2.60.100 2060100
#   tool/store_build.sh ios     2.60.100 2060100
#   tool/store_build.sh macos   2.60.104 2060104   (dmg for the site, no upload)
#
# Android: debug signature stripped → play_upload_aab.py signs with the upload key.
# iOS: archive without signing, signed on export with «TypeFree App Store»;
# the store bundle ID and name are patched in for this build only and the
# two files are restored on exit.
set -euo pipefail
cd "${0:A:h}/.."
platform=$1 name=$2 number=$3
defines=(--dart-define=TYPEFREE_VERSION=$name --dart-define=TYPEFREE_SAME_ID=true)
# Teacher cabinet (coach/2) — on in store builds since 11.11 (Denis's «да»);
# TYPEFREE_COACH=false tool/store_build.sh … builds without it.
defines+=(--dart-define=TYPEFREE_COACH=${TYPEFREE_COACH:-true})
# Internal QA can opt into the four new interface languages.
defines+=(--dart-define=TYPEFREE_ENABLE_EXTRA_UI_LOCALES=${TYPEFREE_ENABLE_EXTRA_UI_LOCALES:-false})
defines+=(--dart-define=TYPEFREE_WORLD_API=${TYPEFREE_WORLD_API:-https://iuvvheeocobhiothfgei.supabase.co/functions/v1/typefree-world})
tools="$HOME/Downloads/Code claude/typerighting"

if [[ $platform == android ]]; then
  export GRADLE_USER_HOME="${GRADLE_USER_HOME:-$HOME/.gradle-typefree}"
  nice flutter build appbundle --release --build-name=$name --build-number=$number \
    $defines --android-project-arg=typefreeAppId=pro.typefree.app
  aab=build/app/outputs/bundle/release/app-release.aab
  # Flutter signs release with the debug key even without a config; Play
  # refuses two signatures, so drop it before the upload key is applied.
  zip -q -d $aab 'META-INF/MANIFEST.MF' 'META-INF/*.SF' 'META-INF/*.RSA'
  rm -f build/app/outputs/bundle/release/app-release-signed.aab
  # Wrong ID = the candidate went out; Play would refuse it anyway.
  unzip -p $aab base/manifest/AndroidManifest.xml | strings | grep -q 'pro\.typefree\.app' \
    || { echo 'bundle is not pro.typefree.app'; exit 1; }
  /opt/homebrew/bin/python3 "$tools/play_upload_aab.py" $aab --track internal --name "$name (Flutter)"
elif [[ $platform == ios ]]; then
  pbx=ios/Runner.xcodeproj/project.pbxproj plist=ios/Runner/Info.plist
  git diff --quiet -- $pbx $plist || { echo "uncommitted $pbx/$plist"; exit 1; }
  trap 'git checkout -- $pbx $plist' EXIT
  sed -i '' 's/PRODUCT_BUNDLE_IDENTIFIER = pro.typefree.candidate.typefreeFlutterFoundation;/PRODUCT_BUNDLE_IDENTIFIER = pro.typefree.app;/' $pbx
  /usr/libexec/PlistBuddy -c 'Set :CFBundleDisplayName TypeFree' $plist
  nice flutter build ipa --release --build-name=$name --build-number=$number $defines --no-codesign
  xcodebuild -exportArchive -archivePath build/ios/archive/Runner.xcarchive \
    -exportOptionsPlist ios/ExportOptions.plist -exportPath build/ios/ipa -allowProvisioningUpdates
  ipa=(build/ios/ipa/*.ipa)
  # The archive is built without signing, so ios/Runner/Runner.entitlements
  # (Sign in with Apple) never reaches the app: export signs it with the bare
  # set. Re-sign the app with those entitlements merged in (the profile
  # «TypeFree App Store SIWA 20261111» allows them) and check before upload.
  # Only the unpacked IPA goes into $work: Apple refuses any extra path in
  # the archive (ITMS-90048, 2.60.107 carried signed.plist).
  work=$(mktemp -d); ent=$(mktemp); unzip -q $ipa -d $work; app=$work/Payload/Runner.app
  codesign -d --entitlements - --xml $app > $ent
  python3 - $ent ios/Runner/Runner.entitlements <<'PY'
import plistlib, sys
signed = plistlib.load(open(sys.argv[1], 'rb'))
signed.update(plistlib.load(open(sys.argv[2], 'rb')))
plistlib.dump(signed, open(sys.argv[1], 'wb'))
PY
  identity=$(security find-identity -v -p codesigning ~/Library/Keychains/sa-sign.keychain-db \
    | awk '/Apple Distribution/ {print $2; exit}')
  codesign --force --sign $identity --keychain ~/Library/Keychains/sa-sign.keychain-db \
    --entitlements $ent $app
  codesign -d --entitlements - --xml $app | grep -q com.apple.developer.applesignin \
    || { echo 'IPA has no Sign in with Apple entitlement'; exit 1; }
  out=${ipa:A}; rm -f $out; (cd $work && zip -qry $out .)
  rm -rf $work $ent
  unzip -Z1 $out | grep -v -E '^(Payload|SwiftSupport|Symbols|BCSymbolMaps)/' \
    && { echo 'IPA has extra paths'; exit 1; } || true
  key=$(python3 -c "import json,os;print(json.load(open(os.path.expanduser('~/.sdt_secrets/apple_appstore.json')))['key_id'])")
  issuer=$(python3 -c "import json,os;print(json.load(open(os.path.expanduser('~/.sdt_secrets/apple_appstore.json')))['issuer_id'])")
  xcrun altool --validate-app -f $ipa -t ios --apiKey $key --apiIssuer $issuer
  xcrun altool --upload-app -f $ipa -t ios --apiKey $key --apiIssuer $issuer
elif [[ $platform == macos ]]; then
  # Desktop download from the site (no store): the Tauri app's ID
  # com.odv999.typerighting, no sandbox, ad-hoc signature — exactly what the
  # released Tauri dmg has, so the same WKWebView store (and progress) is
  # read on first launch. Patched for this build only, restored on exit.
  cfg=macos/Runner/Configs/AppInfo.xcconfig ent=macos/Runner/Release.entitlements pbx=macos/Runner.xcodeproj/project.pbxproj
  git diff --quiet -- $cfg $ent $pbx || { echo "uncommitted $cfg/$ent/$pbx"; exit 1; }
  trap 'git checkout -- $cfg $ent $pbx' EXIT
  sed -i '' 's/^PRODUCT_NAME = .*/PRODUCT_NAME = TypeFree/; s/^PRODUCT_BUNDLE_IDENTIFIER = .*/PRODUCT_BUNDLE_IDENTIFIER = com.odv999.typerighting/' $cfg
  sed -i '' 's/CODE_SIGN_IDENTITY = [^;]*;/CODE_SIGN_IDENTITY = "-";/' $pbx
  /usr/libexec/PlistBuddy -c 'Set :com.apple.security.app-sandbox false' $ent
  nice flutter build macos --release --build-name=$name --build-number=$number $defines
  app=build/macos/Build/Products/Release/TypeFree.app
  [[ $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' $app/Contents/Info.plist) == com.odv999.typerighting ]] \
    || { echo 'app is not com.odv999.typerighting'; exit 1; }
  stage=build/macos/dmg; rm -rf $stage; mkdir -p $stage
  cp -R $app $stage/ && ln -s /Applications $stage/Applications
  hdiutil create -quiet -volname TypeFree -srcfolder $stage -format UDZO -ov \
    build/macos/TypeFree_${name}_universal.dmg
  echo "dmg: build/macos/TypeFree_${name}_universal.dmg"
else
  echo "usage: $0 android|ios|macos <name> <number>"; exit 2
fi
