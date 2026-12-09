function app = sdg_listening_app(opts)
%SDG_LISTENING_APP Double-blind RAB listening test with SDG scoring (Lec 7 p.13-14).
%   sdg_listening_app          opens the window
%   1. Type your name, choose SPEECH or MUSIC, press Start.
%   2. Each trial: R = original. A and B: one is the original (hidden
%      reference), the other is the S+N resynthesis. Play R, A, B as often as
%      you like (buttons or keys R / A / B, space = stop).
%   3. Grade A and B on the 5-grade impairment scale (1.0 - 5.0, step 0.1).
%      The one you think is identical to R should get 5.0.
%   4. "Save & next". Progress is saved after every trial; you can quit and
%      start again with the same name to resume.
%
%   Results (listening/sdg_test/results/):
%     <name>.xlsx         sheets SPEECH and MUSIC laid out like the Google sheet
%                         (SDG block B11:H15 matches the value cells B3:H7) + sheet "trials"
%     <name>_<PART>.csv   raw ratings (the source of truth; the xlsx is rebuilt from it)
%   SDG = grade(test item) - grade(hidden reference).
%
%   Requires make_sdg_set to have been run (listening/sdg_test/key.csv).
%   opts.noAudio = true and the returned hooks (app.start, app.play,
%   app.setGrades, app.next) are for automated testing only.
if nargin < 1, opts = struct(); end
setup_paths();
if ~isfield(opts, 'dir'), opts.dir = fullfile(hw6_root, 'listening', 'sdg_test'); end
if ~isfield(opts, 'noAudio'), opts.noAudio = false; end
if ~isfield(opts, 'autoConfirm'), opts.autoConfirm = false; end
if ~exist(fullfile(opts.dir, 'key.csv'), 'file')
    error('sdg_listening_app:key', 'Run make_sdg_set first (no key.csv in %s).', opts.dir);
end
KEY = readtable(fullfile(opts.dir, 'key.csv'), 'TextType', 'char', 'Delimiter', ',');
resDir = fullfile(opts.dir, 'results');
if ~exist(resDir, 'dir'), mkdir(resDir); end

S = struct('name', '', 'part', '', 'trials', [], 'order', [], 'refPos', '', 'k', 0, ...
    'practice', false, 'ref', [], 'A', [], 'B', [], 'fs', 16000, 'nPlay', [0 0 0], 'player', []);
scale = {'5.0  Imperceptible', '4.0  Perceptible, but not annoying', '3.0  Slightly annoying', ...
    '2.0  Annoying', '1.0  Very annoying'};

%% ---------------- window
fig = uifigure('Name', 'ASAS HW6 - SDG listening test (RAB)', 'Position', [200 120 820 600], ...
    'KeyPressFcn', @onKey, 'CloseRequestFcn', @onClose);
main = uigridlayout(fig, [1 1]);

% start page
pStart = uipanel(main, 'BorderType', 'none');
gS = uigridlayout(pStart, [7 2], 'RowHeight', {40, 30, 30, '1x', 50, 10, 10}, 'ColumnWidth', {160, '1x'});
t = uilabel(gS, 'Text', 'SDG listening test (Reference / A / B)', 'FontSize', 22, 'FontWeight', 'bold');
t.Layout.Column = [1 2];
uilabel(gS, 'Text', 'Your name:', 'FontSize', 16);
edName = uieditfield(gS, 'text', 'FontSize', 16, 'Placeholder', 'e.g. Judy');
uilabel(gS, 'Text', 'Part:', 'FontSize', 16);
ddPart = uidropdown(gS, 'Items', {'SPEECH', 'MUSIC'}, 'FontSize', 16);
help = uitextarea(gS, 'Editable', 'off', 'FontSize', 14, 'Value', [ ...
    {'How it works'; ''; ...
    'R is the original. One of A / B is exactly the original (hidden reference), the other is a resynthesis.'; ...
    'Play R, A and B as often as you like (buttons, or keys R / A / B; space = stop).'; ...
    'Grade BOTH A and B. Give 5.0 to the one you think is identical to R.'; ...
    'Grade the audible degradation (noise, roughness, buzz, artifacts).'; ...
    'Some items are faster/slower or higher/lower: grade how natural and clean they sound, not the change itself.'; ...
    'Use headphones and keep the volume fixed for the whole session.'; ''; 'Scale:'}; scale(:)]);
