function C = check_noise_level(xNoise, noiseResynth, Nz, verbose)
%CHECK_NOISE_LEVEL Compare per-frame RMS of x_noise and noiseResynth (stretch = 1 only).
%   C = check_noise_level(xNoise, noiseResynth, Nz)
%   Uses the analysis frames of Nz (length M, hop R).
%   C.diffDb        1 x nFrames, 20*log10(rms(resynth)/rms(xNoise)) per frame
%   C.medianDiffDb  median over non-silent frames (0 dB = perfect calibration)
%   C.iqrDb         interquartile range of diffDb
%   C.globalDiffDb  20*log10(rms(resynth)/rms(xNoise)) over the whole signal
%   C.envCorr       correlation of the two dB envelopes
%   C.matchGain     global gain that would make the total RMS equal
if nargin < 4, verbose = true; end
L = min(numel(xNoise), numel(noiseResynth));
a = xNoise(1:L); b = noiseResynth(1:L);
d = nan(1, Nz.nFrames); ea = d; eb = d;
for m = 1:Nz.nFrames
    tt = (m-1)*Nz.R + (1:Nz.M);
    if tt(end) > L || Nz.silent(m), continue; end
    ea(m) = 20*log10(sqrt(mean(a(tt).^2)) + eps);
    eb(m) = 20*log10(sqrt(mean(b(tt).^2)) + eps);
    d(m) = eb(m) - ea(m);
end
ok = isfinite(d);
C.diffDb = d;
C.medianDiffDb = median(d(ok));
C.iqrDb = iqr(d(ok));
C.globalDiffDb = 20*log10(sqrt(mean(b.^2)) / sqrt(mean(a.^2)));
C.envCorr = corr(ea(ok).', eb(ok).');
C.matchGain = sqrt(mean(a.^2)) / max(sqrt(mean(b.^2)), eps);
if verbose
    fprintf('[noise check] per-frame RMS(resynth) - RMS(x_noise): median %+.2f dB, IQR %.2f dB; global %+.2f dB; envelope corr %.3f\n', ...
        C.medianDiffDb, C.iqrDb, C.globalDiffDb, C.envCorr);
end
end
