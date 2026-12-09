function S = sine_analysis(x, fs, P)
%SINE_ANALYSIS Sinusoidal analysis (Lec 7 p.6, upper-left blocks).
%   S = sine_analysis(x, fs, P)
%   Blackman window (length M) -> zero-padded FFT (length N >= 5M) ->
%   peak picking with mySinAnalysis2026 (amps in dB, freqs in rad/sample,
%   phases in rad, phase referenced to the first sample of the frame) ->
%   trajectory formation (form_trajectories, McAulay-Quatieri style).
%
%   Output struct S (K = P.maxTracks):
%     amps    K x nFrames  peak level in dB of |FFT(blackman .* x)|, -199 = empty slot
%     freqs   K x nFrames  rad/sample, 0 for empty slots
%     phases  K x nFrames  rad, s_m[n] = 10^(A/20)/gamma * cos(w*n + phi), n = 0..M-1
%     trackOn K x nFrames  logical, slot k holds a live track in frame m
%     gamma   sum(blackman(M))/2, amplitude normalization (Lec 7 p.6)
%     fs, M, R, N, nFrames, frameRate, maxJump, minSep, nx
%   Row k of every matrix is one trajectory (slot) across frames.
P = default_params(P);
x = x(:);
F = frame_params(fs, P.frameRate, numel(x), P.zeroPadFactor);
M = F.M; R = F.R; N = F.N; nF = F.nFrames; K = P.maxTracks;

w = blackman(M);
rawA = -199*ones(K, nF); rawF = zeros(K, nF); rawP = zeros(K, nF);
for m = 1:nF
    tt = (m-1)*R + (1:M);
    xw = w .* x(tt);
    if ~any(xw), continue; end                 % digital silence: no peaks
    Xw = fft(xw, N);
    [A, Fq, Ph] = mySinAnalysis2026(Xw(1:N/2), K, fs/2, P.minSep);
    % mySinAnalysis2026 returns 0 dB at 0 rad/sample when no peak is found,
    % and -199 dB for unused rows; mark both as empty.
    bad = ~isfinite(A) | ~isfinite(Fq) | ~isfinite(Ph) | Fq <= 0 | A <= -199;
    A(bad) = -199; Fq(bad) = 0; Ph(bad) = 0;
    rawA(:, m) = A; rawF(:, m) = Fq; rawP(:, m) = Ph;
end

[S.amps, S.freqs, S.phases, S.trackOn] = form_trajectories(rawA, rawF, rawP, fs, P.maxJump);
S.gamma = sum(w)/2;
S.fs = fs; S.M = M; S.R = R; S.N = N; S.nFrames = nF; S.nx = numel(x);
S.frameRate = P.frameRate; S.maxJump = P.maxJump; S.minSep = P.minSep;
end
