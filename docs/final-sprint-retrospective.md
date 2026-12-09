# Final Sprint Retrospective

**Owned by:** Scrum Master

## What Went Well

We turned a table with no categories and no resolution times into a working analysis pipeline. Writing the data plan (`DATA.md`) before the generator kept the work focused, and the pipeline recovered the patterns we planted (about 2% weekly growth, Network slowest). The clean-VM rebuild worked once two environment gaps were fixed, which showed the project can be rerun by another team.

## What Could Be Better

Our dev server ran Docker and the demo VM ran Podman with SELinux, and we only found that when we cloned on a clean VM. Fixes also lived on one machine until committed: the nginx `:z` mount flag, `requirements.txt`, and the `app.py` change all had to be checked against what was actually pushed. Git identity on the clean VM was wrong (`admin`), and an unresolved merge conflict on the manifest files sat open longer than it should have. Commands copied from instructions sometimes included placeholders (`...`) that were meant to be replaced.

## What We'll Do Differently Next Sprint

Do a clean-clone rebuild early, not at the end, and record gaps as we hit them (`REBUILD-GAPS.md`). Run `git status` and review the diff before every commit, and set the git identity on any new machine first. Keep one entry-point script (`run_all.sh`) for rebuilds. Hardcode the generator's end date so rebuilt numbers match the report exactly.

## Team Contributions

Use this section to note which team members led which parts of the work:

| Role | Name | Primary Contribution |
|---|---|---|
| Scrum Master | Diego | <fill in> |
| System Admin | Ty | <fill in> |
| QA | Marcos | <fill in> |
| Developers | Jakob, Sumaya, Randeep, Tyler | <fill in> |

## Sprint Goals

- Extend the incident data with categories and resolution times, with a documented data plan
- Generate and load at least 10,000 synthetic incidents covering at least 90 days
- Expose the data through a paginated `GET /incidents` API
- Build one pipeline command that writes the data quality file, three analysis CSVs, and three charts
- Back the findings with a statistical check and a plain-English interpretation
- Deliver a staffing recommendation with assumptions, including the +20% volume case
- Prove the project rebuilds from a clean clone, and document the gaps found
- Present the problem, tools, architecture, and discussion answers to executives

## Metrics Achieved

- Incidents analyzed: 10,500 (minimum 10,000)
- Date range covered: 94.05 days (minimum 90)
- Rows missing a category: 0; closed rows missing a resolution time: 0
- Weekly volume trend: +14.7 incidents per week, 1.9% of an average week (p = 2.3e-05, 12 complete weeks)
- Slowest category: Network, median 8.21 hours, 90th percentile 32.91 hours
- Busiest category: Scanners and handhelds, 28.3% of incidents
- Network vs. Printers and labels resolution time: Mann-Whitney p = 2.72e-247
- Staffing recommendation: 8 agents on duty at weekday peak today, 10 if volume grows 20% (assumes 30 minutes handling time, 75% utilization)
- Clean-VM rebuild: succeeded (10,500 rows loaded, all outputs produced)

## Notes

All data is synthetic and contains no real customer names or personal data. Every pattern the analysis found was planted by our generator, so the results show the method works, not how Harborlight really behaves. Handling time is the biggest assumption: 20 minutes gives 6 agents, 30 gives 8, and 45 gives 12. Prometheus was not used for the analysis because the incidents were inserted directly into the database, so Prometheus never saw them. Rebuilds shift p-values slightly because generator timestamps are relative to run time; headline numbers stay the same.
