set -e
APP=Payload/LiquidPlayground.app
xcrun actool AppIcon.icon --compile $APP --platform iphoneos --minimum-deployment-target 26.0 --app-icon AppIcon --output-partial-info-plist icon.plist
/usr/libexec/PlistBuddy -c "Merge icon.plist" $APP/Info.plist
