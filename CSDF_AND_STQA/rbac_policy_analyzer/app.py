from flask import Flask, render_template, request, redirect, url_for, flash, make_response, session
import sqlite3
import csv
import io
from datetime import datetime
from werkzeug.security import generate_password_hash, check_password_hash
from functools import wraps

app = Flask(__name__)
app.secret_key = "replace-this-development-secret"
DB_PATH = "rbac_analyzer.db"

PERMISSIONS = [
    ("read", "Read data", "Low"),
    ("write", "Create or edit data", "Medium"),
    ("delete", "Delete data", "High"),
    ("manage_users", "Manage users and accounts", "Critical"),
    ("manage_roles", "Manage roles and permissions", "Critical"),
    ("export_data", "Export organizational data", "Medium"),
    ("approve_payments", "Approve payments", "High"),
    ("configure_system", "Change system configuration", "Critical"),
]

def connect_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def login_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if "user_id" not in session:
            flash("Please log in to access this page.", "error")
            return redirect(url_for("login"))
        return f(*args, **kwargs)
    return decorated_function


def log_action(action, details=None):
    with connect_db() as conn:
        conn.execute(
            "INSERT INTO audit_log(action, details, created_at, user_id) VALUES(?,?,?,?)",
            (action, details, datetime.now().strftime("%Y-%m-%d %H:%M"), session.get("user_id")),
        )

def init_db():
    with connect_db() as conn:
        conn.executescript("""
        CREATE TABLE IF NOT EXISTS roles (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE,
            description TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS role_permissions (
            role_id INTEGER NOT NULL,
            permission TEXT NOT NULL,
            PRIMARY KEY (role_id, permission),
            FOREIGN KEY(role_id) REFERENCES roles(id) ON DELETE CASCADE
        );
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS audit_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            action TEXT NOT NULL,
            details TEXT,
            created_at TEXT NOT NULL,
            user_id INTEGER,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE SET NULL
        );
        """)
        count = conn.execute("SELECT COUNT(*) FROM roles").fetchone()[0]
        if count == 0:
            seed = [
                ("Administrator", "Full system administration role", ["read","write","delete","manage_users","manage_roles","export_data","approve_payments","configure_system"]),
                ("Manager", "Team and operational management", ["read","write","export_data","approve_payments"]),
                ("Analyst", "Read and analyze business information", ["read","export_data"]),
                ("Employee", "Basic day-to-day access", ["read","write"]),
                ("Guest", "Temporary limited access", ["read"]),
            ]
            for name, desc, perms in seed:
                cur = conn.execute(
                    "INSERT INTO roles(name, description, created_at) VALUES(?,?,?)",
                    (name, desc, datetime.now().strftime("%Y-%m-%d %H:%M"))
                )
                for p in perms:
                    conn.execute("INSERT INTO role_permissions(role_id, permission) VALUES(?,?)", (cur.lastrowid, p))
        user_count = conn.execute("SELECT COUNT(*) FROM users").fetchone()[0]
        if user_count == 0:
            conn.execute(
                "INSERT INTO users(username, password_hash, created_at) VALUES(?,?,?)",
                ("admin", generate_password_hash("admin123"), datetime.now().strftime("%Y-%m-%d %H:%M")),
            )

def get_roles():
    with connect_db() as conn:
        roles = conn.execute("SELECT * FROM roles ORDER BY name").fetchall()
        result = []
        for role in roles:
            perms = conn.execute(
                "SELECT permission FROM role_permissions WHERE role_id=? ORDER BY permission",
                (role["id"],)
            ).fetchall()
            item = dict(role)
            item["permissions"] = [p["permission"] for p in perms]
            item["permission_count"] = len(item["permissions"])
            result.append(item)
        return result

