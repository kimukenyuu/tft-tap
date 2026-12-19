# TFT Tap

[Official website](https://kimukenyuu.github.io/tft-tap/)

[![Download for macOS (Apple silicon)](https://img.shields.io/badge/Download_for_macOS-v1.0.0-1463D6?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/kimukenyuu/tft-tap/releases/download/v1.0.0/TFT-Tap.zip)

**Apple silicon · macOS 13.3 or later** · [Release notes](https://github.com/kimukenyuu/tft-tap/releases/tag/v1.0.0)

Use a light two-finger tap to right-click in the standalone **Teamfight Tactics** client on macOS.

If a physical trackpad click works in TFT but a tap often does nothing, try TFT Tap. It runs in the menu bar and gives the game more time to register very short right-clicks.

## Install

1. Download **TFT-Tap.zip** above, unzip it, and move **TFT Tap.app** to Applications.
2. Open TFT Tap and grant access in **System Settings → Privacy & Security → Accessibility**.
3. Enable **Tap to click** and two-finger **Secondary click** under **Trackpad → Point & Click**. Try a two-finger tap in TFT.

### If macOS blocks the first launch

TFT Tap is ad hoc signed and has not been notarized by Apple. If macOS says Apple cannot verify that the app is free of malware, continue only if you trust the source and have verified your download against the [release checksum](https://github.com/kimukenyuu/tft-tap/releases/tag/v1.0.0).

1. Try opening **TFT Tap** from Applications, then dismiss the warning.
2. Go to **System Settings → Privacy & Security**. Scroll down to **Security** and click **Open Anyway** next to TFT Tap.
3. Authenticate if prompted, then click **Open** or **Open Anyway** to confirm. Continue with the Accessibility step above.

**Stop if macOS reports malware or says the app is damaged.** Do not override those warnings. [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445)

## Build from source

You need a Mac with Xcode or the Xcode Command Line Tools. The app uses Objective-C and macOS frameworks only. The original build was tested in-game on Apple silicon.

1. In **System Settings → Trackpad → Point & Click**, enable **Tap to click** and set **Secondary click** to two fingers. Check that a two-finger tap opens a context menu in Finder.
2. Download and extract the source, then open Terminal in the folder containing this README. Run the following commands.

   ```sh
   bash build.sh
   open "build/TFT Tap.app"
   ```

3. Allow **TFT Tap** in **System Settings → Privacy & Security → Accessibility**. If you move or rebuild the app, macOS may ask again.
4. Bring the standalone TFT client to the front. Try a light two-finger tap where you normally right-click, then check **Clicks adjusted** in the menu.

The build script runs the click policy tests, compiles for your Mac, and signs the app locally with an ad hoc signature. If macOS reports an invalid developer path and Xcode is installed in Applications, run `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer bash build.sh`.

## Menu bar

TFT Tap runs without a window. Click the hand icon in the menu bar to see the status and adjusted click count. If the icon is hidden, open TFT Tap again in Finder to show the same menu at the pointer. Choose **Quit TFT Tap** to stop the app.

| Status | Meaning |
| --- | --- |
| Active in TFT | The standalone TFT client is in front. |
| Waiting for TFT | Other apps receive their usual clicks. |
| Accessibility permission required | Allow TFT Tap in Accessibility settings. |
| Connection failed | Quit and reopen TFT Tap after granting permission. |

The counter shows how many releases TFT Tap delayed this session. It cannot tell whether the game accepted them. If it stays at zero, verify that the menu shows **Active in TFT** in the game and that two-finger taps work in Finder. Run only one copy of TFT Tap at a time.

## How it works

A Core Graphics event tap observes right-button presses, drags, and releases across the session. The original press passes through immediately. TFT Tap delays the release by **60 ms** when all three conditions hold.

- The same standalone TFT process (`com.riotgames.league.teamfighttactics`) is frontmost at press and release.
- The press lasts **less than 12 ms**.
- No right-button drag occurred.

A new right-click ends a pending click early. If you switch apps during the delay, the release goes back to the original game process.

The timing rule applies to any pointing device. It cannot recover a tap that macOS never sends or distinguish an unusually short mouse click from a trackpad tap. Left clicks and keyboard input are outside the event filter.

## Privacy and removal

Accessibility permission lets TFT Tap delay mouse events. The app keeps its counter in memory, writes no input logs, makes no network requests, and leaves game files untouched.

To stop it, choose **Quit TFT Tap** in the menu bar. To uninstall, delete the app and remove its entry from Accessibility settings.

## Credits and license

[League of Trackpad](https://github.com/and-riu/lot_macOS) inspired this project through its measurements of short taps in League of Legends. TFT Tap uses an independent implementation for the standalone TFT client.

TFT Tap is an unofficial community project. It is not affiliated with or endorsed by Riot Games.

[MIT License](LICENSE)
