function K = make_sdg_set(opts)
%MAKE_SDG_SET Build the blind stimulus set for the SDG listening test (sdg_listening_app).
%   K = make_sdg_set()
%   Uses the S+N files of the parameter sweeps (make_param_sweep):
%     SPEECH = audio_out/peaches_16,  MUSIC = audio_out/sqam69_abba
%   One trial per unique condition (the baseline only once): 1 + 6 + 6 + 6 + 4 + 4 = 27 per part.
%
%   Music is cut to an opts.musicSeconds (8 s) excerpt from its loudest part;
%   a stretched file gets the same musical passage (start and length times the
%   stretch factor). Speech stays complete. 20-ms fades at both ends of every
%   excerpt. Levels are NOT changed (all sweep files share one gain per sound).
%
%   Output: listening/sdg_test/
%     stimuli/SPEECH/R.wav, T01.wav ... T27.wav   (blind names, order shuffled)
%     stimuli/MUSIC/...
%     key.csv   part, trial_id, sound, parameter, value, is_baseline, sheet_row,
%               sheet_cols, source_file, stim_file, ref_file
%   sheet_row / sheet_cols = where the SDG goes in the SPEECH / MUSIC tabs
%   (row 3 pitch shift ... row 7 numTracks; columns B.. in the order of the values;
%   the baseline lists all five cells).
setup_paths();
root = hw6_root;
if nargin < 1, opts = struct(); end
if ~isfield(opts, 'musicSeconds'), opts.musicSeconds = 8; end
if ~isfield(opts, 'seed'), opts.seed = 2026; end
if ~isfield(opts, 'outDir'), opts.outDir = fullfile(root, 'listening', 'sdg_test'); end

parts = {'SPEECH', 'peaches_16', false; 'MUSIC', 'sqam69_abba', true};
% Google sheet layout (rows 3..7) and the parameter order inside each row
rowOf = {'pitchSemitones', 3; 'stretch', 4; 'frameRate', 5; 'lpOrder', 6; 'maxTracks', 7};

rows = {};
for p = 1:size(parts, 1)
    part = parts{p, 1}; sound = parts{p, 2}; doCut = parts{p, 3};
    srcDir = fullfile(root, 'audio_out', sound);
    T = readtable(fullfile(srcDir, 'index.csv'), 'TextType', 'char', 'Delimiter', ',');
    stimDir = fullfile(opts.outDir, 'stimuli', part);
    if exist(stimDir, 'dir'), rmdir(stimDir, 's'); end
    mkdir(stimDir);

    [x, fs] = audioread(fullfile(srcDir, T.file{strcmp(T.part, 'orig')}));
    if doCut
        [t0, len] = loudest_window(x, fs, opts.musicSeconds);
        fprintf('[sdg set] %s: excerpt %.1f - %.1f s of %.1f s\n', part, t0, t0 + len, numel(x)/fs);
    else
        t0 = 0; len = numel(x)/fs;
    end
    audiowrite(fullfile(stimDir, 'R.wav'), cut(x, fs, t0, len), fs);

    % unique SN conditions; the baseline once (taken from the pitch-shift folder)
    sn = T(strcmp(T.part, 'SN'), :);
    keep = ~sn.is_baseline | strcmp(sn.parameter, 'pitchSemitones');
    sn = sn(keep, :);
    rng(opts.seed + p);
    sn = sn(randperm(height(sn)), :);
    for i = 1:height(sn)
        tid = sprintf('T%02d', i);
        [y, fsy] = audioread(fullfile(srcDir, sn.file{i}));
        s = sn.stretch(i);
        audiowrite(fullfile(stimDir, [tid '.wav']), cut(y, fsy, t0*s, len*s), fsy);
        if sn.is_baseline(i)
            param = 'baseline'; val = NaN; r = 3:7;
            cols = arrayfun(@(rr) baseline_col(T, rowOf{rr-2, 1}), r);
        else
            param = sn.parameter{i}; val = sn.value(i);
            r = rowOf{strcmp(rowOf(:, 1), param), 2};
            vals = unique(T.value(strcmp(T.parameter, param)));
            cols = find(abs(vals - val) < 1e-9) + 1;            % column B = first value
        end
        rows(end+1, :) = {part, tid, sound, param, val, sn.is_baseline(i), ...
            strjoin(string(r), ';'), strjoin(string(cols), ';'), sn.file{i}, ...
            fullfile('stimuli', part, [tid '.wav']), fullfile('stimuli', part, 'R.wav')}; %#ok<AGROW>
    end
    fprintf('[sdg set] %s (%s): %d trials\n', part, sound, height(sn));
end
K = cell2table(rows, 'VariableNames', {'part', 'trial_id', 'sound', 'parameter', 'value', ...
    'is_baseline', 'sheet_row', 'sheet_cols', 'source_file', 'stim_file', 'ref_file'});
writetable(K, fullfile(opts.outDir, 'key.csv'));
fprintf('[sdg set] key: %s\n', fullfile(opts.outDir, 'key.csv'));
end

function c = baseline_col(T, param)
vals = unique(T.value(strcmp(T.parameter, param)));
b = T.value(strcmp(T.parameter, param) & T.is_baseline == 1);
c = find(abs(vals - b(1)) < 1e-9) + 1;
end

function [t0, len] = loudest_window(x, fs, len)
% Start (s, multiple of 0.5 s) of the len-second window with the highest energy.
x = mean(x, 2);
len = min(len, numel(x)/fs);
e = cumsum([0; x.^2]);
starts = 0:0.5:(numel(x)/fs - len);
E = arrayfun(@(t) e(round((t+len)*fs)+1) - e(round(t*fs)+1), starts);
[~, i] = max(E);
t0 = starts(i);
end

function y = cut(y, fs, t0, len)
% Excerpt [t0, t0+len) seconds with 20-ms raised-cosine fades.
i0 = round(t0*fs) + 1;
i1 = min(size(y, 1), i0 + round(len*fs) - 1);
y = y(i0:i1, :);
nf = min(round(0.02*fs), floor(size(y, 1)/2));
if nf > 0
    w = 0.5 - 0.5*cos(pi*(0:nf-1)'/nf);
    y(1:nf, :) = y(1:nf, :) .* w;
    y(end-nf+1:end, :) = y(end-nf+1:end, :) .* flipud(w);
end
end
