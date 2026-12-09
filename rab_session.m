function rab_session(raterID, opts)
%RAB_SESSION Double-blind RAB listening test in the command window (Lec 7 p.13-14).
%   rab_session('R3')
%   For each trial: R = reference, A and B = hidden reference + test (random order).
%   Commands at the prompt:  r / a / b  play R / A / B (replay as often as you like)
%                            s          enter the two scores
%                            q          quit (progress is saved; run again to resume)
%   Scores: 1.0 - 5.0, one decimal, 5-grade impairment scale:
%     5 imperceptible | 4 perceptible, not annoying | 3 slightly annoying
%     2 annoying      | 1 very annoying
%   One of A/B is identical to R: give it 5.0 if you hear no difference.
%
%   rng(rater number) fixes the trial order and the hidden-reference position,
%   so a rater who restarts gets the same order and skips finished trials.
%   Ratings are appended to listening/ratings_<rater>.csv:
%     rater, sound, cond_id, trial_order, ref_position, score_A, score_B, sdg, timestamp
%   sdg = score(test) - score(hidden reference).
%
%   opts.simulate = @(trialRow, refPos) [scoreA scoreB]  runs without audio/input (testing only)
%   opts.listenDir (listening/), opts.practice (true)
if nargin < 2, opts = struct(); end
setup_paths();
if ~isfield(opts, 'listenDir'), opts.listenDir = fullfile(hw6_root, 'listening'); end
if ~isfield(opts, 'simulate'), opts.simulate = []; end
if ~isfield(opts, 'practice'), opts.practice = isempty(opts.simulate); end

rater = upper(strtrim(raterID));
num = sscanf(rater, 'R%d');
if isempty(num) || num < 1
    error('rab_session:rater', 'Rater ID must look like R1 ... R6.');
end
T = readtable(fullfile(opts.listenDir, 'trials.csv'), 'TextType', 'char', 'Delimiter', ',');
nT = height(T);

rng(num);
order = randperm(nT);
refPos = repmat('A', 1, nT);
refPos(rand(1, nT) < 0.5) = 'B';

outFile = fullfile(opts.listenDir, sprintf('ratings_%s.csv', rater));
done = [];
if exist(outFile, 'file')
    old = readtable(outFile, 'TextType', 'char', 'Delimiter', ',');
    if height(old) > 0, done = old.trial_order; end
    fprintf('Resuming %s: %d of %d trials already done.\n', rater, numel(done), nT);
else
    fid = fopen(outFile, 'w');
    fprintf(fid, 'rater,sound,cond_id,trial_order,ref_position,score_A,score_B,sdg,timestamp\n');
    fclose(fid);
end

if opts.practice && isempty(done)
    fprintf('\n=== PRACTICE TRIAL (not recorded) ===\n');
    run_trial(T(order(1), :), refPos(1), opts, 0, nT);
    fprintf('=== Practice finished. The real test starts now. ===\n');
end

for k = 1:nT
    if ismember(k, done), continue; end
    row = T(order(k), :);
    sc = run_trial(row, refPos(k), opts, k, nT);
    if isempty(sc)
        fprintf('Stopped. %d trials saved in %s. Run rab_session(''%s'') to resume.\n', ...
            k-1, outFile, rater);
        return;
    end
    if refPos(k) == 'A', sdg = sc(2) - sc(1); else, sdg = sc(1) - sc(2); end
    fid = fopen(outFile, 'a');
    fprintf(fid, '%s,%s,%s,%d,%s,%.1f,%.1f,%.1f,%s\n', rater, row.sound{1}, row.cond_id{1}, k, ...
        refPos(k), sc(1), sc(2), sdg, char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
    fclose(fid);
end
fprintf('All %d trials done. Thank you! Ratings: %s\n', nT, outFile);
end

function sc = run_trial(row, refPos, opts, k, nT)
% Returns [scoreA scoreB], or [] if the rater quits.
if ~isempty(opts.simulate)
    sc = opts.simulate(row, refPos);
    return;
end
[r, fs] = audioread(fullfile(opts.listenDir, row.ref_file{1}));
[t, fst] = audioread(fullfile(opts.listenDir, row.stim_file{1}));
if fst ~= fs, error('rab_session:fs', 'Sampling rates differ.'); end
if refPos == 'A', A = r; B = t; else, A = t; B = r; end
fprintf('\n--- Trial %d / %d ---  commands: r a b (play), s (score), q (quit)\n', k, nT);
while true
    c = lower(strtrim(input('> ', 's')));
    switch c
        case 'r', playblocking(audioplayer(r, fs));
        case 'a', playblocking(audioplayer(A, fs));
        case 'b', playblocking(audioplayer(B, fs));
        case 'q', sc = []; return;
        case 's'
            sa = ask_score('A'); sb = ask_score('B');
            if sa < 5 && sb < 5
                fprintf('Note: one of A/B is the reference. Neither is 5.0 - keep it? ');
                if ~strcmpi(strtrim(input('(y/n) ', 's')), 'y'), continue; end
            end
            sc = [sa sb]; return;
        otherwise
            fprintf('Unknown command. Use r, a, b, s or q.\n');
    end
end
end

function s = ask_score(label)
while true
    s = str2double(input(sprintf('Score for %s (1.0-5.0): ', label), 's'));
    if isfinite(s) && s >= 1 && s <= 5
        s = round(s*10)/10;
        return;
    end
    fprintf('Please enter a number between 1.0 and 5.0.\n');
end
end
