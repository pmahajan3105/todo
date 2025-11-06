# TodoApp - Build Instructions

## Quick Build (3 Steps)

### Step 1: Setup Dependencies (~5 min)

```bash
cd /Users/prashantmahajan/dev/todo
./setup.sh
```

This downloads:
- whisper.cpp (~20MB)
- Whisper model (~500MB)

### Step 2: Open in Xcode

**Option A: Command Line**
```bash
open -a Xcode /Users/prashantmahajan/dev/todo
```

**Option B: Manual**
1. Launch Xcode
2. File > New > Project
3. macOS > App > SwiftUI
4. Name: "TodoApp"
5. Save to: `/Users/prashantmahajan/dev/todo/`
6. Delete default ContentView.swift
7. Add all files from TodoApp/ folder

### Step 3: Add Dependencies in Xcode

#### 3.1 Add GRDB Package

1. File > Add Package Dependencies
2. URL: `https://github.com/groue/GRDB.swift.git`
3. Version: 6.24.0+
4. Add Package

#### 3.2 Add whisper.cpp Files

1. Open Finder: `~/Downloads/whisper.cpp/`
2. Drag to Xcode project:
   - `whisper.h`
   - `whisper.cpp`
   - `ggml.h`
   - `ggml.c`
   - `ggml-alloc.h`
   - `ggml-alloc.c`
   - `ggml-backend.h`
   - `ggml-backend.c`
3. ✅ Copy items if needed
4. ✅ Add to TodoApp target

#### 3.3 Configure Bridging Header

Build Settings > Search "bridging":
```
TodoApp/TodoApp-Bridging-Header.h
```

#### 3.4 Add Frameworks

General > Frameworks > +
- Accelerate.framework
- Metal.framework

#### 3.5 Enable Entitlements

Signing & Capabilities > + Capability > App Sandbox
- ✅ Outgoing Connections
- ✅ Audio Input
- ✅ User Selected File

### Step 4: Build! 🚀

Press **⌘R**

## First Run Setup

1. **Microphone**: Click "OK" when prompted
2. **Accessibility**: System Settings > Privacy > Accessibility > Enable TodoApp
3. **API Key**: Click ⚙️ > Paste OpenAI key > Save

## Verify Installation

Run these commands to verify setup:

```bash
# Check model exists
ls ~/Library/Application\ Support/TodoApp/models/ggml-small.en.bin

# Check whisper.cpp exists
ls ~/Downloads/whisper.cpp/whisper.h

# Check project structure
ls /Users/prashantmahajan/dev/todo/TodoApp/
```

Expected output:
```
✅ Model: ggml-small.en.bin (~500MB)
✅ Whisper header: whisper.h
✅ Source files: 11 .swift files
```

## Troubleshooting

### Build Fails

**Error**: "Cannot find 'whisper_init_from_file'"
```
Fix: Build Settings > Bridging Header
Set: TodoApp/TodoApp-Bridging-Header.h
```

**Error**: "Undefined symbols for arm64"
```
Fix: Add all ggml-*.c files to target
Check: Build Phases > Compile Sources
```

**Error**: "GRDB not found"
```
Fix: File > Add Package Dependencies
URL: https://github.com/groue/GRDB.swift.git
```

### Runtime Fails

**Error**: "Whisper model not found"
```bash
# Re-run setup
./setup.sh

# Or download manually
cd ~/Downloads/whisper.cpp
bash ./models/download-ggml-model.sh small.en
cp models/ggml-small.en.bin ~/Library/Application\ Support/TodoApp/models/
```

**Error**: "Microphone permission denied"
```
System Settings > Privacy & Security > Microphone > Enable TodoApp
```

**Error**: "Shortcut not working"
```
System Settings > Privacy & Security > Accessibility > Enable TodoApp
```

## Build Variants

### Debug Build (Development)
```
Product > Scheme > Edit Scheme > Run > Build Configuration: Debug
```
- Includes debug symbols
- Slower performance
- Verbose logging

### Release Build (Production)
```
Product > Scheme > Edit Scheme > Run > Build Configuration: Release
```
- Optimized performance
- Smaller binary size
- Minimal logging

## Archive for Distribution

1. Product > Archive
2. Distribute App > Copy App
3. Save to desired location
4. Share the .app bundle

**Note**: For distribution outside the App Store, users need to:
- Right-click > Open (first time)
- Or: System Settings > Privacy & Security > Allow

## Build Times

| Step | Time |
|------|------|
| setup.sh | ~5 min |
| Xcode project creation | ~2 min |
| Add dependencies | ~2 min |
| First build | ~2 min |
| Incremental builds | ~10 sec |
| **Total (first time)** | **~11 min** |

## System Requirements

### Development
- macOS 13.0+
- Xcode 15.0+
- 4GB RAM minimum
- 2GB free disk space

### Runtime
- macOS 13.0+
- 1GB free disk space (for model)
- Internet (for task parsing only)
- Microphone

## File Sizes

| Component | Size |
|-----------|------|
| Source code | ~50KB |
| Compiled app | ~50MB |
| Whisper model | ~500MB |
| Database (empty) | ~20KB |
| Database (100 tasks) | ~30KB |
| **Total** | **~550MB** |

## Performance

### Build Performance
- **Clean build**: ~2 minutes
- **Incremental**: ~10 seconds
- **Archive**: ~3 minutes

### Runtime Performance
- **App launch**: < 1 second
- **Transcription**: ~0.5 seconds
- **Task parsing**: ~0.3 seconds
- **Database ops**: < 0.01 seconds

## Next Steps

After successful build:

1. ✅ Launch app (⌘R)
2. ✅ Grant permissions
3. ✅ Add API key
4. ✅ Record first task
5. 🎉 Done!

## Getting Help

- **Build issues**: See `XCODE_SETUP.md`
- **Usage help**: See `README.md`
- **Quick start**: See `QUICKSTART.md`
- **Xcode console**: Check for ✅/❌ log messages

---

**Estimated time from zero to running app: ~15 minutes**