def analyze_roles(roles):
    findings = []
    critical = {"manage_users", "manage_roles", "configure_system"}
    high = {"delete", "approve_payments"}
    all_permissions = {p[0] for p in PERMISSIONS}

    for role in roles:
        name = role["name"]
        perms = set(role["permissions"])
        role_id = role["id"]

        if not perms:
            findings.append({
                "role": name, "role_id": role_id, "severity": "Medium",
                "title": "Role has no permissions",
                "detail": "This role cannot perform any defined action. Confirm whether it is intentionally disabled.",
                "recommendation": "Assign only the minimum permissions required, or remove the unused role."
            })

        risky = perms & critical
        if risky and name.lower() not in {"administrator", "admin", "system administrator"}:
            findings.append({
                "role": name, "role_id": role_id, "severity": "Critical",
                "title": "Administrative permission assigned to a non-admin role",
                "detail": "Sensitive permissions detected: " + ", ".join(sorted(risky)) + ".",
                "recommendation": "Review the business need and remove administrative permissions unless explicitly justified."
            })

        destructive = perms & high
        if destructive and "read" not in perms:
            findings.append({
                "role": name, "role_id": role_id, "severity": "High",
                "title": "High-impact action without read access",
                "detail": "This role has " + ", ".join(sorted(destructive)) + " but does not have read permission.",
                "recommendation": "Check whether these actions require visibility into the relevant records; narrow the policy if not."
            })

        if {"delete", "manage_users"} <= perms:
            findings.append({
                "role": name, "role_id": role_id, "severity": "Critical",
                "title": "Dangerous permission combination",
                "detail": "The role can both delete data and manage user accounts.",
                "recommendation": "Separate account administration from destructive data operations where possible."
            })

        if {"approve_payments", "write"} <= perms:
            findings.append({
                "role": name, "role_id": role_id, "severity": "High",
                "title": "Payment approval and data modification combined",
                "detail": "The role can modify data and approve payments, which may weaken separation of duties.",
                "recommendation": "Consider separating payment preparation from payment approval and require independent review."
            })

        if len(perms) >= 6 and name.lower() not in {"administrator", "admin", "system administrator"}:
            findings.append({
                "role": name, "role_id": role_id, "severity": "High",
                "title": "Potentially excessive permissions",
                "detail": f"This role has {len(perms)} permissions, more than the review threshold of 5 for non-administrator roles.",
                "recommendation": "Review each permission against the role's responsibilities and apply least privilege."
            })

        unknown = perms - all_permissions
        if unknown:
            findings.append({
                "role": name, "role_id": role_id, "severity": "Medium",
                "title": "Undefined permission detected",
                "detail": "Unknown permission labels: " + ", ".join(sorted(unknown)) + ".",
                "recommendation": "Map each permission to the approved permission catalogue or remove it."
            })

    order = {"Critical": 0, "High": 1, "Medium": 2, "Low": 3}
    findings.sort(key=lambda f: (order.get(f["severity"], 4), f["role"].lower()))
    return findings

@app.route("/")
@login_required
def dashboard():
    roles = get_roles()
    findings = analyze_roles(roles)
    counts = {s: sum(1 for f in findings if f["severity"] == s) for s in ["Critical", "High", "Medium", "Low"]}
    return render_template("dashboard.html", roles=roles, findings=findings[:5], counts=counts, total_findings=len(findings))

@app.route("/roles")
@login_required
def role_list():
    return render_template("roles.html", roles=get_roles(), permissions=PERMISSIONS)

@app.route("/roles/new", methods=["GET", "POST"])
@login_required
def create_role():
    if request.method == "POST":
        name = request.form.get("name", "").strip()
        description = request.form.get("description", "").strip()
        selected = request.form.getlist("permissions")
        if not name:
            flash("Role name is required.", "error")
            return redirect(url_for("create_role"))
        valid = {p[0] for p in PERMISSIONS}
        selected = [p for p in selected if p in valid]
        try:
            with connect_db() as conn:
                cur = conn.execute(
                    "INSERT INTO roles(name, description, created_at) VALUES(?,?,?)",
                    (name, description, datetime.now().strftime("%Y-%m-%d %H:%M"))
                )
                for p in selected:
                    conn.execute("INSERT INTO role_permissions(role_id, permission) VALUES(?,?)", (cur.lastrowid, p))
            flash("Role created successfully.", "success")
            log_action("create_role", f"Created role '{name}'")
            return redirect(url_for("role_list"))
        except sqlite3.IntegrityError:
            flash("A role with that name already exists.", "error")
            return redirect(url_for("create_role"))
    return render_template("role_form.html", role=None, permissions=PERMISSIONS)

