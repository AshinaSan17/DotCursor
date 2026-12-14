# DotCursor

A little animated white cloud floats beside your pointer. Choose from 24 designs and up to 12 cursor types. Both apps support English and Simplified Chinese.

**[Mac DMG](https://github.com/AshinaSan17/DotCursor/releases/latest/download/DotCursor-macOS-arm64.dmg)** · **[Windows 11 preview](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11.zip)** · [Mac release notes and checksum](https://github.com/AshinaSan17/DotCursor/releases/latest) · [简体中文](../README.md)

The Mac app requires Apple silicon and macOS 27.0 or later. Tested on macOS 27.2.1.

![Four seasonal designs and four expressions](seasons.gif)

## Switching pointers

Choose **Full set** and apply the pointers to keep Dot the same size as you move from an arrow into a text field. Dot looks across an imaginary line of text and blinks on the return. At a window edge, Dot follows the resize direction. Each role has its own preview and description. The animations loop independently of keystrokes and screen content.

After upgrading, click **Apply pointers** again to load the new images. Apps that draw their own cursors may look different. In the standalone Windows pack, `Gentle` replaces `Small` and uses the same scale as `Roles` with softer, slower motion.

## Change the language

Open the language menu in the top right, next to Help. On a Chinese interface, look for **简体中文**. Select **English**, **简体中文** or **System default**. Your choice takes effect immediately and is saved on this device. System default uses Simplified Chinese for Chinese system languages and English for other languages.

The interface language is independent of your cursor settings. Switching it leaves the current selection and restore data intact.

## Windows 11 preview

![DotCursor for Windows with the Breeze collection in English](windows-en.png)

Extract the entire [app ZIP](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11.zip) and open `DotCursor.exe`. Try **Breeze** and **Arrow only** first. Click **Apply pointers** to apply. The app can close after applying. Press **Ctrl+R** in DotCursor to restore the previous cursors before deleting the app and `%LOCALAPPDATA%\DotCursor`. Keep this folder while the cursors are active.

The app is unsigned. To use the [standalone cursors](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11-Cursors.zip) without running an executable, extract to a permanent directory. Press **Win+R** and enter `main.cpl`. In **Pointers**, save your current scheme, then choose **Normal Select → Browse → Arrows\breeze.ani → Apply**. Select your previous scheme to undo.

Loading, applying and restoring were tested on a Windows Server 2025 VM. Visual behavior on physical Windows 11 displays is unverified. See [release notes and checksums](https://github.com/AshinaSan17/DotCursor/releases/tag/v2.2.0-win.1). To build, run `dotnet build Windows/DotCursor.csproj -c Release` with the .NET SDK. The app targets .NET Framework 4.8.

## Install on macOS

1. Open the DMG, drag DotCursor to Applications and eject the disk image.
2. Open DotCursor from Applications. Choose a cloud and select **Actual size** to preview its size.
3. Pick **Arrow only** for the arrow alone, **Essentials** for five common pointers, or **Full set** for all 12. Press **Apply pointers** to apply. Use **No animation** for still cursors.

You can quit the app. Reapply after restarting or logging back in.

> [!IMPORTANT]
> This build is ad hoc signed. It has no Developer ID signature or Apple notarization. macOS may block the first launch. Check the source and file integrity and review [Apple’s guidance on opening apps safely](https://support.apple.com/en-us/102445). Stop if macOS reports damage or malware.

To verify the file, download the DMG and SHA256SUMS from the same release. In their directory run `shasum -a 256 -c SHA256SUMS`.

## Restore on macOS

In DotCursor, press **⌘R** or click **Restore pointers**. Restore before moving the app to the Trash. If the app is gone, save your work, log out and log back in. Keep the original cursor backup in `~/Library/Application Support/DotCursor/Before.plist` until restoration is complete.

DotCursor uses private macOS cursor APIs that may change with OS updates. Some applications display their own cursors.

## Build on macOS

Use Xcode with the macOS 27 SDK on Apple silicon. From the repository root run `./Scripts/build.sh`, then `./Scripts/test.sh`. The build generates the artwork locally. Open `.build/DotCursor.app` or run `./Scripts/package.sh` to create a DMG and its checksum in `.build/`.

## Translations

The apps share [one English translation file](../Localization/en.json). After adding or editing a translation, run `python3 Tests/check_translations.py` from the repository root to check coverage and placeholders.

See the [project notes and references](../README.md#设计与参考).
