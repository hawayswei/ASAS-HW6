function mp5 = mp5_encode(S, Nz, P, matPath, verbose)
%MP5_ENCODE Pack all S+N parameters into one struct / .mat file (Lec 7 p.5).
%   mp5 = mp5_encode(S, Nz, P)            -> struct only
%   mp5 = mp5_encode(S, Nz, P, matPath)   -> also save(matPath, 'mp5')
%   Fields: fs, frameRate, p, maxTracks, nFrames, M, R, gamma, nx, minSep,
%   maxJump, preEmph, amps, freqs, phases (K x nFrames), LP (p x nFrames),
%   sigma (1 x nFrames).
%   Prints numbers per second of the parameter stream vs. samples per second.
%   The "player" needs amps, freqs, LP, sigma (and the header); phases are
%   kept because the decomposition (x - y) needs them.
if nargin < 4, matPath = ''; end
if nargin < 5, verbose = true; end
if S.nFrames ~= Nz.nFrames || S.R ~= Nz.R || S.fs ~= Nz.fs
    error('mp5_encode:mismatch', 'S and N parts must share fs, R and nFrames.');
end
mp5.format = 'MP5 (ASAS HW6)';
mp5.fs = S.fs; mp5.frameRate = S.frameRate; mp5.p = Nz.p;
mp5.maxTracks = size(S.amps, 1); mp5.nFrames = S.nFrames;
mp5.M = S.M; mp5.R = S.R; mp5.N = S.N; mp5.gamma = S.gamma; mp5.nx = S.nx;
mp5.minSep = S.minSep; mp5.maxJump = S.maxJump; mp5.preEmph = Nz.preEmph;
mp5.amps = S.amps; mp5.freqs = S.freqs; mp5.phases = S.phases;
mp5.LP = Nz.LP; mp5.sigma = Nz.sigma;
mp5.seed = P.seed;

dur = S.nx / S.fs;
nAll = numel(mp5.amps) + numel(mp5.freqs) + numel(mp5.phases) + numel(mp5.LP) + numel(mp5.sigma);
nPlayer = nAll - numel(mp5.phases);
mp5.numbersPerSecond = nAll / dur;
mp5.numbersPerSecondPlayer = nPlayer / dur;
if verbose
    fprintf('[mp5] K=%d, p=%d, %d frames (%.1f frames/s): %.0f numbers/s (%.0f without phases) vs %d samples/s (ratio %.3f / %.3f)\n', ...
        mp5.maxTracks, mp5.p, mp5.nFrames, mp5.nFrames/dur, mp5.numbersPerSecond, mp5.numbersPerSecondPlayer, ...
        S.fs, mp5.numbersPerSecond/S.fs, mp5.numbersPerSecondPlayer/S.fs);
end
if ~isempty(matPath)
    folder = fileparts(matPath);
    if ~isempty(folder) && ~exist(folder, 'dir'), mkdir(folder); end
    save(matPath, 'mp5');
end
end
