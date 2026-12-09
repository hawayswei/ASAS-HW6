function [S, Nz, P] = mp5_decode(in)
%MP5_DECODE Unpack an MP5 struct or .mat file into the S and N structs.
%   [S, Nz, P] = mp5_decode('file.mat')   or   mp5_decode(mp5struct)
%   S and Nz can be fed directly to sine_synthesis / noise_synthesis.
%   P holds frameRate, maxTracks, lpOrder, maxJump, minSep, preEmph, seed;
%   set P.stretch / P.pitchSemitones before resynthesis ("control data").
if ischar(in) || isstring(in)
    tmp = load(in, 'mp5');
    mp5 = tmp.mp5;
else
    mp5 = in;
end
S.amps = mp5.amps; S.freqs = mp5.freqs; S.phases = mp5.phases;
S.trackOn = mp5.amps > -199;
S.gamma = mp5.gamma; S.fs = mp5.fs; S.M = mp5.M; S.R = mp5.R; S.N = mp5.N;
S.nFrames = mp5.nFrames; S.nx = mp5.nx; S.frameRate = mp5.frameRate;
S.maxJump = mp5.maxJump; S.minSep = mp5.minSep;

Nz.LP = mp5.LP; Nz.sigma = mp5.sigma; Nz.silent = mp5.sigma == 0;
Nz.fs = mp5.fs; Nz.M = mp5.M; Nz.R = mp5.R; Nz.nFrames = mp5.nFrames;
Nz.p = mp5.p; Nz.preEmph = mp5.preEmph; Nz.frameRms = nan(1, mp5.nFrames);

P = default_params(struct('fs', mp5.fs, 'frameRate', mp5.frameRate, 'maxTracks', mp5.maxTracks, ...
    'lpOrder', mp5.p, 'maxJump', mp5.maxJump, 'minSep', mp5.minSep, 'preEmph', mp5.preEmph, 'seed', mp5.seed));
end
