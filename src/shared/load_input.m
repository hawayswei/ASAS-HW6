function [x, fs] = load_input(wavPath, fsTarget)
%LOAD_INPUT Read a sound file, convert to mono, resample to a common fs.
%   [x, fs] = load_input(wavPath)          -> fs = 16000 Hz
%   [x, fs] = load_input(wavPath, 48000)
%   x is a column vector in the original scale (no normalization here).
if nargin < 2 || isempty(fsTarget), fsTarget = 16000; end
[x, fsIn] = audioread(wavPath);
x = mean(x, 2);                      % mono (average of channels)
if fsIn ~= fsTarget
    x = resample(x, fsTarget, fsIn); % Signal Processing Toolbox
end
fs = fsTarget;
x = x(:);
end
