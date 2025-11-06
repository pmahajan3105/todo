#!/bin/bash

# TodoApp Setup Script
# This script helps set up the whisper.cpp integration

set -e

echo "🚀 TodoApp Setup Script"
echo "======================="
echo ""

# Check if we're on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ This script is for macOS only"
    exit 1
fi

# 1. Check for Xcode
echo "📱 Checking for Xcode..."
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Xcode is not installed. Please install Xcode from the App Store."
    exit 1
fi
echo "✅ Xcode found"

# 2. Create app support directory
echo ""
echo "📁 Creating app support directory..."
APP_SUPPORT_DIR="$HOME/Library/Application Support/TodoApp"
MODELS_DIR="$APP_SUPPORT_DIR/models"
mkdir -p "$MODELS_DIR"
echo "✅ Created: $MODELS_DIR"

# 3. Clone whisper.cpp if not exists
echo ""
echo "📦 Setting up whisper.cpp..."
WHISPER_DIR="$HOME/Downloads/whisper.cpp"

if [ ! -d "$WHISPER_DIR" ]; then
    echo "Cloning whisper.cpp..."
    cd "$HOME/Downloads"
    git clone https://github.com/ggerganov/whisper.cpp.git
    echo "✅ Cloned whisper.cpp"
else
    echo "✅ whisper.cpp already exists"
fi

# 4. Build whisper.cpp
echo ""
echo "🔨 Building whisper.cpp..."
cd "$WHISPER_DIR"
make clean
make
echo "✅ Built whisper.cpp"

# 5. Download model if not exists
echo ""
echo "📥 Checking for Whisper model..."
MODEL_FILE="$MODELS_DIR/ggml-small.en.bin"

if [ ! -f "$MODEL_FILE" ]; then
    echo "Downloading whisper-small.en model (~500MB)..."
    cd "$WHISPER_DIR"
    bash ./models/download-ggml-model.sh small.en
    
    echo "Copying model to app directory..."
    cp "models/ggml-small.en.bin" "$MODEL_FILE"
    echo "✅ Model downloaded and installed"
else
    echo "✅ Model already exists"
fi

# 6. Summary
echo ""
echo "✅ Setup Complete!"
echo ""
echo "📍 Model location: $MODEL_FILE"
echo "📍 Model size: $(du -h "$MODEL_FILE" | cut -f1)"
echo ""
echo "Next steps:"
echo "1. Open the project in Xcode"
echo "2. Add GRDB.swift package dependency"
echo "3. Add whisper.cpp files to your Xcode project:"
echo "   - $WHISPER_DIR/whisper.h"
echo "   - $WHISPER_DIR/whisper.cpp"
echo "4. Create a bridging header"
echo "5. Get your OpenAI API key from: https://platform.openai.com/api-keys"
echo "6. Build and run!"
echo ""

