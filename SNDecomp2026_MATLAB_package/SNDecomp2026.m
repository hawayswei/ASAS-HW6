function result = SNDecomp2026(inputFile, varargin)
% SNDecomp2026  Sine + Noise decomposition following ASAS Lecture 7.
%
% Usage:
%   result = SNDecomp2026("input.wav");
%   result = SNDecomp2026("input.wav","NumTracks",20,"LPCOrder",8);
%
% The two supplied functions must be on the MATLAB path:
%   mySinAnalysis2026.m
%   AdditiveSynth2026_HsuSM.m
%
% Outputs are written beside the input file:
%   *_sine.wav, *_noise_residual.wav, *_noise_resynth.wav,
%   *_reconstruction.wav
%
% The returned struct contains the signals and frame parameters.
%
% Method (Lecture 7):
%   1. Blackman-windowed, zero-padded FFT peak analysis.
%   2. Sinusoidal trajectory synthesis with Hann-windowed 50% overlap.
%   3. Residual x_noise = x - y_sine.
%   4. Framewise LPC analysis of the residual using a rectangular window.
%   5. Estimate excitation magnitude from the LPC prediction error.
%   6. Resynthesize noise by filtering Gaussian white noise through 1/A(z),
%      then Hann-window and overlap-add.

ip = inputParser;
ip.addParameter("NumTracks", 20, @(v)isnumeric(v)&&isscalar(v)&&v>=1);
ip.addParameter("LPCOrder", 8, @(v)isnumeric(v)&&isscalar(v)&&v>=1);
ip.addParameter("FrameRate", 40, @(v)isnumeric(v)&&isscalar(v)&&v>0);
ip.addParameter("MinPeakSeparationHz", 30, @(v)isnumeric(v)&&isscalar(v)&&v>=0);
ip.addParameter("MaxJumpHz", 100, @(v)isnumeric(v)&&isscalar(v)&&v>0);
ip.addParameter("FFTMultiplier", 8, @(v)isnumeric(v)&&isscalar(v)&&v>=2); %#ok<*NVREPL>
ip.addParameter("Emphasis", 0.95, @(v)isnumeric(v)&&isscalar(v)&&v>=0&&v<1);
ip.addParameter("RandomSeed", 0, @(v)isnumeric(v)&&isscalar(v));
ip.addParameter("WriteFiles", true, @(v)islogical(v)&&isscalar(v));
ip.parse(varargin{:});
opt = ip.Results;

[x,fs] = audioread(inputFile);
if size(x,2)>1
    x = mean(x,2); % This implementation analyses mono audio.
end
x = x(:);
if isempty(x), error("Input audio is empty."); end

% Frame geometry: analysis/synthesis frames are 2R samples, hop is R; hence fs/R is the frame rate.
R = round(fs/opt.FrameRate);
L = 2*R;
if R < 16, error("Frame length is too short for this sample rate/frame rate."); end
numFrames = ceil(length(x)/R);
Nfft = 2^nextpow2(opt.FFTMultiplier*L);
M = Nfft/2;                 % positive-frequency bins, excluding Nyquist
analysisWin = blackman(L,"periodic");
synthesisWin = hann(L,"periodic");

% Pad to ensure every frame has L samples.
xPad = [x; zeros((numFrames-1)*R + L - length(x),1)];
ySinePad = zeros(length(xPad),1);
sineWeight = zeros(length(xPad),1);

% Trajectory state columns: [amplitude_dB, frequency_rad_per_sample, phase].
state = zeros(opt.NumTracks,3);
previousStateExists = false;

ampsAll = zeros(opt.NumTracks,numFrames);
freqsAll = zeros(opt.NumTracks,numFrames);
phasesAll = zeros(opt.NumTracks,numFrames);

for m = 1:numFrames
    first = (m-1)*R + 1;
    idx = first:first+L-1;
    frame = xPad(idx);

    % Peak analysis. Scaling makes FFT magnitudes correspond approximately
    % to sinusoidal peak amplitudes rather than windowed FFT magnitudes.
    X = fft(frame .* analysisWin, Nfft);
    Xpos = X(1:M) * (2/sum(analysisWin));
    [amps,freqs,phs] = mySinAnalysis2026( ...
        Xpos,opt.NumTracks,fs/2,opt.MinPeakSeparationHz);

    % mySinAnalysis returns peaks sorted by frequency and fills unused
    % tracks with -199 dB and zero frequency.
    amps = amps(:); freqs = freqs(:); phs = phs(:);
    valid = isfinite(amps) & isfinite(freqs) & freqs>0 & amps>-190;
    amps(~valid) = -199;
    freqs(~valid) = 0;
    phs(~valid) = 0;

    if ~previousStateExists
        % Seed the previous-frame state so the supplied trajectory synthesizer
        % carries the FFT-estimated phase into the first synthesis frame.
        state(:,2) = freqs;
        state(:,3) = phs - freqs*R;
        previousStateExists = true;
    end

    [sFrame,phaseUpdate] = AdditiveSynth2026_HsuSM( ...
        amps,freqs,R,state,fs,opt.MaxJumpHz);

    % The supplied synthesizer returns a 2R-sample Hann-windowed frame.
    sFrame = sFrame(:);
    ySinePad(idx) = ySinePad(idx) + sFrame;
    sineWeight(idx) = sineWeight(idx) + synthesisWin;

    state(:,1) = amps;
    state(:,2) = freqs;
    state(:,3) = phaseUpdate;

    ampsAll(:,m) = amps;
    freqsAll(:,m) = freqs;
    phasesAll(:,m) = phaseUpdate;