help.Layout.Column = [1 2];
btnStart = uibutton(gS, 'Text', 'Start', 'FontSize', 18, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) startPart());
btnStart.Layout.Column = [1 2];

% trial page
pTrial = uipanel(main, 'BorderType', 'none', 'Visible', 'off');
pTrial.Layout.Row = 1; pTrial.Layout.Column = 1;
gT = uigridlayout(pTrial, [6 4], 'RowHeight', {36, 70, 30, 60, '1x', 50}, 'ColumnWidth', {'1x', '1x', '1x', 230});
lblProg = uilabel(gT, 'Text', '', 'FontSize', 18, 'FontWeight', 'bold');
lblProg.Layout.Row = 1; lblProg.Layout.Column = [1 3];
lblHint = uilabel(gT, 'Text', '', 'FontSize', 13, 'FontColor', [0.6 0 0], 'HorizontalAlignment', 'right');
lblHint.Layout.Row = 1; lblHint.Layout.Column = 4;
btnR = uibutton(gT, 'Text', [char(9654) ' R  (Reference)'], 'FontSize', 18, ...
    'BackgroundColor', [0.85 0.9 1], 'ButtonPushedFcn', @(~,~) playItem(1));
btnA = uibutton(gT, 'Text', [char(9654) ' A'], 'FontSize', 22, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) playItem(2));
btnB = uibutton(gT, 'Text', [char(9654) ' B'], 'FontSize', 22, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~,~) playItem(3));
btnStop = uibutton(gT, 'Text', [char(9632) ' Stop'], 'FontSize', 18, 'ButtonPushedFcn', @(~,~) stopAudio());
btnR.Layout.Row = 2; btnR.Layout.Column = 1; btnA.Layout.Row = 2; btnA.Layout.Column = 2;
btnB.Layout.Row = 2; btnB.Layout.Column = 3; btnStop.Layout.Row = 2; btnStop.Layout.Column = 4;
lblPlays = uilabel(gT, 'Text', '', 'FontSize', 12, 'FontColor', [0.4 0.4 0.4]);
lblPlays.Layout.Row = 3; lblPlays.Layout.Column = [1 4];
tipText = {'Grade BOTH A and B.', '', 'The one identical to R', 'should get 5.0.', '', ...
    'Drag the slider or', 'type a number.', '', 'Keys: R / A / B,', 'space = stop'};
lblTip = uilabel(gT, 'Text', strjoin(tipText, newline), 'FontSize', 14, 'VerticalAlignment', 'top');
lblTip.Layout.Row = [4 5]; lblTip.Layout.Column = 1;
[sldA, numA] = gradeControl(gT, 'Grade A', 2);
[sldB, numB] = gradeControl(gT, 'Grade B', 3);
lblScale = uilabel(gT, 'Text', strjoin(scale, newline), 'FontSize', 13, 'VerticalAlignment', 'top');
lblScale.Layout.Row = [4 5]; lblScale.Layout.Column = 4;
btnQuit = uibutton(gT, 'Text', 'Save & quit', 'FontSize', 15, 'ButtonPushedFcn', @(~,~) quitPart());
btnQuit.Layout.Row = 6; btnQuit.Layout.Column = 1;
btnNext = uibutton(gT, 'Text', ['Save & next ' char(9654)], 'FontSize', 18, 'FontWeight', 'bold', ...
    'Enable', 'off', 'ButtonPushedFcn', @(~,~) nextTrial());
btnNext.Layout.Row = 6; btnNext.Layout.Column = [3 4];

app = struct('fig', fig, 'start', @hookStart, 'play', @playItem, 'setGrades', @hookGrades, ...
    'next', @nextTrial, 'quit', @quitPart, 'state', @getState);

