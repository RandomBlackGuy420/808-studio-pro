-- @description 808 Studio Pro - All-Genre Bassline Workstation
-- @version 2.5
-- @author Custom REAPER Workstation

local r = reaper
if not ImVec4 then
  function ImVec4(red, green, blue, alpha)
    if r.ImGui_ColorConvertDouble4ToU32 then
      return r.ImGui_ColorConvertDouble4ToU32(red, green, blue, alpha)
    end
    local function c(v) return math.max(0, math.min(255, math.floor(v * 255 + 0.5))) end
    return (c(red) << 24) | (c(green) << 16) | (c(blue) << 8) | c(alpha)
  end
end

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

local function get_or_create_808_track()
  local sel = r.GetSelectedTrack(0, 0)
  if sel then return sel end
  for i = 0, r.CountTracks(0) - 1 do
    local cand = r.GetTrack(0, i)
    local _, nm = r.GetTrackName(cand)
    if nm:lower():find('808', 1, true) then
      r.SetOnlyTrackSelected(cand)
      return cand
    end
  end
  local idx = r.CountTracks(0)
  r.InsertTrackAtIndex(idx, true)
  local created = r.GetTrack(0, idx)
  r.GetSetMediaTrackInfo_String(created, 'P_NAME', '808', true)
  r.SetMediaTrackInfo_Value(created, 'I_RECARM', 1)
  r.SetMediaTrackInfo_Value(created, 'I_RECINPUT', 6112)
  r.SetMediaTrackInfo_Value(created, 'I_RECMON', 1)
  r.SetOnlyTrackSelected(created)
  return created
end

local function setup_native_sub_synth(track)
  if not track then
    track = get_or_create_808_track()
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
  local tr = get_or_create_808_track()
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
    track = get_or_create_808_track()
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
  if r.JS_Dialog_BrowseForFolder then
    local retval, folder = r.JS_Dialog_BrowseForFolder("Select 808 Sample Folder", state.current_dir)
    if retval == 1 and folder and folder ~= "" then
      scan_directory(folder)
      return
    end
  end
  local ok, picked = r.GetUserFileNameForRead(state.current_dir .. SEP, "Select any WAV file inside your 808 folder", "wav")
  if ok and picked and picked ~= "" then
    local dir = picked:match("^(.*)[\\/][^\\/]+$")
    if dir and dir ~= "" then scan_directory(dir) end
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

local function set_rs5k_param_by_name(track, fx_idx, target_name, norm_val)
  local num_params = r.TrackFX_GetNumParams(track, fx_idx)
  local needle = target_name:lower()
  for p = 0, num_params - 1 do
    local _, pname = r.TrackFX_GetParamName(track, fx_idx, p, "")
    if pname:lower():find(needle, 1, true) then
      r.TrackFX_SetParamNormalized(track, fx_idx, p, norm_val)
      return p
    end
  end
  return -1
end

