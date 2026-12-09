function trials = make_listening_set(sounds, opts)
%MAKE_LISTENING_SET Build the blind stimulus set for the RAB listening test.
%   trials = make_listening_set({'peaches_16'})
%   trials = make_listening_set({'peaches_16','draw_16'}, struct('includeStretch', true))
%   Requires run_grid to have been run for these sounds (uses conditions.csv).
%
%   Conditions per sound (one-factor-at-a-time around the baseline):
%     baseline  frameRate 40, maxTracks 12, lpOrder 8
%     frameRate 20, 80          (K 12, p 8)
%     maxTracks 6, 24, 48       (fr 40, p 8)
%     lpOrder   4, 16, 32       (fr 40, K 12)
%   -> 9 conditions (baseline + 2 + 3 + 3) per sound.
%   opts.includeStretch (false): also add, at the baseline parameters and
%     opts.stretchFactor (1.5), 'STSN' = S+N stretched and 'STS' = S-only
%     stretched. They are rated against the unstretched original (see ASSUMPTIONS.md).
%   opts.seed (0): rng seed for the blind stimulus names.
%
%   Output files (listening/):
%     stimuli/REF_<sound>.wav   reference (copied from the grid)
%     stimuli/Txx.wav           test stimuli with blind names
%     trials.csv                trial_id, sound, cond_id, stim_file, ref_file
%   conditions.csv gets rows for the stretch conditions (type STSN / STS).
setup_paths();
root = hw6_root;
if ischar(sounds) || isstring(sounds), sounds = cellstr(sounds); end
if nargin < 2, opts = struct(); end
if ~isfield(opts, 'includeStretch'), opts.includeStretch = false; end
if ~isfield(opts, 'stretchFactor'), opts.stretchFactor = 1.5; end
if ~isfield(opts, 'seed'), opts.seed = 0; end
if ~isfield(opts, 'csvPath'), opts.csvPath = fullfile(root, 'results', 'conditions.csv'); end
if ~isfield(opts, 'listenDir'), opts.listenDir = fullfile(root, 'listening'); end

stimDir = fullfile(opts.listenDir, 'stimuli');
if exist(stimDir, 'dir'), rmdir(stimDir, 's'); end
mkdir(stimDir);

T = read_conditions(opts.csvPath);
ofat = [40 12 8; 20 12 8; 80 12 8; 40 6 8; 40 24 8; 40 48 8; 40 12 4; 40 12 16; 40 12 32];
list = {};                                       % sound, cond_id, source file
for s = 1:numel(sounds)
    for i = 1:size(ofat, 1)
        r = find(strcmp(T.sound, sounds{s}) & strcmp(T.type, 'SN') & T.frameRate == ofat(i,1) & ...
            T.maxTracks == ofat(i,2) & T.lpOrder == ofat(i,3) & T.stretch == 1, 1);
        if isempty(r)
            error('make_listening_set:missing', 'No grid file for %s fr=%d K=%d p=%d. Run run_grid first.', ...
                sounds{s}, ofat(i,1), ofat(i,2), ofat(i,3));
        end
        list(end+1, :) = {sounds{s}, T.cond_id{r}, fullfile(root, T.file{r})}; %#ok<AGROW>
    end
    gdir = fileparts(fullfile(root, T.file{r}));
    copyfile(fullfile(gdir, ['REF_' sounds{s} '.wav']), fullfile(stimDir, ['REF_' sounds{s} '.wav']));

    if opts.includeStretch
        gain = T.gain(r);
        [list, T] = add_stretch(list, T, sounds{s}, gain, opts, root);
    end
end

rng(opts.seed);
perm = randperm(size(list, 1));
n = size(list, 1);
trialId = arrayfun(@(k) sprintf('T%02d', k), (1:n).', 'UniformOutput', false);
stimFile = cell(n, 1); refFile = cell(n, 1);
for k = 1:n
    i = perm(k);
    stimFile{k} = fullfile('stimuli', [trialId{k} '.wav']);
    refFile{k} = fullfile('stimuli', ['REF_' list{i,1} '.wav']);
    copyfile(list{i,3}, fullfile(opts.listenDir, stimFile{k}));
end
trials = table(trialId, list(perm,1), list(perm,2), stimFile, refFile, ...
    'VariableNames', {'trial_id', 'sound', 'cond_id', 'stim_file', 'ref_file'});
writetable(trials, fullfile(opts.listenDir, 'trials.csv'));
writetable(T, opts.csvPath);
fprintf('[listening] %d trials for %d sound(s) written to %s\n', n, numel(sounds), opts.listenDir);
end

function [list, T] = add_stretch(list, T, sound, gain, opts, root)
% S+N stretched ('STSN') and S-only stretched ('STS') at the baseline parameters.
P = default_params(struct('frameRate', 40, 'maxTracks', 12, 'lpOrder', 8, ...
    'stretch', opts.stretchFactor, 'verbose', false));
[x, fs] = load_input(fullfile(root, 'audio_in', [sound '.wav']), P.fs);
R = sn_process(x, fs, P);
gdir = fullfile(root, 'audio_out', 'grid');
names = {'STSN', 'STS'};
sigs = {R.mod.mix, R.mod.y};
for j = 1:2
    f = fullfile(gdir, sprintf('%s_%s.wav', names{j}, sound));
    write_common_gain(sigs(j), {f}, fs, gain);          % same gain as the grid files of this sound
    row = {names{j}, sound, 40, 12, 8, opts.stretchFactor, 0, names{j}, strrep(f, [root filesep], ''), gain, NaN};
    keep = ~(strcmp(T.cond_id, names{j}) & strcmp(T.sound, sound));
    T = [T(keep, :); cell2table(row, 'VariableNames', T.Properties.VariableNames)];
    list(end+1, :) = {sound, names{j}, f}; %#ok<AGROW>
end
end
