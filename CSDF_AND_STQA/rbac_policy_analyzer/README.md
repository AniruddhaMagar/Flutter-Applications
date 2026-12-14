# Role-Based Access Control (RBAC) Policy Analyzer

A Flask + SQLite educational mini-project for reviewing role-permission assignments, flagging potentially risky combinations, and exporting a CSV findings report.

## Features
- Dashboard with role counts and finding severity summaries
- Create, edit, and delete roles
- Assign permissions from a predefined permission catalogue
- Rule-based policy analysis:
  - Administrative permissions assigned to non-admin roles
  - Dangerous combinations (delete + manage users)
  - Payment approval combined with data modification
  - High-impact action without read permission
  - Potentially excessive permissions
  - Empty roles and undefined permission labels
- CSV export of findings
- Responsive interface

## Requirements
- Python 3.10 or later
- pip

## Run on macOS
1. Extract the ZIP file.
2. Open Terminal and enter the project directory:
   ```bash
   cd rbac_policy_analyzer
   ```
3. Create and activate a virtual environment:
   ```bash
   python3 -m venv venv
   source venv/bin/activate
   ```
4. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
5. Start the app:
   ```bash
   python app.py
   ```
6. Open `http://127.0.0.1:5000` in your browser.

The SQLite database (`rbac_analyzer.db`) is created automatically on first launch and seeded with sample roles.

## Suggested demo
1. Open **Roles & permissions**.
2. Edit the Manager role and add `manage_users` or `manage_roles`.
3. Save the role.
4. Open **Policy analysis** and review the Critical finding.
5. Export the report as CSV.
6. Remove the risky permission and run the analysis again.

## Important scope and limitations
- This is a local educational prototype, not a production authorization service.
- It does not authenticate real users or enforce access control on external systems.
- Analysis uses transparent heuristic rules; a finding is a prompt for review, not proof of a vulnerability.
- Before deployment, add authentication, CSRF protection, stricter validation, secure secret management, tests, and production server configuration.
