function A = analyze_results(opts)
%ANALYZE_RESULTS Merge ratings, post-screen raters, SDG statistics, figures.
%   A = analyze_results()
%   A = analyze_results(struct('screenThreshold', 0.25, 'excludeFlagged', true))
%
%   Post-screening: a rater is flagged when the fraction of trials in which
%   the hidden reference got a LOWER score than the test (sdg > 0) exceeds
%   opts.screenThreshold (default 0.25). Flagged raters are excluded from
%   the statistics when opts.excludeFlagged is true (default).
%
%   Outputs:
%     results/summary.csv        per condition: n, mean SDG, 95% CI (t), mean ODG
%     results/rater_screening.csv
%     figures/sdg_vs_parameters.png   SDG vs frameRate / maxTracks / lpOrder (one factor at a time)
%     figures/odg_heatmap_fr40.png    ODG, maxTracks x lpOrder at frameRate 40 (mean over sounds)
%     figures/odg_vs_sdg.png          scatter with Pearson and Spearman correlation
%   The ODG heatmap is drawn even when there are no ratings yet.
setup_paths();
root = hw6_root;
if nargin < 1, opts = struct(); end
if ~isfield(opts, 'screenThreshold'), opts.screenThreshold = 0.25; end
if ~isfield(opts, 'excludeFlagged'), opts.excludeFlagged = true; end
if ~isfield(opts, 'listenDir'), opts.listenDir = fullfile(root, 'listening'); end
if ~isfield(opts, 'csvPath'), opts.csvPath = fullfile(root, 'results', 'conditions.csv'); end
figDir = fullfile(root, 'figures'); resDir = fullfile(root, 'results');

C = read_conditions(opts.csvPath);
A.conditions = C;
plot_odg_heatmap(C, fullfile(figDir, 'odg_heatmap_fr40.png'));

files = dir(fullfile(opts.listenDir, 'ratings_R*.csv'));
if isempty(files)
    fprintf('[analyze] no ratings found in %s; only the ODG heatmap was made.\n', opts.listenDir);
    A.ratings = []; A.summary = [];
    return;
end
Rt = [];
for i = 1:numel(files)
    t = readtable(fullfile(files(i).folder, files(i).name), 'TextType', 'char', 'Delimiter', ',');
    if height(t) == 0, continue; end
    t.timestamp = string(t.timestamp);
    Rt = [Rt; t]; %#ok<AGROW>
end
A.ratings = Rt;

% ---- post-screening
raters = unique(Rt.rater);
fracPos = zeros(numel(raters), 1); nTr = fracPos;
for i = 1:numel(raters)
    s = Rt.sdg(strcmp(Rt.rater, raters{i}));
    fracPos(i) = mean(s > 0); nTr(i) = numel(s);
end
flagged = fracPos > opts.screenThreshold;
Scr = table(raters, nTr, fracPos, flagged, 'VariableNames', {'rater', 'n_trials', 'frac_ref_below_test', 'flagged'});
writetable(Scr, fullfile(resDir, 'rater_screening.csv'));
disp(Scr);
A.screening = Scr;
use = Rt;
if opts.excludeFlagged && any(flagged)
    fprintf('[analyze] excluding flagged raters: %s\n', strjoin(raters(flagged), ', '));
    use = Rt(~ismember(Rt.rater, raters(flagged)), :);
end

% ---- per-condition statistics (pooled over sounds)
conds = unique(use.cond_id);
n = numel(conds);
S = table(conds, nan(n,1), nan(n,1), nan(n,1), nan(n,1), nan(n,1), nan(n,1), nan(n,1), nan(n,1), nan(n,1), ...
    'VariableNames', {'cond_id', 'frameRate', 'maxTracks', 'lpOrder', 'stretch', 'n', 'mean_sdg', 'ci95', 'sd_sdg', 'mean_odg'});
for i = 1:n
    v = use.sdg(strcmp(use.cond_id, conds{i}));
    S.n(i) = numel(v); S.mean_sdg(i) = mean(v); S.sd_sdg(i) = std(v);
    if numel(v) > 1, S.ci95(i) = tinv(0.975, numel(v)-1) * std(v) / sqrt(numel(v)); end
    r = strcmp(C.cond_id, conds{i});
    if any(r)
        S.frameRate(i) = C.frameRate(find(r, 1)); S.maxTracks(i) = C.maxTracks(find(r, 1));
        S.lpOrder(i) = C.lpOrder(find(r, 1)); S.stretch(i) = C.stretch(find(r, 1));
        snd = unique(use.sound(strcmp(use.cond_id, conds{i})));
        S.mean_odg(i) = mean(C.odg(r & ismember(C.sound, snd)), 'omitnan');
    end
end
writetable(S, fullfile(resDir, 'summary.csv'));
disp(S);
A.summary = S;

plot_sdg_vs_params(S, fullfile(figDir, 'sdg_vs_parameters.png'));
A.corr = plot_odg_vs_sdg(S, fullfile(figDir, 'odg_vs_sdg.png'));
fprintf('[analyze] summary: %s\n', fullfile(resDir, 'summary.csv'));
end

