function [A, Fq, Ph, on] = form_trajectories(a, f, ph, fs, maxJump)
%FORM_TRAJECTORIES Link per-frame peaks into tracks (McAulay & Quatieri 1988 style).
%   [A, Fq, Ph, on] = form_trajectories(a, f, ph, fs, maxJump)
%   a, f, ph : K x nFrames peaks per frame (any row order), a = -199 means "no peak".
%   Output rows are track slots: row k in frame m continues row k in frame m-1.
%
%   Rules (Lec 7 p.2):
%   - nearest-frequency link from a live slot of frame m-1 to a peak of frame m;
%   - splits are resolved globally, closest pair first (each previous track and
%     each current peak can be used once);
%   - a link is forbidden if |df| > maxJump (Hz);
%   - unmatched previous tracks die (slot becomes empty);
%   - unmatched current peaks are born in a free slot (preferably a slot
%     that was also empty in frame m-1, so a death and a birth are not glued).
[K, nF] = size(a);
A = -199*ones(K, nF); Fq = zeros(K, nF); Ph = zeros(K, nF); on = false(K, nF);
maxJumpRad = maxJump*2*pi/fs;

for m = 1:nF
    cur = find(a(:, m) > -199 & f(:, m) > 0);
    slot = zeros(numel(cur), 1);
    if m > 1 && ~isempty(cur)
        prevSlots = find(on(:, m-1));
        if ~isempty(prevSlots)
            D = abs(Fq(prevSlots, m-1) - f(cur, m).');   % nPrev x nCur
            D(D > maxJumpRad) = Inf;
            while true
                [dmin, idx] = min(D(:));
                if isempty(dmin) || isinf(dmin), break; end
                [ip, ic] = ind2sub(size(D), idx);
                slot(ic) = prevSlots(ip);
                D(ip, :) = Inf; D(:, ic) = Inf;
            end
        end
    end
    used = false(K, 1); used(slot(slot > 0)) = true;
    if m > 1
        freePref = find(~used & ~on(:, m-1));
    else
        freePref = find(~used);
    end
    freeOrder = [freePref; setdiff(find(~used), freePref)];
    newIdx = find(slot == 0);
    slot(newIdx) = freeOrder(1:numel(newIdx));

    A(slot, m) = a(cur, m); Fq(slot, m) = f(cur, m); Ph(slot, m) = ph(cur, m);
    on(slot, m) = true;
end
end
