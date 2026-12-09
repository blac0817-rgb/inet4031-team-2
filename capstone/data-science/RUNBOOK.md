# Harborlight Support Desk Analysis - Runbook

## 1. Purpose

This runbook explains how to set up, run, verify, and clean up the Harborlight Support Desk Analysis project.

The project analyzes synthetic support desk incidents for Harborlight Logistics. It uses PostgreSQL to store incident records, Flask to provide an API, and Python with pandas to clean and analyze the data.

The analysis produces data quality checks, CSV reports, charts, statistical results, and a staffing recommendation for Dana.

All data used in this project is synthetic and contains no real customer names or personal information.

## 2. Prerequisites

Before running the project, the following tools and services are required:

- Docker or Podman with Docker Compose support.
- Python 3.
- Python virtual environment support (`venv`).

The Docker Compose configuration is located in the `week-2/` directory.

On RHEL-family hosts using Podman, enable the Podman socket before the first Docker Compose command:

```bash
systemctl --user enable --now podman.socket
```

Run the following project commands from the root directory of the cloned repository.

## 3. Start the Project Environment

The project uses Docker Compose to start the PostgreSQL database, Flask API, and Nginx web server.

Run these commands from the root directory of the cloned repository on the Linux VM:

```bash
docker compose -f week-2/docker-compose.yml up -d --build
```

Check that the services started successfully:

```bash
docker compose -f week-2/docker-compose.yml ps
```

The services should appear as running. The Nginx service makes the Flask API available through port 8092 by default.

Test the API with:

```bash
curl -s "http://localhost:8092/incidents?limit=1"
```

A successful response should return incident data in JSON format.

## 4. Generate Synthetic Incident Data

Generate 10,500 synthetic incident records and load them into the database by running this command from the repository root:

```bash
docker compose -f week-2/docker-compose.yml exec -T flask \
  python3 - --rows 10500 < capstone/data-science/generate.py
```

The script reports the number of rows before generation, the number of rows deleted from previous runs, and the number of rows afterward.

The generator can be run again if needed. It replaces its own previously generated records rather than continually adding duplicates. Because timestamps are generated relative to the current time, analysis results may change slightly between runs.


## 3. Start the Project Environment

The project uses Docker Compose to start the PostgreSQL database, Flask API, and Nginx web server.

Run these commands from the root directory of the cloned repository on the Linux lab VM:

```bash
docker compose -f week-2/docker-compose.yml up -d --build
```

Check that the services started successfully:

```bash
docker compose -f week-2/docker-compose.yml ps
```

The services should appear as running. The Nginx service makes the Flask API available through port 8092 by default.

Test the API with:

```bash
curl -s "http://localhost:8092/incidents?limit=1"
```

A successful response should return incident data in JSON format.

## 4. Generate Synthetic Incident Data

Generate 10,500 synthetic incident records and load them into the database by running this command from the repository root:

```bash
docker compose -f week-2/docker-compose.yml exec -T flask \
  python3 - --rows 10500 < capstone/data-science/generate.py
```

The script reports the number of rows before generation, the number of rows deleted from previous runs, and the number of rows afterward.

The generator can be run again if needed. It replaces its own previously generated records rather than continually adding duplicates. Because timestamps are generated relative to the current time, analysis results may change slightly between runs.

## 6. Verify the Analysis Results

After running `python3 pipeline.py`, check that the `output/` directory contains the expected files.

The pipeline should generate the following outputs:

| File | Description |
|---|---|
| `data_quality.csv` | Reports row counts, missing values, and date information |
| `weekly_volume.csv` | Shows incident volume by week |
| `resolution_by_category.csv` | Shows median and p90 resolution times by category |
| `category_counts.csv` | Ranks incident categories by volume |
| `hourly_volume.csv` | Shows incident volume by hour |
| `stats.csv` | Contains statistical test results |
| `stats_summary.txt` | Provides a readable summary of the statistical results |
| `chart_volume_trend.png` | Visualizes incident volume over time |
| `chart_resolution_distribution.png` | Visualizes resolution-time distribution |
| `chart_busiest_categories.png` | Compares incident volume across categories |

To list the generated files, run this command from the `capstone/data-science/` directory:

```bash
ls -lh output/
```

