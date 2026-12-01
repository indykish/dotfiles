#!/usr/bin/env bash
# Source in the Bash session that will run AgentsFleet. Requires Python 3.8+ and op.
if [[ ${BASH_SOURCE[0]} == "$0" || $- == *x* ]]; then
    echo 'Use source env-setup.sh from Bash with shell tracing off.' >&2
    return 1 2>/dev/null || exit 1
fi

_agentsfleet_exports="$(python3 - <<'PY'
import os
import re
import shlex
import shutil
import subprocess
import tempfile
from pathlib import Path

if not os.getenv("OP_SERVICE_ACCOUNT_TOKEN") or not shutil.which("op"):
    raise SystemExit("Install the 1Password CLI and inject OP_SERVICE_ACCOUNT_TOKEN.")

def read(name, item="", fields="credential", vault="ZMB_LOCAL_ENV"):
    # Explicit refs override existing bindings during migration.
    override = os.getenv(name + "_REF")
    if override and not override.startswith("op://"):
        raise SystemExit(name + "_REF must be a 1Password reference.")
    if not override and (value := os.getenv(name)):
        return value
    refs = [override] if override else [
        f"op://{vault}/{item}/{field}" for field in fields.split()
    ] if item else []
    for ref in refs:
        result = subprocess.run(["op", "read", ref], capture_output=True, text=True)
        if result.returncode == 0 and (value := result.stdout.rstrip("\n")):
            return value
    raise SystemExit(f"{name} unavailable. Check its vault access or set {name}_REF.")

shared = {
    "TYPESAFE_API_KEY": read("TYPESAFE_API_KEY", "typesafe-api-token"),
    "AUTH_SESSION_CODE_PEPPER": read("AUTH_SESSION_CODE_PEPPER", "auth-session-code-pepper")
        if os.getenv("AUTH_SESSION_CODE_PEPPER_REF") or os.getenv("AUTH_SESSION_CODE_PEPPER")
        else os.getenv("AUTH_CODE_PEPPER") or read("AUTH_SESSION_CODE_PEPPER", "auth-session-code-pepper"),
    **{name: read(name) for name in (
        "ENCRYPTION_MASTER_KEY", "AGENTSFLEET_API_KEY", "ANTHROPIC_API_KEY",
    )},
    "TUIST_TOKEN": read("TUIST_TOKEN", "tuist-api-token"),
    "TUIST_PROJECT": os.getenv("TUIST_PROJECT") or "agentsfleet/codex",
    "ANTHROPIC_WORKSPACE_ID": read("ANTHROPIC_WORKSPACE_ID"),
}
if not re.fullmatch(r"[0-9a-fA-F]{64}", shared["ENCRYPTION_MASTER_KEY"]):
    raise SystemExit("ENCRYPTION_MASTER_KEY must contain 64 hexadecimal characters.")
shared["AUTH_CODE_PEPPER"] = shared["AUTH_SESSION_CODE_PEPPER"]

for name, item in (
    ("GITHUB_PERSONAL_ACCESS_TOKEN", "github-pat"),
    ("OPENROUTER_API_KEY", "openrouter-api-key"),
    ("FIREWORKS_API_KEY", "fireworks-api-token"),
    ("OLLAMA_CLOUD_API_KEY", "ollama-cloud-api-key"),
    ("MOONSHOT_API_KEY", "moonshot-api-token"),
    ("PIONEER_API_KEY", "pioneer-api-token"),
    ("ZAI_API_TOKEN", "glm-api-token"),
):
    shared[name] = read(name, item, "password credential")

dev = "ZMB_CD_DEV"
for name, field in (
    ("GRAFANA_SERVER", "grafana-url"), ("GRAFANA_TOKEN", "grafana-sa-token"),
    ("GRAFANA_DEV_NAMESPACE", "grafana-namespace"),
    ("GRAFANA_DEV_PROMETHEUS_DATASOURCE_UID", "prometheus-datasource-uid"),
    ("GRAFANA_DEV_LOKI_DATASOURCE_UID", "loki-datasource-uid"),
):
    shared[name] = read(name, "agentsfleet-fleets-investigation-service-token", field, dev)
shared["GRAFANA_SERVER"] = shared["GRAFANA_SERVER"].rstrip("/")

def settings(**defaults):
    return {name: os.getenv(name, value) for name, value in defaults.items()}

ui = settings(NEXT_PUBLIC_API_URL="https://api-dev.agentsfleet.net",
              NEXT_PUBLIC_POSTHOG_ENABLED="false", NEXT_PUBLIC_POSTHOG_HOST="https://us.i.posthog.com")
for name, field in (
    ("NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY", "publishable-key"),
    ("CLERK_SECRET_KEY", "secret-key"), ("CLERK_WEBHOOK_SECRET", "webhook-secret"),
):
    ui[name] = read(name, "clerk-dev", field, dev)
ui["CLERK_PUBLISHABLE_KEY"] = (read("CLERK_PUBLISHABLE_KEY") if os.getenv("CLERK_PUBLISHABLE_KEY_REF")
                               else os.getenv("CLERK_PUBLISHABLE_KEY") or ui["NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY"])
runner = settings(AGENTSFLEET_API_URL="http://agentsfleetd:3000", RUNNER_HOST_ID="local-dev-runner",
                  RUNNER_SANDBOX_TIER="dev_none", RUNNER_NETWORK_POLICY="deny_all")
if os.getenv("AGENTSFLEET_RUNNER_TOKEN") or os.getenv("AGENTSFLEET_RUNNER_TOKEN_REF"):
    runner["AGENTSFLEET_RUNNER_TOKEN"] = read("AGENTSFLEET_RUNNER_TOKEN")
daemon = settings(OIDC_AUDIENCE="https://api-dev.agentsfleet.net", CLERK_API_BASE="https://api.clerk.com/v1")
daemon["OIDC_ISSUER"] = read("OIDC_ISSUER", "clerk-dev", "issuer", dev)
daemon.update({name: ui[name] for name in ("CLERK_SECRET_KEY", "CLERK_WEBHOOK_SECRET", "CLERK_PUBLISHABLE_KEY")})

groups = (
    ("AGENTSFLEET_UI_ENV_FILE", "ui.env.local", ui),
    ("AGENTSFLEET_RUNNER_ENV_FILE", "runner.env.local", runner),
    ("AGENTSFLEET_RUSTD_ENV_FILE", "agentsfleetd.env.local", daemon),
)
os.umask(0o077)
directory = Path(tempfile.mkdtemp(prefix="agentsfleet-env."))
try:
    for selector, filename, values in groups:
        path = directory / filename
        for name, value in values.items():
            if any(c in value for c in "\n\r'\0"):
                raise SystemExit("Unsupported dotenv characters in " + name)
        path.write_text("".join(f"{name}='{value}'\n" for name, value in values.items()))
        shared[selector] = str(path)
    for name, value in shared.items():
        print(f"export {name}={shlex.quote(value)}")
except BaseException:
    shutil.rmtree(directory)
    raise
PY
)" || return 1
eval "$_agentsfleet_exports"
unset _agentsfleet_exports