local function auto_tune_rs5k(track, explicit_file)
  if not track then
    track = get_or_create_808_track()
    if not track then
      state.status_msg = "Could not create or select an 808 track."
      return
    end
  end

  r.Undo_BeginBlock()
  state.engine_mode = 0

  local rs5k_idx = find_fx_by_substring(track, "reasamplomatic")
  if rs5k_idx == -1 then
    rs5k_idx = r.TrackFX_AddByName(track, "VSTi: ReaSamplOmatic5000 (Cockos)", false, -1)
    if rs5k_idx == -1 then
      rs5k_idx = r.TrackFX_AddByName(track, "ReaSamplOmatic5000", false, -1)
    end
  end

  if rs5k_idx == -1 then
    state.status_msg = "Error: ReaSamplOmatic5000 not found in REAPER FX."
    r.Undo_EndBlock("Auto-Tune 808 in RS5K", -1)
    return
  end

  if (not explicit_file or explicit_file == "") and state.selected_file_idx and state.selected_file_idx > 0 and state.dir_files[state.selected_file_idx] then
    explicit_file = state.current_dir .. SEP .. state.dir_files[state.selected_file_idx]
  end

  if explicit_file and explicit_file ~= "" then
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "FILE0", explicit_file)
    r.TrackFX_SetNamedConfigParm(track, rs5k_idx, "DONE", "")
  end

  -- Set RS5K parameters accurately by parameter name:
  set_rs5k_param_by_name(track, rs5k_idx, "note range start", 0.0) -- Note start = 0
  set_rs5k_param_by_name(track, rs5k_idx, "note range end", 1.0)   -- Note end = 127
  set_rs5k_param_by_name(track, rs5k_idx, "mode", 1.0)             -- Note (Semitone shifted)
  set_rs5k_param_by_name(track, rs5k_idx, "obey note-offs", 1.0)   -- Obey note-offs = On
  set_rs5k_param_by_name(track, rs5k_idx, "pitch@start", 0.5)      -- 0.0 st default
  set_rs5k_param_by_name(track, rs5k_idx, "pitch@end", 0.5)        -- 0.0 st default

  local ok, file_path = r.TrackFX_GetNamedConfigParm(track, rs5k_idx, "FILE0")
  if not ok or file_path == "" then
    r.TrackFX_Show(track, rs5k_idx, 3)
    state.status_msg = "RS5K inserted! Select an 808 sample to load & auto-tune."
    r.Undo_EndBlock("Insert RS5K", -1)
    return
  end

  local fname = file_path:match("([^/\\]+)$") or ""
  local padded_fname = " " .. fname .. " "
  local tag_note = padded_fname:match("[%s_%-%[](%a#?b?)[%d]?[%s_%-%.%]]")
  local detected_midi = nil

  if tag_note and NOTE_TO_SEMI and NOTE_TO_SEMI[tag_note] then
    detected_midi = 36 + NOTE_TO_SEMI[tag_note]
  elseif detect_wav_pitch_hz then
    local hz = detect_wav_pitch_hz(file_path)
    if hz and hz > 20 and hz < 500 then
      detected_midi = math.floor(69 + 12 * (math.log(hz / 440.0) / math.log(2)) + 0.5)
    end
  end

  if detected_midi then
    local semi_offset = 60 - detected_midi
    while semi_offset > 12 do semi_offset = semi_offset - 12 end
    while semi_offset < -12 do semi_offset = semi_offset + 12 end
    local norm_pitch = math.max(0.0, math.min(1.0, 0.5 + (semi_offset / 160.0)))
    set_rs5k_param_by_name(track, rs5k_idx, "pitch@start", norm_pitch)
    local note_label = NOTE_NAMES[(detected_midi % 12) + 1] or "?"
    state.status_msg = string.format("Loaded '%s' into RS5K (Detected %s, offset %+d st)!", fname, note_label, semi_offset)
  else
    state.status_msg = string.format("Loaded '%s' into RS5K (Note Semitone mode, 0-127)!", fname)
  end

  r.TrackFX_Show(track, rs5k_idx, 3)
  r.Undo_EndBlock("Load & Auto-Tune 808 in RS5K", -1)
end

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
  local tr = get_or_create_808_track()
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
  local bass_tr = get_or_create_808_track()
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
  local tr = get_or_create_808_track()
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
  local tr = get_or_create_808_track()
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

state.detected_bpm = state.detected_bpm or 0
state.use_audio_groove = state.use_audio_groove or false
state.extracted_groove = state.extracted_groove or {}

local function find_reference_track_item()
  local sel_tr = r.GetSelectedTrack(0, 0)
  if sel_tr then
    local _, tname = r.GetTrackName(sel_tr)
    if not tostring(tname or ""):lower():find("808", 1, true) and r.CountTrackMediaItems(sel_tr) > 0 then
      local it = r.GetTrackMediaItem(sel_tr, 0)
      local tk = it and r.GetActiveTake(it) or nil
      if tk then return it, tk, tostring(tname or "Selected Track") end
    end
  end
  local keywords = {"kick", "drum", "break", "perc", "snare", "loop", "melody"}
  for _, kw in ipairs(keywords) do
    for i = 0, r.CountTracks(0) - 1 do
      local tr = r.GetTrack(0, i)
      local _, tname = r.GetTrackName(tr)
      local low = tostring(tname or ""):lower()
      if low:find(kw, 1, true) and not low:find("808", 1, true) and r.CountTrackMediaItems(tr) > 0 then
        local it = r.GetTrackMediaItem(tr, 0)
        local tk = it and r.GetActiveTake(it) or nil
        if tk then return it, tk, tostring(tname or "Track") end
      end
    end
  end
  for i = 0, r.CountTracks(0) - 1 do
    local tr = r.GetTrack(0, i)
    local _, tname = r.GetTrackName(tr)
    if not tostring(tname or ""):lower():find("808", 1, true) and r.CountTrackMediaItems(tr) > 0 then
      local it = r.GetTrackMediaItem(tr, 0)
      local tk = it and r.GetActiveTake(it) or nil
      if tk then return it, tk, tostring(tname or "Track") end
    end
  end
  return nil, nil, ""
