function varargout = wavread(file, arg)
%WAVREAD Minimal stand-in for the removed MATLAB wavread(), used ONLY by
%   Kabal's PQevalAudio code (PQwavFilePar.m, PQgetData.m).
%   [siz, fs, nbits] = wavread(file, 'size')   siz = [nSamples nChannels]
%   [y, fs, nbits]   = wavread(file, [n1 n2])  samples n1..n2, range -1..1
info = audioinfo(file);
if nargin > 1 && ischar(arg) && strcmpi(arg, 'size')
    varargout = {[info.TotalSamples, info.NumChannels], info.SampleRate, info.BitsPerSample};
    return;
end
if nargin > 1
    [y, fs] = audioread(file, double(arg));
else
    [y, fs] = audioread(file);
end
varargout = {y, fs, info.BitsPerSample};
end
