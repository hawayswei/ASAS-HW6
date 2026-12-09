function P = default_params(P)
%DEFAULT_PARAMS Fill in every missing field of the parameter struct P.
%   P = default_params()            -> all defaults
%   P = default_params(struct(...)) -> user fields kept, the rest filled in
%
%   Shared by S team and N team so that both use the same fs, frameRate,
%   M = floor(fs/frameRate) and R = floor(M/2).
if nargin < 1 || isempty(P), P = struct(); end

d.fs             = 16000;  % common sampling rate (Hz) after load_input
d.frameRate      = 40;     % "frames per second" as in AsasHw4SinMod_2026: M = floor(fs/frameRate)
d.maxTracks      = 12;     % maximum number of sinusoidal tracks (K)
d.lpOrder        = 8;      % linear prediction order (p)
d.stretch        = 1;      % time-stretch factor, Rnew = round(R*stretch)
d.pitchSemitones = 0;      % pitch shift of the S part only (semitones)
d.seed           = 1;      % rng seed for the noise resynthesis
d.minSep         = 80;     % Hz, minimum separation of spectral peaks (HW4 default)
d.maxJump        = 200;    % Hz, maximum frequency jump of a track (HW4 default)
d.zeroPadFactor  = 5;      % FFT length N >= zeroPadFactor*M (power of two)
d.preEmph        = 0;      % 0 = off; e.g. 0.95 for (1 - 0.95 z^-1) before LPC
d.noiseGainMode  = 'theory'; % 'theory' (Hann-OLA power compensation) or 'match' (global RMS match)
d.writeAudio     = true;
d.makeFigures    = true;
d.verbose        = true;
d.outDir         = fullfile(hw6_root, 'audio_out');
d.figDir         = fullfile(hw6_root, 'figures');
d.resultsDir     = fullfile(hw6_root, 'results');

fn = fieldnames(d);
for i = 1:numel(fn)
    if ~isfield(P, fn{i}) || isempty(P.(fn{i}))
        P.(fn{i}) = d.(fn{i});
    end
end
end
