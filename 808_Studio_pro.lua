-- @description 808 Studio Pro — All-Genre Bassline Workstation, Custom VSTi Engine, Native Piano Roll Sync, Media Browser & Auto-Tuner
-- @version 2.5
-- @author Custom REAPER Workstation

local r = reaper

if not r.ImGui_CreateContext then
  r.ShowMessageBox("Please install 'ReaImGui: ReaScript binding for Dear ImGui' via ReaPack first.", "Missing Dependency", 0)
  return
end

local ctx = r.ImGui_CreateContext('808 Studio Pro')

-- ============================================================================
-- CONSTANTS & MUSICAL TABLES
-- ============================================================================
local NOTE_NAMES = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}

local SCALES = {
  { name = "Natural Minor", intervals = {0, 2, 3, 5, 7, 8, 10} },
  { name = "Phrygian (Dark)", intervals = {0, 1, 3, 5, 7, 8, 10} },
  { name = "Dorian", intervals = {0, 2, 3, 5, 7, 9, 10} },
  { name = "Harmonic Minor", intervals = {0, 2, 3, 5, 7, 8, 11} },
  { name = "Major", intervals = {0, 2, 4, 5, 7, 9, 11} },
  { name = "Minor Pentatonic", intervals = {0, 3, 5, 7, 10} }
}

local MAJOR_PROFILE = {6.35, 2.23, 3.48, 2.33, 4.38, 4.09, 2.52, 5.19, 2.39, 3.66, 2.29, 2.88}
local MINOR_PROFILE = {6.33, 2.68, 3.52, 5.38, 2.60, 3.53, 2.54, 4.75, 3.98, 2.69, 3.34, 3.17}

local GENRES = {
  { name = "Trap", steps = {0, 6, 10, 14}, glide_prob = 0.25, oct_prob = 0.25, ghost_prob = 0.15, gate = 0.88, pocket_ms = 6 },
  { name = "Drill (Glides)", steps = {0, 6, 8, 11, 14}, glide_prob = 0.70, oct_prob = 0.35, ghost_prob = 0.20, gate = 0.85, pocket_ms = 4 },
  { name = "Phonk", steps = {0, 3, 6, 10, 12, 14}, glide_prob = 0.30, oct_prob = 0.40, ghost_prob = 0.25, gate = 0.75, pocket_ms = 0 },
  { name = "Boom Bap / Hip-Hop", steps = {0, 3, 7, 10, 14}, glide_prob = 0.05, oct_prob = 0.10, ghost_prob = 0.30, gate = 0.78, pocket_ms = 12 },
  { name = "Lo-Fi Hip-Hop", steps = {0, 5, 10, 14}, glide_prob = 0.10, oct_prob = 0.05, ghost_prob = 0.25, gate = 0.70, pocket_ms = 16 },
  { name = "R&B / Soul", steps = {0, 6, 8, 14}, glide_prob = 0.20, oct_prob = 0.15, ghost_prob = 0.20, gate = 0.94, pocket_ms = 10 },
  { name = "Funk", steps = {0, 2, 4, 7, 8, 10, 12, 14}, glide_prob = 0.10, oct_prob = 0.45, ghost_prob = 0.40, gate = 0.55, pocket_ms = 8 },
  { name = "Jungle / DnB", steps = {0, 6, 10, 12}, glide_prob = 0.20, oct_prob = 0.15, ghost_prob = 0.10, gate = 0.96, pocket_ms = 0 },
  { name = "Dubstep", steps = {0, 8}, glide_prob = 0.35, oct_prob = 0.20, ghost_prob = 0.05, gate = 0.98, pocket_ms = 0 },
  { name = "Hardstyle", steps = {2, 6, 10, 14}, glide_prob = 0.15, oct_prob = 0.10, ghost_prob = 0.00, gate = 0.92, pocket_ms = 0 },
  { name = "Tech House", steps = {2, 4, 6, 10, 12, 14}, glide_prob = 0.05, oct_prob = 0.20, ghost_prob = 0.20, gate = 0.65, pocket_ms = 0 },
  { name = "Deep House", steps = {0, 3, 6, 10, 12, 14}, glide_prob = 0.10, oct_prob = 0.15, ghost_prob = 0.15, gate = 0.72, pocket_ms = 4 },
  { name = "Jersey Club", steps = {0, 4, 8, 11, 14}, glide_prob = 0.15, oct_prob = 0.25, ghost_prob = 0.10, gate = 0.60, pocket_ms = 0 }
}

local DRONE_DURATIONS = {
  { label = "1 Beat (Quarter)", qn = 1.0 },
  { label = "2 Beats (Half Bar)", qn = 2.0 },
  { label = "1 Bar (4 Beats)", qn = 4.0 },
  { label = "2 Bars (8 Beats)", qn = 8.0 },
  { label = "4 Bars (16 Beats)", qn = 16.0 }
}

local VST_PRESETS = {
  { label = "Vital (Free VST3i)", fx_name = "VST3i: Vital" },
  { label = "Surge XT (Free VST3i)", fx_name = "VST3i: Surge XT" },
  { label = "SubBass Doctor 808", fx_name = "SubBass Doctor 808" },
  { label = "Custom VSTi (Type Name Below)", fx_name = "" }
}

local SEP = package.config:sub(1, 1)

local state = {
  engine_mode = 0,
  vst_preset_idx = 0,
  custom_vst_name = r.GetExtState("808StudioPro", "CustomVST") ~= "" and r.GetExtState("808StudioPro", "CustomVST") or "Vital",
  synth_release = 0.38,
  synth_drive = 0.30,
  open_vst_ui_on_load = true,

  root_idx = 0,
  scale_idx = 0,
  harmony_mode = 0,
  locked_degree = 1,
  drone_dur_idx = 2,
  allow_chord_octaves = true,

  genre_idx = 0,
  bars = 4,
  base_octave = 2,
  density = 0.75,
  gate_pct = 88,
  pocket_ms = 6,
  use_kick_sync = false,
  use_euclidean = false,
  euclid_hits = 5,
  euclid_steps = 16,
  euclid_rot = 0,
  auto_open_midi_editor = true,

  locked_beats = {},
  preview_notes = {},

  current_dir = r.GetProjectPath("") ~= "" and r.GetProjectPath("") or (os.getenv("USERPROFILE") or os.getenv("HOME") or "C:\\"),
  dir_folders = {},
  dir_files = {},
  search_query = "",
  selected_file_idx = -1,
  auto_preview = true,
  auto_tune_on_load = true,
  preview_handle = nil,
  favorites = {},

  sat_drive = 0.25,
  status_msg = "Ready. Choose a Sound Engine, detect your loop key, or generate into Piano Roll.",

  -- Multi-Drive Browser state (Tab 2)
  drive_mode = 0,  -- 0 = Windows drives, 1 = Linux/macOS paths
  drive_idx = -1,
  drive_letters = {},
  linux_paths = {"/", os.getenv("HOME") or "", "/media", "/mnt"},
  linux_path_folders = {},
}
-- ============================================================================
-- UTILITY & MATH HELPERS
-- ============================================================================
local function normalize_path(p)
  if not p or p == "" then return "" end
  p = p:gsub("[/\\]+", SEP)
  if #p > 3 and p:sub(-1) == SEP then
    p = p:sub(1, -2)
  end
  return p
end

local function parent_dir(p)
  p = normalize_path(p)
  local parent = p:match("^(.*)[/\\][^/\\]+$")
  if parent and parent ~= "" then
    if parent:match("^%a:$") then parent = parent .. SEP end
    return parent
  end
  return p
end

local function is_audio_file(name)
  local ext = name:match("%.([^%.]+)$")
  if not ext then return false end
  ext = ext:lower()
  return ext == "wav" or ext == "aif" or ext == "aiff" or ext == "flac" or ext == "ogg" or ext == "mp3"
end

local function note_name_to_idx(name)
  local map = {
    ["C"]=0, ["B#"]=0, ["C#"]=1, ["DB"]=1, ["D"]=2, ["D#"]=3, ["EB"]=3,
    ["E"]=4, ["FB"]=4, ["F"]=5, ["E#"]=5, ["F#"]=6, ["GB"]=6, ["G"]=7,
    ["G#"]=8, ["AB"]=8, ["A"]=9, ["A#"]=10, ["BB"]=10, ["B"]=11, ["CB"]=11
  }
  return map[string.upper(name or "")]
