#!/bin/sh
# Archive and upload to TestFlight.
# Needs ~/.appstoreconnect/mokh.env with ASC_KEY_ID, ASC_ISSUER, ASC_KEY_PATH and ASC_TEAM_ID (your Apple team).
set -e
cd "$(dirname "$0")"
. ~/.appstoreconnect/mokh.env
AUTH="-allowProvisioningUpdates -authenticationKeyPath $ASC_KEY_PATH -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER"
rm -rf build/Mokh.xcarchive build/export
xcodebuild -project Mokh.xcodeproj -scheme Mokh -configuration Release -destination 'generic/platform=iOS' \
  -archivePath build/Mokh.xcarchive -derivedDataPath build/release DEVELOPMENT_TEAM="$ASC_TEAM_ID" $AUTH archive
# The export options carry the team, so they are generated here and never committed.
/usr/libexec/PlistBuddy -c "Clear dict" \
  -c "Add :method string app-store-connect" -c "Add :destination string upload" \
  -c "Add :teamID string $ASC_TEAM_ID" -c "Add :signingStyle string automatic" \
  -c "Add :manageAppVersionAndBuildNumber bool true" build/ExportOptions.plist
xcodebuild -exportArchive -archivePath build/Mokh.xcarchive -exportOptionsPlist build/ExportOptions.plist \
  -exportPath build/export $AUTH
