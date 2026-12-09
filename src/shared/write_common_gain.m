function g = write_common_gain(sigs, paths, fs, g)
%WRITE_COMMON_GAIN Write several signals with ONE common gain.
%   g = write_common_gain({x, y, n, mix}, {p1, p2, p3, p4}, fs)
%   computes g = 0.99 / max|all signals| and writes g*sig to each path.
%   Pass g explicitly to reuse a gain that was computed elsewhere.
%   Signals are never normalized one by one, so their level relations
%   (x vs. S vs. N vs. S+N) are preserved in the .wav files.
if nargin < 4 || isempty(g)
    pk = 0;
    for i = 1:numel(sigs), pk = max(pk, max(abs(sigs{i}(:)))); end
    g = 0.99 / max(pk, eps);
end
for i = 1:numel(sigs)
    s = g * sigs{i}(:);
    if max(abs(s)) > 1
        warning('write_common_gain:clip', '%s would clip (peak %.3f); hard-limited.', paths{i}, max(abs(s)));
        s = max(min(s, 1), -1);
    end
    folder = fileparts(paths{i});
    if ~isempty(folder) && ~exist(folder, 'dir'), mkdir(folder); end
    audiowrite(paths{i}, s, fs);
end
end