end

-- ============================================================================
-- SOUND ENGINE LOADERS (RS5K, NATIVE SUB-SYNTH, CUSTOM VSTi)
-- ============================================================================
local function find_fx_by_substring(track, sub)
  local needle = sub:lower()
  for i = 0, r.TrackFX_GetCount(track) - 1 do
    local _, fx_name = r.TrackFX_GetFXName(track, i, "")
    if fx_name:lower():find(needle, 1, true) then
      return i, fx_name
    end
  end
  return -1, nil
end

local function setup_native_sub_synth(track)
  if not track then
    track = r.GetSelectedTrack(0, 0)
    if not track then
      state.status_msg = "Select your 808 track first!"
      return
    end
  end

  r.Undo_BeginBlock()
  local synth_idx = find_fx_by_substring(track, "reasynth")
  if synth_idx == -1 then
    synth_idx = r.TrackFX_AddByName(track, "ReaSynth", false, -1000)
  end

  if synth_idx >= 0 then
    r.TrackFX_SetParamNormalized(track, synth_idx, 0, 0.0)
    r.TrackFX_SetParamNormalized(track, synth_idx, 1, state.synth_release)
    r.TrackFX_SetParamNormalized(track, synth_idx, 2, 0.25)
  end

  local sat_idx = find_fx_by_substring(track, "saturation")
  if sat_idx == -1 then
    sat_idx = r.TrackFX_AddByName(track, "JS: Saturation", false, -1)
  end
  if sat_idx >= 0 then
    r.TrackFX_SetParamNormalized(track, sat_idx, 0, state.synth_drive)
  end

  local width_idx = find_fx_by_substring(track, "stereo width")
  if width_idx == -1 then
    width_idx = r.TrackFX_AddByName(track, "JS: Stereo Width", false, -1)
  end
  if width_idx >= 0 then
    r.TrackFX_SetParamNormalized(track, width_idx, 0, 0.0)
  end

  state.status_msg = "Native Stock Sub-Synth Rack ready (ReaSynth + Saturation + Mono)!"
  r.Undo_EndBlock("Setup Native 808 Sub-Synth Rack", -1)
end

local function update_native_synth_macros()
  local tr = r.GetSelectedTrack(0, 0)
  if not tr then return end
  local synth_idx = find_fx_by_substring(tr, "reasynth")
  if synth_idx >= 0 then
    r.TrackFX_SetParamNormalized(tr, synth_idx, 1, state.synth_release)
  end
  local sat_idx = find_fx_by_substring(tr, "saturation")
  if sat_idx >= 0 then
    r.TrackFX_SetParamNormalized(tr, sat_idx, 0, state.synth_drive)
  end
end

