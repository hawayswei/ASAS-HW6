function [odg, info] = peaq_odg(ref, test, fs, verbose, align)
%PEAQ_ODG PEAQ Basic ODG of test vs. ref (Kabal's PQevalAudio).
%   odg = peaq_odg('ref.wav', 'test.wav')
%   odg = peaq_odg(refSignal, testSignal, fs)
%   odg = peaq_odg(ref, test, fs, verbose, align)
%   Pre-processing: mono, resample to 48 kHz, same length. Time alignment is
%   checked with 1-ms energy envelopes (+-20 ms); a lag is reported in
%   info.lag and only compensated when align = true (default false, since
%   run_sn / run_grid outputs are aligned by construction). Both signals
%   keep their relative level; they are scaled together only if one would clip.
%   info.lag (samples at 48 kHz), info.L, info.seconds.
if nargin < 3, fs = []; end
if nargin < 4 || isempty(verbose), verbose = false; end
if nargin < 5 || isempty(align), align = false; end
if ischar(ref) || isstring(ref)
    [ref, fsr] = audioread(ref);
    [test, fst] = audioread(test);
else
    fsr = fs; fst = fs;
end
ref = to48k(ref, fsr);
test = to48k(test, fst);

L = min(numel(ref), numel(test));
% Alignment check on 1-ms energy envelopes: waveform cross-correlation is
% meaningless here because the resynthesized sines do not keep x's phases.
hop = 48;
eR = envelope_db(ref(1:L), hop); eT = envelope_db(test(1:L), hop);
[c, lags] = xcorr(eR - mean(eR), eT - mean(eT), 20);
[~, im] = max(c);
lag = lags(im) * hop;                % ref(n) ~ test(n - lag), resolution 1 ms
if align && lag ~= 0
    if lag > 0
        test = [zeros(lag, 1); test];
    else
        test = test(1-lag:end);
    end
elseif abs(lag) > 5*hop
    warning('peaq_odg:lag', 'Envelope lag of %d samples (%.1f ms) at 48 kHz; signals may be misaligned.', lag, lag/48);
end
L = min(numel(ref), numel(test));
ref = ref(1:L); test = test(1:L);

pk = max([abs(ref); abs(test)]);
if pk >= 1
    ref = ref * 0.99/pk; test = test * 0.99/pk;
end

fR = [tempname '_ref.wav']; fT = [tempname '_test.wav'];
audiowrite(fR, ref, 48000, 'BitsPerSample', 24);
audiowrite(fT, test, 48000, 'BitsPerSample', 24);
cleanup = onCleanup(@() delete_quiet(fR, fT));
t0 = tic;
logText = evalc('odg = PQevalAudioODG(fR, fT);');
info.lag = lag; info.L = L; info.seconds = toc(t0); info.log = logText;
if verbose
    fprintf('[peaq] ODG %.3f (lag %d samples @48k, %.1f s audio, %.1f s compute)\n', odg, lag, L/48000, info.seconds);
end
end

function e = envelope_db(y, hop)
n = floor(numel(y)/hop);
e = 10*log10(mean(reshape(y(1:n*hop), hop, n).^2, 1) + 1e-10);
e = e(:);
end

function y = to48k(y, fs)
y = mean(y, 2);
if fs ~= 48000, y = resample(y, 48000, fs); end
y = y(:);
end

function delete_quiet(varargin)
for i = 1:nargin
    if exist(varargin{i}, 'file'), delete(varargin{i}); end
end
end