Confirm that the CSV files, text summary, and three PNG charts are present.

If the pipeline completes but some expected files are missing, review the terminal output for errors and check the troubleshooting section of this runbook.

The generated results are used by `report.md` to support the project's staffing recommendation.

## 7. Troubleshooting

### Docker services are not running

If the database, Flask API, or Nginx service is not running, start the project again:

```bash
docker compose -f week-2/docker-compose.yml up -d --build
```

Check the service status:

```bash
docker compose -f week-2/docker-compose.yml ps
```

### Port 8092 is already in use

If another application is using port 8092, start the project using port 8093 instead:

```bash
HOST_PORT=8093 docker compose -f week-2/docker-compose.yml up -d
```

Then run the analysis with the alternate API address:

```bash
API_URL=http://localhost:8093 python3 pipeline.py
```

Run the analysis command from the `capstone/data-science/` directory.

### Python reports that a module is missing

Make sure the virtual environment is activated and install the required packages again:

```bash
source .venv/bin/activate
pip install -r requirements.txt
```

### The API does not return incident data

Check that the Docker services are running:

```bash
docker compose -f week-2/docker-compose.yml ps
```

If the Flask service was recently changed, rebuild the services:

```bash
docker compose -f week-2/docker-compose.yml up -d --build
```

Then test the API again:

```bash
curl -s "http://localhost:8092/incidents?limit=1"
```

### The analysis produces unexpected results

Check that synthetic data was generated and loaded successfully. Review the terminal output from the generator and pipeline for errors.

The first and last weeks may be partial weeks, and resolution statistics are calculated using closed incidents only. Results can also change slightly when new synthetic data is generated.

## 8. Clean Up the Project

When finished, stop the Docker Compose services from the root directory of the repository:

```bash
docker compose -f week-2/docker-compose.yml down
```

This stops and removes the project's containers and network while preserving the database volume.

If you also want to remove the local Python virtual environment and generated analysis files, run:

```bash
rm -rf capstone/data-science/.venv
rm -rf capstone/data-science/output
```

These commands remove only the local Python environment and generated output files. They do not delete the team's source code.

**Important:** Do not use `docker compose down -v` for routine cleanup. The `-v` option deletes the database volume and its stored data.

### Warning About the Full Lab Reset Script

The repository also includes a `reset-lab-vm.sh` script. This script performs a much broader cleanup than the Docker Compose command.

Running it with `--yes` can delete Docker containers, Docker volumes, Kubernetes resources, and other lab data. It may affect work belonging to other teams.

Do not run the destructive reset option on a shared university VM unless the instructor has explicitly authorized it.

## 9. Rebuild the Project from Scratch

The following steps can be used to rebuild the project environment from the team's GitHub repository.

### Step 1: Clone the Repository

Clone the repository and enter the project directory:

```bash
git clone https://github.com/blac0817-rgb/inet4031-team-2.git
cd inet4031-team-2
```

### Step 2: Start the Docker Environment

Build and start the database, Flask API, and Nginx services:

```bash
docker compose -f week-2/docker-compose.yml up -d --build
```

Verify that the services are running:

```bash
docker compose -f week-2/docker-compose.yml ps
```

### Step 3: Generate Synthetic Data

Generate and load 10,500 synthetic incident records:

```bash
docker compose -f week-2/docker-compose.yml exec -T flask \
  python3 - --rows 10500 < capstone/data-science/generate.py
```

### Step 4: Set Up Python

Navigate to the data science directory and create the virtual environment:

```bash
cd capstone/data-science
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

### Step 5: Run the Analysis

Execute the analysis pipeline:

```bash
python3 pipeline.py
```

### Step 6: Verify the Results

Check that the expected CSV files, statistical results, and charts were created:

```bash
ls -lh output/
```

The project is successfully rebuilt when the services are running, the API returns incident data, and the analysis pipeline generates its expected output files.

## 10. Project Notes

- All incident records are synthetic and intended for educational analysis.
- The data generator can be run again to refresh the synthetic dataset.
- Analysis results may change slightly between runs because timestamps are generated relative to the current time.
- The database volume should be preserved during routine cleanup.
- The staffing recommendation in `report.md` should be based on the analysis results and clearly documented assumptions.