@app.route("/roles/<int:role_id>/edit", methods=["GET", "POST"])
@login_required
def edit_role(role_id):
    with connect_db() as conn:
        role = conn.execute("SELECT * FROM roles WHERE id=?", (role_id,)).fetchone()
        if not role:
            flash("Role not found.", "error")
            return redirect(url_for("role_list"))
        current = [r["permission"] for r in conn.execute(
            "SELECT permission FROM role_permissions WHERE role_id=?", (role_id,)
        ).fetchall()]
    if request.method == "POST":
        name = request.form.get("name", "").strip()
        description = request.form.get("description", "").strip()
        selected = request.form.getlist("permissions")
        valid = {p[0] for p in PERMISSIONS}
        selected = [p for p in selected if p in valid]
        if not name:
            flash("Role name is required.", "error")
            return redirect(url_for("edit_role", role_id=role_id))
        try:
            with connect_db() as conn:
                conn.execute("UPDATE roles SET name=?, description=? WHERE id=?", (name, description, role_id))
                conn.execute("DELETE FROM role_permissions WHERE role_id=?", (role_id,))
                for p in selected:
                    conn.execute("INSERT INTO role_permissions(role_id, permission) VALUES(?,?)", (role_id, p))
            flash("Role updated. Run the analyzer again to review changes.", "success")
            log_action("edit_role", f"Updated role id={role_id} name='{name}'")
            return redirect(url_for("role_list"))
        except sqlite3.IntegrityError:
            flash("Another role already uses that name.", "error")
            return redirect(url_for("edit_role", role_id=role_id))
    role_dict = dict(role)
    role_dict["permissions"] = current
    return render_template("role_form.html", role=role_dict, permissions=PERMISSIONS)

@app.route("/roles/<int:role_id>/delete", methods=["POST"])
@login_required
def delete_role(role_id):
    with connect_db() as conn:
        role = conn.execute("SELECT name FROM roles WHERE id=?", (role_id,)).fetchone()
        role_name = role["name"] if role else "unknown"
        conn.execute("DELETE FROM roles WHERE id=?", (role_id,))
    log_action("delete_role", f"Deleted role '{role_name}' (id={role_id})")
    flash("Role deleted.", "success")
    return redirect(url_for("role_list"))

@app.route("/analyze")
@login_required
def analyze():
    roles = get_roles()
    findings = analyze_roles(roles)
    counts = {s: sum(1 for f in findings if f["severity"] == s) for s in ["Critical", "High", "Medium", "Low"]}
    return render_template("analysis.html", roles=roles, findings=findings, counts=counts)

@app.route("/report.csv")
@login_required
def report_csv():
    roles = get_roles()
    findings = analyze_roles(roles)
    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(["Role", "Severity", "Finding", "Details", "Recommendation"])
    for f in findings:
        writer.writerow([f["role"], f["severity"], f["title"], f["detail"], f["recommendation"]])
    response = make_response(output.getvalue())
    response.headers["Content-Disposition"] = "attachment; filename=rbac_analysis_report.csv"
    response.headers["Content-Type"] = "text/csv; charset=utf-8"
    return response

@app.route("/about")
def about():
    return render_template("about.html")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "")
        with connect_db() as conn:
            user = conn.execute("SELECT * FROM users WHERE username=?", (username,)).fetchone()
        if user and check_password_hash(user["password_hash"], password):
            session["user_id"] = user["id"]
            session["username"] = user["username"]
            flash("Logged in successfully.", "success")
            return redirect(url_for("dashboard"))
        flash("Invalid username or password.", "error")
    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    flash("Logged out successfully.", "success")
    return redirect(url_for("login"))


