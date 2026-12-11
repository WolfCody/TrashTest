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

/// Queue a tone. SDL_LockAudioDevice at the C boundary serializes this with rendering.
#[no_mangle]
pub extern "C" fn trash_audio_tone(
    midi_note: i64,
    duration_ms: i64,
    volume: i64,
    waveform: i64,
) {
    let midi_note = midi_note.clamp(24, 108);
    let duration_ms = duration_ms.clamp(24, 5_000);
    let volume = volume.clamp(0, 100);
    let waveform = waveform.clamp(0, 3) as i32;
    if volume == 0 {
        return;
    }

    let frequency = 440.0 * 2.0_f64.powf((midi_note as f64 - 69.0) / 12.0);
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
        let total = duration_ms as f64 / 1_000.0;
        *voice = Voice {
            phase: 0.0,
            phase_step: frequency / SAMPLE_RATE,
            remaining: total,
            total,
            gain: (volume as f64 / 100.0) * 0.19,
            waveform,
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