end

local function detect_loop_bpm()
  local item, take, tname = find_reference_track_item()
  if not item or not take then
    state.status_msg = string.format("Project BPM is %d BPM (Add an audio loop track to auto-detect).", math.floor(r.Master_GetTempo() + 0.5))
    return
  end
  if r.TakeIsMIDI(take) then
    state.status_msg = string.format("'%s' is MIDI Ã¢â‚¬â€ using Project BPM (%d BPM).", tname, math.floor(r.Master_GetTempo() + 0.5))
    return
  end

  local src = r.GetMediaItemTake_Source(take)
  local raw_path = src and r.GetMediaSourceFileName(src, "") or ""
  local full_path = tostring(raw_path or "")
  local fname = full_path:match("([^/\\]+)$") or tostring(tname or "")
  local tag = fname:lower():match("(%d%d%d?)%s*bpm") or fname:match("[_%-%s](%d%d%d?)[_%-%s%.]")
  local bpm = tonumber(tag)

  if not (bpm and bpm >= 65 and bpm <= 200) and src then
    bpm = nil
    local sr = r.GetMediaSourceSampleRate(src)
    if not sr or sr <= 0 then sr = 44100 end
    local ch = math.max(1, r.GetMediaSourceNumChannels(src) or 1)
    local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
    local len = math.min(10.0, r.GetMediaItemInfo_Value(item, "D_LENGTH"))
    local hop = math.max(64, math.floor(sr * 0.01))
    local acc = r.CreateTakeAudioAccessor(take)
    if acc then
      local env, buf, prev = {}, r.new_array(hop * ch), 0.0
      for off = 0, math.floor(len * sr) - hop, hop do
        buf.clear()
        r.GetAudioAccessorSamples(acc, sr, ch, pos + (off / sr), hop, buf)
        local sum = 0.0
        for s = 1, hop * ch, ch do
          local v = buf[s] or 0.0
          sum = sum + v * v
        end
        local rms = math.sqrt(sum / hop)
        table.insert(env, math.max(0.0, rms - prev))
        prev = rms
      end
      r.DestroyAudioAccessor(acc)
      local best_lag, best_score = 0, -1
      local max_lag = math.min(math.floor(#env / 2), math.floor(6000 / 75))
      for lag = math.floor(6000 / 175), max_lag do
        local sc = 0.0
        for i = 1, #env - lag do sc = sc + env[i] * env[i + lag] end
        if sc > best_score then best_score, best_lag = sc, lag end
      end
      if best_lag > 0 then bpm = math.floor((6000.0 / best_lag) + 0.5) end
    end
  end

  if bpm and bpm >= 65 and bpm <= 200 then
    state.detected_bpm = bpm
    r.Undo_BeginBlock()
    r.SetCurrentBPM(0, bpm, true)
    r.UpdateTimeline()
    r.Undo_EndBlock("Sync Project BPM to Loop", -1)
    state.status_msg = string.format("Synced Project BPM to %d BPM (from '%s')!", bpm, tname)
  else
    state.status_msg = string.format("Kept Project BPM at %d BPM.", math.floor(r.Master_GetTempo() + 0.5))
  end
end

local function extract_audio_groove()
  local item, take, tname = find_reference_track_item()
  if not item or not take then
    state.status_msg = "No Kick, Drum, or Loop track found to extract groove from."
    return
  end
  local item_pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local item_len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
  local start_qn = r.TimeMap2_timeToQN(0, item_pos)
  local end_qn = r.TimeMap2_timeToQN(0, item_pos + item_len)
  local total_steps = math.min(64, math.max(16, math.floor((end_qn - start_qn) * 4 + 0.5)))
  local groove = {}

  if r.TakeIsMIDI(take) then
    local _, cnt = r.MIDI_CountEvts(take)
    for i = 0, cnt - 1 do
      local _, _, muted, spPQ = r.MIDI_GetNote(take, i)
      if not muted then
        local qn = r.TimeMap2_timeToQN(0, r.MIDI_GetProjTimeFromPPQPos(take, spPQ)) - start_qn
        if qn >= 0 and qn < (total_steps * 0.25) then
          table.insert(groove, { step_qn = qn, offset_qn = 0.0, strength = 1.0 })
        end
      end
    end
  else
    local src = r.GetMediaItemTake_Source(take)
    local sr = src and r.GetMediaSourceSampleRate(src) or 44100
    if not sr or sr <= 0 then sr = 44100 end
    local ch = math.max(1, (src and r.GetMediaSourceNumChannels(src)) or 1)
    local acc = r.CreateTakeAudioAccessor(take)
    if acc then
      local energies, offsets, max_e = {}, {}, 0.0
      for s = 0, total_steps - 1 do
        local c_qn = start_qn + (s * 0.25)
        local ws = r.TimeMap2_QNToTime(0, math.max(start_qn, c_qn - 0.09))
        local we = r.TimeMap2_QNToTime(0, math.min(end_qn, c_qn + 0.09))
        local ns = math.max(16, math.floor((we - ws) * sr))
        local buf = r.new_array(ns * ch)
        buf.clear()
        r.GetAudioAccessorSamples(acc, sr, ch, ws, ns, buf)
        local pk, pidx = 0.0, 0
        for i = 0, ns - 1 do
          local v = math.abs(buf[i * ch + 1] or 0.0)
          if v > pk then pk, pidx = v, i end
        end
        energies[s + 1] = pk
        offsets[s + 1] = r.TimeMap2_timeToQN(0, ws + (pidx / sr)) - c_qn
        if pk > max_e then max_e = pk end
      end
      r.DestroyAudioAccessor(acc)
      for s = 1, total_steps do
        if energies[s] >= max_e * 0.30 then
          table.insert(groove, { step_qn = (s - 1) * 0.25, offset_qn = offsets[s], strength = energies[s] / math.max(1e-6, max_e) })
        end
      end
    end
  end

  state.extracted_groove = groove
  state.groove_loop_steps = total_steps
  state.use_audio_groove = (#groove > 0)
  state.status_msg = string.format("Extracted %d groove hits from '%s' (Groove Sync ON)!", #groove, tname)
end
local function draw_piano_roll_preview()
  local dl = r.ImGui_GetWindowDrawList(ctx)
  local px, py = r.ImGui_GetCursorScreenPos(ctx)
  local w = r.ImGui_GetContentRegionAvail(ctx)
  local h = 76
  r.ImGui_DrawList_AddRectFilled(dl, px, py, px + w, py + h, 0x10131CFF, 4.0)
  r.ImGui_DrawList_AddRect(dl, px, py, px + w, py + h, 0x2D3548FF, 4.0)

  local total_qn = math.max(4, (state.bars or 4) * 4)
  for b = 0, total_qn do
    local x = px + (b / total_qn) * w
    local col = (b % 4 == 0) and 0x45506BFF or 0x1E2433FF
    r.ImGui_DrawList_AddLine(dl, x, py, x, py + h, col, 1.0)
  end

  if state.preview_notes and #state.preview_notes > 0 then
    local min_p, max_p = 127, 0
    for _, n in ipairs(state.preview_notes) do
      if n.pitch < min_p then min_p = n.pitch end
      if n.pitch > max_p then max_p = n.pitch end
    end
    local span = math.max(12, (max_p - min_p) + 4)
    for _, n in ipairs(state.preview_notes) do
      local nx1 = px + (n.qn_s / total_qn) * w + 1
      local nx2 = math.max(nx1 + 3, px + ((n.qn_s + n.dur) / total_qn) * w - 1)
      local norm_y = (n.pitch - (min_p - 2)) / span
      local ny = py + h - 8 - (norm_y * (h - 16))
      local col = n.is_slide and 0x38BDF8FF or 0xF97316FF
      r.ImGui_DrawList_AddRectFilled(dl, nx1, ny - 3, nx2, ny + 3, col, 2.0)
    end
  end
  r.ImGui_Dummy(ctx, w, h)
end

local function generate_808_pattern()
  r.Undo_BeginBlock()
  local tr = get_or_create_808_track()
  if not tr then
    state.status_msg = "Could not find or create an 808 track!"
    r.Undo_EndBlock("808 Gen Failed", -1)
    return
  end

  -- Auto-insert RS5K on the 808 track if no instrument is present yet
  if r.TrackFX_GetInstrument(tr) == -1 and state.engine_mode == 0 then
    auto_tune_rs5k(tr)
  end

  local cursor = r.GetCursorPosition()
  local end_time = r.TimeMap2_QNToTime(0, r.TimeMap2_timeToQN(0, cursor) + (state.bars * 4))
  local take = nil
  local target_item = nil

  for i = 0, r.CountTrackMediaItems(tr) - 1 do
    local cand = r.GetTrackMediaItem(tr, i)
    local tk = r.GetActiveTake(cand)
    local pos = r.GetMediaItemInfo_Value(cand, "D_POSITION")
    if tk and r.TakeIsMIDI(tk) and math.abs(pos - cursor) < 0.05 then
      target_item = cand
      take = tk
      break
    end
  end

  if not take then
    target_item = r.CreateNewMIDIItemInProj(tr, cursor, end_time, false)
    take = r.GetActiveTake(target_item)
  end

  r.SelectAllMediaItems(0, false)
  r.SetMediaItemSelected(target_item, true)

  local item_start = r.GetMediaItemInfo_Value(target_item, "D_POSITION")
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
    if state.use_audio_groove and state.extracted_groove and #state.extracted_groove > 0 then
      local loop_qn = (state.groove_loop_steps or 16) * 0.25
      local reps = math.max(1, math.ceil(total_qn / loop_qn))
      for rep = 0, reps - 1 do
        for _, ghit in ipairs(state.extracted_groove) do
          if ghit.step_qn == 0 or math.random() <= state.density then
            local qn = (rep * loop_qn) + ghit.step_qn + ghit.offset_qn
            if qn >= 0 and qn < total_qn and not state.locked_beats[math.floor(qn)] then
              table.insert(hit_positions, qn)
            end
          end
        end
      end
    elseif state.use_kick_sync then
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
        local degree, oct = 1, 0
        local vel = is_downbeat and 120 or math.random(96, 114)

        if state.harmony_mode == 1 then
          degree = state.locked_degree
          if state.allow_chord_octaves and not is_downbeat and math.random() < genre.oct_prob then oct = 1 end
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
    local s_ppq = r.MIDI_GetPPQPosFromProjTime(take, r.TimeMap2_QNToTime(0, item_start_qn + n.qn_s))
    local e_ppq = r.MIDI_GetPPQPosFromProjTime(take, r.TimeMap2_QNToTime(0, item_start_qn + n.qn_s + n.dur))
    r.MIDI_InsertNote(take, false, false, s_ppq, e_ppq, 0, n.pitch, n.vel, true)
  end
  r.MIDI_Sort(take)
  r.UpdateArrange()
  state.preview_notes = new_notes
  if state.auto_open_midi_editor then
    r.Main_OnCommand(40153, 0)
  end
  local src_tag = state.use_audio_groove and "Groove-Locked" or genre.name
  state.status_msg = string.format("Generated %s 808 Pattern (%d BPM)!", src_tag, math.floor(r.Master_GetTempo() + 0.5))
  r.Undo_EndBlock("Generate 808 Pattern", -1)
end
local function loop()
  r.ImGui_SetNextWindowSize(ctx, 510, 650, r.ImGui_Cond_FirstUseEver())
  local visible, open = r.ImGui_Begin(ctx, '808 Studio Pro - All-Genre Workstation', true)

  if visible then
    if r.ImGui_Button(ctx, 'Detect Loop BPM', 120, 26) then detect_loop_bpm() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, 'Detect Key', 85, 26) then auto_detect_loop_key() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, 'Extract Groove', 105, 26) then extract_audio_groove() end
    r.ImGui_SameLine(ctx)
    if r.ImGui_Button(ctx, 'Auto-Tune 808', 115, 26) then auto_tune_rs5k() end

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

        r.ImGui_Separator(ctx)
        changed, state.bars = r.ImGui_SliderInt(ctx, 'Pattern Bars', state.bars, 1, 8)
        changed, state.base_octave = r.ImGui_SliderInt(ctx, 'Base Octave', state.base_octave, 1, 3)
        changed, state.gate_pct = r.ImGui_SliderInt(ctx, 'Note Gate / Length (%)', state.gate_pct, 15, 100)
        changed, state.density = r.ImGui_SliderDouble(ctx, 'Bounce Density', state.density, 0.25, 1.0, '%.2f')
        changed, state.pocket_ms = r.ImGui_SliderInt(ctx, 'Groove Pocket (ms)', state.pocket_ms, -20, 25)

        r.ImGui_Separator(ctx)
        changed, state.use_audio_groove = r.ImGui_Checkbox(ctx, 'Sync to Track Groove', state.use_audio_groove)
        r.ImGui_SameLine(ctx)
        changed, state.use_kick_sync = r.ImGui_Checkbox(ctx, 'Sync to "Kick" MIDI', state.use_kick_sync)
        r.ImGui_SameLine(ctx)
        changed, state.use_euclidean = r.ImGui_Checkbox(ctx, 'Euclidean', state.use_euclidean)
        r.ImGui_SameLine(ctx)
        changed, state.auto_open_midi_editor = r.ImGui_Checkbox(ctx, 'Auto-Open Piano Roll', state.auto_open_midi_editor)

        if state.use_euclidean then
          changed, state.euclid_hits = r.ImGui_SliderInt(ctx, 'Hits', state.euclid_hits, 2, 16)
          changed, state.euclid_steps = r.ImGui_SliderInt(ctx, 'Steps', state.euclid_steps, 4, 16)
        end

        r.ImGui_Spacing(ctx)
        draw_piano_roll_preview()

        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'GENERATE / MUTATE IN PIANO ROLL', -1, 34) then
          math.randomseed(os.time() + math.floor(r.time_precise() * 1000))
          generate_808_pattern()
        end

        if r.ImGui_Button(ctx, 'Sync Edits from Piano Roll', 235, 24) then sync_notes_from_piano_roll() end
        r.ImGui_SameLine(ctx)
        if r.ImGui_Button(ctx, 'Clear Beat Locks', 235, 24) then state.locked_beats = {} end

        r.ImGui_EndTabItem(ctx)
      end
      if r.ImGui_BeginTabItem(ctx, 'Sound Engine & 808s') then
        local changed
        changed, state.engine_mode = r.ImGui_Combo(ctx, 'Active Engine', state.engine_mode,
          'RS5K One-Shot Sampler (Auto-Tuned)\0Native 808 Sub-Synth Rack (No Samples Needed)\0Custom 3rd-Party VSTi / Sampler\0')
        r.ImGui_Separator(ctx)

        if state.engine_mode == 0 then
          if SEP == "\\" then
            local drives = {}
            local cur_drive = (state.current_dir:match("^([A-Za-z]:)") or "C:"):upper() .. "\\"
            local cur_idx = 0
            for b = 67, 90 do
              local dl = string.char(b) .. ":\\"
              if r.EnumerateFiles(dl, 0) or r.EnumerateSubdirectories(dl, 0) then
                table.insert(drives, dl)
                if dl == cur_drive then cur_idx = #drives - 1 end
              end
            end
            if #drives > 0 then
              r.ImGui_SetNextItemWidth(ctx, 75)
              local d_changed, new_idx = r.ImGui_Combo(ctx, '##drive_pick', cur_idx, table.concat(drives, '\0') .. '\0')
              if d_changed and drives[new_idx + 1] then
                scan_directory(drives[new_idx + 1])
                save_load_browser_state()
              end
              r.ImGui_SameLine(ctx)
            end
          end

          if r.ImGui_Button(ctx, 'Up', 36, 24) then
            scan_directory(parent_dir(state.current_dir))
            save_load_browser_state()
          end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Project Dir', 85, 24) then
            local proj = r.GetProjectPath("")
            if proj ~= "" then scan_directory(proj) end
          end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Browse...', 80, 24) then
            browse_to_folder()
            save_load_browser_state()
          end
          r.ImGui_SameLine(ctx)
          if r.ImGui_Button(ctx, 'Stop Preview', 95, 24) then stop_audio_preview() end

          r.ImGui_SetNextItemWidth(ctx, -1)
          local p_changed, new_path = r.ImGui_InputTextWithHint(ctx, '##path_input', 'Paste folder path & press Enter...', state.current_dir, r.ImGui_InputTextFlags_EnterReturnsTrue())
          if p_changed and new_path ~= "" then
            scan_directory(new_path)
            save_load_browser_state()
          end

          r.ImGui_SetNextItemWidth(ctx, -1)
          local s_changed
          s_changed, state.search_query = r.ImGui_InputTextWithHint(ctx, '##search_808', 'Filter folders & 808 samples...', state.search_query or "")

          local t_changed
          t_changed, state.auto_preview = r.ImGui_Checkbox(ctx, 'Auto-Preview on Click', state.auto_preview)
          r.ImGui_SameLine(ctx)
          t_changed, state.auto_tune_on_load = r.ImGui_Checkbox(ctx, 'Auto-Tune on Load', state.auto_tune_on_load)

          local child_flags = r.ImGui_ChildFlags_Borders and r.ImGui_ChildFlags_Borders() or 1
          if r.ImGui_BeginChild(ctx, 'ExplorerList', -1, 230, child_flags) then
            local q = (state.search_query or ""):lower()
            for _, folder in ipairs(state.dir_folders) do
              if q == "" or folder:lower():find(q, 1, true) then
                if r.ImGui_Selectable(ctx, '[DIR] ' .. folder, false) then
                  scan_directory(state.current_dir .. SEP .. folder)
                  save_load_browser_state()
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
                  save_load_browser_state()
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
              save_load_browser_state()
            else
              state.status_msg = "Click an 808 sample in the list first."
            end
          end

        elseif state.engine_mode == 1 then
          local synth_names = {}
          for _, sp in ipairs(SYNTH_PRESETS) do table.insert(synth_names, sp.name) end
          changed, state.synth_preset_idx = r.ImGui_Combo(ctx, 'Sub-Synth Character', state.synth_preset_idx, table.concat(synth_names, '\0') .. '\0')
          r.ImGui_Spacing(ctx)
          if r.ImGui_Button(ctx, 'Load / Update Native 808 Sub-Synth Rack', -1, 32) then setup_native_sub_synth() end

        elseif state.engine_mode == 2 then
          r.ImGui_SetNextItemWidth(ctx, -1)
          changed, state.custom_vsti_name = r.ImGui_InputTextWithHint(ctx, '##custom_vsti', 'Enter VSTi name (e.g. SubLab, Serum, Vital)...', state.custom_vsti_name or "")
          r.ImGui_Spacing(ctx)
          if r.ImGui_Button(ctx, 'Insert Custom VSTi on 808 Track', -1, 32) then load_custom_vsti_safely(nil, state.custom_vsti_name) end
        end

        r.ImGui_EndTabItem(ctx)
      end

      if r.ImGui_BeginTabItem(ctx, 'Mix & Routing') then
        local changed
        changed, state.duck_db = r.ImGui_SliderDouble(ctx, 'Kick Sidechain Ducking (dB)', state.duck_db, -18.0, 0.0, '%.1f dB')
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'Route Kick -> 808 Sidechain (ReaComp)', -1, 30) then setup_kick_sidechain() end
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'Insert Mix-Ready Chain (Saturation + ReaEQ + Mono)', -1, 30) then load_mix_ready_fx_chain() end
        r.ImGui_Spacing(ctx)
        r.ImGui_Separator(ctx)
        r.ImGui_Spacing(ctx)
        if r.ImGui_Button(ctx, 'Freeze / Print 808 Track to Audio Stem', -1, 30) then freeze_808_to_stem() end
        r.ImGui_EndTabItem(ctx)
      end

      r.ImGui_EndTabBar(ctx)
    end

    r.ImGui_Separator(ctx)
    r.ImGui_TextWrapped(ctx, state.status_msg)
    r.ImGui_End(ctx)
  end

  if open then r.defer(loop) else stop_audio_preview() end
end

r.defer(loop)
