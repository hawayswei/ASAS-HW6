function Nz = noise_analysis(xNoise, fs, P, nFrames)
%NOISE_ANALYSIS Linear-predictive encoding of the noise part (Lec 7 p.7).
%   Nz = noise_analysis(xNoise, fs, P)            -> nFrames from frame_params
%   Nz = noise_analysis(xNoise, fs, P, nFrames)   -> same frame count as the S part
%
%   Frames use the SAME geometry as the S part: length M, hop R, frame m
%   covers samples (m-1)R+1 ... (m-1)R+M. Each frame gets a rectangular
%   window, then [a, g] = lpc(frame, p) (autocorrelation method),
%   sigma = sqrt(g) = RMS of the prediction error e[n].
%   Optional pre-emphasis (1 - P.preEmph z^-1) before LPC (HW5 starter).
%
%   Output struct Nz:
%     LP        p x nFrames, A(z) = 1 + sum_k LP(k,m) z^-k  (MATLAB lpc sign convention;
%               the slide's a_k in e[n] = x[n] - sum a_k x[n-k] equals -LP(k,m))
%     sigma     1 x nFrames, excitation standard deviation
%     frameRms  1 x nFrames, RMS of xNoise in each analysis frame (for checks)
%     silent    1 x nFrames, true when the frame was too quiet / lpc failed
%     fs, M, R, nFrames, p, preEmph
P = default_params(P);
v0 = xNoise(:);
F = frame_params(fs, P.frameRate, numel(v0), P.zeroPadFactor);
if nargin < 4 || isempty(nFrames), nFrames = F.nFrames; end
M = F.M; R = F.R; p = P.lpOrder;
if M <= p
    error('noise_analysis:order', 'Frame length M = %d must exceed LP order p = %d.', M, p);
end
if P.preEmph > 0
    v = filter([1 -P.preEmph], 1, v0);
else
    v = v0;
end

LP = zeros(p, nFrames); sigma = zeros(1, nFrames);
frameRms = zeros(1, nFrames); silent = false(1, nFrames);
for m = 1:nFrames
    tt = (m-1)*R + (1:M);
    tt = tt(tt <= numel(v));
    fr = v(tt);                                  % rectangular window
    frameRms(m) = sqrt(mean(v0(tt).^2));
    if numel(fr) <= p || sqrt(mean(fr.^2)) < 1e-7
        silent(m) = true; continue;
    end
    [a, g] = lpc(fr, p);
    if any(~isfinite(a)) || ~isfinite(g) || g <= 0
        silent(m) = true; continue;
    end
    LP(:, m) = a(2:end).';
    sigma(m) = sqrt(g);
end

Nz.LP = LP; Nz.sigma = sigma; Nz.frameRms = frameRms; Nz.silent = silent;
Nz.fs = fs; Nz.M = M; Nz.R = R; Nz.nFrames = nFrames; Nz.p = p; Nz.preEmph = P.preEmph;
end
