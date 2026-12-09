function y = sine_synthesis(S, P)
%SINE_SYNTHESIS Resynthesize the S part with AdditiveSynth2026_HsuSM + Hann OLA.
%   y = sine_synthesis(S, P)
%   P.stretch        time-stretch factor, synthesis hop Rnew = round(R*stretch)
%   P.pitchSemitones pitch shift, all track frequencies are multiplied by 2^(st/12)
%   P.maxJump        Hz, passed to AdditiveSynth2026_HsuSM
%
%   Same loop as AsasHw4SinMod_2026.m, except:
%   - the bug-fixed AdditiveSynth2026_HsuSM is used;
%   - amplitudes are divided by gamma = sum(blackman)/2 so that y has the
%     same scale as x (needed for S+N mixing and for x - y);
%   - frequencies above Nyquist after pitch shifting are muted (HW4 compared
%     rad/sample with fs/2 in Hz);
%   - synthesis starts at frame 1 (HW4 started at frame 2).
%   Phases are NOT the measured ones: AdditiveSynth2026_HsuSM keeps phase
%   continuity between frames and starts new tracks at phase 0.
%   Output length is (nFrames+1)*Rnew; the caller trims to round(nx*stretch).
P = default_params(P);
fRatio = 2^(P.pitchSemitones/12);
R = S.R;
Rnew = max(1, round(R*P.stretch));
K = size(S.amps, 1);

ampsCal = S.amps - 20*log10(S.gamma);       % 10^(A/20) is now the linear amplitude
freqsNew = S.freqs * fRatio;
over = freqsNew >= pi;
ampsCal(over) = -199; freqsNew(over) = 0;
ampsCal(~S.trackOn) = -199;

y = zeros((S.nFrames+1)*Rnew, 1);
state = zeros(K, 3);                         % [unused, previous freqs, previous phases]
for m = 1:S.nFrames
    if m > 1, state(:, 2) = freqsNew(:, m-1); end
    tt = (m-1)*Rnew + (1:2*Rnew);
    [ys, phaseUpdate] = AdditiveSynth2026_HsuSM(ampsCal(:, m), freqsNew(:, m), Rnew, state, S.fs, P.maxJump);
    y(tt) = y(tt) + ys;
    state(:, 3) = phaseUpdate;
end
end
