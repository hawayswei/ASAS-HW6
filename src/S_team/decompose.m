function [xNoise, D] = decompose(x, yDec, S, verbose)
%DECOMPOSE x_noise = x - y (Lec 7 p.6) and residual checks.
%   [xNoise, D] = decompose(x, yDec, S)
%   yDec must be the phase-locked sine part from sine_sum_frames (not
%   normalized). Lengths are aligned to L = min(length(x), length(yDec)).
%
%   D.residualDb            10*log10(E_noise / E_x), negative = energy removed
%   D.peakReductionDb...    for every tracked peak in interior frames:
%                           |X_w(f_k)| / |Xnoise_w(f_k)| in dB (Blackman, same N)
%   D.fracPeaksOver20dB     fraction of tracked peaks attenuated by > 20 dB
if nargin < 4, verbose = true; end
x = x(:); yDec = yDec(:);
L = min(numel(x), numel(yDec));
x = x(1:L); yDec = yDec(1:L);
xNoise = x - yDec;

D.L = L;
D.energyX = sum(x.^2);
D.energyS = sum(yDec.^2);
D.energyNoise = sum(xNoise.^2);
D.residualDb = 10*log10(D.energyNoise / max(D.energyX, eps));

w = blackman(S.M);
red = [];
for m = 2:S.nFrames-1                       % skip the half-covered edge frames
    on = S.trackOn(:, m);
    tt = (m-1)*S.R + (1:S.M);
    if ~any(on) || tt(end) > L, continue; end
    X = fft(w .* x(tt), S.N);
    E = fft(w .* xNoise(tt), S.N);
    bins = round(S.freqs(on, m)/(2*pi)*S.N) + 1;
    red = [red; 20*log10(abs(X(bins)) + eps) - 20*log10(abs(E(bins)) + eps)]; %#ok<AGROW>
end
D.nPeaks = numel(red);
D.peakReductionDbMedian = median(red);
D.peakReductionDbMean = mean(red);
D.fracPeaksOver20dB = mean(red > 20);

if verbose
    fprintf('[decompose] residual energy: %.2f dB re x (S part %.2f dB re x)\n', ...
        D.residualDb, 10*log10(D.energyS/max(D.energyX, eps)));
    fprintf('[decompose] tracked peaks checked: %d, attenuation median %.1f dB, mean %.1f dB, >20 dB: %.0f%%\n', ...
        D.nPeaks, D.peakReductionDbMedian, D.peakReductionDbMean, 100*D.fracPeaksOver20dB);
end
end
