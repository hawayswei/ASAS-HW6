function F = frame_params(fs, frameRate, nx, zeroPadFactor)
%FRAME_PARAMS Frame geometry shared by the S and N parts (same as AsasHw4SinMod_2026.m).
%   M       = floor(fs/frameRate)            frame length (samples)
%   R       = floor(M/2)                     hop size (50% overlap)
%   nFrames = floor(nx/M)*2 - 1              number of analysis frames
%   N       = 2^(1+floor(log2(zpf*M+1)))     FFT length (>= zpf*M)
%   Note: with hop R = M/2 there are about 2*frameRate frames per second.
if nargin < 4 || isempty(zeroPadFactor), zeroPadFactor = 5; end
F.M = floor(fs/frameRate);
F.R = floor(F.M/2);
F.nFrames = floor(nx/F.M)*2 - 1;
F.N = 2^(1 + floor(log2(zeroPadFactor*F.M + 1)));
if F.nFrames < 1
    error('frame_params:tooShort', 'Signal (%d samples) is shorter than one frame (M = %d).', nx, F.M);
end
end
