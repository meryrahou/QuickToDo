# QuickToDo

A minimal to-do list that lives in the macOS menu bar.

## Overview

QuickToDo started from the need for a simple to-do list with nothing extra: an icon in the Mac top bar that opens a small popup with your tasks. The first version was built in about an hour and then refined.

## Features

- **Menu bar app**: a checklist icon in the menu bar opens a 400×600 popup window (SwiftUI `MenuBarExtra`).
- **Add tasks** from a text field (press Return or click the add button).
- **Active / Completed sections**: click the circle next to a task to mark it done or move it back.
- **Delete tasks** from either section (swipe left on a task).
- **Creation date** shown under each task (completed tasks show it as "Completed on").
- **Saved automatically** between launches (tasks are stored as JSON in `UserDefaults`).
- Translucent popup background (`NSVisualEffectView`).

## Tech stack

- Swift 5, SwiftUI, AppKit (`NSViewRepresentable`)
- `ObservableObject` view model (`TaskViewModel`) with `Codable` tasks
- Xcode project, macOS 15.1+ deployment target, App Sandbox enabled

## Project structure

```
QuickToDo/
  QuickToDoApp.swift     app entry point: MenuBarExtra scene
  ContentView.swift      Task model, TaskViewModel (UserDefaults persistence), the popup UI
  Assets.xcassets        app icon and accent color
  QuickToDo.entitlements sandbox entitlements
QuickToDo.xcodeproj
```

## Run it locally

Requires a Mac with macOS 15.1 or later and Xcode (16 or later for the macOS 15 SDK).

1. Clone the repo and open `QuickToDo.xcodeproj` in Xcode.
2. Select the **QuickToDo** scheme and **My Mac** as the destination.
3. Press **⌘R**, then click the checklist icon in the menu bar.

Or build from the command line (unsigned Debug build):

```bash
xcodebuild -scheme QuickToDo -configuration Debug build CODE_SIGNING_ALLOWED=NO
```

To keep a copy outside Xcode: **Product → Archive**, then export the app and move it to `/Applications`.

## Status

Personal project, started April 2025. Small and usable; suggestions are welcome.
