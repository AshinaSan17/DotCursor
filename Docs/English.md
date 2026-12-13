# DotCursor

A little animated white cloud floats beside your Mac pointer. Choose from 24 designs and up to 12 cursor types. The app interface is in Simplified Chinese.

**[Download the DMG](https://github.com/AshinaSan17/DotCursor/releases/latest/download/DotCursor-macOS-arm64.dmg)** · [Release notes and checksum](https://github.com/AshinaSan17/DotCursor/releases/latest) · [简体中文](../README.md)

Requires Apple silicon and macOS 27.0 or later. Tested on macOS 27.2.1.

![Four seasonal designs and four expressions](seasons.gif)

## Install

1. Open the DMG, drag DotCursor to Applications and eject the disk image.
2. Open DotCursor from Applications. Choose a cloud and select **原尺寸** to preview its size.
3. Pick **仅箭头** for the arrow alone, **常用** for five common pointers, or **全套** for all 12. Press **应用指针** to apply. Use **关闭动画** for still cursors.

You can quit the app. Reapply after restarting or logging back in.

> [!IMPORTANT]
> This build is ad hoc signed. It has no Developer ID signature or Apple notarization. macOS may block the first launch. Check the source and file integrity and review [Apple’s guidance on opening apps safely](https://support.apple.com/en-us/102445). Stop if macOS reports damage or malware.

To verify the file, download the DMG and SHA256SUMS from the same release. In their directory run `shasum -a 256 -c SHA256SUMS`.

## Restore

In DotCursor, press **⌘R** or click **恢复系统指针**. Restore before moving the app to the Trash. If the app is gone, save your work, log out and log back in. Keep the original cursor backup in `~/Library/Application Support/DotCursor/Before.plist` until restoration is complete.

DotCursor uses private macOS cursor APIs that may change with OS updates. Some applications display their own cursors.

## Build

Use Xcode with the macOS 27 SDK on Apple silicon. From the repository root run `./Scripts/build.sh`, then `./Scripts/test.sh`. The build generates the artwork locally. Open `.build/DotCursor.app` or run `./Scripts/package.sh` to create a DMG and its checksum in `.build/`.

See the [project notes and references](../README.md#设计与参考).