end

% Normalize only where the accumulated Hann weight is nonzero.
nz = sineWeight > 1e-10;
ySinePad(nz) = ySinePad(nz)./sineWeight(nz);
ySine = ySinePad(1:length(x));

% Lecture 7: subtract the synthesized sinusoidal component.
xNoise = x - ySine;

% LPC analysis of the residual. Use pre-emphasis as shown in the lecture's
% information-flow diagram, then rectangular-windowed frames.
xEmph = filter([1 -opt.Emphasis],1,xNoise);
numNoiseFrames = ceil(length(xEmph)/R);
xEmphPad = [xEmph; zeros((numNoiseFrames-1)*R + L-length(xEmph),1)];
lpA = zeros(opt.LPCOrder+1,numNoiseFrames);
excitationStd = zeros(1,numNoiseFrames);

for m = 1:numNoiseFrames
    idx = (m-1)*R + (1:L);
    ywin = xEmphPad(idx);              % rectangular window: all ones
    if norm(ywin) < 1e-12
        a = [1 zeros(1,opt.LPCOrder)];
        gain = 0;
    else
        a = lpc(ywin,opt.LPCOrder);
        err = filter(a,1,ywin);        % prediction-error / excitation signal
        gain = sqrt(mean(err.^2));     % excitation standard deviation
    end
    lpA(:,m) = a(:);
    excitationStd(m) = gain;
end

% Noise resynthesis: Gaussian white excitation -> time-varying all-pole
% filter 1/A(z) -> Hann window -> 50%-overlap-add.
if opt.RandomSeed ~= 0
    rng(opt.RandomSeed);
end
noisePad = zeros(length(xEmphPad),1);
noiseWeight = zeros(length(xEmphPad),1);
filterState = zeros(opt.LPCOrder,1);

for m = 1:numNoiseFrames
    first = (m-1)*R + 1;
    idx = first:first+L-1;
    excitation = excitationStd(m)*randn(L,1);
    a = lpA(:,m).';
    [nFrame,filterState] = filter(1,a,excitation,filterState);
    noisePad(idx) = noisePad(idx) + nFrame.*synthesisWin;
    noiseWeight(idx) = noiseWeight(idx) + synthesisWin;
end
nz = noiseWeight > 1e-10;
noisePad(nz) = noisePad(nz)./noiseWeight(nz);
noiseEmph = noisePad(1:length(x));

% Undo the pre-emphasis used before LPC analysis.
yNoise = filter(1,[1 -opt.Emphasis],noiseEmph);

% Combined reconstruction. It will not equal x exactly because the noise
% component is resynthesized stochastically rather than copied from residual.
yReconstructed = ySine + yNoise;

% Return all analysis data for inspection / later coding.
result = struct();
result.fs = fs;
result.input = x;
result.sine = ySine;
result.noiseResidual = xNoise;
result.noiseResynth = yNoise;
result.reconstruction = yReconstructed;
result.amps_dB = ampsAll;
result.freqs_radPerSample = freqsAll;
result.phases = phasesAll;
result.lpcCoefficients = lpA;
result.excitationStd = excitationStd;
result.frameLength = L;
result.hopLength = R;
result.frameRate = fs/R;

if opt.WriteFiles
    [folder,base,~] = fileparts(inputFile);
    if isempty(folder), folder = pwd; end
    audiowrite(fullfile(folder,[base '_sine.wav']),ySine,fs);
    audiowrite(fullfile(folder,[base '_noise_residual.wav']),xNoise,fs);
    audiowrite(fullfile(folder,[base '_noise_resynth.wav']),yNoise,fs);
    audiowrite(fullfile(folder,[base '_reconstruction.wav']),yReconstructed,fs);
end

% Diagnostic plots.
t = (0:length(x)-1)'/fs;
figure("Name","Sine + Noise decomposition");
subplot(4,1,1); plot(t,x); title("Original"); xlim([t(1) t(end)]);
subplot(4,1,2); plot(t,ySine); title("Sine component"); xlim([t(1) t(end)]);
subplot(4,1,3); plot(t,xNoise); title("Residual noise x - S"); xlim([t(1) t(end)]);
subplot(4,1,4); plot(t,yNoise); title("Resynthesized noise"); xlim([t(1) t(end)]);
end
