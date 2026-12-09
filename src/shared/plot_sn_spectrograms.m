function plot_sn_spectrograms(x, y, xNoise, noiseResynth, S, figPath, titleStr)
%PLOT_SN_SPECTROGRAMS 4-panel spectrogram figure: x (with tracks), S part, x_noise, noise resynthesis.
%   Uses the professor's mySpecgram (Blackman(M), 3/4 overlap, FFT length N)
%   and setFontSizeForAll. Saves a PNG to figPath.
if nargin < 7, titleStr = ''; end
fs = S.fs;
w = blackman(S.M);
prm.fs = fs;
fig = figure('Visible', 'off', 'Position', [100 100 1000 900], 'Color', 'w');
sigs = {x, y, xNoise, noiseResynth};
names = {'Original x', 'Sine part y (resynthesis)', 'Residual x_{noise} = x - y_{dec}', 'Noise resynthesis (LPC)'};
for i = 1:4
    subplot(4, 1, i);
    mySpecgram(sigs{i}(:), w, round(S.M*3/4), S.N, prm);
    caxis_all = 20*log10(max(abs(x)) * sum(w)) + [-90 0];
    clim(caxis_all);
    title(names{i});
    if i == 1
        hold on;
        t = ((0:S.nFrames-1)*S.R + S.M/2) / fs;
        fk = S.freqs * fs/(2*pi) / 1000;
        fk(~S.trackOn) = NaN;
        plot(t, fk.', '.', 'Color', [0 0.7 0], 'MarkerSize', 4);
        hold off;
    end
    if i < 4, xlabel(''); end
end
if ~isempty(titleStr), sgtitle(titleStr, 'Interpreter', 'none'); end
setFontSizeForAll(11);
folder = fileparts(figPath);
if ~isempty(folder) && ~exist(folder, 'dir'), mkdir(folder); end
exportgraphics(fig, figPath, 'Resolution', 150);
close(fig);
end
