# TISSelectInputSourceDemo

macOS SwiftUI demo app for assigning custom global shortcuts to keyboard input sources and switching them with `TISSelectInputSource`.

## Demo

<video src="https://github.com/user-attachments/assets/c8f87985-a0b6-47db-883f-a5a70c732541" controls></video>

## Problem Being Reproduced

This project is used to reproduce an input-source switching issue on macOS:

- A custom shortcut is assigned to an input source in this app.
- The custom shortcut is pressed while another app is active.
- The input source icon in the menu bar changes.
- But when the user starts typing, the actual active input source is still the previous one.

In other words, the menu bar state updates, but text input behavior does not fully switch to the newly selected input source.

## Expected Result

After pressing the assigned custom shortcut, both of these should switch together:

- the input source icon shown in the menu bar
- the actual input source used for typing

## Actual Result

After pressing the assigned custom shortcut:

- the menu bar icon changes
- typing may still use the previous input source

## Reproduction Steps

1. Build and run the app.
2. Assign a custom shortcut to a different enabled input source.
3. Keep the app running.
4. Move to another app with a text field.
5. Press the assigned shortcut.
6. Observe that the menu bar icon changes.
7. Start typing and confirm that the previous input source may still be used.

## Implementation Notes

- Global shortcuts are managed with [`KeyboardShortcuts`](https://github.com/sindresorhus/KeyboardShortcuts).
- Input source enumeration and switching use the macOS Text Input Source APIs from Carbon, including `TISCreateInputSourceList` and `TISSelectInputSource`.
