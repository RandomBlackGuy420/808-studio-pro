# 808 Studio Pro

All-Genre Bassline Workstation - Custom VSTi Engine with Native Piano Roll Sync

## Quick Start

1. **Install ReaImGui** (see INSTALLATION.md)
2. **Copy script** to REAPER Scripts folder
3. **Run from REAPER** → Tools → Scripts → 808 Studio Pro

## Main Features

### 🎹 Native Piano Roll Sync
- Automatically syncs to your REAPER piano roll
- No manual note placement required
- Real-time sync with project tempo

### 🔊 808 Pattern Generator
- Auto-detect kick sidechain from your kick samples
- Generate kick, snare, and hi-hat patterns
- Custom step patterns with Euclidean distribution

### 🎼 Custom VSTi Engine
- Built-in synthesizer with multiple oscillator types
- Custom waveforms and modulation
- Real-time parameter control

### 🎤 Auto-Tuner (RS5K)
- Pitch correction with pitch bend support
- Automatic fundamental frequency detection
- Voice selection for multi-voice instruments

### 🎚️ Auto-Fx Chains
- **Insert Chain**: De-essing, saturation, EQ, compression
- **Bass Clean Chain**: Low-pass, saturation, EQ, compression
- **Mix-Ready Chain**: Saturation, ReaEQ, Mono

### 🎙️ Auto-Printer
- Freeze tracks to audio stems
- Print 808 tracks to isolated audio files

### 📁 Media Browser
- Navigate folders and drives
- Preview audio files
- Support for various formats

## Script Structure

```
808_Studio_pro.lua
├── normalize_path()           # Path normalization
├── parent_dir()               # Get parent directory
├── is_audio_file()            # Check file type
├── note_name_to_idx()         # Convert note names to MIDI
├── find_fx_by_substring()     # Find REAPER FX
├── setup_native_sub_synth()   # Initialize native synth
├── update_native_synth_macros() # Update synth macros
├── load_custom_vsti_safely()  # Safe VSTi loading
├── open_and_sync_piano_roll() # Piano roll sync
├── sync_notes_from_piano_roll() # Sync notes
├── parse_shortcuts_from_ini() # Keyboard shortcuts
├── load_reaper_favorites()    # Load FX favorites
├── scan_directory()           # Scan folder contents
├── scan_windows_drives()      # Scan Windows drives
├── scan_linux_paths()         # Scan Linux paths
├── switch_drive()             # Switch drives
├── browse_to_folder()         # Navigate folders
├── save_load_browser_state()  # Save/restore state
├── restore_browser_state()     # Restore previous state
├── stop_audio_preview()       # Stop audio preview
├── preview_audio_file()       # Preview audio
├── detect_fundamental_hz()    # Detect pitch frequency
├── auto_tune_rs5k()           # RS5K auto-tune
├── auto_detect_loop_key()      # Detect key from loop
├── extract_bass_audio_to_midi() # MIDI extraction
├── setup_kick_sidechain()     # Setup sidechain
├── load_mix_ready_fx_chain()  # Load FX chain
├── freeze_808_to_stem()       # Freeze to audio
├── get_kick_positions()       # Get kick positions
├── build_euclidean_steps()    # Euclidean patterns
├── generate_808_pattern()     # Generate 808 pattern
├── get_scale_pitch()          # Get scale pitch
├── draw_piano_roll_preview()  # Draw piano roll preview
└── loop()                     # Main loop
```

## Keyboard Shortcuts

Configure via script preferences or set manually:
- **Generate Pattern**: Default keyboard shortcut
- **Open Piano Roll**: Opens piano roll editor
- **Preview Audio**: Preview selected audio file
- **Auto-Tune**: Activate pitch correction
- **Freeze Track**: Print to audio stem

## Supported Audio Formats

The script supports REAPER's standard audio format detection:
- WAV, AIFF, MP3, OGG, FLAC, AAC, M4A, and more

## VSTi Requirements

For the custom VSTi engine:
- REAPER 6.0 or higher
- Native REAPER instruments (included)
- Optional: Additional VSTi plugins for expanded sound library

## Compatibility

- **REAPER Version**: 6.0+ (tested on 6.35+)
- **Operating Systems**: Windows, Linux, macOS
- **ReaScript**: Lua 5.1+
- **ReaImGui**: Required (latest version)

## Performance Notes

- The script runs efficiently even with large projects
- Audio preview uses REAPER's native preview engine
- Piano roll sync is optimized for real-time operation
- VSTi engine includes optimization for low-latency operation

## Credits

- **Author**: Custom REAPER Workstation
- **Version**: 2.5
- **License**: Free to use and modify

## Changelog

### Version 2.5 (Current)
- Enhanced VSTi engine with multiple oscillator types
- Improved auto-tune with pitch bend support
- Added auto-detect loop key functionality
- Enhanced media browser with drive switching
- Optimized piano roll sync performance

### Version 2.0
- Initial release with core 808 generation
- Basic VSTi support
- Simple fx chains

---

**Note**: This script is designed for professional music production. Always backup your projects before using automation features.
