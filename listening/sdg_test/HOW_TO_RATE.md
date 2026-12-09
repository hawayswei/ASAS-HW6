# SDG listening test — instructions for raters

## Start
0. Get the latest version first (in a terminal, inside your HW6 folder):
   ```
   git pull
   ```
1. Open MATLAB and go to the HW6 folder:
   ```matlab
   cd C:\Users\judy\Documents\MATLAB\ASAS\HW6   % or wherever your copy of HW6 is
   sdg_listening_app
   ```
2. Type your name, choose **SPEECH** or **MUSIC**, and press **Start**.
3. Use headphones and set a comfortable volume during the practice trial. Do not change it afterwards.

## Each trial
- **R** is the original. One of **A** / **B** is exactly the original (hidden reference); the other is the S+N resynthesis.
- Play R, A and B as often as you like (buttons, or keys **R / A / B**; **space** = stop).
- Grade **both** A and B (slider or type a number, 1.0–5.0, step 0.1). Give **5.0** to the one you think is identical to R.

  | Grade | Meaning |
  |---|---|
  | 5.0 | Imperceptible |
  | 4.0 | Perceptible, but not annoying |
  | 3.0 | Slightly annoying |
  | 2.0 | Annoying |
  | 1.0 | Very annoying |
- Some items are faster/slower or higher/lower than R. Grade how natural and clean they sound (noise, roughness, buzz, artifacts), not the change of speed or pitch itself.
- **Save & next** is enabled after you have played both A and B.

## Length and breaks
- SPEECH: 27 trials of 1.6–6.3 s (about 10–15 min). MUSIC: 27 trials of 4–16 s (about 20–25 min).
- The first trial of each part is a practice trial and is not saved.
- **Save & quit** at any time; start again with the **same name** and part to continue where you stopped.

## Results
`listening/sdg_test/results/<name>.xlsx`
- Sheets **SPEECH** and **MUSIC** have the same layout as the Google sheet: rows 3–7 hold the parameter values, and **B11:H15 holds your SDG in the same columns**. Copy that block into the Google sheet.
- Rows 18–22 hold the grade of the resynthesis (1.0–5.0).
- Sheet **trials** has every raw rating.
- SDG = grade(resynthesis) − grade(hidden reference). 0 means you heard no difference. Negative means the resynthesis is worse. Positive means you rated the original lower than the resynthesis.
- `<name>_SPEECH.csv` / `<name>_MUSIC.csv` are the raw backups. Don't edit them; the Excel file is rebuilt from them.
- If the Excel file is open while you rate, it can't be updated, but the CSV is still saved. Close Excel and finish one more trial, and the Excel file is rebuilt.

## Submit your results to GitHub
Do this after you have finished **both** parts (or at the end of each session). Close the Excel file first.
Replace `<name>` with your file name: the name you typed, with spaces and `\ / : * ? " < > |` turned into `_` (e.g. "Judy Lee" -> `Judy_Lee`). The app shows the full path when a part is finished; `git status` also lists your new files.

```
git pull
git add listening/sdg_test/results/<name>.xlsx listening/sdg_test/results/<name>_SPEECH.csv listening/sdg_test/results/<name>_MUSIC.csv
git commit -m "SDG ratings: <name>"
git push
```
- Add **only your own** three files. Never use `git add .` or `git add -A`: it would also commit other changes in your copy.
- Every rater has different file names, so there are no merge conflicts.
- If `git push` is rejected because someone pushed first, run `git pull --rebase` and then `git push` again.
- If you submit after only one part, the file for the other part doesn't exist yet; leave it out of `git add`, then add it next time.
