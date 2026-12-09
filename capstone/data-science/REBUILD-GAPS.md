# Rebuild Gaps (Week 13)


Rebuilt from a fresh `git clone` on a clean VM (Podman, RHEL-family, Python 3.9)
following `capstone/data-science/README.md`.


| # | Gap (what broke or was missing) | Symptom | Cause | Fix | Status |
|---|---|---|---|---|---|
| 1 | Container runtime differs from dev server | `failed to connect to the docker API at unix:///run/user/1000/podman/podman.sock` | Clean VM uses Podman with a docker shim; the Podman user socket was not running | `systemctl --user enable --now podman.socket` | README updated: <yes/no> |
| 2 | nginx exits right after start | `open() "/etc/nginx/conf.d/default.conf" failed (13: Permission denied)`; curl to :8092 refused | SELinux blocked the bind-mounted `nginx.conf` | Added `:z` to the volume in `week-2/docker-compose.yml` (`./nginx.conf:/etc/nginx/conf.d/default.conf:ro,z`) | Committed and pushed: <yes/no> |
| 3 | Generator fails on the host | `ModuleNotFoundError: No module named 'psycopg2'` | `generate.py` needs psycopg2 and `DATABASE_URL`, which only exist in the flask container | Run it through `docker compose ... exec -T flask python3 - < generate.py` (documented in README) | Documented |
| 4 | Database is empty on a fresh clone | API returns `[]`; pipeline has nothing to analyze | Data is not in git; the generator must run before the pipeline | README step 2 (generator) before step 3 (pipeline) | Documented |
| 5 | Results differ slightly between rebuilds | p-values differ (trend 2.3e-05 vs 2.11e-05; Network vs Printers 2.72e-247 vs 7.61e-247); headline numbers match | Generator timestamps are relative to run time | State that figures vary slightly, or hardcode the end date in `generate.py` | <open / fixed> |
| 6 | `.venv/` not ignored | Venv would show as untracked in `git status` | `.gitignore` had `venv/` but not `.venv/` | Added `.venv/` to `.gitignore` | Fixed |
| 7 | Commits attributed to the wrong author | Commits show `admin@localhost` | VM user is `admin`; no git identity configured | `git config user.name` / `user.email` (GitHub noreply address) | <fixed / open> |
| 8 | Reset script would not run | `/usr/bin/env` "does not exist" | Likely CRLF line endings in `reset-lab-vm.sh` (unconfirmed) | `sed -i 's/\r$//' reset-lab-vm.sh` | <confirmed / open> |
| 9 | Rootless Podman vs `sudo` | Reset script run with sudo may not see the user's containers | Root and rootless Podman keep separate storage | Reset the project as `admin`: `docker compose ... down -v` | Documented |
| 10 | Several rebuild steps are manual | Many commands to get from clone to results | No single entry point | `run_all.sh` (start stack, generate, pipeline) | <created / not created> |


## Noticed but not blocking
- Compose warns that `version` in `docker-compose.yml` is obsolete (harmless; remove the line).
- `week-2/.env` is committed even though `.gitignore` lists it. Fine for demo values, but it would leak secrets if real ones were ever added.
- pip 21.3.1 on the VM is old; installs still worked.


## Result
Rebuild succeeded after gaps 1 and 2 were fixed: 10,500 rows loaded and
`pipeline.py` produced every output.
