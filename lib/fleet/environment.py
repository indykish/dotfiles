"""Resolve vault references and group values for each service."""
import os
import re
import subprocess
from pathlib import Path

local, dev, prod = "ZMB_LOCAL_ENV", "ZMB_CD_DEV", "ZMB_CD_PROD"


class Vault:
    def __init__(self, session, doctor):
        self.session = session
        self.doctor = doctor

    def secret(self, name, item, fields="credential", vault=local, alias=None):
        if self.doctor:
            return ""
        ref = os.getenv(name + "_REF")
        if ref and not ref.startswith("op://"):
            raise SystemExit(f"{name}_REF must start with op://")
        existing = os.getenv(name) or (os.getenv(alias) if alias else None)
        if self.session and existing and not ref:
            return existing
        for uri in ([ref] if ref else [f"op://{vault}/{item}/{field}" for field in fields.split()]):
            result = subprocess.run(["op", "read", uri], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
            if result.returncode == 0 and result.stdout.rstrip(b"\n"):
                return result.stdout.decode().removesuffix("\n")
        raise SystemExit(f"Missing {name}. Check vault access or set {name}_REF.")

    def settings(self, **defaults):
        return {k: os.getenv(k, v) if self.session else v for k, v in defaults.items()}


def shared_settings(source):
    shared = {}
    for name, item in (
        ("GITHUB_PERSONAL_ACCESS_TOKEN", "github-pat"), ("OPENROUTER_API_KEY", "openrouter-api-key"),
        ("FIREWORKS_API_KEY", "fireworks-api-token"), ("OLLAMA_CLOUD_API_KEY", "ollama-cloud-api-key"),
        ("MOONSHOT_API_KEY", "moonshot-api-token"), ("PIONEER_API_KEY", "pioneer-api-token"),
        ("ZAI_API_TOKEN", "glm-api-token"),
    ):
        shared[name] = source.secret(name, item, "password credential")
    # Its item sits in the work vault, so a session reads it only when its host names it.
    if not source.session or os.getenv("BLAZE_API_TOKEN") or os.getenv("BLAZE_API_TOKEN_REF"):
        shared["BLAZE_API_TOKEN"] = source.secret("BLAZE_API_TOKEN", "blaze-api-token", vault="E2E_WORK")
    shared["TYPESAFE_API_KEY"] = source.secret("TYPESAFE_API_KEY", "typesafe-api-token")
    for name, field in (
        ("GRAFANA_SERVER", "grafana-url"), ("GRAFANA_TOKEN", "grafana-sa-token"),
        ("GRAFANA_DEV_NAMESPACE", "grafana-namespace"),
        ("GRAFANA_DEV_PROMETHEUS_DATASOURCE_UID", "prometheus-datasource-uid"),
        ("GRAFANA_DEV_LOKI_DATASOURCE_UID", "loki-datasource-uid"),
    ):
        shared[name] = source.secret(name, "agentsfleet-fleets-investigation-service-token", field, dev)
    shared["GRAFANA_SERVER"] = shared["GRAFANA_SERVER"].rstrip("/")
    return shared


def ui_settings(source):
    ui = source.settings(NEXT_PUBLIC_API_URL="https://api-dev.agentsfleet.net", NEXT_PUBLIC_POSTHOG_ENABLED="false",
                  NEXT_PUBLIC_POSTHOG_HOST="https://us.i.posthog.com")
    for name, field in (("NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY", "publishable-key"),
                        ("CLERK_PUBLISHABLE_KEY", "publishable-key"), ("CLERK_SECRET_KEY", "secret-key"),
                        ("CLERK_WEBHOOK_SECRET", "webhook-secret")):
        ui[name] = source.secret(name, "clerk-dev", field, dev)
    # Browser tests send this to a protected app deployment. Its item sits in the
    # production vault, so a session reads it only when its host names it.
    if not source.session or os.getenv("VERCEL_BYPASS_SECRET") or os.getenv("VERCEL_BYPASS_SECRET_REF"):
        ui["VERCEL_BYPASS_SECRET"] = source.secret("VERCEL_BYPASS_SECRET", "vercel-bypass-app", vault=prod)
    return ui


def runner_settings(source):
    runner = source.settings(AGENTSFLEET_API_URL="http://agentsfleetd:3000", RUNNER_HOST_ID="local-dev-runner",
                      RUNNER_SANDBOX_TIER="dev_none", RUNNER_NETWORK_POLICY="deny_all")
    if not source.session or os.getenv("AGENTSFLEET_RUNNER_TOKEN") or os.getenv("AGENTSFLEET_RUNNER_TOKEN_REF"):
        runner["AGENTSFLEET_RUNNER_TOKEN"] = source.secret(
            "AGENTSFLEET_RUNNER_TOKEN", "agentsfleet-dev-runner-ant", "runner-token", vault=dev
        )
    return runner


def agentsfleet(source, root):
    shared = shared_settings(source)
    ui = ui_settings(source)
    runner = runner_settings(source)
    daemon = source.settings(OIDC_AUDIENCE="https://api-dev.agentsfleet.net", CLERK_API_BASE="https://api.clerk.com/v1")
    daemon["OIDC_ISSUER"] = source.secret("OIDC_ISSUER", "clerk-dev", "issuer", dev)
    daemon["CLERK_SECRET_KEY"] = ui["CLERK_SECRET_KEY"]
    pepper = source.secret("AUTH_SESSION_CODE_PEPPER", "auth-session-code-pepper", alias="AUTH_CODE_PEPPER")
    shared["AGENTSFLEET_API_KEY"] = source.secret("AGENTSFLEET_API_KEY", "agentsfleet-admin", "api-key", vault=dev)
    if source.session:
        for name, item, field in (
            ("ENCRYPTION_MASTER_KEY", "encryption-master-key", "credential"),
            ("ANTHROPIC_API_KEY", "agentsfleet-anthropic-api-token", "credential"),
        ):
            shared[name] = source.secret(name, item, field, vault=dev)
        if not re.fullmatch(r"[0-9a-fA-F]{64}", shared["ENCRYPTION_MASTER_KEY"]):
            raise SystemExit("ENCRYPTION_MASTER_KEY must contain 64 hexadecimal characters.")
        shared.update(AUTH_SESSION_CODE_PEPPER=pepper, AUTH_CODE_PEPPER=pepper)
        for name in ("CLERK_WEBHOOK_SECRET", "CLERK_PUBLISHABLE_KEY"):
            daemon[name] = ui[name]
    else:
        daemon.update(AUTH_SESSION_CODE_PEPPER=pepper, DATABASE_URL_MIGRATOR=
                      "postgresql://agentsfleet:agentsfleet@postgres:5432/agentsfleetdb?application_name=migrator&sslmode=disable")
        shared.update(OP_SERVICE_ACCOUNT_TOKEN=os.getenv("OP_SERVICE_ACCOUNT_TOKEN", ""),
                      CARGO_PROFILE_DEV_DEBUG="1", CARGO_PROFILE_TEST_DEBUG="1", CARGO_INCREMENTAL="0",
                      RUSTC_WRAPPER="sccache", SCCACHE_DIR=str(Path.home()/".cache/agentsfleet-sccache"), SCCACHE_CACHE_SIZE="10G")
    files = {}
    for label, filename, values in (("UI", "ui.env.local", ui), ("RUNNER", "runner.env.local", runner),
                                    ("RUSTD", "agentsfleetd.env.local", daemon)):
        files[root / filename] = values
        shared[f"AGENTSFLEET_{label}_ENV_FILE"] = str(root / filename)
    return shared, files


def e2e_values(source):
    def get(name, item, fields):
        return source.secret(name, item, fields, "E2E_WORK")
    values = {"GITLAB_PERSONAL_ACCESS_TOKEN": get("GITLAB_PERSONAL_ACCESS_TOKEN", "gitlab-pat", "password credential")}
    for registry in ("infra", "marketplace", "myaccount"):
        for label, field in (("USER", "username"), ("PASSWORD", "password")):
            name = f"DOCKER_{label}_{registry.upper()}"
            values[name] = get(name, f"docker-registry-{registry}", field)
    for label, field in (("URL", "hostname"), ("USER", "username"), ("TOKEN", "credential")):
        name = "GRAFANA_DEV_" + label
        values[name] = get(name, "grafana_dev", field)
    values["GRAFANA_DEV_URL"] = values["GRAFANA_DEV_URL"].rstrip("/")
    return values
