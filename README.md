# Roomie

Roomie is a Flutter prototype for people who share a home. When chores, bills and plans are scattered across group chats, it is easy to miss a task or forget who paid. Roomie brings these everyday decisions into one place.

## Main features

- Create or join a household, edit an avatar and explore a 3D home.
- Assign weekly chores, track progress and plan events on a shared calendar.
- Discuss household topics, vote, manage a shopping list and split expenses.
- Set quiet hours and check the microphone level on the current device.

## Flutter setup and launch

Install the Flutter SDK with Dart 3.10 or later (below 4.0) and Android Studio with the Android SDK. Start an emulator or connect an Android phone. From the project root, run:

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

Choose **On device** for local storage with SharedPreferences. Tap **Create a household** to get started. Local mode needs no Firebase sign-in. The Android build still expects `android/app/google-services.json` and `lib/firebase_options.dart`. If either is missing, configure Firebase before running.

## Firebase setup for Android

1. Create a Firebase project. Enable Anonymous sign-in in Authentication and create a Cloud Firestore database.
2. With Node.js and npm installed, run the commands below. Select your project when prompted. Replace `YOUR_PROJECT_ID` with its ID and review `firestore.rules` before deploying.

```sh
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
```

3. Run `flutter run` again. On the welcome screen, tap **On device** and select **Firebase**. Cloud mode uses anonymous accounts and Firestore. Local data does not migrate automatically.

## Project structure

- `lib/main.dart` starts the app and sets up navigation.
- `lib/screens/` contains the main screens, Quiet Hours and the microphone proof of concept (PoC).
- `lib/services/` handles storage and sound calculations.
- `lib/widgets/` contains shared controls and the 3D scene drawn with Flutter CustomPainter.
- `assets/` holds fonts and the logo. `android/` and `ios/` contain platform projects.
- `test/` contains Flutter tests. `tool/` contains a Firestore rules test.

## Microphone and developer PoC

Quiet Hours offers a 10-second check and foreground monitoring. The `record` package streams 16 kHz mono PCM16 audio. The `dbfs()` function calculates a relative level in memory. Audio is never saved or uploaded. Readings are not calibrated room noise measurements.

The debug-only PoC shows live and peak levels. It uses 50 ms windows and displays an alert after one continuous second above the selected threshold. Press **Start** to request microphone access. **Stop**, leaving the screen or backgrounding the app ends monitoring.

```sh
# Show the developer entry in Quiet Hours
flutter run --dart-define=SHOW_NOISE_POC=true

# Open the PoC directly without Firebase or household data
flutter run --dart-define=NOISE_POC=true
```

## Tests

```sh
flutter analyze
flutter test
```

Tests cover local household flows, bill splitting, PCM conversion and sustained sound levels. They do not verify live microphone input or multi-device sync.

## Limitations and next steps

Test microphone permissions, alerts and cleanup on a physical phone. Verify Firebase sync across devices and configure Firebase for iOS. Before wider use, add account recovery and revocable invitations. Local storage is unencrypted, so use sample data.
