function yDec = sine_sum_frames(S, nx)
%SINE_SUM_FRAMES Phase-locked sine part used for the decomposition (Lec 7 p.6).
%   yDec = sine_sum_frames(S, nx)
%   For every frame m (n = 0..M-1):
%     s_m[n] = sum_k 10^(A_km/20)/gamma * cos(w_km*n + phi_km)   (measured phases)
%     yDec  += s_m[n] * wH[n] shifted by (m-1)R,  wH = periodic Hann(M)
%   so that x_noise = x - yDec = sum_m (x[n+mR]wH[n] - s_m[n]wH[n]).
%   This is NOT a resynthesis (no stretching / pitch shifting), it only
%   provides the waveform-matched sine part to subtract from x.
if nargin < 2, nx = S.nx; end
M = S.M; R = S.R;
wH = hann(M, 'periodic');       % COLA = 1 with hop M/2
n = (0:M-1).';
yDec = zeros(max(nx, (S.nFrames-1)*R + M), 1);
for m = 1:S.nFrames
    on = S.trackOn(:, m);
    if ~any(on), continue; end
    mags = 10.^(S.amps(on, m)/20) / S.gamma;
    s = cos(n*S.freqs(on, m).' + S.phases(on, m).') * mags;
    tt = (m-1)*R + (1:M);
    yDec(tt) = yDec(tt) + s .* wH;
end
yDec = yDec(1:nx);
end