@app.route("/roles/<int:role_id>/clone", methods=["GET", "POST"])
@login_required
def clone_role(role_id):
    with connect_db() as conn:
        role = conn.execute("SELECT * FROM roles WHERE id=?", (role_id,)).fetchone()
        if not role:
            flash("Role not found.", "error")
            return redirect(url_for("role_list"))
        perms = [r["permission"] for r in conn.execute(
            "SELECT permission FROM role_permissions WHERE role_id=?", (role_id,)
        ).fetchall()]

    if request.method == "POST":
        name = request.form.get("name", "").strip()
        description = request.form.get("description", "").strip()
        selected = request.form.getlist("permissions")
        valid = {p[0] for p in PERMISSIONS}
        selected = [p for p in selected if p in valid]
        if not name:
            flash("Role name is required.", "error")
            clone_data = dict(role)
            clone_data["name"] = name
            clone_data["description"] = description
            clone_data["permissions"] = selected
            return render_template("role_form.html", role=clone_data, permissions=PERMISSIONS, is_clone=True)
        try:
            with connect_db() as conn:
                cur = conn.execute(
                    "INSERT INTO roles(name, description, created_at) VALUES(?,?,?)",
                    (name, description, datetime.now().strftime("%Y-%m-%d %H:%M"))
                )
                for p in selected:
                    conn.execute("INSERT INTO role_permissions(role_id, permission) VALUES(?,?)", (cur.lastrowid, p))
                conn.execute(
                    "INSERT INTO audit_log(action, details, created_at, user_id) VALUES(?,?,?,?)",
                    ("clone_role", f"Cloned role '{role['name']}' to '{name}'", datetime.now().strftime("%Y-%m-%d %H:%M"), session.get("user_id")),
                )
            flash(f"Role '{name}' cloned successfully.", "success")
            return redirect(url_for("role_list"))
        except sqlite3.IntegrityError:
            flash("A role with that name already exists.", "error")

    clone_data = dict(role)
    clone_data["name"] = role["name"] + " (Copy)"
    clone_data["permissions"] = perms
    return render_template("role_form.html", role=clone_data, permissions=PERMISSIONS, is_clone=True)


@app.route("/audit-log")
@login_required
def audit_log():
    with connect_db() as conn:
        logs = conn.execute("SELECT * FROM audit_log ORDER BY created_at DESC").fetchall()
    return render_template("audit_log.html", logs=logs)


# ---------------- Chatbot (website-only Q&A, structured answers) ----------------

WEBSITE_KEYWORDS = [
    "role", "roles", "permission", "permissions", "user", "users",
    "delete", "manage_users", "manage_roles", "configure_system",
    "export_data", "approve_payments", "read", "write",
    "audit", "log", "activity", "analyze", "analysis", "finding",
    "dashboard", "overview", "rbac", "policy", "access", "admin",
    "administrator", "manager", "analyst", "employee", "guest",
]


