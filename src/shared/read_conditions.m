function T = read_conditions(csvPath)
%READ_CONDITIONS Read results/conditions.csv with fixed column types.
if nargin < 1, csvPath = fullfile(hw6_root, 'results', 'conditions.csv'); end
opts = detectImportOptions(csvPath, 'Delimiter', ',');
txt = {'cond_id', 'sound', 'type', 'file'};
opts = setvartype(opts, intersect(txt, opts.VariableNames), 'char');
num = setdiff(opts.VariableNames, txt);
opts = setvartype(opts, num, 'double');
T = readtable(csvPath, opts);
end
