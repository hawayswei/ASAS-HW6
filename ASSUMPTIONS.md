# ASSUMPTIONS and design decisions (ASAS HW6, S+N)

Items marked **(confirmed)** were confirmed by the user; the rest are my own choices. Change them if the group disagrees.

## Source material
- The folder "HW6code" does not exist. The HW6 material used is `D:\學校\清大\大四上\ASAS\HW6\` (assignment PDF, `AdditiveSynth2026_HsuSM.m`, `draw_16Noise_{10,18,30}.wav`), `2026-ASAS-Lec7-SNDecomp.pptx`, HW4 code (`HW4\`), `HW3\mySpecgram.m` and `setFontSizeForAll.m`, and `HW5\ASAS2026_robot_talk_demo.m` (the HW5 LPC supplementary code).
- The starter `ASAS2026_HW6_SND_Starter.m` mentioned on Lec 7 p.11 was not in the folder, so everything follows the block diagrams on p.4, p.6 and p.7.
- The professor's files are copied **unchanged** into `src/prof/`: `mySinAnalysis2026.m`, `AdditiveSynth2026_HsuSM.m`, `mySpecgram.m`, `setFontSizeForAll.m`. `AdditiveSynth2026.m` (the buggy version) is not used.

## Facts read from the code (answers to the questions in the task)
- (a) The 3rd output of `mySinAnalysis2026` is the **phase** (rad) of each peak: the unwrapped FFT phase, linearly interpolated at the parabolic peak position. Because the Blackman window starts at n = 0 (it is not zero-phase), this phase refers to the **first sample of the frame**, which matches Lec 7 p.6: `s_m[n] = sum_k 10^(A_km/20) cos(w_km n + phi_km), n = 0..M-1`. Amplitudes are in dB of |FFT(w.*x)| and frequencies are in rad/sample.
- (b) `AdditiveSynth2026_HsuSM` **cannot take initial phases.** It only uses `inistate(:,2)` (previous frequencies) and `inistate(:,3)` (previous phaseUpdate). A continuing track gets `phi + (3*w_prev - w_cur)/2*R`, which makes the phase continuous at the middle of the overlap (n = 1.5R). A new track (birth, or the loser of a split) starts at phase 0.
- (c) In the original code, trajectories are not stored. Inside `AdditiveSynth2026_HsuSM` each current peak connects to the nearest previous frequency (within maxJump). A split is won by the larger amplitude, and losers are reborn with phase 0. `mySinAnalysis2026` returns peaks sorted by frequency, so row k is NOT a track.
- `mySinAnalysis2026` returns 0 dB at 0 rad/sample when a frame has no peak at all. `sine_analysis` treats such rows (and -199 dB rows) as empty.

## S part
- **(confirmed)** The decomposition uses the **phase-locked** per-frame sine sum of Lec 7 p.6 (measured phases, amplitude / gamma, gamma = sum(blackman(M))/2, Hann window of length M, overlap-add): `x_noise = x - y_dec`. The output of `AdditiveSynth2026_HsuSM` (`y`, phase-continuous) is used only for the S-only / S+N resynthesis and for stretching and pitch shifting. With HsuSM output, x - y would not cancel the harmonics.
- The Hann window is `hann(M,'periodic')`, so the overlap-add with hop M/2 sums exactly to 1. In the first and last R samples the windows do not add up to 1, so a little of x stays in x_noise there.
- Trajectory formation (`form_trajectories.m`): splits are resolved by the closest frequency pair first (McAulay–Quatieri), not by the largest amplitude as in HsuSM. Births go preferably into slots that were empty in the previous frame. Empty slots hold amp = -199 dB and freq = 0.
- `AdditiveSynth2026_HsuSM` re-does its own nearest-frequency matching. The order of rows does not change its result, so `sine_synthesis` produces the same signal whether or not the rows are track-ordered. The track order matters for plotting, the MP5 file and any future track-based synthesis.
- Resynthesis amplitudes are divided by gamma so that y has the same scale as x. The HW4 script normalized y by max|y| instead.
- Pitch shift: partials that end up above Nyquist are muted. HW4 compared rad/sample with fs/2 in Hz, which is a unit bug.
- Synthesis starts at frame 1. HW4 started at frame 2.
- `frameRate` follows the HW4 definition M = floor(fs/frameRate). With hop R = M/2 there are about **2 x frameRate analysis frames per second** (79.2 frames/s at frameRate 40).
- Defaults from HW4: minSep = 80 Hz, maxJump = 200 Hz, N = 2^(1+floor(log2(5M+1))).

## N part
- Noise frames share the S geometry (length M, hop R, the same nFrames). Lec 7 p.7 / HW5 used non-overlapping frames of length L, but the task requires the same M and R. With this choice LP and sigma line up frame by frame with amps and freqs (p x nFrames and 1 x nFrames, as on p.5).
- `lpc` (autocorrelation method, Signal Processing Toolbox). `LP(:,m) = a(2:end)` uses the MATLAB sign convention A(z) = 1 + sum LP(k) z^-k. The slide's a_k equals -LP(k).
- sigma = sqrt(g), where g is the prediction-error power returned by `lpc` (equal to (1/M) sum e^2 on p.7).
- A frame is "silent" (LP = 0, sigma = 0, no noise synthesized) if its RMS is < 1e-7 or lpc returns NaN/Inf or g <= 0.
- **(confirmed)** Pre-emphasis is off by default (`preEmph = 0`); set 0.95 to enable, and de-emphasis is then applied after synthesis. With 0.95 the noise level is about +1.7 dB too high on peaches_16; use `noiseGainMode = 'match'` in that case.
- Noise synthesis: each frame filters fresh N(0, sigma^2) noise with 1/A(z). The first max(10p, 2R) samples are discarded to skip the filter start-up transient. Then a periodic Hann window of length 2*Rnew is applied and the frames are overlap-added with hop Rnew. Gain 1/sqrt(3/4) compensates the power loss of overlapping two independent Hann-windowed frames ('theory' mode). Measured on peaches_16 at baseline: global +0.02 dB, per-frame median +0.23 dB, envelope correlation 0.97.
- `rng(seed)` is called once at the start of each `noise_synthesis` call. Every frame draws its random numbers, even silent ones, so the random stream does not depend on the data.
- The noise is time-stretched (hop Rnew) but never pitch-shifted (assignment PDF).

## Levels and files
- y and x_noise are never normalized before subtraction. Only at `audiowrite` is ONE common gain applied, 0.99 / (max |all signals of the set|):
  - `run_sn`: one gain for orig, S, x_noise, N, S+N and the stretched/shifted versions.
  - `run_grid`: one gain per **sound** for REF, all 48 conditions and SONLY. Every file of a sound therefore has the same level relation to the reference. The gain is stored in conditions.csv and reused for the stretch stimuli.
- The common sampling rate is 16 kHz (all HW4 sounds are 16 kHz mono).

## Grid and PEAQ
- The cond_id is the same for the same parameter triple across sounds: C01 = (20, 6, 4) ... C48 = (80, 48, 32), with frameRate varying slowest. Grid files are named `Cxx_<sound>.wav`, and the reference `REF_<sound>.wav` is in `audio_out/grid/`.
- conditions.csv has the requested columns plus `stretch`, `pitchSemitones`, `type` (SN / STSN / STS) and `gain`.
- PEAQ: **github.com/NikolajAndersson/PEAQ no longer exists (404).** With the user's OK, Peter Kabal's original `PQevalAudio-v1r0` was downloaded from the mirror `github.com/jorgehatccrma/AudioMorphing` (folder `Testing/PQevalAudio-v1r0`) into `third_party/`, and it is left unmodified there. Kabal's MATLAB code is the code that PEAQ repo was built on.
  - `src/peaq/PQevalAudioODG.m` is an adapted copy of `PQevalAudio.m`. It returns the ODG, sets no per-frame printout, uses absolute addpath, and drops the summary printout.
  - `src/peaq/wavread.m` replaces the `wavread` function that was removed from MATLAB.
  - `src/peaq/PQSpreadCB.m` and `PQModPatt.m` are case-fix aliases. `PQeval.m` calls `PQSpreadCB` / `PQModPatt`, but the files are named `PQspreadCB.m` / `PQmodPatt.m`.
- Pre-processing in `peaq_odg`: mono, resample to 48 kHz, cut to the same length, and write 24-bit temporary wav files. Alignment is checked on 1-ms energy envelopes (+-20 ms). Waveform cross-correlation is useless here because the resynthesized sines have different phases. The lag is reported, and it is only compensated when `align = true`. All grid files show a lag of 0–2 ms, which is within the 1-ms envelope resolution.
- PEAQ "original vs original" gives **+0.209**, not exactly 0. This is the ceiling of the PEAQ Basic neural network.
- Observation: for this kind of parametric resynthesis, PEAQ ODG is compressed into -3.9 … -3.5. A diagnostic on peaches_16 (baseline) gives:

  | Signal | ODG |
  |---|---|
  | y_dec + real residual | +0.21 |
  | y (HsuSM) + real residual | -1.56 |
  | y_dec + LPC noise | -3.80 |

  Replacing the residual with LPC noise is what PEAQ penalizes most. Discuss this when comparing ODG with SDG.

## Listening test
- The subset per sound is baseline (40, 12, 8) + frameRate {20, 80} + maxTracks {6, 24, 48} + lpOrder {4, 16, 32} = **9 conditions**. The task text says "= 9 conditions" for the 8 variations; I read that as including the baseline.
- Optional stretch stimuli (factor 1.5, baseline parameters): `STSN` = S+N stretched and `STS` = S-only stretched. They are rated in the same RAB format against the **unstretched original** as reference; raters should judge the quality and ignore the duration change. This is a choice, because SDG is not well defined for stretched signals. A separate A/B naturalness preference test may be better; ask the professor.
- `rab_session`: rng(rater number) fixes the trial order and the hidden-reference position, so a resumed session gets the same order. The practice trial uses the first trial's stimuli and is not recorded. If neither A nor B is rated 5.0, the program asks for confirmation (one of them is the reference), but it does not force it.
- Post-screening: a rater is flagged if the hidden reference was scored below the test in more than 25% of their trials (sdg > 0). Flagged raters are excluded by default. This is a simple version of the BS.1116 idea; the threshold is a parameter.
- CI: mean SDG ± t(0.975, n-1) * sd / sqrt(n), pooled over sounds for each cond_id.

## Toolboxes (MATLAB R2025b)
- Signal Processing Toolbox: `lpc`, `resample`, `blackman`, `hann`, `spectrogram`, `xcorr`.
- Statistics and Machine Learning Toolbox: `tinv`, `corr(...,'Type','Spearman')`, `iqr` (only in analyze_results / check_noise_level).
