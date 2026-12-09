function y = fit_length(y, L)
%FIT_LENGTH Truncate or zero-pad a column vector to exactly L samples.
y = y(:);
if numel(y) >= L
    y = y(1:L);
else
    y = [y; zeros(L - numel(y), 1)];
end
end
