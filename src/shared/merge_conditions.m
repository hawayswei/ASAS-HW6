function T = merge_conditions(csvPath, Tnew)
%MERGE_CONDITIONS Merge new rows into conditions.csv; a new row replaces an
%   old row with the same (cond_id, sound). Old ODG values are kept only if
%   the file name is unchanged.
if ~exist(csvPath, 'file')
    T = Tnew; return;
end
Told = read_conditions(csvPath);
keyOld = strcat(Told.cond_id, '|', Told.sound);
keyNew = strcat(Tnew.cond_id, '|', Tnew.sound);
[tf, loc] = ismember(keyNew, keyOld);
for i = find(tf).'
    if strcmp(Told.file{loc(i)}, Tnew.file{i}) && isnan(Tnew.odg(i))
        Tnew.odg(i) = Told.odg(loc(i));
    end
end
T = [Told(~ismember(keyOld, keyNew), :); Tnew];
end