def chatbot_response(question):
    """Return a structured dict for website-related questions only."""
    q = question.lower().strip()

    # Reject non-website questions
    if not any(k in q for k in WEBSITE_KEYWORDS):
        return {
            "type": "error",
            "message": "I can only answer questions related to this RBAC Policy Analyzer website (roles, permissions, audit log, analysis, etc.).",
        }

    # Helper: get all roles with permissions
    def all_roles_data():
        with connect_db() as conn:
            roles = conn.execute("SELECT * FROM roles ORDER BY name").fetchall()
            data = []
            for r in roles:
                perms = [p["permission"] for p in conn.execute(
                    "SELECT permission FROM role_permissions WHERE role_id=? ORDER BY permission",
                    (r["id"],),
                ).fetchall()]
                data.append({
                    "id": r["id"],
                    "name": r["name"],
                    "description": r["description"],
                    "permissions": perms,
                    "permission_count": len(perms),
                })
            return data

    # 1. Roles that have a specific permission
    import re
    perm_match = re.search(
        r"(which|what|list|show|give|get|find)\s+(?:the\s+)?(?:roles?|users?)\s+(?:that\s+|with\s+|having\s+|who\s+have\s+)?(?:have\s+|assigned\s+)?(['\"]?)(\w+)['\"]?\s*(?:authority|permission|access)?",
        q,
    )
    if perm_match:
        perm = perm_match.group(3)
        valid_perms = {p[0] for p in PERMISSIONS}
        if perm in valid_perms:
            roles = all_roles_data()
            matching = [r for r in roles if perm in r["permissions"]]
            return {
                "type": "table",
                "title": f"Roles with '{perm}' permission",
                "columns": ["Role", "Description", "Permissions"],
                "rows": [
                    [r["name"], r["description"] or "-", ", ".join(r["permissions"])]
                    for r in matching
                ],
                "count": len(matching),
                "message": f"{len(matching)} role(s) have the '{perm}' permission."
            }

    # 2. All roles
    if any(phrase in q for phrase in ["list all roles", "show all roles", "all roles", "list roles", "show roles"]):
        roles = all_roles_data()
        return {
            "type": "table",
            "title": "All Roles",
            "columns": ["Role", "Description", "Permissions", "Count"],
            "rows": [
                [r["name"], r["description"] or "-", ", ".join(r["permissions"]) or "None", r["permission_count"]]
                for r in roles
            ],
            "count": len(roles),
            "message": f"There are {len(roles)} role(s) in the system."
        }

    # 3. Permissions of a specific role
    role_match = re.search(
        r"(?:permissions?|access|can)\s+(?:of|for|to)\s+(['\"]?)(\w+)['\"]?",
        q,
    )
    if role_match:
        role_name = role_match.group(2)
        roles = all_roles_data()
        match = [r for r in roles if r["name"].lower() == role_name.lower()]
        if match:
            r = match[0]
            return {
                "type": "table",
                "title": f"Permissions of '{r['name']}'",
                "columns": ["Role", "Description", "Permissions"],
                "rows": [[r["name"], r["description"] or "-", ", ".join(r["permissions"]) or "None"]],
                "count": 1,
                "message": f"'{r['name']}' has {r['permission_count']} permission(s)."
            }
        else:
            return {
                "type": "error",
                "message": f"No role named '{role_name}' was found.",
            }

    # 4. Role count
    if any(phrase in q for phrase in ["how many roles", "count of roles", "number of roles", "total roles"]):
        roles = all_roles_data()
        return {
            "type": "text",
            "message": f"There are {len(roles)} role(s) in the system.",
            "count": len(roles),
        }

    # 5. Permission count
    if any(phrase in q for phrase in ["how many permissions", "total permissions", "count of permissions"]):
        return {
            "type": "text",
            "message": f"There are {len(PERMISSIONS)} permission(s) in the catalogue.",
            "count": len(PERMISSIONS),
        }

    # 6. Audit log
    if any(phrase in q for phrase in ["audit log", "activity log", "recent activity", "action log"]):
        with connect_db() as conn:
            logs = conn.execute(
                "SELECT * FROM audit_log ORDER BY created_at DESC LIMIT 20"
            ).fetchall()
        if logs:
            return {
                "type": "table",
                "title": "Recent Audit Log",
                "columns": ["Time", "Action", "Details", "User ID"],
                "rows": [
                    [l["created_at"], l["action"], l["details"] or "-", str(l["user_id"] or "-")]
                    for l in logs
                ],
                "count": len(logs),
                "message": f"Showing {len(logs)} recent audit entry(ies)."
            }
        else:
            return {
                "type": "text",
                "message": "No audit log entries recorded yet.",
            }

    # 7. Analysis summary
    if any(phrase in q for phrase in ["critical findings", "high risk", "analysis summary", "total findings", "risk summary"]):
        roles = all_roles_data()
        findings = analyze_roles(roles)
        counts = {"Critical": 0, "High": 0, "Medium": 0, "Low": 0}
        for f in findings:
            counts[f["severity"]] += 1
        return {
            "type": "text",
            "message": (
                f"Analysis summary: {len(findings)} finding(s) total — "
                f"{counts['Critical']} Critical, {counts['High']} High, "
                f"{counts['Medium']} Medium, {counts['Low']} Low."
            ),
            "counts": counts,
            "total": len(findings),
        }

    # 8. Fallback: website-related but unrecognized
    return {
        "type": "text",
        "message": (
            "I understand this is about the RBAC Policy Analyzer, but I'm not sure how to answer that. "
            "Try asking like: 'Which roles have delete permission?', 'List all roles', "
            "'What are the permissions of Administrator?', 'Show audit log', or 'How many roles?'."
        ),
    }


@app.route("/chatbot", methods=["GET", "POST"])
@login_required
def chatbot():
    if request.method == "POST":
        data = request.get_json(silent=True) or {}
        question = data.get("question", "").strip()
        if not question:
            return {"type": "error", "message": "Please ask a question."}, 400
        answer = chatbot_response(question)
        log_action("chatbot_query", f"Q: {question}")
        return answer
    return render_template("chatbot.html")


if __name__ == "__main__":
    init_db()
    app.run(debug=True)
