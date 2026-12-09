# QA Report: Final Sprint (Applied Data Science)


QA Team Member: [name]    Date Completed: [date]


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

**Actual Result:** [ ]

**Status:** [ ] Pass [ ] Fail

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

**Actual Result:** [ ]

**Status:** [ ] Pass [ ] Fail

### 3. Charts 
**Test:** open the 3 PNGs in output/.

**Expected:** volume trend, resolution distribution, busiest categories; each has a title, labeled axes, and units.


**Actual Result:** [ ]


**Status:** [ ] Pass [ ] Fail

### 4. Statistical check 
**Test:** cat output/stats_summary.txt

**Expected:** a number (slope and p-value) and a sentence that also says what the number does not show.

**Actual Result:** [ ]


**Status:** [ ] Pass [ ] Fail


## Acceptance Criteria Verification
[ ] 1. 10,000+ rows, 90+ days, category on every row, resolution time on every closed row

[ ] 2. Three analysis CSVs from one command

[ ] 3. Three labeled PNG charts

[ ] 4. One statistical check with a plain-English sentence

[ ] 5. report.md ends in a staffing recommendation with assumptions

## Deliverables Verification
[ ] capstone/data-science/ committed via PR (DATA.md, RUNBOOK.md, ARCHITECTURE.md, report.md, TOOL-VERSIONS.txt, requirements.txt, output/)

[ ] "How to run this" section in the top-level README

[ ] REBUILD-GAPS.md and docs/final-sprint-retrospective.md

[ ] Discussion answers in the Google Doc

## Summary
Overall Status: [ ] ALL CHECKS PASS [ ] SOME CHECKS FAIL


Blockers / corrective actions:


QA Sign-Off: ____________________  Date: ____________