% ------------------------------------------------------------------------
function plot_sdg_vs_params(S, path)
fig = figure('Visible', 'off', 'Position', [100 100 1200 400], 'Color', 'w');
base = [40 12 8];
spec = {'frameRate', 1, 'frame rate (frames/s)'; 'maxTracks', 2, 'max. number of tracks K'; 'lpOrder', 3, 'LP order p'};
for j = 1:3
    subplot(1, 3, j);
    others = setdiff(1:3, spec{j,2});
    cols = {'frameRate', 'maxTracks', 'lpOrder'};
    sel = S.stretch == 1 & S.(cols{others(1)}) == base(others(1)) & S.(cols{others(2)}) == base(others(2));
    t = sortrows(S(sel, :), spec{j,1});
    if ~isempty(t)
        errorbar(t.(spec{j,1}), t.mean_sdg, t.ci95, 'o-', 'LineWidth', 1.5, 'MarkerFaceColor', 'auto');
        set(gca, 'XScale', 'log', 'XTick', t.(spec{j,1}));
    end
    yline(0, ':'); ylim([-4 0.5]); grid on;
    xlabel(spec{j,3}); ylabel('SDG (mean \pm 95% CI)');
    title(sprintf('vary %s', spec{j,1}));
end
setFontSizeForAll(12);
save_fig(fig, path);
end

function plot_odg_heatmap(C, path)
sel = strcmp(C.type, 'SN') & C.frameRate == 40 & C.stretch == 1;
if ~any(sel) || all(isnan(C.odg(sel))), return; end
K = unique(C.maxTracks(sel)); p = unique(C.lpOrder(sel));
Z = nan(numel(K), numel(p));
for i = 1:numel(K)
    for j = 1:numel(p)
        Z(i, j) = mean(C.odg(sel & C.maxTracks == K(i) & C.lpOrder == p(j)), 'omitnan');
    end
end
fig = figure('Visible', 'off', 'Position', [100 100 560 460], 'Color', 'w');
imagesc(Z); axis xy; colormap(parula); cb = colorbar; cb.Label.String = 'ODG';
set(gca, 'XTick', 1:numel(p), 'XTickLabel', p, 'YTick', 1:numel(K), 'YTickLabel', K);
xlabel('LP order p'); ylabel('max. number of tracks K');
title(sprintf('PEAQ ODG at frame rate 40 (mean of %d sound(s))', numel(unique(C.sound(sel)))));
zr = (Z - min(Z(:))) / max(max(Z(:)) - min(Z(:)), eps);
for i = 1:numel(K)
    for j = 1:numel(p)
        if zr(i,j) > 0.6, tc = 'k'; else, tc = 'w'; end   % readable on bright and dark cells
        text(j, i, sprintf('%.2f', Z(i,j)), 'HorizontalAlignment', 'center', 'Color', tc, 'FontWeight', 'bold');
    end
end
setFontSizeForAll(12);
save_fig(fig, path);
end

function R = plot_odg_vs_sdg(S, path)
ok = isfinite(S.mean_odg) & isfinite(S.mean_sdg);
R = struct('pearson', NaN, 'pPearson', NaN, 'spearman', NaN, 'pSpearman', NaN, 'n', sum(ok));
fig = figure('Visible', 'off', 'Position', [100 100 560 460], 'Color', 'w');
plot(S.mean_odg(ok), S.mean_sdg(ok), 'o', 'MarkerFaceColor', 'auto'); hold on;
text(S.mean_odg(ok), S.mean_sdg(ok), strcat({'  '}, S.cond_id(ok)), 'FontSize', 9);
if sum(ok) >= 3
    [R.pearson, R.pPearson] = corr(S.mean_odg(ok), S.mean_sdg(ok), 'Type', 'Pearson');
    [R.spearman, R.pSpearman] = corr(S.mean_odg(ok), S.mean_sdg(ok), 'Type', 'Spearman');
    c = polyfit(S.mean_odg(ok), S.mean_sdg(ok), 1);
    xx = linspace(min(S.mean_odg(ok)), max(S.mean_odg(ok)), 10);
    plot(xx, polyval(c, xx), '--');
end
grid on; xlabel('ODG (PEAQ Basic)'); ylabel('SDG (listening test)');
title(sprintf('Pearson r = %.2f (p = %.3f), Spearman \\rho = %.2f (p = %.3f), n = %d', ...
    R.pearson, R.pPearson, R.spearman, R.pSpearman, R.n));
setFontSizeForAll(11);
save_fig(fig, path);
fprintf('[analyze] ODG vs SDG: Pearson %.3f (p %.3f), Spearman %.3f (p %.3f), n = %d\n', ...
    R.pearson, R.pPearson, R.spearman, R.pSpearman, R.n);
end

function save_fig(fig, path)
folder = fileparts(path);
if ~exist(folder, 'dir'), mkdir(folder); end
exportgraphics(fig, path, 'Resolution', 150);
close(fig);
fprintf('[analyze] figure: %s\n', path);
end
