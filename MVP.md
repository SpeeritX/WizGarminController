# Power-control prototype

The Garmin app sends power commands for one bulb selected in Android. The Android activity must remain open to receive commands. The watch displays the state returned by a subsequent bulb status request. Both room tiles currently control the same selected bulb. Relax and Bright are placeholders.

## Try it

1. Install Garmin Connect Mobile and pair the watch. Install the Connect IQ watch app built from `WizWatchFace`.
2. Build and install the Android app from `WizAndroidApp`. Connect the phone and bulb to the same Wi-Fi.
3. Open the Android app, enter the bulb IP or use Fetch and select a bulb. Leave the activity open.
4. Open the watch app, select On or Off, and check the title for the returned state.

The watch targets fenix843mm. Build it with the Connect IQ SDK and your developer key. The Android integration uses Garmin's Mobile SDK 2.2.0. See the [Garmin Android guide](https://developer.garmin.com/connect-iq/core-topics/mobile-sdk-for-android/).

## Limitations

This prototype registers devices connected when the Android SDK initializes. Reopen the Android activity if the watch connects later. Background delivery, multiple bulbs, request correlation and retries are future work. Device testing is required.

## Simulator testing

The Connect IQ Simulator can run the watch UI without a physical Garmin.
For the complete bulb flow, use an Android phone on the bulb's Wi-Fi and
connect it to the computer with USB debugging enabled.

### Watch UI only

1. Install the Connect IQ SDK and Fenix 8 43mm device files using the [SDK Manager](https://developer.garmin.com/connect-iq/sdk/).
2. Open `WizWatchFace` with the Monkey C extension in VS Code.
3. Build and launch the app for `fenix843mm` using your developer key.
4. Check scrolling, focus and selection. Without a companion connection,
   sending a command may report that the phone is unavailable.

### End-to-end simulator setup

The Android MVP currently initializes the SDK with `WIRELESS`. To test
with the simulator, change the connection type in `GarminBridge.kt` to
`ConnectIQ.IQConnectType.TETHERED` for the debug build and rebuild.
Restore `WIRELESS` for a physical watch. A dedicated build setting can
replace this manual change later.

1. Install Android platform tools and connect the phone via USB with
   debugging enabled. Confirm the phone appears in `adb devices`.
2. Run `adb forward tcp:7381 tcp:7381`. Repeat after reconnecting the phone.
3. Launch the Connect IQ Simulator and the watch app for `fenix843mm`.
4. Start the simulator connection from its Connection menu, then open the
   Android app. Select the bulb and leave the activity open.
5. Press On or Off on the simulated watch. Check the physical bulb and
   the watch title for the returned state.

If the watch connects after the Android SDK initializes, reopen the Android
activity. The prototype registers devices connected at initialization.
If the flow fails, check the selected IP, Wi-Fi reachability, simulator
connection and Android Logcat entries tagged `GarminBridge`.

The simulator covers watch behavior and message exchange. It cannot verify
Bluetooth connectivity or real-watch performance. Garmin documents the
connection types in its [Android SDK guide](https://developer.garmin.com/connect-iq/core-topics/mobile-sdk-for-android/)
and describes simulator communication in its [mobile apps guide](https://developer.garmin.com/connect-iq/articles/core-topics/Communicating_with_Mobile_Apps.html).
