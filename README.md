# ASAS HW6 — Sine + Noise decomposition toolkit (MATLAB)

Decompose a sound into Sine + Noise (Lec 7 p.4/6/7), resynthesize it (with optional time stretch and pitch shift), run a parameter grid, compute PEAQ ODG, run a blind RAB listening test (SDG) and analyze the results.

Tested with MATLAB R2025b. It needs the Signal Processing Toolbox (lpc, resample, spectrogram) and the Statistics and Machine Learning Toolbox (only for tinv / Spearman in analyze_results). Design choices are listed in `ASSUMPTIONS.md`.

## Quick start
```matlab
cd C:\Users\judy\Documents\MATLAB\ASAS\HW6
setup_paths          % once per MATLAB session (every top-level function also calls it)
demo                 % end-to-end on audio_in/peaches_16.wav, about 1 minute
```

## Folder layout
```
HW6/
  run_sn.m  run_grid.m  run_peaq.m  make_listening_set.m  rab_session.m  analyze_results.m  demo.m
  src/S_team/   sine_analysis, form_trajectories, sine_sum_frames, sine_synthesis, decompose
  src/N_team/   noise_analysis, noise_synthesis, check_noise_level
  src/shared/   load_input, default_params, frame_params, sn_process, mp5_encode/decode,
                write_common_gain, plot_sn_spectrograms, read/merge_conditions, fit_length, hw6_root
  src/prof/     professor's files, unchanged copies
  src/peaq/     peaq_odg (wrapper), PQevalAudioODG (adapted copy) + small shims
  third_party/PQevalAudio-v1r0/   P. Kabal's PEAQ Basic (unmodified)
  audio_in/ audio_out/ results/ figures/ listening/
```
The S team edits only `src/S_team/` and the N team edits only `src/N_team/`. `sn_process.m` is the single place where the two halves are connected.

## 1. One file → `run_sn`
```matlab
out = run_sn('audio_in/peaches_16.wav', struct('frameRate',40,'maxTracks',12,'lpOrder',8, ...
             'stretch',1.5,'pitchSemitones',0,'seed',1));
```
It writes `audio_out/<sound>/_run_sn/<sound>_{orig,S,xnoise,N,SN}.wav` (plus `_st1.50_ps+0_{S,N,SN}.wav` when stretched or shifted), all with one common gain. It also writes `results/<sound>.mp5.mat` and `figures/<sound>_spectrograms.png`. The console shows the residual check (energy of x_noise and attenuation of the tracked peaks), the MP5 numbers per second, and the noise level check. Any field of `default_params.m` can be passed, for example `minSep`, `maxJump`, `preEmph`, `noiseGainMode`.

## 1b. One-factor-at-a-time sweep (S, N, SN sorted by parameter) → `make_param_sweep`
```matlab
make_param_sweep('audio_in/peaches_16.wav');   % about 20 s, 106 files + index.csv
```
Writes `audio_out/<sound>/{00_original, 01_pitch_shift, 02_time_dilation, 03_frame_rate, 04_LP_order, 05_numTracks}/` with one common gain. See `audio_out/README.md` for the folder layout and file names.

## 2. Whole grid + PEAQ → `run_grid`, `run_peaq`
```matlab
run_grid({'audio_in/peaches_16.wav','audio_in/draw_16.wav'});   % 3 x 4 x 4 = 48 conditions per sound
run_peaq();                                                     % sanity checks, then ODG of every row
```
- Files: `audio_out/grid/REF_<sound>.wav`, `Cxx_<sound>.wav` and `SONLY_<sound>.wav`, with one gain per sound.
- Table: `results/conditions.csv` with columns cond_id, sound, frameRate, maxTracks, lpOrder, stretch, pitchSemitones, type, file, gain, odg.
- Sanity checks go to `results/peaq_sanity.csv`: REF vs REF gives +0.21 (the PEAQ ceiling), and REF vs S-only is clearly negative.
- Stretched or shifted rows are skipped with a message.
- The grid can be changed with `run_grid(wav, struct('frameRates',[20 40],'maxTracks',[12 24],'lpOrders',[8 16]))`.
- PEAQ takes about 1 s per 3-s file.

## 3. Listening test with GUI (used by the group) → `make_sdg_set`, `sdg_listening_app`
```matlab
make_sdg_set();          % once: blind stimuli from the two sweeps (peaches_16 = SPEECH, sqam69_abba = MUSIC)
sdg_listening_app        % each rater: type name, choose SPEECH / MUSIC, Start
```
- 27 S+N trials per part (the baseline once). Music is cut to the loudest 8 s (16–24 s); stretched items use the same passage.
- RAB with hidden reference; grades 1.0–5.0; SDG = grade(resynthesis) − grade(hidden reference). There is a practice trial, and a rater can resume by using the same name.
- Every rater pushes their own results (`<name>.xlsx`, `<name>_SPEECH.csv`, `<name>_MUSIC.csv`) to GitHub; the steps are in `HOW_TO_RATE.md`.
- Results go to `listening/sdg_test/results/<name>.xlsx`. In the SPEECH / MUSIC sheets, B11:H15 = SDG, in the same cell positions as the Google sheet's B3:H7. Rater instructions: `listening/sdg_test/HOW_TO_RATE.md`.

## 3b. Older command-window listening test → `make_listening_set`, `rab_session`
```matlab
make_listening_set({'peaches_16','draw_16'}, struct('includeStretch', true));   % after run_grid
rab_session('R1')     % each rater on their own computer or session: R1 ... R6
```
- The set per sound is the baseline (40, 12, 8) plus one-factor-at-a-time variations (frameRate 20/80, maxTracks 6/24/48, lpOrder 4/16/32), which makes 9 conditions. With `includeStretch` it adds `STSN` (S+N stretched 1.5x) and `STS` (S-only stretched).
- Stimuli are copied to `listening/stimuli/` with blind names `Txx.wav`, and the key is in `listening/trials.csv`.
- At the `>` prompt, type `r`, `a` or `b` to play, `s` to score, and `q` to quit. Running the same rater ID again resumes where they stopped.
- Scores range from 1.0 to 5.0: 5 imperceptible, 4 perceptible but not annoying, 3 slightly annoying, 2 annoying, 1 very annoying.
- Ratings are appended to `listening/ratings_<rater>.csv`.
- Use headphones, and do not change the volume during a session.

## 4. Analysis → `analyze_results`
```matlab
A = analyze_results();          % or struct('screenThreshold',0.25,'excludeFlagged',true)
```
It merges every `listening/ratings_R*.csv`, flags raters who often score the hidden reference below the test, and writes `results/summary.csv` (mean SDG ± 95% CI and mean ODG per condition) and `results/rater_screening.csv`. Figures go to `figures/`: `sdg_vs_parameters.png`, `odg_heatmap_fr40.png` and `odg_vs_sdg.png` (Pearson and Spearman). Copy the ratings files of all raters into `listening/` before running it.

## Notes for the report
- Method references: McAulay & Quatieri (1988) for sinusoidal tracking and Lec 7 for S+N.
- PEAQ: ITU-R BS.1387, and P. Kabal, "An Examination and Interpretation of ITU-R BS.1387: Perceptual Evaluation of Audio Quality," TSP Lab Technical Report, McGill University, 2002 (implementation PQevalAudio-v1r0).
