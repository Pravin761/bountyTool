#!/bin/bash

echo "🚀 Bug Bounty Recon - Web GUI Launcher"
echo "========================================"
echo ""

# Check Python
if ! command -v python3 &> /dev/null; then
    echo "❌ Python3 not found! Please install Python 3.8+"
    exit 1
fi

echo "✓ Python3 found"

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "📦 Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate 2>/dev/null || source venv/Scripts/activate 2>/dev/null

# Install requirements
echo "📥 Installing dependencies..."
pip install -q -r requirements.txt

# Make scripts executable
chmod +x bug-bounty-recon.sh
chmod +x web-gui.py

echo ""
echo "✅ Setup complete!"
echo ""
echo "🌐 Starting Web GUI..."
echo "📡 Open your browser: http://localhost:5000"
echo ""
echo "Press Ctrl+C to stop the server"
echo ""

# Start the GUI
python3 web-gui.py
