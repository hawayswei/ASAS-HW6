# audio_out — where the sound files are

```
audio_out/
  peaches_16/                    <- parameter sweep (made by make_param_sweep.m)
    00_original/                 peaches_16_orig.wav  (reference, same gain as all sweep files)
    01_pitch_shift/              PS-12 PS-05 PS-02 PS+00 PS+02 PS+05 PS+12      (semitones)
    02_time_dilation/            ST0.500 ST0.667 ST0.800 ST1.000 ST1.250 ST1.500 ST2.000
    03_frame_rate/               FR010 FR020 FR030 FR040 FR060 FR080 FR120     (+ xnoise)
    04_LP_order/                 LP02 LP04 LP08 LP16 LP32
    05_numTracks/                K03 K06 K12 K24 K48                             (+ xnoise)
    index.csv                    one row per file: folder, parameter, value, part, all parameter values, duration, peak
    _earlier_tests/              older test files (different gain, do not compare with the sweep)
    _run_sn/                     future run_sn outputs
  sqam69_abba/                   same sweep, same folders and tags, for the music excerpt
                                 (EBU SQAM track 69 "ABBA", copied from HW2/69.flac;
                                 33 s, 44.1 kHz stereo -> 16 kHz mono; last ~5 s are digital silence;
                                 common gain 1.659)
  grid/                          blind-coded PEAQ grid (C01..C48, REF, SONLY); used by
                                 results/conditions.csv and the listening set -- do not move
```

## File names
`peaches_16_<TAG>_<PART>.wav`
- PART: `S` = sine part, `N` = LPC noise resynthesis, `SN` = S + N, `xnoise` = true residual x - y (only where it changes).
- TAG: the ONE parameter that differs from the baseline. All other parameters stay at
  **frameRate 40, numTracks 12, LP order 8, stretch 1.0, pitch 0, seed 1**.
- The baseline is copied into every folder (PS+00, ST1.000, FR040, LP08, K12), so each folder is a complete series.

## Things to know before listening
- All 106 sweep files and the original share ONE gain (0.904). Level differences between files are real.
- `04_LP_order`: the S files are identical (the LP order only affects the noise).
- `01_pitch_shift`: the N files are identical (the noise is never pitch-shifted).
- Pitch shift moves the formants too (no formant preservation), so large shifts sound like a chipmunk (+) or a monster (-).
- Time dilation changes the duration (0.5x = 1.57 s ... 2x = 6.28 s); pitch is unchanged.

Regenerate: `make_param_sweep('audio_in/peaches_16.wav')` in MATLAB (about 20 s).
