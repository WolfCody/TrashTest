//! Small allocation-free platform audio mixer exposed to the SDL C host.
//! The SDL device lock serializes render, tone, and reset calls.

const VOICE_COUNT: usize = 32;
const SAMPLE_RATE: f64 = 22_050.0;
const TAU: f64 = core::f64::consts::TAU;

#[derive(Clone, Copy)]
struct Voice {
    phase: f64,
    phase_step: f64,
    remaining: f64,
    total: f64,
    gain: f64,
    waveform: i32,
    active: bool,
}

impl Voice {
    const EMPTY: Self = Self {
        phase: 0.0,
        phase_step: 0.0,
        remaining: 0.0,
        total: 0.0,
        gain: 0.0,
        waveform: 0,
        active: false,
    };
}

static mut VOICES: [Voice; VOICE_COUNT] = [Voice::EMPTY; VOICE_COUNT];

/// Clear all voices. The caller must ensure the SDL audio callback is stopped or locked.
#[no_mangle]
pub extern "C" fn trash_audio_reset() {
    // Raw-pointer writes avoid creating a reference to mutable global state.
    let voices = core::ptr::addr_of_mut!(VOICES).cast::<Voice>();
    for index in 0..VOICE_COUNT {
        unsafe { voices.add(index).write(Voice::EMPTY) };
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct ToneParams {
    midi_note: i64,
    duration_ms: i64,
    volume: i64,
    waveform: i32,
}

impl ToneParams {
    fn normalize(midi_note: i64, duration_ms: i64, volume: i64, waveform: i64) -> Option<Self> {
        let volume = volume.clamp(0, 100);
        if volume == 0 {
            return None;
        }

        Some(Self {
            midi_note: midi_note.clamp(24, 108),
            duration_ms: duration_ms.clamp(24, 5_000),
            volume,
            waveform: waveform.clamp(0, 3) as i32,
        })
    }
}

/// Queue a tone. SDL_LockAudioDevice at the C boundary serializes this with rendering.
/// Parameter policy lives here so every host implementation has identical bounds.
#[no_mangle]
pub extern "C" fn trash_audio_tone(
    midi_note: i64,
    duration_ms: i64,
    volume: i64,
    waveform: i64,
) {
    let Some(params) = ToneParams::normalize(midi_note, duration_ms, volume, waveform) else {
        return;
    };

    let frequency = 440.0 * 2.0_f64.powf((params.midi_note as f64 - 69.0) / 12.0);
    let voices = core::ptr::addr_of_mut!(VOICES).cast::<Voice>();
    let mut selected = None;
    let mut shortest = f64::MAX;

    for index in 0..VOICE_COUNT {
        let voice = unsafe { &mut *voices.add(index) };
        if !voice.active {
            selected = Some(index);
            break;
        }
        if voice.remaining < shortest {
            shortest = voice.remaining;
            selected = Some(index);
        }
    }

    if let Some(index) = selected {
        let voice = unsafe { &mut *voices.add(index) };
        let total = params.duration_ms as f64 / 1_000.0;
        *voice = Voice {
            phase: 0.0,
            phase_step: frequency / SAMPLE_RATE,
            remaining: total,
            total,
            gain: (params.volume as f64 / 100.0) * 0.19,
            waveform: params.waveform,
            active: true,
        };
    }
}

/// Render signed 16-bit mono samples. The pointer is supplied by SDL and remains valid
/// for the duration of the callback. The SDL callback owns the audio-device lock.
#[no_mangle]
pub unsafe extern "C" fn trash_audio_render(output: *mut i16, sample_count: usize) {
    if output.is_null() {
        return;
    }
    let output = core::slice::from_raw_parts_mut(output, sample_count);
    let voices = core::ptr::addr_of_mut!(VOICES).cast::<Voice>();
    let sample_time = 1.0 / SAMPLE_RATE;

    for sample_out in output.iter_mut() {
        let mut mixed = 0.0;
        for index in 0..VOICE_COUNT {
            let voice = &mut *voices.add(index);
            if !voice.active {
                continue;
            }

            let phase = voice.phase;
            let sample = match voice.waveform {
                1 => 1.0 - 4.0 * (phase - 0.5).abs(),
                2 => 2.0 * phase - 1.0,
                3 => if phase < 0.46 { 1.0 } else { -1.0 },
                _ => (phase * TAU).sin(),
            };

            let elapsed = voice.total - voice.remaining;
            let attack = if elapsed < 0.012 { elapsed / 0.012 } else { 1.0 };
            let release = if voice.remaining < 0.115 {
                voice.remaining / 0.115
            } else {
                1.0
            };
            mixed += sample * voice.gain * attack.max(0.0) * release.max(0.0);

            voice.phase += voice.phase_step;
            if voice.phase >= 1.0 {
                voice.phase -= 1.0;
            }
            voice.remaining -= sample_time;
            if voice.remaining <= 0.0 {
                voice.active = false;
            }
        }

        // Soft limiting preserves headroom when many tones overlap.
        mixed /= 1.0 + mixed.abs();
        *sample_out = (mixed.clamp(-1.0, 1.0) * 32_767.0) as i16;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn tone_parameters_preserve_values_inside_the_supported_range() {
        assert_eq!(
            ToneParams::normalize(69, 500, 70, 2),
            Some(ToneParams {
                midi_note: 69,
                duration_ms: 500,
                volume: 70,
                waveform: 2,
            })
        );
    }

    #[test]
    fn tone_parameters_clamp_both_extremes() {
        assert_eq!(
            ToneParams::normalize(i64::MIN, i64::MIN, 1, i64::MIN),
            Some(ToneParams {
                midi_note: 24,
                duration_ms: 24,
                volume: 1,
                waveform: 0,
            })
        );
        assert_eq!(
            ToneParams::normalize(i64::MAX, i64::MAX, i64::MAX, i64::MAX),
            Some(ToneParams {
                midi_note: 108,
                duration_ms: 5_000,
                volume: 100,
                waveform: 3,
            })
        );
    }

    #[test]
    fn tone_parameters_drop_muted_or_negative_volume() {
        assert_eq!(ToneParams::normalize(69, 500, 0, 0), None);
        assert_eq!(ToneParams::normalize(69, 500, -1, 0), None);
        assert_eq!(ToneParams::normalize(69, 500, i64::MIN, 0), None);
    }

    #[test]
    fn tone_renders_samples_and_reset_mutes_the_bus() {
        trash_audio_reset();
        trash_audio_tone(69, 500, 100, 0);
        let mut samples = [0_i16; 256];
        unsafe { trash_audio_render(samples.as_mut_ptr(), samples.len()) };
        assert!(samples.iter().any(|sample| *sample != 0));

        trash_audio_reset();
        samples.fill(0);
        unsafe { trash_audio_render(samples.as_mut_ptr(), samples.len()) };
        assert!(samples.iter().all(|sample| *sample == 0));
    }
}


#[derive(Debug, PartialEq, Eq)]
enum RuntimePathError {
    Missing,
    WrongType,
    Empty,
}

impl RuntimePathError {
    #[cfg(all(feature = "aiwnios-runtime", target_os = "android"))]
    fn code(&self) -> i32 {
        match self {
            Self::Missing => 1,
            Self::WrongType => 2,
            Self::Empty => 3,
        }
    }
}

fn inspect_runtime_path(
    path: &std::path::Path,
    expect_directory: bool,
    require_nonempty: bool,
) -> Result<u64, RuntimePathError> {
    let metadata = std::fs::metadata(path).map_err(|_| RuntimePathError::Missing)?;
    if expect_directory {
        if !metadata.is_dir() {
            return Err(RuntimePathError::WrongType);
        }
    } else if !metadata.is_file() {
        return Err(RuntimePathError::WrongType);
    }
    if require_nonempty && metadata.len() == 0 {
        return Err(RuntimePathError::Empty);
    }
    Ok(metadata.len())
}

const AIWNIOS_GAME_SOURCE_PATHS: [&str; 8] = [
    "TrashSurvivors/src/00_types.HC",
    "TrashSurvivors/src/01_platform.HC",
    "TrashSurvivors/src/10_primitives.HC",
    "TrashSurvivors/src/15_run_director.HC",
    "TrashSurvivors/src/20_game.HC",
    "TrashSurvivors/src/30_render.HC",
    "TrashSurvivors/src/90_launcher.HC",
    "TrashSurvivors/src/99_entry.HC",
];

#[cfg(all(feature = "aiwnios-runtime", target_os = "android"))]
mod android_bootstrap {
    use super::{inspect_runtime_path, AIWNIOS_GAME_SOURCE_PATHS};
    use std::ffi::{CStr, CString};
    use std::fs::File;
    use std::os::raw::{c_char, c_int};
    use std::path::PathBuf;

    extern "C" {
        fn SDL_AndroidGetInternalStoragePath() -> *const c_char;
        fn AiwniosMain(argc: c_int, argv: *mut *mut c_char) -> c_int;
        fn SDL_Log(format: *const c_char, ...);
    }

    fn log(message: &str) {
        let Ok(message) = CString::new(message) else {
            return;
        };
        unsafe {
            SDL_Log(b"%s\0".as_ptr() as *const c_char, message.as_ptr());
        }
    }

    fn required_paths() -> impl Iterator<Item = (&'static str, bool, bool)> {
        [
            ("HCRT2.BIN", false, true),
            ("HCRT2.DBG.Z", false, true),
            ("Headers.HH", false, false),
            ("Src", true, false),
            ("Src/Headers.HH", false, false),
            ("Src/KernelA.HH", false, true),
            ("Src/CompilerA.HH", false, true),
            ("God", true, false),
            ("God/Vocab.DD", false, true),
            ("TrashSurvivors/AiwniosGameBoot.HC", false, true),
        ]
        .into_iter()
        .chain(
            AIWNIOS_GAME_SOURCE_PATHS.iter().copied().map(|path| (path, false, true)),
        )
    }

    #[no_mangle]
    pub extern "C" fn trash_run_aiwnios_game() -> c_int {
        log("AIWNIOS_STAGE=sdl_main_enter");
        let storage_ptr = unsafe { SDL_AndroidGetInternalStoragePath() };
        if storage_ptr.is_null() {
            log("Aiwnios runtime unavailable: Android internal storage path is missing");
            return 1;
        }

        let storage = unsafe { CStr::from_ptr(storage_ptr) }.to_string_lossy();
        if storage.is_empty() {
            log("Aiwnios runtime unavailable: Android internal storage path is empty");
            return 1;
        }

        let t_drive = PathBuf::from(storage.as_ref()).join("aiwnios").join("T");
        let hcrt_path = t_drive.join("HCRT2.BIN");
        let boot_path = t_drive.join("TrashSurvivors").join("AiwniosGameBoot.HC");
        log(&format!("AIWNIOS_STAGE=storage_path path={storage}"));
        log(&format!("AIWNIOS_STAGE=t_drive path={}", t_drive.display()));

        for (relative_path, directory, nonempty) in required_paths() {
            let path = t_drive.join(relative_path);
            match inspect_runtime_path(&path, directory, nonempty) {
                Ok(size) => log(&format!(
                    "AIWNIOS_STAGE=asset_check_ok path={} size={size}",
                    path.display()
                )),
                Err(error) => {
                    log(&format!(
                        "AIWNIOS_STAGE=asset_check_failed path={} code={}",
                        path.display(),
                        error.code()
                    ));
                    log("AIWNIOS_STAGE=asset_validation_failed");
                    return 3;
                }
            }
        }

        if File::open(&hcrt_path).is_err() {
            log(&format!(
                "AIWNIOS_STAGE=hcrt_open_failed path={}",
                hcrt_path.display()
            ));
            return 4;
        }
        log("AIWNIOS_STAGE=hcrt_open_ok");

        if File::open(&boot_path).is_err() {
            log(&format!(
                "AIWNIOS_STAGE=boot_open_failed path={}",
                boot_path.display()
            ));
            return 5;
        }
        log("AIWNIOS_STAGE=boot_open_ok");

        let Ok(drive_arg) = CString::new(t_drive.to_string_lossy().as_bytes()) else {
            log("Aiwnios T: drive path contains an invalid NUL byte");
            return 1;
        };
        let mut arguments = vec![
            CString::new("aiwnios").unwrap(),
            CString::new("-d").unwrap(),
            CString::new("-c").unwrap(),
            CString::new("-t").unwrap(),
            drive_arg,
            CString::new("T:/TrashSurvivors/AiwniosGameBoot.HC").unwrap(),
        ];
        let mut argv: Vec<*mut c_char> = arguments
            .iter_mut()
            .map(|argument| argument.as_ptr() as *mut c_char)
            .collect();
        argv.push(std::ptr::null_mut());

        log(&format!("AIWNIOS_STAGE=runtime_call argc=6 drive={}", t_drive.display()));
        let result = unsafe { AiwniosMain(6, argv.as_mut_ptr()) };
        log(&format!("AIWNIOS_STAGE=runtime_return exit_code={result}"));
        result
    }

}

#[cfg(test)]
mod runtime_path_tests {
    #[test]
    fn android_asset_manifest_covers_every_holyc_boot_include() {
        let boot = include_str!("../../../../../runtime/AiwniosGameBoot.HC");
        let included: Vec<&str> = boot
            .lines()
            .filter_map(|line| {
                line.trim()
                    .strip_prefix("#include \"T:/")
                    .and_then(|path| path.strip_suffix('"'))
                    .filter(|path| path.starts_with("TrashSurvivors/src/"))
            })
            .collect();

        assert_eq!(included.len(), AIWNIOS_GAME_SOURCE_PATHS.len());
        for source in &included {
            assert!(
                AIWNIOS_GAME_SOURCE_PATHS.contains(source),
                "HolyC boot source is not in the Android asset manifest: {source}"
            );
        }
        for source in AIWNIOS_GAME_SOURCE_PATHS {
            assert!(
                included.contains(&source),
                "Android asset manifest contains a source not loaded by the boot file: {source}"
            );
        }
    }

    use super::{inspect_runtime_path, RuntimePathError, AIWNIOS_GAME_SOURCE_PATHS};
    use std::fs;
    use std::sync::atomic::{AtomicUsize, Ordering};

    static NEXT_DIRECTORY: AtomicUsize = AtomicUsize::new(0);

    #[test]
    fn aiwnios_runtime_paths_require_the_expected_type_and_content() {
        let root = std::env::temp_dir().join(format!(
            "trash-aiwnios-path-check-{}-{}",
            std::process::id(),
            NEXT_DIRECTORY.fetch_add(1, Ordering::Relaxed)
        ));
        let directory = root.join("directory");
        fs::create_dir_all(&directory).unwrap();

        let empty_file = root.join("empty.bin");
        fs::write(&empty_file, b"").unwrap();

        let data_file = root.join("runtime.bin");
        fs::write(&data_file, b"HCRT runtime").unwrap();

        assert!(matches!(inspect_runtime_path(&directory, true, false), Ok(_)));
        assert_eq!(inspect_runtime_path(&data_file, false, true), Ok(12));
        assert_eq!(
            inspect_runtime_path(&empty_file, false, true),
            Err(RuntimePathError::Empty)
        );
        assert_eq!(
            inspect_runtime_path(&data_file, true, false),
            Err(RuntimePathError::WrongType)
        );
        assert_eq!(
            inspect_runtime_path(&root.join("missing.bin"), false, false),
            Err(RuntimePathError::Missing)
        );

        fs::remove_dir_all(root).unwrap();
    }
}
