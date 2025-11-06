# TodoApp - Voice-Powered Task Manager for macOS

A simple, native macOS app for managing tasks using voice input. Features local speech-to-text processing with Whisper and AI-powered task parsing with GPT-5 Nano.

## Features

- 🎤 **Voice Recording** - Record tasks using your voice
- 🧠 **Local Speech-to-Text** - Uses Whisper.cpp for fast, offline transcription
- 🤖 **AI Task Parsing** - GPT-5 Nano converts speech to clean task titles
- 💾 **Local Storage** - All tasks stored locally in SQLite
- ⌨️ **Global Shortcut** - Press `Cmd+Shift+T` to record a task
- 🪟 **Desktop Widget** - Small, floating window always accessible

## Setup Instructions

### 1. Open in Xcode

1. Open Terminal and navigate to the project directory:
   ```bash
   cd /Users/prashantmahajan/dev/todo
   ```

2. Create an Xcode project:
   ```bash
   # You'll need to create an Xcode project manually or use:
   open -a Xcode .
   ```

3. Create a new **macOS App** project in Xcode with:
   - Name: `TodoApp`
   - Interface: SwiftUI
   - Language: Swift
   - Bundle Identifier: `com.yourname.TodoApp`

4. Replace the default files with the files in this directory

### 2. Add Dependencies

#### GRDB.swift (SQLite)

1. In Xcode, go to **File > Add Package Dependencies**
2. Enter: `https://github.com/groue/GRDB.swift.git`
3. Version: 6.24.0 or later
4. Click **Add Package**

#### Whisper.cpp Integration

1. Clone whisper.cpp:
   ```bash
   cd ~/Downloads
   git clone https://github.com/ggerganov/whisper.cpp.git
   cd whisper.cpp
   ```

2. Build whisper.cpp:
   ```bash
   make
   ```

3. Download the Whisper small.en model:
   ```bash
   bash ./models/download-ggml-model.sh small.en
   ```

4. Copy the model to the app's directory:
   ```bash
   mkdir -p ~/Library/Application\ Support/TodoApp/models/
   cp models/ggml-small.en.bin ~/Library/Application\ Support/TodoApp/models/
   ```

5. Add whisper.cpp to your Xcode project:
   - Drag `whisper.h` and `whisper.cpp` into your Xcode project
   - Create a **Bridging Header** to expose C++ to Swift
   - Link the necessary frameworks (Accelerate, CoreML)

### 3. Configure Entitlements

1. In Xcode, select your target
2. Go to **Signing & Capabilities**
3. Enable **App Sandbox**
4. Check these permissions:
   - ✅ Incoming Connections (Server)
   - ✅ Outgoing Connections (Client)
   - ✅ Audio Input
   - ✅ User Selected File (Read/Write)

### 4. Add OpenAI API Key

1. Run the app
2. Click the gear icon (⚙️) to open Settings
3. Enter your OpenAI API key
4. The key will be stored securely in macOS Keychain

Get your API key from: https://platform.openai.com/api-keys

### 5. Enable Accessibility (for Global Shortcuts)

1. Run the app
2. When prompted, go to **System Settings > Privacy & Security > Accessibility**
3. Enable TodoApp to allow global keyboard shortcuts

## Usage

### Recording a Task

**Option 1: Using the App**
1. Click the "Record Task" button
2. Speak your task (e.g., "Buy groceries tomorrow")
3. Click "Stop"
4. The app will transcribe and create the task automatically

**Option 2: Using Global Shortcut**
1. Press `Cmd+Shift+T` from anywhere on your Mac
2. Speak your task
3. Click "Stop"

### Managing Tasks

- ✓ **Mark Complete**: Click the circle next to a task
- 🗑️ **Delete**: Hover over a task and click the trash icon
- 👁️ **View Completed**: Completed tasks appear with strikethrough

## Architecture

```
TodoApp/
├── TodoApp.swift                  # App entry point
├── Models/
│   └── Task.swift                 # Task data model
├── Services/
│   ├── DatabaseManager.swift      # SQLite operations
│   ├── WhisperService.swift       # Local speech-to-text
│   ├── OpenAIService.swift        # GPT-5 Nano integration
│   ├── KeyboardShortcutManager.swift  # Global shortcuts
│   ├── Logger.swift               # Centralized logging
│   └── AppConstants.swift         # Application constants
└── Views/
    ├── TodoListView.swift         # Main task list
    ├── VoiceRecorderView.swift    # Recording interface
    └── SettingsView.swift         # Settings & API key
```

## Technologies

- **SwiftUI** - Native macOS UI
- **GRDB.swift** - SQLite database wrapper
- **Whisper.cpp** - Local speech recognition (244M params, ~500MB)
- **OpenAI GPT-5 Nano** - Task parsing and formatting
- **AVFoundation** - Audio recording
- **Keychain** - Secure API key storage

## Code Quality & Improvements

All planned improvements have been implemented:

- ✅ **Centralized Logging** - File-based logging with rotation
- ✅ **Error Handling** - Comprehensive error handling throughout
- ✅ **Constants Management** - All magic numbers extracted to `AppConstants`
- ✅ **Network Error Detection** - Offline, timeout, and rate limit handling
- ✅ **Model Validation** - Whisper model corruption detection
- ✅ **API Key Validation** - Validates on app launch
- ✅ **Shortcut Conflict Detection** - Shows status in Settings
- ✅ **Long Audio Handling** - Warns about optimal recording length
- ✅ **App Termination Cleanup** - Removes temp files on quit
- ✅ **Database Migrations** - Proper versioning support
- ✅ **Actionable Error Messages** - User-friendly error recovery

See `FINAL_VERIFICATION.md` and `ALL_IMPROVEMENTS_COMPLETE.md` for complete details.

## Privacy

- ✅ All speech-to-text processing happens **locally** on your Mac
- ✅ Tasks are stored **locally** in SQLite (no cloud sync)
- ⚠️ Only the transcribed text is sent to OpenAI for task parsing
- ⚠️ OpenAI API key is stored securely in macOS Keychain

## Troubleshooting

### "Whisper model not found"
- Make sure you downloaded `ggml-small.en.bin`
- Check it's in: `~/Library/Application Support/TodoApp/models/ggml-small.en.bin`

### "Microphone permission denied"
- Go to **System Settings > Privacy & Security > Microphone**
- Enable TodoApp

### "Global shortcut not working"
- Go to **System Settings > Privacy & Security > Accessibility**
- Enable TodoApp

### "Invalid API key"
- Verify your OpenAI API key is correct in Settings
- Make sure you have credits in your OpenAI account

## Requirements

- macOS 13.0 or later
- Xcode 15.0 or later
- OpenAI API key
- ~1GB free disk space (for Whisper model)

## License

MIT License - feel free to modify and use for personal projects.

## Credits

- [Whisper](https://github.com/openai/whisper) by OpenAI
- [whisper.cpp](https://github.com/ggerganov/whisper.cpp) by Georgi Gerganov
- [GRDB.swift](https://github.com/groue/GRDB.swift) by Gwendal Roué