%% ---------------- callbacks
    function [sld, num] = gradeControl(parent, label, col)
        g = uigridlayout(parent, [2 2], 'RowHeight', {36, '1x'}, 'ColumnWidth', {'1x', 70}, 'Padding', [0 0 0 0]);
        g.Layout.Row = [4 5]; g.Layout.Column = col;
        uilabel(g, 'Text', label, 'FontSize', 16, 'FontWeight', 'bold');
        num = uieditfield(g, 'numeric', 'Limits', [1 5], 'Value', 5, 'ValueDisplayFormat', '%.1f', ...
            'FontSize', 20, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        sld = uislider(g, 'Orientation', 'vertical', 'Limits', [1 5], 'Value', 5, ...
            'MajorTicks', 1:5, 'MinorTicks', 1:0.1:5, 'FontSize', 14);
        sld.Layout.Row = 2; sld.Layout.Column = [1 2];
        sld.ValueChangedFcn = @(s, ~) set(num, 'Value', round(s.Value*10)/10);
        sld.ValueChangingFcn = @(~, e) set(num, 'Value', round(e.Value*10)/10);
        num.ValueChangedFcn = @(n, ~) set(sld, 'Value', round(n.Value*10)/10);
    end

    function startPart()
        name = regexprep(strtrim(edName.Value), '[\\/:*?"<>|\s]+', '_');
        if isempty(name)
            uialert(fig, 'Please type your name first.', 'Name missing'); return;
        end
        S.name = name; S.part = ddPart.Value;
        S.trials = KEY(strcmp(KEY.part, S.part), :);
        n = height(S.trials);
        seed = mod(sum(double(S.name) .* (1:numel(S.name))) + 7919*find(strcmp({'SPEECH', 'MUSIC'}, S.part)), 2^31);
        rng(seed);
        S.order = randperm(n);
        S.refPos = repmat('A', 1, n); S.refPos(rand(1, n) < 0.5) = 'B';
        done = doneTrials();
        S.k = 0;
        if isempty(done)
            S.practice = true;                     % one practice trial, not saved
            msg = sprintf(['%s, this is a PRACTICE trial (not saved) to get used to the controls. ' ...
                'After it, %d real trials follow.'], S.name, n);
        else
            S.practice = false;
            msg = sprintf('Welcome back, %s. %d of %d %s trials are already done; continuing.', S.name, numel(done), n, S.part);
        end
        pStart.Visible = 'off'; pTrial.Visible = 'on';
        if ~opts.noAudio, uialert(fig, msg, S.part, 'Icon', 'info'); end
        if S.practice, loadTrial(S.order(1)); else, advance(); end
    end

    function d = doneTrials()
        f = csvFile();
        d = {};
        if exist(f, 'file')
            r = readtable(f, 'TextType', 'char', 'Delimiter', ',');
            if height(r) > 0, d = r.trial_id; end
        end
    end

    function advance()
        done = doneTrials();
        n = height(S.trials);
        while S.k < n
            S.k = S.k + 1;
            if ~ismember(S.trials.trial_id{S.order(S.k)}, done)
                loadTrial(S.order(S.k)); return;
            end
        end
        finishPart();
    end

    function loadTrial(i)
        stopAudio();
        tr = S.trials(i, :);
        [S.ref, S.fs] = audioread(fullfile(opts.dir, tr.ref_file{1}));
        test = audioread(fullfile(opts.dir, tr.stim_file{1}));
        if S.practice, pos = 'A'; else, pos = S.refPos(S.k); end
        if pos == 'A', S.A = S.ref; S.B = test; else, S.A = test; S.B = S.ref; end
        S.nPlay = [0 0 0];
        set([sldA sldB], 'Value', 5); set([numA numB], 'Value', 5);
        n = height(S.trials);
        if S.practice
            lblProg.Text = sprintf('%s  -  PRACTICE (not saved)', S.part);
        else
            lblProg.Text = sprintf('%s  -  trial %d / %d   (rater: %s)', S.part, S.k, n, S.name);
        end
        updatePlays();
    end

    function playItem(w)
        stopAudio();
        sigs = {S.ref, S.A, S.B};
        S.nPlay(w) = S.nPlay(w) + 1;
        updatePlays();
        if ~opts.noAudio
            S.player = audioplayer(sigs{w}, S.fs);
            play(S.player);
        end
    end

    function stopAudio()
        if ~isempty(S.player) && isvalid(S.player) && isplaying(S.player), stop(S.player); end
    end

    function updatePlays()
        lblPlays.Text = sprintf('played:  R %d x   |   A %d x   |   B %d x', S.nPlay);
        ok = S.nPlay(2) > 0 && S.nPlay(3) > 0;
        btnNext.Enable = matlab.lang.OnOffSwitchState(ok);
        if ok, lblHint.Text = ''; else, lblHint.Text = 'Play A and B at least once'; end
    end

    function nextTrial()
        if S.nPlay(2) == 0 || S.nPlay(3) == 0, return; end
        gA = round(numA.Value*10)/10; gB = round(numB.Value*10)/10;
        if gA < 5 && gB < 5 && ~opts.autoConfirm
            uiconfirm(fig, ['Neither A nor B has 5.0, but one of them is the original. ' ...
                'Save these grades anyway?'], 'Check grades', 'Options', {'Save anyway', 'Go back'}, ...
                'DefaultOption', 2, 'CloseFcn', @(~, e) confirmSave(e.SelectedOption, gA, gB));
            return;
        end
        saveAndGo(gA, gB);
    end

    function confirmSave(choice, gA, gB)
        if strcmp(choice, 'Save anyway'), saveAndGo(gA, gB); end
    end

    function saveAndGo(gA, gB)
        stopAudio();
        if S.practice
            S.practice = false; S.k = 0;
            if ~opts.noAudio, uialert(fig, 'Practice done. The real test starts now.', 'Practice', 'Icon', 'success'); end
            advance(); return;
        end
        tr = S.trials(S.order(S.k), :);
        if S.refPos(S.k) == 'A', gRef = gA; gTest = gB; else, gRef = gB; gTest = gA; end
        f = csvFile();
        newFile = ~exist(f, 'file');
        fid = fopen(f, 'a', 'n', 'UTF-8');
        if newFile
            fprintf(fid, 'rater,part,trial_order,trial_id,sound,parameter,value,ref_position,grade_A,grade_B,grade_test,grade_ref,sdg,plays_R,plays_A,plays_B,timestamp\n');
        end
        fprintf(fid, '%s,%s,%d,%s,%s,%s,%g,%s,%.1f,%.1f,%.1f,%.1f,%.1f,%d,%d,%d,%s\n', S.name, S.part, S.k, ...
            tr.trial_id{1}, tr.sound{1}, tr.parameter{1}, tr.value, S.refPos(S.k), gA, gB, gTest, gRef, ...
            gTest - gRef, S.nPlay, char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')));
        fclose(fid);
        try
            sdg_write_excel(S.name, opts.dir);
        catch err
            lblHint.Text = 'Excel not updated (file open?) - CSV saved';
            warning('sdg_listening_app:xlsx', '%s', err.message);
        end
        advance();
    end

    function finishPart()
        stopAudio();
        xl = fullfile(resDir, [S.name '.xlsx']);
        other = setdiff({'SPEECH', 'MUSIC'}, S.part);
        msg = sprintf('%s part finished - thank you!\nResults: %s\n\nNext: choose %s and press Start (after a short break).', ...
            S.part, xl, other{1});
        pTrial.Visible = 'off'; pStart.Visible = 'on';
        ddPart.Value = other{1};
        if ~opts.noAudio, uialert(fig, msg, 'Done', 'Icon', 'success'); end
        fprintf('[sdg app] %s finished %s. Results: %s\n', S.name, S.part, xl);
    end

    function quitPart()
        stopAudio();
        pTrial.Visible = 'off'; pStart.Visible = 'on';
        if ~opts.noAudio
            uialert(fig, sprintf('Saved. Start again with the name "%s" to continue where you stopped.', S.name), 'Paused');
        end
    end

    function onKey(~, e)
        if ~strcmp(pTrial.Visible, 'on'), return; end
        switch lower(e.Key)
            case 'r', playItem(1);
            case 'a', playItem(2);
            case 'b', playItem(3);
            case 'space', stopAudio();
        end
    end

    function onClose(~, ~)
        stopAudio();
        delete(fig);
    end

    function f = csvFile()
        f = fullfile(resDir, sprintf('%s_%s.csv', S.name, S.part));
    end

%% ---------------- test hooks
    function hookStart(name, part)
        edName.Value = name; ddPart.Value = part; startPart();
    end

    function s = getState()
        s = S;
    end

    function hookGrades(gA, gB)
        numA.Value = gA; sldA.Value = gA; numB.Value = gB; sldB.Value = gB;
    end
end
