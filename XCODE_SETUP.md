# Xcode Project Setup Guide

Follow these steps to set up the TodoApp project in Xcode.

## Step 1: Create New Xcode Project

1. Open Xcode
2. Select **File > New > Project**
3. Choose **macOS > App**
4. Configure:
   - **Product Name**: TodoApp
   - **Team**: Your development team
   - **Organization Identifier**: com.yourname (or your preferred identifier)
   - **Bundle Identifier**: com.yourname.TodoApp
   - **Interface**: SwiftUI
   - **Language**: Swift
   - **Storage**: None (we're using GRDB)
5. Save to: `/Users/prashantmahajan/dev/todo/`

## Step 2: Replace Files

1. Delete the default `ContentView.swift` that Xcode created
2. The project structure should now match:

```
TodoApp/
├── TodoApp.swift (already present)
├── Models/
│   └── Task.swift
├── Services/
│   ├── DatabaseManager.swift
│   ├── WhisperService.swift
│   ├── OpenAIService.swift
│   └── KeyboardShortcutManager.swift
├── Views/
│   ├── TodoListView.swift
│   ├── VoiceRecorderView.swift
│   └── SettingsView.swift
├── TodoApp-Bridging-Header.h
├── Info.plist
└── TodoApp.entitlements
```

## Step 3: Add Swift Package Dependencies

### Add GRDB.swift

1. In Xcode, select your project in the navigator
2. Select the TodoApp target
3. Go to **General** tab
4. Scroll down to **Frameworks, Libraries, and Embedded Content**
5. Click the **+** button
6. Click **Add Package Dependency**
7. Enter URL: `https://github.com/groue/GRDB.swift.git`
8. Version: Select "Up to Next Major Version" with 6.24.0
9. Click **Add Package**
10. Select **GRDB** library and click **Add Package**

## Step 4: Integrate whisper.cpp

### 4.1 Run Setup Script

First, run the setup script to download and build whisper.cpp:

```bash
cd /Users/prashantmahajan/dev/todo
./setup.sh
```

This will:
- Clone whisper.cpp to ~/Downloads/whisper.cpp
- Build it
- Download the whisper-small.en model
- Copy the model to the correct location

### 4.2 Add whisper.cpp to Xcode

1. In Finder, navigate to `~/Downloads/whisper.cpp/`
2. Drag these files into your Xcode project (under TodoApp group):
   - `whisper.h`
   - `whisper.cpp`
   - `ggml.h`
   - `ggml.c`
   - `ggml-alloc.h`
   - `ggml-alloc.c`
   - `ggml-backend.h`
   - `ggml-backend.c`
3. When prompted:
   - ✅ Check "Copy items if needed"
   - ✅ Check "Create groups"
   - ✅ Select TodoApp target

### 4.3 Configure Bridging Header

1. Select your project in the navigator
2. Select the TodoApp target
3. Go to **Build Settings**
4. Search for "bridging"
5. Set **Objective-C Bridging Header** to:
   ```
   TodoApp/TodoApp-Bridging-Header.h
   ```

### 4.4 Configure Header Search Paths

1. Still in **Build Settings**
2. Search for "header search paths"
3. Add the following to **Header Search Paths**:
   ```
   $(PROJECT_DIR)/TodoApp
   ```

### 4.5 Add Required Frameworks

1. Select your project in the navigator
2. Select the TodoApp target
3. Go to **General** tab
4. Scroll to **Frameworks, Libraries, and Embedded Content**
5. Click **+** and add:
   - `Accelerate.framework`
   - `Metal.framework`
   - `MetalKit.framework`
   - `CoreML.framework`

## Step 5: Configure Entitlements

1. Select your project in the navigator
2. Select the TodoApp target
3. Go to **Signing & Capabilities** tab
4. Click **+ Capability**
5. Add **App Sandbox**
6. Enable these entitlements:
   - ✅ **Outgoing Connections (Client)**
   - ✅ **Audio Input**
   - ✅ **User Selected File** (Read/Write)

7. Verify the entitlements file matches TodoApp.entitlements

## Step 6: Configure Info.plist

The Info.plist should already have these keys:

- `NSMicrophoneUsageDescription`: "TodoApp needs microphone access to record voice tasks."
- `NSAppleEventsUsageDescription`: "TodoApp needs accessibility permissions to register global keyboard shortcuts."

## Step 7: Build Settings

Make sure these are set correctly:

1. **Deployment Target**: macOS 13.0 or later
2. **Swift Language Version**: Swift 5
3. **Build Configuration**: Debug (for development)

## Step 8: Build and Run

1. Select your Mac as the run destination
2. Press **⌘R** or click the Play button
3. The app should build successfully

### First Run Checklist

When you first run the app, you'll need to:

1. **Grant Microphone Permission**
   - Click "OK" when prompted
   - Or go to System Settings > Privacy & Security > Microphone

2. **Grant Accessibility Permission** (for global shortcuts)
   - Go to System Settings > Privacy & Security > Accessibility
   - Enable TodoApp

3. **Add OpenAI API Key**
   - Click the gear icon (⚙️) in the app
   - Enter your API key from https://platform.openai.com/api-keys
   - Click Save

4. **Verify Whisper Model**
   - Check Settings to confirm model is installed
   - If not, run `./setup.sh` again

## Troubleshooting

### Build Errors

**"Cannot find 'whisper_init_from_file' in scope"**
- Solution: Make sure the bridging header path is correct
- Check that whisper.h is in your project

**"Undefined symbols for architecture arm64"**
- Solution: Make sure all whisper.cpp files are added to the target
- Check that ggml.c, ggml-alloc.c, etc. are included

**"Metal framework not found"**
- Solution: Add Metal.framework in Build Phases > Link Binary With Libraries

### Runtime Errors

**"Whisper model not found"**
- Run: `ls ~/Library/Application\ Support/TodoApp/models/`
- Should see: `ggml-small.en.bin`
- If not, run `./setup.sh` again

**"Microphone permission denied"**
- Go to System Settings > Privacy & Security > Microphone
- Enable TodoApp

## Project Structure in Xcode

After setup, your Xcode project should look like:

```
TodoApp
├── TodoApp
│   ├── TodoApp.swift
│   ├── Models
│   │   └── Task.swift
│   ├── Services
│   │   ├── DatabaseManager.swift
│   │   ├── WhisperService.swift
│   │   ├── OpenAIService.swift
│   │   └── KeyboardShortcutManager.swift
│   ├── Views
│   │   ├── TodoListView.swift
│   │   ├── VoiceRecorderView.swift
│   │   └── SettingsView.swift
│   ├── whisper.cpp files
│   │   ├── whisper.h
│   │   ├── whisper.cpp
│   │   ├── ggml.h
│   │   └── (other ggml files)
│   ├── TodoApp-Bridging-Header.h
│   ├── Info.plist
│   └── TodoApp.entitlements
└── Products
    └── TodoApp.app
```

## Next Steps

Once the app builds successfully:

1. Test the app functionality
2. Record your first task
3. Verify tasks are saved across app restarts
4. Test the global keyboard shortcut (Cmd+Shift+T)

For any issues, check the README.md or console output for debugging information.

