function R = sn_process(x, fs, P, S, yDec)
%SN_PROCESS Full S+N chain on one signal, no file I/O (shared by run_sn and run_grid).
%   R = sn_process(x, fs, P)
%   R = sn_process(x, fs, P, S, yDec)  -> reuse a sine analysis (grid speed-up)
%
%   Chain (Lec 7 p.4/p.6/p.7):
%     S      = sine_analysis(x)                  amps/freqs/phases, tracks
%     yDec   = sine_sum_frames(S)                phase-locked sine part
%     xNoise = x - yDec                          (decompose, not normalized)
%     Nz     = noise_analysis(xNoise)            LP, sigma
%     mp5    = mp5_encode(S, Nz) -> mp5_decode   ("player" round trip)
%     y      = sine_synthesis(S)                 AdditiveSynth2026_HsuSM + OLA
%     noise  = noise_synthesis(Nz)               sigma*randn -> 1/A(z) -> Hann OLA
%     mix    = y + noise
%   If P.stretch ~= 1 or P.pitchSemitones ~= 0, R.mod holds the modified
%   S-only, N-only and S+N signals (noise is stretched, never pitch-shifted).
%   All signals are in the scale of x (no normalization).
P = default_params(P);
x = x(:);
L = numel(x);
if nargin < 4 || isempty(S)
    S = sine_analysis(x, fs, P);
end
if nargin < 5 || isempty(yDec)
    yDec = sine_sum_frames(S, L);
end
[xNoise, D] = decompose(x, yDec, S, P.verbose);
Nz = noise_analysis(xNoise, fs, P, S.nFrames);
mp5 = mp5_encode(S, Nz, P, '', P.verbose);
[S2, Nz2] = mp5_decode(mp5);                    % resynthesize from the stored parameters only

P1 = P; P1.stretch = 1; P1.pitchSemitones = 0;
y = fit_length(sine_synthesis(S2, P1), L);
noise = fit_length(noise_synthesis(Nz2, P1), L);
C = check_noise_level(xNoise, noise, Nz, P.verbose);
if strcmpi(P.noiseGainMode, 'match')
    noise = noise * C.matchGain;
end

R.x = x; R.fs = fs; R.P = P; R.S = S; R.Nz = Nz; R.mp5 = mp5;
R.yDec = yDec; R.xNoise = xNoise; R.y = y; R.noise = noise; R.mix = y + noise;
R.decomp = D; R.noiseCheck = C;

R.mod = [];
if P.stretch ~= 1 || P.pitchSemitones ~= 0
    Lm = round(L * P.stretch);
    ym = fit_length(sine_synthesis(S2, P), Lm);
    Pn = P; Pn.pitchSemitones = 0;
    nm = fit_length(noise_synthesis(Nz2, Pn), Lm);
    if strcmpi(P.noiseGainMode, 'match'), nm = nm * C.matchGain; end
    R.mod.y = ym; R.mod.noise = nm; R.mod.mix = ym + nm;
    R.mod.tag = sprintf('st%.2f_ps%+d', P.stretch, round(P.pitchSemitones));
end
end
