function [amps, freqs, phs] = mySinAnalysis2026(X, maxNumPeaks, fNyq, minSep)
% Peak analysis adapted from the supplied mySinAnalysis2026.m.
% X is the positive-frequency spectrum, excluding the Nyquist bin.
% Outputs: amplitude in dB, frequency in rad/sample, phase in radians.

X = X(:);
M = length(X);
if M < 3
    error("Spectrum must contain at least three positive-frequency bins.");
end
df = fNyq/M;
D = floor(minSep/df);

amps = -199*ones(maxNumPeaks,1);
freqs = zeros(maxNumPeaks,1);
phs = zeros(maxNumPeaks,1);
MagdB = 20*log10(max(abs(X),realmin));
ph_unwrap = unwrap(angle(X));

% Only interior bins are eligible: parabolic interpolation needs i-1 and i+1.
ind = find((MagdB(2:M-1) > MagdB(1:M-2)) & ...
           (MagdB(2:M-1) >= MagdB(3:M))) + 1;

peaks = zeros(maxNumPeaks,3);
if ~isempty(ind)
    peaks_list = [MagdB(ind), ind];
    peaks_sorted = sortrows(peaks_list,1,'descend');
    J = size(peaks_sorted,1);

    % Enforce minimum peak separation; stronger peaks suppress weaker ones.
    for j = 1:J-1
        peakLoc = peaks_sorted(j,2);
        if peakLoc > 0
            for k = j+1:J
                smallerPeakLoc = peaks_sorted(k,2);
                if smallerPeakLoc > 0 && abs(peakLoc-smallerPeakLoc) <= D
                    peaks_sorted(k,2) = 0;
                end
            end
        end
    end

    survivingRows = find(peaks_sorted(:,2) > 0);
    peaks_sorted = peaks_sorted(survivingRows,:);
    nKeep = min(maxNumPeaks,size(peaks_sorted,1));

    for kk = 1:nKeep
        ii = peaks_sorted(kk,2);
        L0 = MagdB(ii);
        A = (MagdB(ii-1)+MagdB(ii+1)-2*L0)/2;
        B = (MagdB(ii+1)-MagdB(ii-1))/2;

        if abs(A) < eps
            q = 0;
        else
            q = -B/(2*A);
        end
        q = max(-0.5,min(0.5,q));

        freqs(kk) = ((ii-1)+q)*pi/M;
        if abs(A) < eps
            amps(kk) = L0;
        else
            amps(kk) = L0-(B^2)/(4*A);
        end

        if q >= 0
            phs(kk) = (1-q)*ph_unwrap(ii)+q*ph_unwrap(ii+1);
        else
            phs(kk) = (1+q)*ph_unwrap(ii)+(-q)*ph_unwrap(ii-1);
        end
    end
    peaks(:,1) = amps;
    peaks(:,2) = freqs;
    peaks(:,3) = phs;
end

peaks = sortrows(peaks,2);
amps = peaks(:,1);
freqs = peaks(:,2);
phs = peaks(:,3);
end
