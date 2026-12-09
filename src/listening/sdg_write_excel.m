function xl = sdg_write_excel(name, testDir)
%SDG_WRITE_EXCEL Rebuild results/<name>.xlsx from the rater's raw CSV files.
%   xl = sdg_write_excel('Judy')
%   Sheets SPEECH and MUSIC use the Google-sheet layout:
%     rows 3-7   parameter values (pitch shift, time dilation, frame rates, LP order, numTracks)
%     rows 11-15 SDG, same columns as the values  -> copy B11:H15
%     rows 18-22 grade of the resynthesis (1.0-5.0), same columns
%   The baseline trial is written into the baseline cell of every row.
%   Sheet "trials" holds every raw rating of both parts.
if nargin < 2, testDir = fullfile(hw6_root, 'listening', 'sdg_test'); end
resDir = fullfile(testDir, 'results');
xl = fullfile(resDir, [name '.xlsx']);
ko = detectImportOptions(fullfile(testDir, 'key.csv'), 'Delimiter', ',');
ko = setvartype(ko, {'part', 'trial_id', 'sound', 'parameter', 'sheet_row', 'sheet_cols', ...
    'source_file', 'stim_file', 'ref_file'}, 'char');
KEY = readtable(fullfile(testDir, 'key.csv'), ko);

labels = {'pitch shift'; 'time dilation'; 'frame rates'; 'different LP order'; 'numTracks'};
params = {'pitchSemitones'; 'stretch'; 'frameRate'; 'lpOrder'; 'maxTracks'};
allRaw = {};
for part = {'SPEECH', 'MUSIC'}
    p = part{1};
    K = KEY(strcmp(KEY.part, p), :);
    if isempty(K), continue; end
    sound = K.sound{1};
    C = cell(24, 8);
    C(1, :) = {'Rater', name, [], 'Part', p, [], 'Sound', sound};
    C{2, 1} = 'original';
    idx = readtable(fullfile(hw6_root, 'audio_out', sound, 'index.csv'), 'TextType', 'char', 'Delimiter', ',');
    for r = 1:5
        vals = unique(idx.value(strcmp(idx.parameter, params{r})));
        C(2+r, 1) = labels(r);  C(10+r, 1) = labels(r);  C(17+r, 1) = labels(r);
        C(2+r, 2:1+numel(vals)) = num2cell(vals(:).');
    end
    C{9, 1} = 'SDG = grade(resynthesis) - grade(hidden reference); copy B11:H15 (columns match B3:H7)';
    C{10, 1} = 'SDG';
    C{17, 1} = 'Grade of the resynthesis (1.0 - 5.0)';

    f = fullfile(resDir, sprintf('%s_%s.csv', name, p));
    nDone = 0;
    if exist(f, 'file')
        R = readtable(f, 'TextType', 'char', 'Delimiter', ',', 'Encoding', 'UTF-8');
        nDone = height(R);
        for i = 1:height(R)
            k = find(strcmp(K.trial_id, R.trial_id{i}), 1);
            rows = str2double(strsplit(K.sheet_row{k}, ';'));
            cols = str2double(strsplit(K.sheet_cols{k}, ';'));
            for j = 1:numel(rows)
                C{rows(j) + 8, cols(j)} = R.sdg(i);
                C{rows(j) + 15, cols(j)} = R.grade_test(i);
            end
        end
        raw = table2cell(R);
        if isempty(allRaw), allRaw = R.Properties.VariableNames; end
        allRaw = [allRaw; raw]; %#ok<AGROW>
    end
    C(24, 1:4) = {'trials done', nDone, 'of', height(K)};
    writecell(C, xl, 'Sheet', p, 'WriteMode', 'overwritesheet');
end
if ~isempty(allRaw)
    writecell(allRaw, xl, 'Sheet', 'trials', 'WriteMode', 'overwritesheet');
end
end
