function noiseResynth = noise_synthesis(Nz, P)
%NOISE_SYNTHESIS Noise resynthesis from {LP, sigma} (Lec 7 p.7, receiver side).
%   noiseResynth = noise_synthesis(Nz, P)
%   For every frame m:
%     e'[n] ~ N(0, sigma_m^2) i.i.d.   (rng(P.seed) once at the start)
%     v = filter(1, A_m(z), e')         all-pole filtering, start-up transient discarded
%     v = v .* wH                        periodic Hann of length 2*Rnew
%     overlap-add with hop Rnew = round(R*P.stretch)
%   The noise is time-stretched with Rnew but never pitch-shifted.
%
%   Gain: two independent Hann-windowed noise frames at 50% overlap add up
%   to an average power of mean(wH(1:Rnew).^2 + wH(Rnew+1:end).^2) = 3/4,
%   so the output is multiplied by 1/sqrt(3/4) ("theory" calibration).
%   P.noiseGainMode = 'match' is applied in run_sn (global RMS match).
%   Output length is (nFrames+1)*Rnew; the caller trims it.
P = default_params(P);
rng(P.seed);
Rnew = max(1, round(Nz.R * P.stretch));
Lf = 2*Rnew;
wH = hann(Lf, 'periodic');
olaPow = mean(wH(1:Rnew).^2 + wH(Rnew+1:end).^2);
gain = 1/sqrt(olaPow);
nWarm = max(10*Nz.p, Lf);           % samples discarded to skip the filter transient

noiseResynth = zeros((Nz.nFrames+1)*Rnew, 1);
for m = 1:Nz.nFrames
    e = randn(nWarm + Lf, 1);       % always draw, so the random stream does not depend on silence
    if Nz.sigma(m) == 0, continue; end
    v = filter(1, [1; Nz.LP(:, m)].', Nz.sigma(m)*e);
    v = v(nWarm+1:end);
    tt = (m-1)*Rnew + (1:Lf);
    noiseResynth(tt) = noiseResynth(tt) + gain * v .* wH;
end
if Nz.preEmph > 0
    noiseResynth = filter(1, [1 -Nz.preEmph], noiseResynth);   % de-emphasis
end
end
