function T = run_peaq(csvPath, opts)
%RUN_PEAQ PEAQ Basic ODG of every grid file vs. its REF_<sound>.wav.
%   T = run_peaq()                       -> results/conditions.csv
%   T = run_peaq(csvPath, struct('onlyMissing', true, 'sanity', true))
%   - Sanity checks first (per sound): REF vs REF (ODG about 0) and
%     REF vs SONLY (clearly negative). Printed and saved to
%     results/peaq_sanity.csv.
%   - Rows with stretch ~= 1 or pitchSemitones ~= 0 are skipped (not
%     time-aligned with the reference).
%   - ODG is written back into the 'odg' column of conditions.csv.
%   Pre-processing (mono, 48 kHz, same length, alignment check) is in peaq_odg.
setup_paths();
root = hw6_root;
if nargin < 1 || isempty(csvPath), csvPath = fullfile(root, 'results', 'conditions.csv'); end
if nargin < 2, opts = struct(); end
if ~isfield(opts, 'onlyMissing'), opts.onlyMissing = false; end
if ~isfield(opts, 'sanity'), opts.sanity = true; end

T = read_conditions(csvPath);
sounds = unique(T.sound, 'stable');

if opts.sanity
    sanity = {};
    for s = 1:numel(sounds)
        r = find(strcmp(T.sound, sounds{s}), 1);
        gdir = fileparts(fullfile(root, T.file{r}));
        ref = fullfile(gdir, ['REF_' sounds{s} '.wav']);
        sonly = fullfile(gdir, ['SONLY_' sounds{s} '.wav']);
        o1 = peaq_odg(ref, ref);
        fprintf('[PEAQ sanity] %s: REF vs REF   ODG = %+.3f (expect about 0)\n', sounds{s}, o1);
        sanity(end+1, :) = {sounds{s}, 'REF_vs_REF', o1}; %#ok<AGROW>
        if exist(sonly, 'file')
            o2 = peaq_odg(ref, sonly);
            fprintf('[PEAQ sanity] %s: REF vs S-only ODG = %+.3f (expect clearly negative)\n', sounds{s}, o2);
            sanity(end+1, :) = {sounds{s}, 'REF_vs_SONLY', o2}; %#ok<AGROW>
        end
    end
    writetable(cell2table(sanity, 'VariableNames', {'sound', 'check', 'odg'}), ...
        fullfile(root, 'results', 'peaq_sanity.csv'));
end

for i = 1:height(T)
    if T.stretch(i) ~= 1 || T.pitchSemitones(i) ~= 0
        fprintf('[PEAQ] skip %s %s: stretch %g / pitch %+g st is not time-aligned with the reference\n', ...
            T.cond_id{i}, T.sound{i}, T.stretch(i), T.pitchSemitones(i));
        continue;
    end
    if opts.onlyMissing && ~isnan(T.odg(i)), continue; end
    test = fullfile(root, T.file{i});
    ref = fullfile(fileparts(test), ['REF_' T.sound{i} '.wav']);
    [T.odg(i), info] = peaq_odg(ref, test);
    fprintf('[PEAQ] %s %-12s fr=%2g K=%2g p=%2g  ODG %+.3f  (lag %d)\n', T.cond_id{i}, T.sound{i}, ...
        T.frameRate(i), T.maxTracks(i), T.lpOrder(i), T.odg(i), info.lag);
    if mod(i, 10) == 0, writetable(T, csvPath); end      % keep progress if interrupted
end
writetable(T, csvPath);
fprintf('ODG written to %s\n', csvPath);
end
