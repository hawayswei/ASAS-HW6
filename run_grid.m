function T = run_grid(wavPaths, grid)
%RUN_GRID Full-factorial parameter grid of S+N resynthesis, blind-coded files.
%   T = run_grid('audio_in/peaches_16.wav')
%   T = run_grid({'audio_in/a.wav','audio_in/b.wav'}, grid)
%   grid fields (defaults):
%     frameRates  [20 40 80]
%     maxTracks   [6 12 24 48]
%     lpOrders    [4 8 16 32]
%     base        struct of other params (seed, minSep, ...), see default_params
%     outDir      audio_out/grid
%     csvPath     results/conditions.csv
%   Writes, per sound (ONE common gain per sound for every file below):
%     REF_<sound>.wav    original (reference for PEAQ / listening)
%     Cxx_<sound>.wav    S+N resynthesis of condition xx
%     SONLY_<sound>.wav  S-only at the baseline (40, 12) for sanity checks
%   and results/conditions.csv with columns
%     cond_id, sound, frameRate, maxTracks, lpOrder, stretch, pitchSemitones,
%     type, file, gain, odg   (odg = NaN until run_peaq fills it in)
%   cond_id is the same for the same parameter triple across sounds.
%   Rows of other sounds already in conditions.csv are kept.
setup_paths();
if ischar(wavPaths) || isstring(wavPaths), wavPaths = cellstr(wavPaths); end
if nargin < 2, grid = struct(); end
root = hw6_root;
g = struct('frameRates', [20 40 80], 'maxTracks', [6 12 24 48], 'lpOrders', [4 8 16 32], ...
    'base', struct(), 'outDir', fullfile(root, 'audio_out', 'grid'), ...
    'csvPath', fullfile(root, 'results', 'conditions.csv'));
fn = fieldnames(g);
for i = 1:numel(fn)
    if ~isfield(grid, fn{i}) || isempty(grid.(fn{i})), grid.(fn{i}) = g.(fn{i}); end
end
if ~exist(grid.outDir, 'dir'), mkdir(grid.outDir); end

[FR, KK, PP] = ndgrid(grid.frameRates, grid.maxTracks, grid.lpOrders);
% order: frameRate slowest, then maxTracks, then lpOrder
combos = sortrows([FR(:), KK(:), PP(:)], [1 2 3]);
nC = size(combos, 1);
condIds = arrayfun(@(k) sprintf('C%02d', k), (1:nC).', 'UniformOutput', false);

rows = {};
for s = 1:numel(wavPaths)
    [~, sound] = fileparts(wavPaths{s});
    P0 = default_params(grid.base);
    P0.verbose = false; P0.stretch = 1; P0.pitchSemitones = 0;
    [x, fs] = load_input(wavPaths{s}, P0.fs);
    fprintf('=== run_grid: %s (%d conditions) ===\n', sound, nC);
    mixes = cell(nC, 1);
    sOnly = [];
    for fr = grid.frameRates
        for K = grid.maxTracks
            P = P0; P.frameRate = fr; P.maxTracks = K;
            S = sine_analysis(x, fs, P);
            yDec = sine_sum_frames(S, numel(x));
            for p = grid.lpOrders
                P.lpOrder = p;
                R = sn_process(x, fs, P, S, yDec);
                c = find(combos(:,1) == fr & combos(:,2) == K & combos(:,3) == p);
                mixes{c} = R.mix;
                if fr == 40 && K == 12 && isempty(sOnly), sOnly = R.y; end
                fprintf('  %s fr=%2d K=%2d p=%2d  residual %.1f dB  noise level %+.2f dB\n', ...
                    condIds{c}, fr, K, p, R.decomp.residualDb, R.noiseCheck.globalDiffDb);
            end
        end
    end
    if isempty(sOnly)
        P = P0; P.frameRate = 40; P.maxTracks = 12;
        sOnly = fit_length(sine_synthesis(sine_analysis(x, fs, P), P), numel(x));
    end
    sigs = [{x}; mixes; {sOnly}];
    paths = [{fullfile(grid.outDir, ['REF_' sound '.wav'])}; ...
        cellfun(@(c) fullfile(grid.outDir, [c '_' sound '.wav']), condIds, 'UniformOutput', false); ...
        {fullfile(grid.outDir, ['SONLY_' sound '.wav'])}];
    gain = write_common_gain(sigs, paths, fs);
    fprintf('  wrote %d files, common gain %.3f\n', numel(paths), gain);
    for c = 1:nC
        rows(end+1, :) = {condIds{c}, sound, combos(c,1), combos(c,2), combos(c,3), 1, 0, ...
            'SN', relpath(paths{c+1}, root), gain, NaN}; %#ok<AGROW>
    end
end

names = {'cond_id','sound','frameRate','maxTracks','lpOrder','stretch','pitchSemitones','type','file','gain','odg'};
T = cell2table(rows, 'VariableNames', names);
T = merge_conditions(grid.csvPath, T);
writetable(T, grid.csvPath);
fprintf('conditions table: %s (%d rows)\n', grid.csvPath, height(T));
end

function p = relpath(p, root)
p = strrep(p, [root filesep], '');
end
