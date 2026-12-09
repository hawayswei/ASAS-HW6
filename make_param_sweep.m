function idx = make_param_sweep(wavPath, sweep)
%MAKE_PARAM_SWEEP One-factor-at-a-time sweep: S, N and S+N files sorted by parameter.
%   idx = make_param_sweep('audio_in/peaches_16.wav')
%   idx = make_param_sweep(wavPath, sweep)
%   Every condition changes ONE parameter; the others stay at the baseline
%   (sweep.base, default frameRate 40, maxTracks 12, lpOrder 8, stretch 1, pitch 0, seed 1).
%
%   sweep fields (defaults = the list agreed for HW6):
%     pitch      [-12 -5 -2 0 2 5 12]          semitones (S part only; N is never shifted)
%     stretch    [0.5 0.667 0.8 1 1.25 1.5 2]  time-dilation factor (S and N)
%     frameRate  [10 20 30 40 60 80 120]
%     lpOrder    [2 4 8 16 32]
%     maxTracks  [3 6 12 24 48]
%     outDir     audio_out/<sound>
%
%   Output folder audio_out/<sound>/:
%     00_original/<sound>_orig.wav
%     01_pitch_shift/<sound>_PS+05_{S,N,SN}.wav
%     02_time_dilation/<sound>_ST1.500_{S,N,SN}.wav
%     03_frame_rate/<sound>_FR060_{S,N,SN,xnoise}.wav
%     04_LP_order/<sound>_LP16_{S,N,SN}.wav
%     05_numTracks/<sound>_K24_{S,N,SN,xnoise}.wav
%     index.csv   one row per file with all parameter values
%   The baseline condition appears in every folder (PS+00, ST1.000, FR040,
%   LP08, K12) so each folder holds a complete series.
%   x_noise is written only where it changes (frame rate, numTracks).
%   ALL files, the original included, share ONE common gain.
setup_paths();
if nargin < 2, sweep = struct(); end
[~, sound] = fileparts(wavPath);
d.pitch = [-12 -5 -2 0 2 5 12];
d.stretch = [0.5 0.667 0.8 1 1.25 1.5 2];
d.frameRate = [10 20 30 40 60 80 120];
d.lpOrder = [2 4 8 16 32];
d.maxTracks = [3 6 12 24 48];
d.base = struct('frameRate', 40, 'maxTracks', 12, 'lpOrder', 8, 'stretch', 1, 'pitchSemitones', 0, 'seed', 1);
d.outDir = fullfile(hw6_root, 'audio_out', sound);
fn = fieldnames(d);
for i = 1:numel(fn)
    if ~isfield(sweep, fn{i}) || isempty(sweep.(fn{i})), sweep.(fn{i}) = d.(fn{i}); end
end
B = default_params(sweep.base);
B.verbose = false; B.writeAudio = false; B.makeFigures = false;
[x, fs] = load_input(wavPath, B.fs);

% group: folder, parameter field, values, file-tag format, write x_noise?
G = {'01_pitch_shift',   'pitchSemitones', sweep.pitch,     'PS%+03d', false;
     '02_time_dilation', 'stretch',        sweep.stretch,   'ST%.3f',  false;
     '03_frame_rate',    'frameRate',      sweep.frameRate, 'FR%03d',  true;
     '04_LP_order',      'lpOrder',        sweep.lpOrder,   'LP%02d',  false;
     '05_numTracks',     'maxTracks',      sweep.maxTracks, 'K%02d',   true};

sigs = {x};
rel = {fullfile('00_original', [sound '_orig.wav'])};
meta = {'original', 'none', NaN, 'orig', false, B};
for g = 1:size(G, 1)
    for v = G{g, 3}
        P = B; P.(G{g, 2}) = v;
        R = sn_process(x, fs, P);
        if isempty(R.mod)
            parts = {R.y, R.noise, R.mix};
        else
            parts = {R.mod.y, R.mod.noise, R.mod.mix};
        end
        names = {'S', 'N', 'SN'};
        if G{g, 5}
            parts{end+1} = R.xNoise; names{end+1} = 'xnoise'; %#ok<AGROW>
        end
        tag = sprintf(G{g, 4}, v);
        isBase = v == B.(G{g, 2});
        for j = 1:numel(parts)
            sigs{end+1} = parts{j}; %#ok<AGROW>
            rel{end+1} = fullfile(G{g, 1}, sprintf('%s_%s_%s.wav', sound, tag, names{j})); %#ok<AGROW>
            meta(end+1, :) = {G{g, 1}, G{g, 2}, v, names{j}, isBase, P}; %#ok<AGROW>
        end
        fprintf('  %-17s %-15s = %-6g residual %.1f dB\n', G{g, 1}, G{g, 2}, v, R.decomp.residualDb);
    end
end

paths = fullfile(sweep.outDir, rel);
gain = write_common_gain(sigs, paths, fs);

n = numel(sigs);
P = [meta{:, 6}];
idx = table(rel(:), meta(:, 1), meta(:, 2), cell2mat(meta(:, 3)), meta(:, 4), cell2mat(meta(:, 5)), ...
    [P.frameRate].', [P.maxTracks].', [P.lpOrder].', [P.stretch].', [P.pitchSemitones].', ...
    cellfun(@numel, sigs(:)) / fs, cellfun(@(s) gain*max(abs(s)), sigs(:)), repmat(gain, n, 1), ...
    'VariableNames', {'file', 'folder', 'parameter', 'value', 'part', 'is_baseline', ...
    'frameRate', 'maxTracks', 'lpOrder', 'stretch', 'pitchSemitones', 'duration_s', 'peak', 'gain'});
writetable(idx, fullfile(sweep.outDir, 'index.csv'));
fprintf('[sweep] %s: %d files in %s (common gain %.3f), index.csv written\n', sound, n, sweep.outDir, gain);
end