local function load_custom_vsti_safely(track, raw_query)
  if not track then
    track = r.GetSelectedTrack(0, 0)
    if not track then
      state.status_msg = "Select your 808 track first!"
      return false
    end
  end

  local query = (raw_query or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if query == "" then
    state.status_msg = "Enter a VSTi name first (e.g., Vital, Surge XT, Serum)."
    return false
  end

  r.SetExtState("808StudioPro", "CustomVST", query, true)

  local clean_match = query:gsub("^VST3i:%s*", ""):gsub("^VSTi:%s*", ""):gsub("^AUi:%s*", "")
  local existing_idx, existing_name = find_fx_by_substring(track, clean_match)

  if existing_idx >= 0 then
    if state.open_vst_ui_on_load then
      r.TrackFX_Show(track, existing_idx, 3)
    end
    state.status_msg = string.format("Focused existing instrument: %s", existing_name)
    return true
  end

  r.Undo_BeginBlock()
  local candidates = { query }
  if not query:find(":") then
    table.insert(candidates, "VST3i: " .. query)
    table.insert(candidates, "VSTi: " .. query)
  end

  local added_idx = -1
  for _, cand in ipairs(candidates) do
    added_idx = r.TrackFX_AddByName(track, cand, false, -1000)
    if added_idx >= 0 then break end
  end

  if added_idx >= 0 then
    local _, loaded_name = r.TrackFX_GetFXName(track, added_idx, "")
    if state.open_vst_ui_on_load then
      r.TrackFX_Show(track, added_idx, 3)
    end
    state.status_msg = string.format("Loaded cleanly at Slot 1: %s (Enable 1-voice Glide/Legato in synth for slides!)", loaded_name)
    r.Undo_EndBlock("Load Custom 808 VSTi", -1)
    return true
  else
    state.status_msg = string.format("Could not find '%s' in REAPER's FX list. Check exact spelling in FX Browser.", query)
    r.Undo_EndBlock("Load Custom 808 VSTi Failed", -1)
    return false
  end
end

-- ============================================================================
-- NATIVE MIDI EDITOR (PIANO ROLL) ATTACHMENT & SYNC
-- ============================================================================
local function open_and_sync_piano_roll(item)
  if not item then return end
  r.SelectAllMediaItems(0, false)
  r.SetMediaItemSelected(item, true)
  r.UpdateArrange()

  r.Main_OnCommand(40153, 0) -- Item: Open in built-in MIDI editor

  local hwnd = r.MIDIEditor_GetActive()
  if hwnd then
    r.MIDIEditor_OnCommand(hwnd, 40466) -- Zoom to content
    if r.GetToggleCommandStateEx(32060, 40454) == 0 then
      r.MIDIEditor_OnCommand(hwnd, 40454) -- Enable Key Snap
    end
  end
end

local function sync_notes_from_piano_roll()
  local hwnd = r.MIDIEditor_GetActive()
  local take = hwnd and r.MIDIEditor_GetTake(hwnd) or nil
  if not take then
    state.status_msg = "Open a MIDI item in REAPER's Piano Roll first!"
    return
  end

  local item = r.GetMediaItemTake_Item(take)
  local item_start = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local item_start_qn = r.TimeMap2_timeToQN(0, item_start)
  local synced = {}

  local _, cnt = r.MIDI_CountEvts(take)
  for i = 0, cnt - 1 do
    local _, _, muted, startppq, endppq, _, pitch, vel = r.MIDI_GetNote(take, i)
    if not muted then
      local qn_s = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(take, startppq)) - item_start_qn
      local qn_e = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(take, endppq)) - item_start_qn
      table.insert(synced, { qn_s = qn_s, dur = math.max(0.05, qn_e - qn_s), pitch = pitch, vel = vel, is_slide = false })
    end
  end

  state.preview_notes = synced
  state.status_msg = string.format("Synced %d notes from REAPER's Piano Roll!", #synced)
end

-- ============================================================================
-- NATIVE-STYLE MEDIA EXPLORER FUNCTIONS
-- ============================================================================
local function parse_shortcuts_from_ini(ini_path, seen)
  local f = io.open(ini_path, "r")
  if not f then return end
  local in_explorer = false
  for line in f:lines() do
    if line:match("^%[reaper_explorer%]") or line:match("^%[Shortcuts%]") then
      in_explorer = true
    elseif line:match("^%[") then
      in_explorer = false
    elseif in_explorer then
      local val = line:match("^Shortcut%d+=(.+)$") or line:match("^Name%d+=(.+)$")
      if val and val ~= "" and (val:find("[/\\]") or val:match("^%a:")) then
        local norm = normalize_path(val)
        if not seen[norm] then
          seen[norm] = true
          local label = norm:match("([^/\\]+)$") or norm
          table.insert(state.favorites, { name = label, path = norm })
        end
      end
    end
  end
  f:close()
end

local function load_reaper_favorites()
  state.favorites = {}
  local seen = {}
  local res_path = r.GetResourcePath()
  parse_shortcuts_from_ini(res_path .. SEP .. "reaper-explorer.ini", seen)
  parse_shortcuts_from_ini(res_path .. SEP .. "reaper.ini", seen)
end

local function scan_directory(dir_path)
  dir_path = normalize_path(dir_path)
  state.current_dir = dir_path
  state.dir_folders = {}
  state.dir_files = {}
  state.selected_file_idx = -1

  local i = 0
  while true do
    local sub = r.EnumerateSubdirectories(dir_path, i)
    if not sub then break end
    if sub:sub(1, 1) ~= "." then
      table.insert(state.dir_folders, sub)
    end
    i = i + 1
  end
  table.sort(state.dir_folders, function(a, b) return a:lower() < b:lower() end)

  i = 0
  while true do
    local fn = r.EnumerateFiles(dir_path, i)
    if not fn then break end
    if is_audio_file(fn) then
      table.insert(state.dir_files, fn)
    end
    i = i + 1
  end
  table.sort(state.dir_files, function(a, b) return a:lower() < b:lower() end)
end

local function scan_windows_drives()
  state.drive_letters = {}
  for letter = 65, 90 do  -- A-Z
    local drive = string.char(letter) .. ":"
    local path = drive .. SEP
    local exists, type = r.GetUserFolderEx(path, 0, 0)  -- 0 = EnumerateSubdirectories
    if exists and type == 1 then  -- Type 1 = directory
      table.insert(state.drive_letters, drive)
    end
  end
  table.sort(state.drive_letters, function(a, b) return a:lower() < b:lower() end)
end

local function scan_linux_paths()
  state.linux_path_folders = {}
  for _, path in ipairs(state.linux_paths) do
    local exists, type = r.GetUserFolderEx(path, 0, 0)
    if exists and type == 1 and path ~= state.current_dir then
      table.insert(state.linux_path_folders, path)
    end
  end
  table.sort(state.linux_path_folders, function(a, b) return a:lower() < b:lower() end)
end

local function switch_drive(index)
  if state.drive_mode == 0 then  -- Windows drives
    if index >= 0 and index < #state.drive_letters then
      state.current_dir = state.drive_letters[index]
      scan_directory(state.current_dir)
    end
  else  -- Linux/macOS paths
    if index >= 0 and index < #state.linux_path_folders then
      state.current_dir = state.linux_path_folders[index]
      scan_directory(state.current_dir)
    end
  end
end

local function browse_to_folder()
  local dialog_result = r.JS_Dialog_BrowseForFolder(state.current_dir, "Select Folder", 1024)
  if dialog_result and dialog_result ~= "" then
    state.current_dir = dialog_result
    scan_directory(state.current_dir)
  end
end

local function save_load_browser_state()
  r.SetExtState("808StudioPro", "LastBrowserDir", state.current_dir, true)
end

local function restore_browser_state()
  local saved = r.GetExtState("808StudioPro", "LastBrowserDir")
  if saved and saved ~= "" and saved ~= state.current_dir then
    state.current_dir = saved
    -- Detect platform
    if SEP == "\\" then
      state.drive_mode = 0
      scan_windows_drives()
    else
      state.drive_mode = 1
      scan_linux_paths()
    end
    scan_directory(state.current_dir)
  end
end

local function stop_audio_preview()
  if state.preview_handle and r.Xen_StopSourcePreview then
    r.Xen_StopSourcePreview(state.preview_handle)
    state.preview_handle = nil
  end
end

local function preview_audio_file(full_path)
  stop_audio_preview()
  if r.PCM_Source_CreateFromFile and r.Xen_StartSourcePreview then
    local src = r.PCM_Source_CreateFromFile(full_path)
    if src then
      state.preview_handle = r.Xen_StartSourcePreview(src, 0.85, false)
    end
  end
end


-- ============================================================================
-- PURE-LUA AUDIO INTELLIGENCE (PITCH DETECTOR & 808 SAMPLE AUTO-TUNER)
-- ============================================================================
local function detect_fundamental_hz(samples, sr, min_hz, max_hz)
  local n = #samples
  if n < 512 then return nil end
  local min_lag = math.max(2, math.floor(sr / max_hz))
  local max_lag = math.min(math.floor(n / 2), math.floor(sr / min_hz))
  if max_lag <= min_lag then return nil end

  local diff = {}
  for tau = min_lag, max_lag do
    local sum = 0.0
    for j = 1, max_lag do
      local d = samples[j] - samples[j + tau]
      sum = sum + d * d
    end
    diff[tau] = sum
  end

  local best_tau = min_lag
  local best_val = 1e30
  for tau = min_lag + 1, max_lag - 1 do
    if diff[tau] < best_val and diff[tau] <= diff[tau - 1] and diff[tau] <= diff[tau + 1] then
      best_val = diff[tau]
      best_tau = tau
      break
    end
  end

  local y0 = diff[best_tau - 1] or diff[best_tau]
  local y1 = diff[best_tau]
  local y2 = diff[best_tau + 1] or diff[best_tau]
  local denom = (2 * y1 - y2 - y0)
  local delta = (math.abs(denom) > 1e-9) and ((y0 - y2) / (2 * denom)) or 0
  return sr / (best_tau + delta)
end

local function auto_tune_rs5k(track, explicit_file)
  if not track then
    track = r.GetSelectedTrack(0, 0)
    if not track then
      state.status_msg = "Select your 808 track first."
      return
    end
  end

  state.engine_mode = 0
  local rs5k_idx = find_fx_by_substring(track, "reasamplomatic")
  if rs5k_idx == -1 then
    rs5k_idx = r.TrackFX_AddByName(track, "ReaSamplOmatic5000", false, -1000)
  end

  if explicit_file and explicit_file ~= "" then
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "FILE0", explicit_file)
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "DONE", "")
  end

  r.TrackFX_SetParamNormalized(track, rs5k_idx, 3, 1.0)
  r.TrackFX_SetParamNormalized(track, rs5k_idx, 8, 1.0)
  r.TrackFX_SetParamNormalized(track, rs5k_idx, 11, 0.0)
  r.TrackFX_SetParam(track, rs5k_idx, 12, 0.04)

  local ok, file_path = r.TrackFX_GetNamedConfigParm(track, rs5k_idx, "FILE0")
  if not ok or file_path == "" then
    state.status_msg = "RS5K configured! Load an 808 sample to auto-tune."
    return
  end

  local fname = file_path:match("([^/\\]+)$") or ""
  local padded_fname = " " .. fname .. " "
  local tag_note = padded_fname:match("[%s_%-%[](%a#?b?)[%d]?[%s_%-%.%]]")
  local detected_midi = nil

  local f = io.open(file_path, "rb")
  if f then
    local header = f:read(44)
    if header and header:sub(1, 4) == "RIFF" then
      local fmt_tag = string.unpack("<I2", header, 21)
      local num_ch = string.unpack("<I2", header, 23)
      local sr = string.unpack("<I4", header, 25)
      local bits = string.unpack("<I2", header, 35)

      f:seek("set", 12)
      while true do
        local chunk_hdr = f:read(8)
        if not chunk_hdr or #chunk_hdr < 8 then break end
        local cid = chunk_hdr:sub(1, 4)
        local csize = string.unpack("<I4", chunk_hdr, 5)
        if cid == "data" then
          local bytes_per_frame = num_ch * (bits // 8)
          if bytes_per_frame > 0 and sr > 0 then
            local skip_frames = math.floor(sr * 0.05)
            f:seek("cur", skip_frames * bytes_per_frame)
            local read_frames = math.min(math.floor(sr * 0.35), (csize // bytes_per_frame) - skip_frames)
            if read_frames > 1024 then
              local raw = f:read(read_frames * bytes_per_frame)
              if raw and #raw >= read_frames * bytes_per_frame then
                local mono = {}
                for k = 1, read_frames do
                  local offset = (k - 1) * bytes_per_frame + 1
                  local val = 0.0
                  if bits == 16 and fmt_tag == 1 then
                    val = string.unpack("<i2", raw, offset) / 32768.0
                  elseif bits == 24 and fmt_tag == 1 then
                    local b1, b2, b3 = raw:byte(offset, offset + 2)
                    local iv = b1 + (b2 << 8) + (b3 << 16)
                    if iv >= 0x800000 then iv = iv - 0x1000000 end
                    val = iv / 8388608.0
                  elseif bits == 32 and fmt_tag == 3 then
                    val = string.unpack("<f", raw, offset)
                  end
                  mono[k] = val
                end
                local hz = detect_fundamental_hz(mono, sr, 28.0, 180.0)
                if hz and hz > 25.0 then
                  detected_midi = 69.0 + 12.0 * (math.log(hz / 440.0) / math.log(2.0))
                end
              end
            end
          end
          break
        else
          f:seek("cur", csize)
        end
      end
    end
    f:close()
  end

  if detected_midi then
    local nearest_midi = math.floor(detected_midi + 0.5)
    local pitch_class = nearest_midi % 12
    local cents_err = (detected_midi - nearest_midi) * 100.0
    local shift_semis = -pitch_class
    if shift_semis < -6 then shift_semis = shift_semis + 12 end
    local fine_shift = shift_semis - (cents_err / 100.0)

    local norm_val = math.max(0.0, math.min(1.0, 0.5 + (fine_shift / 160.0)))
    r.TrackFX_SetParamNormalized(track, rs5k_idx, 15, norm_val)

    state.status_msg = string.format("Tuned '%s': Detected %s (%.1f cents) -> Shifted %+.2f st",
      fname, NOTE_NAMES[pitch_class + 1], cents_err, fine_shift)
  elseif tag_note and note_name_to_idx(tag_note) then
    local pc = note_name_to_idx(tag_note)
    local shift = -pc
    if shift < -6 then shift = shift + 12 end
    r.TrackFX_SetParamNormalized(track, rs5k_idx, 15, 0.5 + (shift / 160.0))
    state.status_msg = string.format("Tuned '%s' from tag (%s) -> Shifted %+d st", fname, tag_note, shift)
  else
    state.status_msg = "Loaded '" .. fname .. "' into RS5K (unable to auto-detect pitch)."
  end
end


-- ============================================================================
-- LOOP KEY SNIFFER, BASS AUDIO-TO-MIDI & MIX AUTOMATION
-- ============================================================================
local function auto_detect_loop_key()
  local item = r.GetSelectedMediaItem(0, 0)
  if not item then
    state.status_msg = "Select an audio loop item on the timeline first!"
    return
  end
  local take = r.GetActiveTake(item)
  if not take or r.TakeIsMIDI(take) then
    state.status_msg = "Selected item must be an audio loop."
    return
  end

  local take_name = r.GetTakeName(take)
  local src = r.GetMediaItemTake_Source(take)
  local file_path = r.GetMediaSourceFileName(src, "")

  local search_str = " " .. take_name .. " " .. (file_path:match("([^/\\]+)$") or "") .. " "
  local note, qual = search_str:match("[%s_%-%[](%a#?b?)%s*(min|maj|m|minor|major)[%s_%-%.%]]")
  if note and note_name_to_idx(note) then
    state.root_idx = note_name_to_idx(note)
    state.scale_idx = (qual:lower():sub(1, 3) == "maj") and 4 or 0
    state.status_msg = string.format("Key from tag: %s %s", NOTE_NAMES[state.root_idx + 1], SCALES[state.scale_idx + 1].name)
    return
  end

  local accessor = r.CreateTakeAudioAccessor(take)
  local sr = r.GetMediaSourceSampleRate(src)
  if sr == 0 then sr = 44100 end
  local item_len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
  local analyze_len = math.min(item_len, 8.0)

  local chroma = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
  local win_size = 2048
  local hop = 4096
  local buf = r.new_array(win_size)

  local freqs = {}
  for m = 36, 83 do
    local hz = 440.0 * (2.0 ^ ((m - 69) / 12.0))
    local w = (2.0 * math.pi * hz) / sr
    freqs[m] = { pc = (m % 12) + 1, coeff = 2.0 * math.cos(w) }
  end

  local pos = 0.0
  while pos + (win_size / sr) < analyze_len do
    buf.clear()
    r.GetAudioAccessorSamples(accessor, sr, 1, pos, win_size, buf)
    local t = buf.table()
    for m = 36, 83 do
      local coeff = freqs[m].coeff
      local s1, s2 = 0.0, 0.0
      for i = 1, win_size do
        local s0 = t[i] + coeff * s1 - s2
        s2 = s1
        s1 = s0
      end
      local power = s1 * s1 + s2 * s2 - coeff * s1 * s2
      chroma[freqs[m].pc] = chroma[freqs[m].pc] + math.max(0.0, power)
    end
    pos = pos + (hop / sr)
  end
  r.DestroyAudioAccessor(accessor)

  local best_score = -1e30
  local best_root, best_scale = 0, 0
  for r_idx = 0, 11 do
    local maj_s, min_s = 0.0, 0.0
    for k = 1, 12 do
      local c_val = chroma[((r_idx + k - 1) % 12) + 1]
      maj_s = maj_s + c_val * MAJOR_PROFILE[k]
      min_s = min_s + c_val * MINOR_PROFILE[k]
    end
    if maj_s > best_score then
      best_score = maj_s
      best_root = r_idx
      best_scale = 4
    end
    if min_s > best_score then
      best_score = min_s
      best_root = r_idx
      best_scale = 0
    end
  end

  state.root_idx = best_root
  state.scale_idx = best_scale
  state.status_msg = string.format("Audio Analysis Detected: %s %s", NOTE_NAMES[best_root + 1], SCALES[best_scale + 1].name)
end

local function extract_bass_audio_to_midi()
  local item = r.GetSelectedMediaItem(0, 0)
  local tr = r.GetSelectedTrack(0, 0)
  if not item or not tr then
    state.status_msg = "Select an audio loop item AND your target 808 track first!"
    return
  end
  local take = r.GetActiveTake(item)
  if not take or r.TakeIsMIDI(take) then return end

  r.Undo_BeginBlock()
  local item_pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local item_len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
  local new_item = r.CreateNewMIDIItemInProj(tr, item_pos, item_pos + item_len, false)
  local midi_take = r.GetActiveTake(new_item)

  local accessor = r.CreateTakeAudioAccessor(take)
  local sr = 22050
  local step_s = 0.0625
  local win = 2048
  local buf = r.new_array(win)

  local cur_pitch = nil
  local note_start_s = 0.0
  local t = 0.0
  while t + (win / sr) <= item_len do
    buf.clear()
    r.GetAudioAccessorSamples(accessor, sr, 1, t, win, buf)
    local samples = buf.table()
    local rms = 0.0
    for i = 1, win do rms = rms + samples[i] * samples[i] end
    rms = math.sqrt(rms / win)

    local detected_pitch = nil
    if rms > 0.015 then
      local hz = detect_fundamental_hz(samples, sr, 30.0, 160.0)
      if hz and hz >= 30.0 and hz <= 160.0 then
        detected_pitch = math.floor(69.0 + 12.0 * (math.log(hz / 440.0) / math.log(2.0)) + 0.5)
      end
    end

    if detected_pitch ~= cur_pitch then
      if cur_pitch and (t - note_start_s) >= 0.08 then
        local ppq1 = r.MIDI_GetPPQPosFromProjTime(midi_take, item_pos + note_start_s)
        local ppq2 = r.MIDI_GetPPQPosFromProjTime(midi_take, item_pos + t - 0.01)
        r.MIDI_InsertNote(midi_take, false, false, ppq1, ppq2, 0, cur_pitch, 108, true)
      end
      cur_pitch = detected_pitch
      note_start_s = t
    end
    t = t + step_s
  end

  if cur_pitch and (item_len - note_start_s) >= 0.08 then
    local ppq1 = r.MIDI_GetPPQPosFromProjTime(midi_take, item_pos + note_start_s)
    local ppq2 = r.MIDI_GetPPQPosFromProjTime(midi_take, item_pos + item_len - 0.01)
    r.MIDI_InsertNote(midi_take, false, false, ppq1, ppq2, 0, cur_pitch, 108, true)
  end

  r.DestroyAudioAccessor(accessor)
  r.MIDI_Sort(midi_take)
  r.UpdateArrange()
  if state.auto_open_midi_editor then
    open_and_sync_piano_roll(new_item)
  end
  state.status_msg = "Extracted low-end Bass Audio-to-MIDI into Piano Roll!"
  r.Undo_EndBlock("Extract Bass Audio to MIDI", -1)
end

local function setup_kick_sidechain()
  local bass_tr = r.GetSelectedTrack(0, 0)
  if not bass_tr then
    state.status_msg = "Select your 808 track first."
    return
  end

  local kick_tr = nil
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    local _, nm = r.GetTrackName(tr)
    if nm:lower():find("kick") and tr ~= bass_tr then
      kick_tr = tr
      break
    end
  end

  if not kick_tr then
    state.status_msg = "No track named 'Kick' found in project!"
    return
  end

  r.Undo_BeginBlock()
  r.SetMediaTrackInfo_Value(bass_tr, "I_NCHAN", 4)
  local send_idx = r.CreateTrackSend(kick_tr, bass_tr)
  r.SetTrackSendInfo_Value(kick_tr, 0, send_idx, "I_DSTCHAN", 2)
  r.SetTrackSendInfo_Value(kick_tr, 0, send_idx, "I_SENDMODE", 0)

  local comp_idx = r.TrackFX_AddByName(bass_tr, "ReaComp", false, -1)
  r.TrackFX_SetParamNormalized(bass_tr, comp_idx, 0, 0.25)
  r.TrackFX_SetParamNormalized(bass_tr, comp_idx, 1, 0.35)
  r.TrackFX_SetParamNormalized(bass_tr, comp_idx, 2, 0.01)
  r.TrackFX_SetParamNormalized(bass_tr, comp_idx, 3, 0.15)
  r.TrackFX_SetParamNormalized(bass_tr, comp_idx, 8, 1.0)

  state.status_msg = "Routed Kick (Ch 3/4) -> 808 ReaComp Sidechain!"
  r.Undo_EndBlock("Setup 808 Kick Sidechain", -1)
end

local function load_mix_ready_fx_chain()
  local tr = r.GetSelectedTrack(0, 0)
  if not tr then
    state.status_msg = "Select your 808 track first."
    return
  end
  r.Undo_BeginBlock()
  local sat = r.TrackFX_AddByName(tr, "JS: Saturation", false, -1)
  r.TrackFX_SetParamNormalized(tr, sat, 0, state.sat_drive)
  r.TrackFX_AddByName(tr, "ReaEQ", false, -1)
  local width = r.TrackFX_AddByName(tr, "JS: Stereo Width", false, -1)
  r.TrackFX_SetParamNormalized(tr, width, 0, 0.0)
  state.status_msg = "Loaded Mix-Ready 808 Chain (Saturation + ReaEQ + Mono)."
  r.Undo_EndBlock("Load 808 Mix FX Chain", -1)
end

local function freeze_808_to_stem()
  local tr = r.GetSelectedTrack(0, 0)
  if not tr then return end
  r.Main_OnCommand(40788, 0)
  state.status_msg = "Froze 808 track to audio stem!"
end
-- ============================================================================
-- PATTERN & HARMONY GENERATOR ENGINE
-- ============================================================================
local function get_kick_positions(item_start, item_len_qn)
  local kicks = {}
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    local _, name = r.GetTrackName(tr)
    if name:lower():find("kick") then
      for m = 0, r.CountTrackMediaItems(tr) - 1 do
        local it = r.GetTrackMediaItem(tr, m)
        local tk = r.GetActiveTake(it)
        if tk and r.TakeIsMIDI(tk) then
          local _, cnt = r.MIDI_CountEvts(tk)
          for n = 0, cnt - 1 do
            local _, _, muted, startppq = r.MIDI_GetNote(tk, n)
            if not muted then
              local qn = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(tk, startppq)) - r.TimeMap2_timeToQN(0, item_start)
              if qn >= 0 and qn < item_len_qn then
                table.insert(kicks, qn)
              end
            end
          end
        end
      end
      break
    end
  end
  return kicks
end

local function build_euclidean_steps(hits, steps, rot)
  local res = {}
  for i = 0, steps - 1 do
    local val = math.floor(((i + rot) * hits) / steps) ~= math.floor(((i + rot - 1) * hits) / steps)
    if val then table.insert(res, i) end
  end
  return res
end

local function generate_808_pattern()
  r.Undo_BeginBlock()

  local hwnd = r.MIDIEditor_GetActive()
  local take = hwnd and r.MIDIEditor_GetTake(hwnd) or nil
  local created_new_item = false

  if not take then
    local tr = r.GetSelectedTrack(0, 0)
    if not tr then
      state.status_msg = "Select an 808 track or open a MIDI item first!"
      r.Undo_EndBlock("808 Gen Failed", -1)
      return
    end
    local cursor = r.GetCursorPosition()
    local end_time = r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, cursor) + (state.bars * 4))
    local new_item = r.CreateNewMIDIItemInProj(tr, cursor, end_time, false)
    take = r.GetActiveTake(new_item)
    created_new_item = true
  end

  local item = r.GetMediaItemTake_Item(take)
  local item_start = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local total_qn = state.bars * 4
  local root_midi = (state.base_octave + 1) * 12 + state.root_idx
  local scale = SCALES[state.scale_idx + 1].intervals
  local genre = GENRES[state.genre_idx + 1]

  local function get_scale_pitch(degree_idx, oct_offset)
    local deg = scale[((degree_idx - 1) % #scale) + 1]
    return root_midi + deg + (oct_offset or 0) * 12
  end

  local preserved_notes = {}
  local _, old_cnt = r.MIDI_CountEvts(take)
  for i = old_cnt - 1, 0, -1 do
    local _, _, muted, startppq, endppq, chan, pitch, vel = r.MIDI_GetNote(take, i)
    local qn_s = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(take, startppq)) - r.TimeMap2_timeToQN(0, item_start)
    local beat_idx = math.floor(qn_s)
    if state.locked_beats[beat_idx] then
      local qn_e = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(take, endppq)) - r.TimeMap2_timeToQN(0, item_start)
      table.insert(preserved_notes, { qn_s = qn_s, dur = qn_e - qn_s, pitch = pitch, vel = vel, is_slide = false })
    end
    r.MIDI_DeleteNote(take, i)
  end

  local new_notes = {}
  for _, pn in ipairs(preserved_notes) do table.insert(new_notes, pn) end

  if state.harmony_mode == 2 then
    local drone_qn = DRONE_DURATIONS[state.drone_dur_idx + 1].qn
    local pitch = get_scale_pitch(state.locked_degree, 0)
    local cursor_qn = 0.0
    while cursor_qn < total_qn do
      local beat_idx = math.floor(cursor_qn)
      if not state.locked_beats[beat_idx] then
        local dur = math.min(drone_qn, total_qn - cursor_qn) * (state.gate_pct / 100.0)
        table.insert(new_notes, { qn_s = cursor_qn, dur = math.max(0.25, dur), pitch = pitch, vel = 118, is_slide = false })
      end
      cursor_qn = cursor_qn + drone_qn
    end
  else
    local hit_positions = {}
    if state.use_kick_sync then
      hit_positions = get_kick_positions(item_start, total_qn)
    end

    if #hit_positions == 0 then
      local base_steps = state.use_euclidean
        and build_euclidean_steps(state.euclid_hits, state.euclid_steps, state.euclid_rot)
        or genre.steps

      for bar = 0, state.bars - 1 do
        for _, step in ipairs(base_steps) do
          if step == 0 or math.random() <= state.density then
            local qn = (bar * 4) + (step * 0.25)
            if qn < total_qn and not state.locked_beats[math.floor(qn)] then
              table.insert(hit_positions, qn)
            end
          end
        end
      end
    end

    table.sort(hit_positions)

    local prog_degrees = {1, 6, 4, 5}
    for i, qn_start in ipairs(hit_positions) do
      if not state.locked_beats[math.floor(qn_start)] then
        local next_qn = hit_positions[i + 1] or total_qn
        local raw_dur = math.max(0.18, next_qn - qn_start)
        local dur_qn = raw_dur * (state.gate_pct / 100.0)
        local bar_idx = math.floor(qn_start / 4)
        local is_downbeat = (qn_start % 4 == 0)

        local degree = 1
        local oct = 0
        local vel = is_downbeat and 120 or math.random(96, 114)

        if state.harmony_mode == 1 then
          degree = state.locked_degree
          if state.allow_chord_octaves and not is_downbeat and math.random() < genre.oct_prob then
            oct = 1
          end
        else
          local bar_root = prog_degrees[(bar_idx % #prog_degrees) + 1]
          if is_downbeat then
            degree = bar_root
          else
            local choices = {bar_root, bar_root, bar_root + 4, bar_root + 2}
            degree = choices[math.random(#choices)]
            if math.random() < genre.oct_prob then oct = 1 end
            if math.random() < genre.ghost_prob then vel = math.random(68, 84) end
          end
        end

        local pitch = get_scale_pitch(degree, oct)
        local tempo = r.Master_GetTempo()
        local pocket_qn = (state.pocket_ms / 1000.0) * (tempo / 60.0)
        local adj_start = math.max(0.0, qn_start + (is_downbeat and 0.0 or pocket_qn))

        if (qn_start % 4 >= 2.25) and dur_qn >= 0.45 and math.random() < genre.glide_prob then
          local split_qn = adj_start + (dur_qn * 0.55)
          table.insert(new_notes, { qn_s = adj_start, dur = (split_qn - adj_start) + 0.06, pitch = pitch, vel = vel, is_slide = false })
          table.insert(new_notes, { qn_s = split_qn, dur = (adj_start + dur_qn) - split_qn, pitch = pitch + 12, vel = 110, is_slide = true })
        else
          table.insert(new_notes, { qn_s = adj_start, dur = dur_qn, pitch = pitch, vel = vel, is_slide = false })
        end
      end
    end
  end

  local item_start_qn = r.TimeMap2_timeToQN(0, item_start)
  for _, n in ipairs(new_notes) do
    local ppq1 = r.MIDI_GetPPQPosFromProjTime(take, r.TimeMap2_QNToTime(0, item_start_qn + n.qn_s))
    local ppq2 = r.MIDI_GetPPQPosFromProjTime(take, r.TimeMap2_QNToTime(0, item_start_qn + n.qn_s + n.dur))
    r.MIDI_InsertNote(take, false, false, ppq1, ppq2, 0, n.pitch, n.vel, true)
  end

  r.MIDI_Sort(take)
  r.UpdateArrange()
  state.preview_notes = new_notes

  if state.auto_open_midi_editor and (created_new_item or not hwnd) then
    open_and_sync_piano_roll(item)
  elseif hwnd then
    r.MIDIEditor_OnCommand(hwnd, 40466)
  end

  state.status_msg = string.format("Generated %s (%s) in %s %s -> Opened in Piano Roll",
    genre.name,
    state.harmony_mode == 1 and ("Single-Chord: " .. NOTE_NAMES[((state.root_idx + scale[((state.locked_degree - 1) % #scale) + 1]) % 12) + 1])
      or (state.harmony_mode == 2 and ("Drone: " .. DRONE_DURATIONS[state.drone_dur_idx + 1].label) or "Progression"),
    NOTE_NAMES[state.root_idx + 1],
    SCALES[state.scale_idx + 1].name)
  r.Undo_EndBlock("808 Studio Pro Generate", -1)
end

local function draw_piano_roll_preview()
  local avail_w = r.ImGui_GetContentRegionAvail(ctx)
  local canvas_h = 80
  local p_x, p_y = r.ImGui_GetCursorScreenPos(ctx)
  local draw_list = r.ImGui_GetWindowDrawList(ctx)

  r.ImGui_DrawList_AddRectFilled(draw_list, p_x, p_y, p_x + avail_w, p_y + canvas_h, 0x181A20FF, 4.0)
  r.ImGui_DrawList_AddRect(draw_list, p_x, p_y, p_x + avail_w, p_y + canvas_h, 0x3A3F4BFF, 4.0)

  local total_beats = state.bars * 4
  local beat_w = avail_w / total_beats

  for b = 0, total_beats - 1 do
    local bx = p_x + b * beat_w
    local is_bar = (b % 4 == 0)
    local col = is_bar and 0x555E70FF or 0x2A2E38FF
    if state.locked_beats[b] then
      r.ImGui_DrawList_AddRectFilled(draw_list, bx, p_y, bx + beat_w, p_y + canvas_h, 0x3B281888)
    end
    r.ImGui_DrawList_AddLine(draw_list, bx, p_y, bx, p_y + canvas_h, col, is_bar and 1.5 or 1.0)
  end

  if #state.preview_notes > 0 then
    local min_p, max_p = 127, 0
    for _, n in ipairs(state.preview_notes) do
      if n.pitch < min_p then min_p = n.pitch end
      if n.pitch > max_p then max_p = n.pitch end
    end
    local span = math.max(12, (max_p - min_p) + 4)
    for _, n in ipairs(state.preview_notes) do
      local nx1 = p_x + (n.qn_s / total_beats) * avail_w
      local nx2 = p_x + ((n.qn_s + n.dur) / total_beats) * avail_w
      local norm_y = (n.pitch - (min_p - 2)) / span
      local ny = p_y + canvas_h - (norm_y * (canvas_h - 14)) - 10
      local note_col = n.is_slide and 0x00E5FFFF or 0xFF6B35FF
      r.ImGui_DrawList_AddRectFilled(draw_list, nx1 + 1, ny, math.max(nx1 + 4, nx2 - 1), ny + 7, note_col, 2.0)
    end
  end

  r.ImGui_InvisibleButton(ctx, "##pianoroll_canvas", avail_w, canvas_h)
  if r.ImGui_IsItemClicked(ctx, 0) then
    local mx = r.ImGui_GetMousePos(ctx)
    local clicked_beat = math.floor((mx - p_x) / beat_w)
    if clicked_beat >= 0 and clicked_beat < total_beats then
      state.locked_beats[clicked_beat] = not state.locked_beats[clicked_beat]
    end
  end
  if r.ImGui_IsItemHovered(ctx) then
    r.ImGui_SetTooltip(ctx, "Click any beat column to LOCK/UNLOCK its notes before mutating!")
  end
end

-- ============================================================================
-- INITIALIZE BROWSER & MAIN UI LOOP
-- ============================================================================
load_reaper_favorites()
scan_directory(state.current_dir)

local function loop()
  r.ImGui_SetNextWindowSize(ctx, 480, 620, r.ImGui_Cond_FirstUseEver())
  local visible, open = r.ImGui_Begin(ctx, '808 Studio Pro — All-Genre Workstation', true)

  if visible then
    if r.ImGui_Button(ctx, 'Auto-Detect Loop Key', 165, 26) then auto_detect_loop_key() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, 'Auto-Tune 808', 120, 26) then auto_tune_rs5k() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, 'Bass Audio->MIDI', 145, 26) then extract_bass_audio_to_midi() end

    r.ImGui_Separator(ctx)

    if r.ImGui_BeginTabBar(ctx, 'MainTabs') then
      if r.ImGui_BeginTabItem(ctx, 'Pattern & Harmony') then
        local changed
        local genre_names = {}
        for _, g in ipairs(GENRES) do table.insert(genre_names, g.name) end
        changed, state.genre_idx = r.ImGui_Combo(ctx, 'Genre Style', state.genre_idx, table.concat(genre_names, '\0') .. '\0')
        if changed then
          local g = GENRES[state.genre_idx + 1]
          state.gate_pct = math.floor(g.gate * 100)
          state.pocket_ms = g.pocket_ms
        end
        
        changed, state.root_idx = r.ImGui_Combo(ctx, 'Root Key', state.root_idx, table.concat(NOTE_NAMES, '\0') .. '\0')
        local scale_names = {}
        for _, s in ipairs(SCALES) do table.insert(scale_names, s.name) end
        changed, state.scale_idx = r.ImGui_Combo(ctx, 'Scale', state.scale_idx, table.concat(scale_names, '\0') .. '\0')
        
        -- Dark Studio UI Polish for Pattern & Harmony
        r.PushStyleColor(ctx, r.ImGuiCol_ComboBackground, ImVec4(0.10, 0.12, 0.18, 1.0))
        r.PushStyleColor(ctx, r.ImGuiCol_FrameBorder, ImVec4(0.30, 0.35, 0.45, 1.0))
        r.PushStyleVar(ctx, r.ImGuiVar_FrameRounding, 5.0)
        r.PushStyleVar(ctx, r.ImGuiVar_WindowRounding, 5.0)
        
        r.ImGui_Separator(ctx)
        changed, state.harmony_mode = r.ImGui_Combo(ctx, 'Chord Mode', state.harmony_mode,
          'Multi-Chord Progression\0Single-Chord Lock (Rhythmic)\0Single Sustained Drone (Hold)\0')
        
        if state.harmony_mode == 1 or state.harmony_mode == 2 then
          local scale = SCALES[state.scale_idx + 1].intervals
          local deg_labels = {}
          for d = 1, #scale do
            local note_i = (state.root_idx + scale[d]) % 12
            table.insert(deg_labels, string.format("Degree %d (%s)", d, NOTE_NAMES[note_i + 1]))
          end
          local deg_zero = state.locked_degree - 1
          changed, deg_zero = r.ImGui_Combo(ctx, 'Locked Chord Root', deg_zero, table.concat(deg_labels, '\0') .. '\0')
          if changed then state.locked_degree = deg_zero + 1 end
        end
        
        if state.harmony_mode == 1 then
          changed, state.allow_chord_octaves = r.ImGui_Checkbox(ctx, 'Allow Octave Jumps on Locked Chord', state.allow_chord_octaves)
        elseif state.harmony_mode == 2 then
          local d_labels = {}
          for _, d in ipairs(DRONE_DURATIONS) do table.insert(d_labels, d.label) end
          changed, state.drone_dur_idx = r.ImGui_Combo(ctx, 'Chord Hold Length', state.drone_dur_idx, table.concat(d_labels, '\0') .. '\0')
        end
        
        -- 2-Column Grid Layout
        r.ImGui_BeginTable(ctx, '##pattern_grid', -1, 10, 200)
        
        -- Left Column
        r.ImGui_TableNextColumn(ctx)
        r.ImGui_TableSetColumnWidth(ctx, 0, 200)
        r.ImGui_Text(ctx, 'Pattern Settings')
        
        changed, state.bars = r.ImGui_SliderInt(ctx, 'Pattern Bars', state.bars, 1, 8)
        changed, state.base_octave = r.ImGui_SliderInt(ctx, 'Base Octave', state.base_octave, 1, 3)
        changed, state.gate_pct = r.ImGui_SliderInt(ctx, 'Note Gate / Length (%)', state.gate_pct, 15, 100)
        changed, state.density = r.ImGui_SliderDouble(ctx, 'Bounce Density', state.density, 0.25, 1.0, '%.2f')
        changed, state.pocket_ms = r.ImGui_SliderInt(ctx, 'Groove Pocket (ms)', state.pocket_ms, -20, 25)
        
        r.ImGui_Separator(ctx)
        
        -- Right Column
        r.ImGui_TableNextColumn(ctx)
        r.ImGui_TableSetColumnWidth(ctx, 1, 200)
        r.ImGui_Text(ctx, 'MIDI & Options')
        
        changed, state.use_kick_sync = r.ImGui_Checkbox(ctx, 'Sync to "Kick" MIDI', state.use_kick_sync)
        r.ImGui_SameLine(ctx)
        changed, state.use_euclidean = r.ImGui_Checkbox(ctx, 'Euclidean', state.use_euclidean)
        r.ImGui_SameLine(ctx)
        changed, state.auto_open_midi_editor = r.ImGui_Checkbox(ctx, 'Auto-Open Piano Roll', state.auto_open_midi_editor)
        
        if state.use_euclidean then
          changed, state.euclid_hits = r.ImGui_SliderInt(ctx, 'Hits', state.euclid_hits, 2, 16)
          changed, state.euclid_steps = r.ImGui_SliderInt(ctx, 'Steps', state.euclid_steps, 4, 16)
        end
        
        r.ImGui_EndTable(ctx)
        
        r.ImGui_Spacing(ctx)
        draw_piano_roll_preview()
        
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'GENERATE / MUTATE IN PIANO ROLL', -1, 34) then
          math.randomseed(os.time() + math.floor(r.time_precise() * 1000))
          generate_808_pattern()
        end
        
        if r.ImGui_Button(ctx, 'Sync Edits from Piano Roll', 220, 24) then
          sync_notes_from_piano_roll()
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, 'Clear Beat Locks', 220, 24) then
          state.locked_beats = {}
        end
        
        -- Pop Style
        r.PopStyleColor(ctx, 2)
        r.PopStyleVar(ctx, 2)
        
        r.ImGui_EndTabItem(ctx)
      end

      if r.ImGui_BeginTabItem(ctx, 'Media Browser') then
        r.ImGui_Begin(ctx)
        
        -- Drive/Mount Bar (Platform-aware)
        r.ImGui_Separator(ctx)
        
        if SEP == "\\" then
          -- Windows drive letters
          if #state.drive_letters == 0 then
            scan_windows_drives()
          end
          
          if r.ImGui_BeginTable(ctx, '##drive_bar', -1, 10) then
            for i, drive in ipairs(state.drive_letters) do
              local is_current = (state.current_dir:sub(1, 2) == drive)
              if r.ImGui_Selectable(ctx, is_current, true) then
                state.drive_idx = i - 1
                state.current_dir = drive
                scan_directory(state.current_dir)
                save_load_browser_state()
              end
            end
            r.ImGui_EndTable(ctx)
          end
        else
          -- Linux/macOS quick-jump paths
          if #state.linux_path_folders == 0 then
            scan_linux_paths()
          end
          
          if r.ImGui_BeginTable(ctx, '##linux_paths', -1, 10) then
            for i, path in ipairs(state.linux_paths) do
              local label = path:match("([^/]+)$") or path
              local is_current = (state.current_dir == path)
              if r.ImGui_Selectable(ctx, is_current, true) then
                state.drive_idx = i - 1
                state.current_dir = path
                scan_linux_paths()
                scan_directory(state.current_dir)
                save_load_browser_state()
              end
            end
            if #state.linux_path_folders > 0 then
              for i, path in ipairs(state.linux_path_folders) do
                local label = path:match("([^/]+)$") or path
                local is_current = (state.current_dir == path)
                if r.ImGui_Selectable(ctx, is_current, true) then
                  state.drive_idx = #state.linux_paths + i - 1
                  state.current_dir = path
                  scan_directory(state.current_dir)
                  save_load_browser_state()
                end
              end
            end
            r.ImGui_EndTable(ctx)
          end
        end
        
        -- Editable Path Input + Browse Button
        r.ImGui_Spacing(ctx)
        if r.ImGui_InputTextWithHint(ctx, '##path_input', state.current_dir, 100) then
          if r.ImGui_IsKeyPressed(ctx, 1000) or r.ImGui_IsKeyPressed(ctx, 257) then  -- Enter or Numpad Enter
            state.current_dir = r.ImGui_GetStateAsStr(ctx, '##path_input')
            scan_directory(state.current_dir)
            save_load_browser_state()
          end
        end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, 'Browse...', 100, 24) then
          browse_to_folder()
        end
        
        r.ImGui_Spacing(ctx)
        r.ImGui_Separator(ctx)
        
        -- File Browser
        local q = (state.search_query or ""):lower()
        
        r.ImGui_Text('##dir_label', 'Directories')
        if #state.dir_folders > 0 then
          r.ImGui_BeginChild(ctx, '##dir_list', -1, -1, r.ImGui_ChildFlags_Borders and r.ImGui_ChildFlags_Borders() or 1)
            for _, folder in ipairs(state.dir_folders) do
              if q == "" or folder:lower():find(q, 1, true) then
                local selected = false
                if r.ImGui_Selectable(ctx, selected, true) then
                  scan_directory(state.current_dir .. SEP .. folder)
                  save_load_browser_state()
                end
              end
            end
          r.ImGui_EndChild(ctx)
        else
          r.ImGui_TextDisabled(ctx, 'No directories found')
        end
        
        r.ImGui_Spacing(ctx)
        r.ImGui_Text('##file_label', 'Audio Files')
        
        if #state.dir_files > 0 then
          r.ImGui_BeginChild(ctx, '##file_list', -1, 225, r.ImGui_ChildFlags_Borders and r.ImGui_ChildFlags_Borders() or 1)
            local selected_idx = -1
            if state.selected_file_idx >= 0 and state.selected_file_idx < #state.dir_files then
              selected_idx = state.selected_file_idx
            end
            
            for idx, fn in ipairs(state.dir_files) do
              if q == "" or fn:lower():find(q, 1, true) then
                local full_path = state.current_dir .. SEP .. fn
                local is_sel = (idx == selected_idx)
                local hover_action = nil
                
                if r.ImGui_Selectable(ctx, fn, is_sel, nil, hover_action) then
                  state.selected_file_idx = idx
                  if state.auto_preview then
                    preview_audio_file(full_path)
                  end
                end
                
                if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
                  auto_tune_rs5k(nil, full_path)
                  save_load_browser_state()
                end
              end
            end
          r.ImGui_EndChild(ctx)
        else
          r.ImGui_TextDisabled(ctx, 'No audio files found')
        end
        
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'Load Selected into RS5K & Auto-Tune', -1, 30) then
          if state.selected_file_idx > 0 and state.dir_files[state.selected_file_idx] then
            local full = state.current_dir .. SEP .. state.dir_files[state.selected_file_idx]
            auto_tune_rs5k(nil, full)
          else
            state.status_msg = "Click an audio file in the browser first."
          end
        end
        
        r.ImGui_EndTabItem(ctx)
      end

      if r.ImGui_BeginTabItem(ctx, 'Sound Engine & 808s') then
        local changed
        changed, state.engine_mode = r.ImGui_Combo(ctx, 'Active Engine', state.engine_mode,
          'RS5K One-Shot Sampler (Auto-Tuned)\0Native Stock Sub-Synth (ReaSynth Rack)\0Custom / External VSTi Plugin\0')
        
        -- Dark Studio UI Polish
        r.PushStyleColor(ctx, r.ImGuiCol_Button, ImVec4(0.15, 0.18, 0.25, 1.0))
        r.PushStyleColor(ctx, r.ImGuiCol_ButtonHovered, ImVec4(0.22, 0.27, 0.38, 1.0))
        r.PushStyleColor(ctx, r.ImGuiCol_ButtonActive, ImVec4(0.08, 0.12, 0.20, 1.0))
        r.PushStyleVar(ctx, r.ImGuiVar_FrameRounding, 5.0)
        r.PushStyleVar(ctx, r.ImGuiVar_GrabRounding, 4.0)
        
        if state.engine_mode == 0 then
          if r.ImGui_Button(ctx, 'Up', 36, 24) then scan_directory(parent_dir(state.current_dir)) end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Project Dir', 85, 24) then
            local proj = r.GetProjectPath("")
            if proj ~= "" then scan_directory(proj) end
          end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Stop Preview', 95, 24) then stop_audio_preview() end
          
          r.ImGui_Spacing(ctx)
          
          if #state.favorites > 0 then
            local fav_names = {"-- Jump to REAPER Media Explorer Shortcut --"}
            for _, fav in ipairs(state.favorites) do table.insert(fav_names, fav.name) end
            local fav_idx = 0
            local f_changed
            f_changed, fav_idx = r.ImGui_Combo(ctx, '##favs', fav_idx, table.concat(fav_names, '\0') .. '\0')
            if f_changed and fav_idx > 0 then scan_directory(state.favorites[fav_idx].path) end
          end
          
          -- Use the new drive browser for path display
          r.ImGui_Separator(ctx)
          r.ImGui_InputTextWithHint(ctx, '##path_display', state.current_dir, 150)
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Browse', 90, 24) then
            browse_to_folder()
          end
          
          r.ImGui_Spacing(ctx)
          
          local t_changed
          t_changed, state.auto_preview = r.ImGui_Checkbox(ctx, 'Auto-Preview on Click', state.auto_preview)
          r.ImGui_SameLine(ctx)
          t_changed, state.auto_tune_on_load = r.ImGui_Checkbox(ctx, 'Auto-Tune on Load', state.auto_tune_on_load)
          local child_flags = r.ImGui_ChildFlags_Borders and r.ImGui_ChildFlags_Borders() or 1
          if r.ImGui_BeginChild(ctx, 'ExplorerList', -1, 225, child_flags) then
            local q = (state.search_query or ""):lower()
            
            for _, folder in ipairs(state.dir_folders) do
              if q == "" or folder:lower():find(q, 1, true) then
                if r.ImGui_Selectable(ctx, '[DIR] ' .. folder, false) then
                  scan_directory(state.current_dir .. SEP .. folder)
                  break
                end
              end
            end
            
            for idx, fn in ipairs(state.dir_files) do
              if q == "" or fn:lower():find(q, 1, true) then
                local is_sel = (state.selected_file_idx == idx)
                if r.ImGui_Selectable(ctx, fn, is_sel) then
                  state.selected_file_idx = idx
                  local full = state.current_dir .. SEP .. fn
                  if state.auto_preview then preview_audio_file(full) end
                end
                if r.ImGui_IsItemHovered(ctx) and r.ImGui_IsMouseDoubleClicked(ctx, 0) then
                  local full = state.current_dir .. SEP .. fn
                  auto_tune_rs5k(nil, full)
                end
              end
            end
            r.ImGui_EndChild(ctx)
          end
          
          r.ImGui_Spacing(ctx)
          if r.ImGui_Button(ctx, 'Load Selected into RS5K & Auto-Tune', -1, 30) then
            if state.selected_file_idx > 0 and state.dir_files[state.selected_file_idx] then
              local full = state.current_dir .. SEP .. state.dir_files[state.selected_file_idx]
              auto_tune_rs5k(nil, full)
            else
              state.status_msg = "Click an audio file in the browser first."
            end
          end

        elseif state.engine_mode == 1 then
          r.ImGui_TextWrapped(ctx, "Builds a zero-latency, phase-locked sub-bass rack using REAPER's native ReaSynth + JS: Saturation + Mono Low-End utility.")
          r.ImGui_Spacing(ctx)
          if r.ImGui_Button(ctx, 'Build / Focus Native Stock Sub-Synth Rack', -1, 32) then
            setup_native_sub_synth()
          end
          r.ImGui_Spacing(ctx)
          local r_ch, d_ch
          r_ch, state.synth_release = r.ImGui_SliderDouble(ctx, 'Sub Tail / Release', state.synth_release, 0.05, 0.90, '%.2f')
          d_ch, state.synth_drive = r.ImGui_SliderDouble(ctx, 'Harmonic Drive', state.synth_drive, 0.0, 0.85, '%.2f')
          if r_ch or d_ch then update_native_synth_macros() end

        elseif state.engine_mode == 2 then
          r.ImGui_TextWrapped(ctx, "Pick a free 808/bass synth below or enter any exact VSTi/VST3i name from REAPER's FX Browser. It loads safely at Slot 1 without duplicates.")
          r.ImGui_Spacing(ctx)

          local p_labels = {}
          for _, p in ipairs(VST_PRESETS) do table.insert(p_labels, p.label) end
          local p_changed
          p_changed, state.vst_preset_idx = r.ImGui_Combo(ctx, 'Quick Preset', state.vst_preset_idx, table.concat(p_labels, '\0') .. '\0')
          if p_changed and VST_PRESETS[state.vst_preset_idx + 1].fx_name ~= "" then
            state.custom_vst_name = VST_PRESETS[state.vst_preset_idx + 1].fx_name
          end

          local v_changed
          v_changed, state.custom_vst_name = r.ImGui_InputTextWithHint(ctx, 'VSTi Name', 'e.g. Vital, Surge XT, Serum, SubLab', state.custom_vst_name)
          changed, state.open_vst_ui_on_load = r.ImGui_Checkbox(ctx, 'Open Synth Floating Window on Load', state.open_vst_ui_on_load)

          r.ImGui_Spacing(ctx)
          if r.ImGui_Button(ctx, 'Load / Focus Custom VSTi on Selected Track', -1, 34) then
            load_custom_vsti_safely(nil, state.custom_vst_name)
          end
          r.ImGui_Spacing(ctx)
          r.ImGui_TextDisabled(ctx, "Tip: Set your synth to 1-voice Mono/Legato with ~40ms Glide so Drill/Trap slides bend smoothly.")
        end

        r.ImGui_EndTabItem(ctx)
      end

      if r.ImGui_BeginTabItem(ctx, 'Mix & Routing') then
        r.ImGui_Text(ctx, 'One-Click DAW Routing & Processing:')
        r.ImGui_Spacing(ctx)

        if r.ImGui_Button(ctx, '1-Click Kick -> 808 Sidechain (Ch 3/4 + ReaComp)', -1, 30) then
          setup_kick_sidechain()
        end
        r.ImGui_Spacing(ctx)

        local changed
        changed, state.sat_drive = r.ImGui_SliderDouble(ctx, 'Harmonic Saturation', state.sat_drive, 0.0, 0.85, '%.2f')
        if r.ImGui_Button(ctx, 'Insert Mix-Ready Chain (Saturation + ReaEQ + Mono)', -1, 30) then
          load_mix_ready_fx_chain()
        end

        r.ImGui_Spacing(ctx)
        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)

        if r.ImGui_Button(ctx, 'Freeze / Print 808 Track to Audio Stem', -1, 30) then
          freeze_808_to_stem()
        end

        r.ImGui_EndTabItem(ctx)
      end
      
      -- Pop Style
      r.PopStyleColor(ctx, 3)
      r.PopStyleVar(ctx, 2)
      
      r.ImGui_EndTabBar(ctx)
    end

    r.ImGui_Separator(ctx)
    r.ImGui_TextWrapped(ctx, state.status_msg)
    r.ImGui_End(ctx)
  end

  if open then
    r.defer(loop)
  else
    stop_audio_preview()
  end
end

r.defer(loop)
