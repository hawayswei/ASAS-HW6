function out = run_sn(wavPath, params)
%RUN_SN Decompose one sound into Sine + Noise, resynthesize, write files and figures.
%   out = run_sn(wavPath)
%   out = run_sn(wavPath, struct('frameRate',40,'maxTracks',12,'lpOrder',8, ...
%                                'stretch',1,'pitchSemitones',0,'seed',1))
%   Any field of default_params can be given in params.
%
%   Files written (one common gain for all of them):
%     audio_out/<sound>/_run_sn/<sound>_orig.wav     original (mono, fs = params.fs)
%     audio_out/<sound>/_run_sn/<sound>_S.wav        sine part, resynthesized (AdditiveSynth2026_HsuSM)
%     audio_out/<sound>/_run_sn/<sound>_xnoise.wav   residual x - y_dec
%     audio_out/<sound>/_run_sn/<sound>_N.wav        noise resynthesis (LPC)
%     audio_out/<sound>/_run_sn/<sound>_SN.wav       S + N
%     audio_out/<sound>/_run_sn/<sound>_<tag>_S/N/SN.wav   if stretch ~= 1 or pitchSemitones ~= 0
%     results/<sound>.mp5.mat        all parameters (mp5 struct)
%     figures/<sound>_spectrograms.png
%   out contains every signal, the S/N structs, the residual check (out.decomp),
%   the noise level check (out.noiseCheck), the gain used and the file paths.
if nargin < 2, params = struct(); end
setup_paths();
P = default_params(params);
[~, sound] = fileparts(wavPath);
if P.verbose
    fprintf('=== run_sn: %s | frameRate %g, maxTracks %d, lpOrder %d, stretch %g, pitch %+g st, seed %d ===\n', ...
        sound, P.frameRate, P.maxTracks, P.lpOrder, P.stretch, P.pitchSemitones, P.seed);
end
[x, fs] = load_input(wavPath, P.fs);
out = sn_process(x, fs, P);
out.sound = sound;

save(fullfile(P.resultsDir, [sound '.mp5.mat']), '-struct', 'out', 'mp5');

if P.writeAudio
    base = fullfile(P.outDir, sound, '_run_sn', sound);
    if ~exist(fileparts(base), 'dir'), mkdir(fileparts(base)); end
    sigs = {out.x, out.y, out.xNoise, out.noise, out.mix};
    paths = strcat(base, {'_orig.wav', '_S.wav', '_xnoise.wav', '_N.wav', '_SN.wav'});
    if ~isempty(out.mod)
        sigs = [sigs, {out.mod.y, out.mod.noise, out.mod.mix}];
        paths = [paths, strcat([base '_' out.mod.tag], {'_S.wav', '_N.wav', '_SN.wav'})];
    end
    out.gain = write_common_gain(sigs, paths, fs);
    out.files = paths;
    if P.verbose, fprintf('[run_sn] wrote %d files to %s (common gain %.3f)\n', numel(paths), P.outDir, out.gain); end
end
if P.makeFigures
    out.figure = fullfile(P.figDir, [sound '_spectrograms.png']);
    plot_sn_spectrograms(out.x, out.y, out.xNoise, out.noise, out.S, out.figure, ...
        sprintf('%s: frameRate %g, K = %d, p = %d', sound, P.frameRate, P.maxTracks, P.lpOrder));
    if P.verbose, fprintf('[run_sn] figure: %s\n', out.figure); end
end
end
