# 808 Studio Pro - Installation Guide

## Prerequisites

### 1. Install ReaImGui (Required Dependency)

ReaImGui is the REAPER ImGui binding that enables the graphical interface.

**Option A: Via ReaPack (Recommended)**
1. Open REAPER
2. Go to `Options > Show REAPER resource path in explorer/finder`
3. Find and open the `UserPlugins` folder
4. Download ReaImGui: https://www.reallinks.net/links/reaimgui/
5. Extract contents into `UserPlugins` folder
6. Restart REAPER

**Option B: Via ReaPack Extension**
1. Open REAPER
2. Go to `Extensions > ReaPack > Import Repositories`
3. Paste: https://github.com/cfillion/reaimgui
4. Go to `Extensions > ReaPack > Install Package`
5. Search for "ReaImGui" and install

### 2. Copy the Script

**Windows:**
```
%APPDATA%\Reaper\Scripts\
```

**Linux:**
```
~/.config/reaper/Scripts/
```

**macOS:**
```
~/Library/Application Support/REAPER/Scripts/
```

Copy `808_Studio_pro.lua` to your REAPER Scripts folder.

### 3. Verify Installation

1. Open REAPER
2. Go to `Tools > Scripts`
3. You should see "808 Studio Pro" in the list
4. Click to run it

## Script Features

- **Native Piano Roll Sync**: Automatically syncs to your REAPER piano roll
- **808 Pattern Generator**: Create basslines with auto-detect kick sidechain
- **Custom VSTi Engine**: Built-in synthesizer with multiple oscillator types
- **Auto-Tuner**: RS5K pitch correction with pitch bend support
- **Auto-Fx Chains**: One-click insert for bass cleanup and mix-ready processing
- **Auto-Printer**: Freeze tracks to audio stems
- **Media Browser**: Navigate folders and drives, preview audio files

## Usage

1. **Open the script** from REAPER's Scripts menu
2. **Create a new track** in REAPER
3. **Click "Generate 808 Pattern"** to create kick/snare/hihat pattern
4. **Use the tabs** to access different functions:
   - *Synthesizer*: Create 808 sounds with custom VSTi
   - *Auto-Tuner*: Pitch correction with pitch bend
   - *Fx Chain*: Insert effects automatically
   - *Auto-Printer*: Freeze track to audio
5. **Media Browser**: Preview audio files and switch drives/folders

## Troubleshooting

### Script doesn't appear in Scripts menu
- Verify script is in correct Scripts folder
- Restart REAPER
- Check `Tools > Script Preferences`

### No graphical interface
- Ensure ReaImGui is installed
- Check REAPER logs for ImGui errors

### Piano roll not syncing
- Ensure script has read permissions for your project file
- Check that a piano roll is visible in the track

## Files

- `808_Studio_pro.lua` - Main script
- `INSTALLATION.md` - This guide
- `README.md` - Quick reference

## Support

For issues or feature requests, contact the script author.

---

*Version 2.5 - All-Genre Bassline Workstation*
