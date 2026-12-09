%% DEMO  End-to-end S+N decomposition / resynthesis on one short HW4 sound.
% Runs: run_sn (with a 1.5x time stretch) -> PEAQ sanity checks ->
% small parameter grid -> PEAQ on the grid -> listening set -> ODG heatmap.
% The listening test itself (rab_session) needs a human, so it is not run here.
% Takes about 1 minute (full 48-condition grid on one sound + PEAQ).
clear; close all;
root = setup_paths();
cd(root);
wav = fullfile(root, 'audio_in', 'peaches_16.wav');

%% 1) One file: decomposition + resynthesis (+ 1.5x stretch)
out = run_sn(wav, struct('frameRate', 40, 'maxTracks', 12, 'lpOrder', 8, ...
    'stretch', 1.5, 'pitchSemitones', 0, 'seed', 1));
fprintf('\nResidual check: x_noise energy %.2f dB re x; tracked-peak attenuation median %.1f dB (%d peaks)\n', ...
    out.decomp.residualDb, out.decomp.peakReductionDbMedian, out.decomp.nPeaks);
fprintf('Noise level check: global %+.2f dB, per-frame median %+.2f dB\n', ...
    out.noiseCheck.globalDiffDb, out.noiseCheck.medianDiffDb);
fprintf('Sanity: x - (y_dec + x_noise) max abs error = %.2e\n', max(abs(out.x - out.yDec - out.xNoise)));

%% 2) PEAQ sanity checks on the run_sn files
base = fullfile(root, 'audio_out', 'peaches_16', '_run_sn', 'peaches_16');
fprintf('\nPEAQ sanity checks (ODG, PEAQ Basic):\n');
fprintf('  original vs original : %+.3f (expect about 0)\n', peaq_odg([base '_orig.wav'], [base '_orig.wav']));
fprintf('  original vs S-only   : %+.3f (expect clearly negative)\n', peaq_odg([base '_orig.wav'], [base '_S.wav']));
fprintf('  original vs S+N      : %+.3f\n', peaq_odg([base '_orig.wav'], [base '_SN.wav']));

%% 3) Parameter grid + PEAQ for this sound
run_grid(wav);
run_peaq();

%% 4) Listening set (baseline + OFAT + stretch) and ODG heatmap
make_listening_set({'peaches_16'}, struct('includeStretch', true));
analyze_results();
fprintf('\nDemo finished. Next: each rater runs rab_session(''R1'') ... rab_session(''R6''), then analyze_results.\n');
