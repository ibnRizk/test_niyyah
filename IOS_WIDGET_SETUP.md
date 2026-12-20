# iOS Widget Setup Instructions

## ⚠️ Important: iOS Widget Requires Xcode Configuration

The iOS widget **will not work** until you complete these steps in Xcode.

## Step-by-Step Setup

### 1. Open Project in Xcode
```bash
open ios/Runner.xcworkspace
```

### 2. Create Widget Extension Target (if not already created)

1. In Xcode: **File → New → Target**
2. Select **"Widget Extension"**
3. Name it: **"NiyyahWidget"**
4. **Uncheck** "Include Configuration Intent"
5. Click **Finish**
6. When asked "Activate 'NiyyahWidget' scheme?", click **Cancel** (we'll use the main scheme)

### 3. Configure App Groups

#### For Main App (Runner):
1. Select **Runner** target in Xcode
2. Go to **Signing & Capabilities** tab
3. Click **+ Capability**
4. Add **"App Groups"**
5. Click **+** to add a new group
6. Enter: `group.com.devix.neyyah`
7. ✅ Check the box next to it

#### For Widget Extension (NiyyahWidget):
1. Select **NiyyahWidget** target in Xcode
2. Go to **Signing & Capabilities** tab
3. Click **+ Capability**
4. Add **"App Groups"**
5. Click **+** to add a new group
6. Enter: `group.com.devix.neyyah` (same as above)
7. ✅ Check the box next to it

### 4. Replace Widget Code

1. In Xcode, navigate to **NiyyahWidget** folder
2. Replace the generated `NiyyahWidget.swift` with our file:
   - The file is already at: `ios/NiyyahWidget/NiyyahWidget.swift`
   - Make sure it uses: `group.com.devix.neyyah`

### 5. Update Bundle Identifier (if needed)

Make sure both targets have matching bundle identifiers:
- **Runner**: `com.devix.neyyah`
- **NiyyahWidget**: `com.devix.neyyah.NiyyahWidget`

### 6. Build and Run

1. Select **Runner** scheme (not NiyyahWidget)
2. Build and run on device/simulator
3. The widget should now appear in the widget gallery

## Verification Checklist

- [ ] Widget Extension target created
- [ ] App Groups capability added to **Runner** target
- [ ] App Groups capability added to **NiyyahWidget** target
- [ ] Both use the same App Group ID: `group.com.devix.neyyah`
- [ ] Widget Swift code uses correct App Group ID
- [ ] Flutter code sets App Group ID in `main.dart`
- [ ] App builds successfully
- [ ] Widget appears in iOS widget gallery

## Troubleshooting

### Widget Still Shows "Can't load widget"

1. **Check App Groups are configured:**
   - Both Runner and NiyyahWidget must have App Groups enabled
   - Both must use the **exact same** group ID

2. **Verify App Group ID matches:**
- Flutter: `HomeWidget.setAppGroupId('group.com.devix.neyyah')`
- Swift: `UserDefaults(suiteName: "group.com.devix.neyyah")`
- Xcode: Both targets use `group.com.devix.neyyah`

3. **Check Signing:**
   - Both targets must be signed with the same team
   - Development or Distribution certificates must match

4. **Clean Build:**
   ```bash
   cd ios
   rm -rf build
   cd ..
   flutter clean
   flutter pub get
   ```

5. **Rebuild:**
   ```bash
   flutter run
   ```

### Widget Not Appearing in Gallery

1. Make sure you're running on **iOS 14.0+**
2. Long press on home screen → Tap **"+"** → Search for "Niyyah"
3. If still not showing, rebuild the app

### Data Not Updating

1. Make sure `HomeWidgetService` is initialized in `main.dart`
2. Check that data is being saved: Look for logs like "Widget updated"
3. Widget updates every minute automatically
4. You can manually trigger update from Settings → Widget Settings

## App Group ID Format

The App Group ID must follow this format:
- ✅ `group.com.devix.neyyah`
- ❌ `com.devix.neyyah` (missing "group." prefix)
- ❌ `group.niyyah` (missing reverse domain)

## Notes

- **App Groups** allow data sharing between the main app and widget extension
- The group ID must be **identical** in:
  - Flutter code (`main.dart`)
  - Swift code (`NiyyahWidget.swift`)
  - Xcode App Groups capability (both targets)
- Without App Groups, the widget cannot access the data saved by Flutter
- This is why you see "Can't load widget" - the widget can't read the shared data

## After Setup

Once configured, the widget will:
- ✅ Display current time
- ✅ Show Shamsi (Persian) date
- ✅ Show Gregorian date
- ✅ Auto-update every minute
- ✅ Update when you open the app

