# Niyyah Home Widget Setup Guide

## Overview
A professional home screen widget for Android and iOS that displays:
- **Current Time** (12-hour format with AM/PM)
- **Shamsi (Persian/Jalali) Date**
- **Gregorian (Miladi) Date**
- **Day Name**

## Features
✨ Beautiful gradient design matching app theme
🔄 Auto-updates every minute
📱 Supports Android and iOS
🌙 Shows both Shamsi and Gregorian dates
⏰ Real-time clock display
🎨 Professional UI with animations

## Files Created

### Flutter/Dart Files
1. **lib/core/services/widget/home_widget_service.dart**
   - Widget data provider service
   - Handles time and date formatting
   - Manages periodic updates
   - Background callback registration

2. **lib/features/settings/presentation/screens/home_widget_config_screen.dart**
   - Widget configuration UI
   - Preview display
   - Add to home screen functionality
   - Update widget manually

### Android Files
1. **android/app/src/main/kotlin/com/niyyah/app/NiyyahWidgetProvider.kt**
   - Widget provider for Android
   - Handles widget updates

2. **android/app/src/main/res/layout/niyyah_widget_layout.xml**
   - Widget UI layout
   - Professional gradient design

3. **android/app/src/main/res/drawable/widget_background.xml**
   - Purple gradient background

4. **android/app/src/main/res/drawable/date_item_background.xml**
   - Semi-transparent background for date containers

5. **android/app/src/main/res/xml/niyyah_widget_info.xml**
   - Widget metadata configuration

6. **android/app/src/main/res/values/strings.xml**
   - Widget description string

7. **android/app/src/main/AndroidManifest.xml** (Updated)
   - Added widget receivers

### iOS Files
1. **ios/NiyyahWidget/NiyyahWidget.swift**
   - iOS widget implementation using SwiftUI
   - Timeline provider
   - Widget configuration

2. **ios/NiyyahWidget/Info.plist**
   - Widget extension metadata

## How to Use

### For Users
1. Open the app
2. Go to Settings → Widget Settings
3. Tap "Add to Home Screen"
4. Choose a location on your home screen
5. Enjoy the widget!

### For Developers

#### Android Setup
1. Widget will be automatically available after installation
2. Long press on home screen → Widgets → Find "نِيَّة" widget
3. Drag and drop to home screen

#### iOS Setup (Additional Steps Required)
1. Open Xcode
2. Add a new Widget Extension target:
   - File → New → Target
   - Search for "Widget Extension"
   - Name it "NiyyahWidget"
   - Make sure "Include Configuration Intent" is unchecked
3. Replace the generated NiyyahWidget.swift with our file
4. Add shared app group:
   - Target → Signing & Capabilities
   - Add "App Groups"
   - Create group: `group.com.niyyah.app`
   - Do the same for the main app target
5. Build and run

## Widget Update Mechanism
- **Automatic**: Updates every minute
- **Manual**: Tap refresh button in widget or use app settings
- **Background**: Uses WorkManager (Android) / Timeline (iOS)

## Customization
To modify widget appearance, edit:
- **Colors**: `widget_background.xml` (Android) or gradient colors in `NiyyahWidget.swift` (iOS)
- **Layout**: `niyyah_widget_layout.xml` (Android) or view structure in Swift
- **Update Frequency**: Change `Duration(minutes: 1)` in `home_widget_service.dart`

## Dependencies Added
```yaml
home_widget: ^0.8.1
shamsi_date: ^1.1.1
```

## Translations Added
### Arabic (ar.json)
- home_widget_config: "إعدادات الويدجت"
- widget_title: "ويدجت نِيَّة"
- widget_description: "عرض الوقت الحالي مع التاريخ الشمسي والميلادي"
- And more...

### English (en.json)
- home_widget_config: "Widget Settings"
- widget_title: "Niyyah Widget"
- widget_description: "Display current time with Shamsi and Gregorian dates"
- And more...

## Routes Added
- `/HomeWidgetConfig` - Widget configuration screen

## Technical Details
- **Package**: home_widget ^0.8.1
- **Date Conversion**: shamsi_date ^1.1.1
- **Update Interval**: 1 minute
- **Widget Size**: 
  - Android: Min 250dp x 250dp (Resizable)
  - iOS: systemMedium, systemLarge
- **Supported Platforms**: Android 5.0+, iOS 14.0+

## Troubleshooting

### Widget Not Showing
- Ensure home_widget package is properly installed
- Run `flutter pub get`
- Rebuild the app

### Widget Not Updating
- Check background permissions
- Verify HomeWidgetService is initialized in main.dart
- Check system battery optimization settings

### iOS Widget Not Working
- Verify app group is configured
- Check widget extension target settings
- Ensure shared UserDefaults suite name matches

## Preview
The widget displays:
```
┌─────────────────────────────┐
│ نِيَّة              🔄      │
│                             │
│         12:00 PM            │
│         Saturday            │
│                             │
│    ───────────────────      │
│                             │
│      تاریخ شمسی             │
│      6 دی 1404              │
│                             │
│    Gregorian Date           │
│   27 December 2025          │
└─────────────────────────────┘
```

## Future Enhancements
- [ ] Widget themes (light/dark)
- [ ] Multiple widget sizes
- [ ] Custom font selection
- [ ] Show next prayer time
- [ ] Hijri date support

