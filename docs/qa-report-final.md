# QA Report: Final Sprint (Applied Data Science)


QA Team Member: Marcos Flores    Date Completed: 12/08/2026


Before starting: the Compose stack is running and generate.py has been run
at least once.

## Checks

### 1. One command makes every output 
**Test:**

```bash
cd capstone/data-science && source .venv/bin/activate
rm -f output/*.csv output/*.png output/stats_summary.txt
python3 pipeline.py && ls output/
git status
```

**Expected:** no errors; recreates the three required CSVs (weekly_volume.csv, resolution_by_category.csv, category_counts.csv) plus data_quality.csv, hourly_volume.csv, stats.csv, stats_summary.txt, and 3 PNGs. The resolution file has median and p90 per category; category_counts is ranked highest to lowest. git status shows no changed output files (same data in, same files out).

**Actual Result:** [ rm -f output/.csv output/.png output/stats_summary.txt
python3 pipeline.py && ls output/
git status
fetched 10500 rows from http://localhost:8092
analyzed 10500 rows; outputs written to /home/admin/inet4031-team-2/capstone/data-science/output
Weekly incident volume rose by about 14 incidents per week (1.8% of the average week; p = 5.32e-06, 13 complete weeks), so the increase is very unlikely to be chance; it does not tell us why volume is rising or whether it will continue.
Network incidents take a median of 8.2 hours to close versus 2.0 hours for printers and labels (Mann-Whitney p = 1.02e-246); that gap is real, but it measures time open, not hours of agent work.
category_counts.csv                data_quality.csv            stats_summary.txt
chart_busiest_categories.png       hourly_volume.csv           weekly_volume.csv
chart_resolution_distribution.png  resolution_by_category.csv
chart_volume_trend.png             stats.csv
On branch main
Your branch is up to date with 'origin/main'.


Untracked files:
  (use "git add <file>..." to include in what will be committed)
        output/


nothing added to commit but untracked files present (use "git add" to track) ]

**Status:** [X] Pass [ ] Fail

### 2. Dataset 

**Test:**

```bash
 docker compose -f week-2/docker-compose.yml exec -T db psql -U appuser -d statustracker -c \
"SELECT COUNT(*) AS total,
 COUNT(*) FILTER (WHERE category IS NULL) AS null_category,
 COUNT(*) FILTER (WHERE status='closed' AND resolved_at IS NULL) AS closed_missing_resolved
 FROM incidents;"
 cat capstone/data-science/output/data_quality.csv
```
 
**Expected:** total >= 10,000 and equals rows_analyzed in data_quality.csv;
null_category = 0; closed_missing_resolved = 0; date_span_days >= 90.

**Actual Result:** [ WARN[0000] /home/admin/inet4031-team-2/week-2/docker-compose.yml: the attribute version is obsolete, it will be ignored, please remove it to avoid potential confusion
 total | null_category | closed_missing_resolved
-------+---------------+-------------------------
 10500 |             0 |                       0
(1 row)


metric,value
rows_fetched,10500
duplicate_ids_removed,0
rows_without_category_dropped,0
rows_analyzed,10500
null_title,0
null_status,0
null_created_at,0
null_category,0
closed_rows,10479
closed_rows_missing_resolved_at,0
open_or_in_progress_rows,21
negative_resolution_times,0
first_created_at,2026-09-06T02:31:05+00:00
last_created_at,2026-12-09T01:13:35+00:00
date_span_days,93.95
meets_10000_rows,True
meets_90_days,True]

**Status:** [X] Pass [ ] Fail

### 3. Charts 
**Test:** open the 3 PNGs in output/.

**Expected:** volume trend, resolution distribution, busiest categories; each has a title, labeled axes, and units.


**Actual Result:** [ALL GOOD]


**Status:** [X] Pass [ ] Fail

### 4. Statistical check 
**Test:** cat output/stats_summary.txt

**Expected:** a number (slope and p-value) and a sentence that also says what the number does not show.

**Actual Result:** [Weekly incident volume rose by about 14 incidents per week (1.8% of the average week; p = 5.32e-06, 13 complete weeks), so the increase is very unlikely to be chance; it does not tell us why volume is rising or whether it will continue.


Network incidents take a median of 8.2 hours to close versus 2.0 hours for printers and labels (Mann-Whitney p = 1.02e-246); that gap is real, but it measures time open, not hours of agent work.]


**Status:** [X] Pass [ ] Fail


## Acceptance Criteria Verification
[X] 1. 10,000+ rows, 90+ days, category on every row, resolution time on every closed row

[X] 2. Three analysis CSVs from one command

[X] 3. Three labeled PNG charts

[X] 4. One statistical check with a plain-English sentence

[X] 5. report.md ends in a staffing recommendation with assumptions

## Deliverables Verification
[X] capstone/data-science/ committed via PR (DATA.md, RUNBOOK.md, ARCHITECTURE.md, report.md, TOOL-VERSIONS.txt, requirements.txt, output/)

[X] "How to run this" section in the top-level README

[X] REBUILD-GAPS.md and docs/final-sprint-retrospective.md

[X] Discussion answers in the Google Doc

## Summary
Overall Status: [X] ALL CHECKS PASS [ ] SOME CHECKS FAIL


Blockers / corrective actions:


QA Sign-Off: Marcos Flores  Date: 12/08/2026
