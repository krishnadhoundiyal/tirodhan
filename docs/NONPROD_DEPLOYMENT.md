# Azure NONPROD deployment substrate

The owner authorized lifting the NONPROD release hold on 5 November 2026 for the
infrastructure-provisioning cycle. The committed policy enables individually signed
operations using the enrolled public keys. Bootstrap and planning precede review of
the exact saved plan; Terraform apply still requires the owner's separate plan approval,
plan/state-bound signed authority and the existing manual environment gate. Application
activation is outside this authorization. See [the current execution scope](NONPROD_FOUNDATION_RELEASE.md).
Before provisioning, use the [release contract and identity-specific prerequisites](NONPROD_LIFECYCLE_INTEGRATION.md).
The vault is bootstrap-owned rather than created/destroyed by the application stack.
No integration merge authorizes Azure provisioning, recovery, RBAC or state mutation.

### APIM evidence storage

For the existing stage-four browser gateway, set `apim_evidence_storage_enabled` to
`true` in the reviewed NONPROD inputs and select `evidence-storage` in the
`nonprod-apim.yml` dispatch. Use the existing signed APIM plan and apply sequence.
The storage release creates the private `apim-evidence` container, grants the
gateway's system-assigned identity Storage Blob Data Contributor at that container,
and adds its prefix to the existing logs retention rule. The plan preserves the
current retention windows and rejects changes outside those three resources.
The apply reads back the container, gateway grant and retention rule from Azure.
An IAM administrator can add Storage Blob Data Reader for the investigation login
once the container exists. Deploy the APIM writer separately after those checks.


NONPROD destroy now completes and verifies the exact approved ACA environment DELETE through
an independent ARM recovery client before terminal Terraform reconciliation. A polling exception
or empty resource-group listing alone is not successful deletion. See
[scope, state machine, retry limits and acceptance](NONPROD_DESTROY_RECOVERY.md).

This stack implements the accepted NONPROD deployment brief on top of main
`1d8560dcd580e5ba06fb9a0b7820045f82b15953`. It does not create PROD infrastructure,
alter business lifecycles, or add production pricing. `UnconfiguredPricingPort`
still prevents a fully fresh booking flow until pricing is supplied separately.

## Pre-deployment GitHub protection prerequisite

Do not treat Azure OIDC federation/deployment as ready until a repository
administrator has verified:

- `main` is protected by a GitHub branch protection rule or ruleset;
- repository checks are required for merge;
- `nonprod` is a protected GitHub Environment with the intended approval policy;
- both `nonprod-plan` and `nonprod` are restricted to trusted `main`.

This is repository-admin configuration, not Azure Terraform work.


## NONPROD API Management

CodeRabbit reviews and GitHub CI results are advisory for the dedicated signed
APIM plan and apply. Release capture requires the current merged source tree and
resolved review threads. Apply requires the owner's separate signature for the
exact saved plan and approval of the protected `nonprod` job.

The stage-4 runtime plan can add the Terraform-managed Consumption gateway in the
existing application resource group. For an already deployed stage-4 stack, the
manually dispatched NONPROD API Management workflow can add just the gateway.
Set the approved publisher contact as
`apim_publisher_email` in the signed `NONPROD_TFVARS_JSON` input and keep it set
while the gateway is managed. The publisher contact is a nonsecret input and may be
visible in protected plan artifacts and Azure configuration.

Use signed bootstrap to register Microsoft.ApiManagement and update the existing
deployment and discovery roles. The discovery role can read deleted-instance and
operation status metadata. The deployment role can manage the gateway resource
and remove the sample APIs and products created by Azure. Keep the existing state
scope, Terraform plan approval and protected apply gates.

For the gateway-only workflow, capture `apim-release` planning authority with the
standard reviewed-main signing utility. The workflow uses the existing backend
and deployment identity, reads workload inputs from the established state, and
blocks on any change other than creation of the exact Consumption gateway and its
output. Use `--apply-operation apim-apply` to capture the exact saved
`apim-plan` artifact for owner review and signing. Protected apply checks the
plan and its live state binding again, then verifies the Azure service and
preservation of existing resource IDs and Terraform outputs. The APIM-only apply
process allows 190 minutes for Terraform, including the AzureRM provider's
three-hour create timeout and time to persist state and release the lease.
The GitHub apply job allows 240 minutes, including setup and verification.

If Azure reports the original Consumption gateway as `Stopped`, the existing
APIM workflow also supports an explicitly signed `apim_pilot_enabled=true` input.
It creates only `<resource-group>-apim-pilot` and its separate
`apim_pilot_gateway_url` output. Admission verifies the original is still tracked
and stopped and the pilot is absent. Planning uses the locked state without
refreshing application workloads. The plan and apply gates require a single
pilot create and preserve the existing resource IDs and outputs. Keep the input
enabled while the pilot is managed. Verify the default hostname resolves and
responds over HTTPS before using it for policy setup.

The `apim_gateway_url` output identifies the gateway provisioned without
application routes. Review the runtime plan against the existing resources and
stop if changes extend beyond the approved release.

For the initial web-session configuration of the existing gateway, retain the
same manual **NONPROD API Management** workflow and choose `configure`. Use the
usual `apim-release` signing flow with `apim_pilot_enabled=false` and the reviewed
`apim_web_session` object in the signed NONPROD inputs. Keep the object in the
authoritative inputs for subsequent releases. The planning job uploads the same
`apim-plan` artifact. Apply still requires the separate `apim-apply` signature over
that saved artifact and approval of the protected `nonprod` job.

Before dispatch, verify the exact Key Vault secret and reviewed frontend policy,
and enroll the API, operation, policy, and named-value write permissions on the
original APIM. The release identity also needs permission to grant Key Vault
Secrets User at the selected secret scope. Teardown needs the corresponding
delete permissions.

After an interrupted configuration apply with the system-assigned identity
already recorded in Terraform state, retain the original reviewed session inputs,
set `apim_session_reconcile=true`, and sign a new release session. Choose
`reconcile` and obtain a new saved-plan signature and protected approval. The
workflow compares the tracked identity and child IDs with Azure and permits only
creation of the missing approved children. Its live check blocks if Azure has a
resource whose write was never recorded in Terraform state or if a tracked
resource is missing. Inspect and reconcile that discrepancy before retrying.
Clear the reconciliation input after completion and retain the session inputs.

Protected teardown verifies the exact active gateway is absent and reports any
soft-deleted name reservation. Azure retains a soft-deleted gateway for up to 48
hours. The preflight blocks a redeploy while the name is reserved. Immediate name
reuse requires a separately authorized purge of the exact APIM tombstone. The
provider is configured to avoid automatic recovery or purge and to preserve Key
Vault soft-delete protection.

### Recover an interrupted gateway apply

Keep the existing application stack online. Use the failed run, its approved
plan and the pre-apply state binding to identify the exact Azure APIM service ID
and Terraform address `azurerm_api_management.nonprod[0]`. Inspect the backend
through the existing Entra account-scoped read and inspect Azure Resource Manager
and the Activity Log for that exact service. Match the Azure write to the approved
attempt's principal and timing. Record the error, available correlation ID, live
provisioning state, and state lineage and serial. Continue only when Azure's
outcome and ownership are known. An in-progress write requires observation until
it settles. An unreadable resource or a lost response is insufficient evidence
to retry creation.

| Verified outcome | Next action |
| --- | --- |
| The gateway is absent in Azure and state, the original Azure operation is terminal, and the name is not soft-deleted | Generate a fresh gateway-only plan from current state and obtain exact-plan approval again. |
| The exact gateway succeeded and is already managed at the correct address | Verify the Consumption SKU, live gateway URL, Terraform output and preservation of the existing resource IDs and outputs against the approved baseline. Record postcondition evidence separately from the original run result. |
| The exact gateway succeeded in Azure but is absent from state | Prepare a separately reviewed configuration-driven Terraform import using the verified Azure resource ID and the existing APIM address. Review the full saved plan against current state. Require exactly one import and the expected gateway URL output, with zero Azure resource creates, updates or deletes. |
| The gateway failed, has conflicting ownership, or is missing from Azure while state still owns it | Stop and prepare a separately approved, gateway-only reconciliation for the verified condition. If removal is needed, obtain exact-resource approval and verify the resulting soft-delete reservation before planning a recreate. |

The normal APIM workflow accepts only a create plan. If import is needed,
submit a reviewed change for that one gateway and give the import its own signed
plan and apply authorization, exact saved-plan hash, live backend binding and
protected `nonprod` approval. Use the normal backend lock and verify the resulting
Terraform binding, original resource IDs and outputs, live gateway ID and URL,
and sample API/product inventory before routing traffic. Any cleanup of Azure
sample resources left by an interrupted create needs its own reviewed change.
Direct state editing and full-stack teardown are outside this recovery procedure.

## Inputs and one-time bootstrap

Use Terraform **1.13.5**, AzureRM **5.8.0** and the committed provider lockfile.
The latter supports identity-based Azure Container Apps Service Bus scale rules;
4.66.0 did not support that schema. Do not change providers without revalidation.

An authorized operator runs `deploy/bootstrap/bootstrap.sh` from the repository
root using Bash, Python 3, Azure CLI and jq after `az login`. Required environment inputs:

- `AZURE_SUBSCRIPTION_ID`, `AZURE_TENANT_ID`, `AZURE_LOCATION`, `NONPROD_SUFFIX`;
- `DEPLOYMENT_OBJECT_ID` (federated service principal object ID),
  `FEDERATED_APP_OBJECT_ID` (application object ID), `OPERATOR_OBJECT_ID` (user);
- `GITHUB_REPOSITORY=krishnadhoundiyal/tirodhan`.

The operator needs provider-registration, resource creation, custom-role/RBAC and
application-federation authority. The script registers providers, creates the
NONPROD and separate state resource groups, an Entra-only state account and
private `tfstate` container, restricted deployment permissions, and federated
credentials for GitHub environments `nonprod-plan` and `nonprod`. It is rerunnable.
The operator is not the restricted Terraform identity. Never grant the deployment
identity Owner, Contributor, Storage Account Contributor, or other inherited
permissions that include `Microsoft.Storage/storageAccounts/listKeys/action`.

The custom control-plane role is scoped to the application resource group.
Data-plane roles supply state/application Blob access, delegation-key generation
and controlled secret seeding. Conditional RBAC Administrator delegation permits
only the five runtime data-role definitions, not escalation to Owner/Contributor.
One UAMI serves all workloads initially: queue-scoped Sender/Receiver (not Owner),
media-container Blob Data Contributor, account Blob Delegator and vault Secrets
User. Never grant the runtime UAMI PostgreSQL administrator/superuser privileges.

Before any cloud Terraform refresh/plan/apply, authenticate **as the restricted
deployment identity**, set `DEPLOYMENT_SCOPE` to the application resource-group
resource ID and run:

```bash
python -m tirodhan.deployment.azure_controls
cd infra/terraform/nonprod
terraform init -input=false -lockfile=readonly \
  -backend-config="storage_account_name=<separate-state-account>" \
  -backend-config="container_name=tfstate" \
  -backend-config="resource_group_name=<state-resource-group>"
```

Local backend authentication uses Azure CLI/Entra; CI uses OIDC with
`ARM_USE_OIDC=true` and `ARM_USE_AZUREAD=true`. State key is
`tirodhan/nonprod.tfstate`. No backend SAS, storage key or Azure client secret.
Verify effective permissions at both application and state storage-account scopes
once resources exist; inherited grants are additive, `NotActions` is not a deny.

Copy `nonprod.tfvars.example` into an ignored local `.tfvars` file. Supply actual
subscription/tenant/region, stable suffix/resource-group name, Entra PG admin
object/name/type, GHCR username and approved lifecycle/recovery thresholds. Null
retention examples are deliberate: they are required business inputs, not defaults.
`runtime_env` permits only the nonsecret names in `deploy/runtime-env.names`.
Workload stages require the values for their enabled features and selected provider. Lists are
JSON-encoded strings. Choose pool/duration/policy values explicitly; do not copy
synthetic test values into deployment. Images must be full commit-SHA GHCR tags.
No secrets belong in `.tfvars`, GitHub variables or Terraform resources/data sources.

The selected NONPROD OTP provider is `TIRODHAN_OTP_PROVIDER=2FACTOR`. Supply
`TIRODHAN_TWOFACTOR_HTTP_TIMEOUT_SECONDS` and the Key Vault secret
`twofactor-api-key`; `TIRODHAN_TWOFACTOR_TEMPLATE_NAME` is optional and must name
an account-approved template when used. Kaleyra credentials/settings are not
required for this selection. There is no inferred provider or automatic fallback.
The existing secret seeder accepts a complete 2Factor batch (the legacy batch
with `twofactor-api-key` replacing `kaleyra-api-key`), combined customer batches,
or a separate `twofactor-api-key` batch for an existing vault. All seeding still
requires release authorization and its mandatory prerequisites.

For an existing vault with migration credentials already enrolled, the exact 12-name
`TWOFACTOR_RUNTIME_SECRET_NAMES` batch enrolls the 12 core application credentials without
re-seeding `ghcr-pull-pat` or the separately enrolled rider FCM certificate. It contains
the 2Factor, Google and Razorpay credentials, application RSA pair, phone/address/customer
protection keys and customer cursor key. Missing mandatory names or extra names are rejected;
existing complete legacy/provider/customer batches remain supported. Migration still requires
its own GHCR/log-SAS credentials, and enabled feature gates are unchanged. This batch does not
authorize a write: `seed-secrets` remains subject to signed DEPLOYMENT authority, the release
hold and all operation prerequisites. No actual enrollment is established by source changes.

The default rider-notification worker separately requires `fcm-credentials-json` and
`TIRODHAN_FCM_PROJECT_ID`, even while customer FCM remains disabled. Runtime admission checks
the actual service-account certificate and matching project locally; no notification is sent.
The FCM certificate has its own exact single-secret seed batch; it never requires replacing
the existing GHCR PAT or other application credentials. Secret enrollment retains signed
admission, complete prerequisites and the deployment hold.

For the first browser-session release, use the manual **Seed NONPROD Key Vault
credential** workflow with `secret_name=gateway-secret`. Capture `seed-workflow`
authorization with `--secret-name gateway-secret` on reviewed main, sign the
request locally, and approve the protected `nonprod` job. The workflow identity
generates the value in memory, writes it after vault metadata confirms the name
is absent, and verifies enabled metadata after creation. An existing
usable secret is preserved on replay. A disabled or expired secret requires
operator review. Serialize operator writes with the protected `nonprod-release`
workflow and inspect metadata before retrying an uncertain outcome.

The default pooled API/workers and planning/outbox jobs also require their explicit startup
pool, batch, timeout, renewal and planning settings. Missing values block runtime admission;
no synthetic runtime defaults are supplied. The core secret batch is not proof of full
workload readiness.

Default financial workloads also require the stable Razorpay account ID, provider Key ID,
provider HTTP timeout and bounded webhook-send timeout. Metadata checks reject disabled,
expired, not-yet-active or malformed secret attributes and recheck attributes on the
actual latest-version value read. Local checks establish configuration/cryptographic
consistency, not provider acceptance or end-to-end delivery.

Checkout configuration uses the existing nonsecret `runtime_env` map with
`TIRODHAN_RAZORPAY_MERCHANT_DISPLAY_NAME` and
`TIRODHAN_PAYMENT_CHECKOUT_READINESS_SECONDS` (application bound 1..60 seconds).
The existing optional Terraform `financial_inventory_schedule` input is accepted unchanged;
null keeps its job absent. Non-null requires the worker's complete inventory/reconciliation
policy and any enabled settlement date/timezone policy in deployment input and live admission;
the worker shares that same side-effect-free validator. Enabling it still requires its approved configuration and normal
signed plan/apply authority. Images, deployment stage and operation keys remain release-owned.
Protected main recovery/destroy may materialize inputs without this optional-workload policy;
their independent mandatory admission remains enforced, and plan/apply still validates it live.

Google Geocoding remains required by the serviceability worker. Its Key Vault
secret is `google-maps-api-key`, with explicit
`TIRODHAN_GOOGLE_MAPS_HTTP_TIMEOUT_SECONDS`. Free allowance is conditional on the
billing account's pricing eligibility and aggregate usage, not guaranteed by an
API key. Before enabling usage, verify billing, key restrictions, current usage
and provider quota controls against the approved no-cost constraint. Do not
remove the prerequisite while the worker consumes it. See
[Google pricing](https://developers.google.com/maps/billing-and-pricing/pricing)
and [Geocoding billing and quotas](https://developers.google.com/maps/documentation/geocoding/usage-and-billing).

## Staged first deployment

1. Apply a reviewed foundation plan at `deployment_stage=0`. This creates the
   database, extension allowlist, firewall, queues, storage, UAMI, RBAC and
   Consumption-only ACA environment, **no live workloads**.
2. As the configured Entra PostgreSQL administrator, bootstrap PostGIS and the
   UAMI-backed SQL principal. Set `POSTGRES_HOST`, `POSTGRES_ADMIN_NAME`,
   `RUNTIME_DATABASE_ROLE`, `RUNTIME_PRINCIPAL_ID` from Terraform outputs, then
   run `python -m tirodhan.deployment.bootstrap_database` from the repository root.
   If connecting outside Azure, use `postgres_bootstrap_ipv4` for the operator's single
   egress IPv4 in an approved stage-zero foundation plan. After SQL bootstrap and verifier
   enrollment, clear the input and approve a new stage-zero plan whose sole resource change
   deletes `temporary-bootstrap`. Apply verifies the deletion in Terraform state and Azure
   and confirms Azure still lists `nonprod-azure-origin`. Re-running SQL bootstrap checks the
   principal's OID.
   Grants are database CONNECT, public schema USAGE/CREATE and spatial-reference
   SELECT; the UAMI owns its migration-created tables. Admin pre-creates PostGIS.
   TLS certificates are verified, Entra tokens are obtained per connection, and
   Alembic retains its existing NullPool behavior. Password auth is disabled.
3. Authenticate **as the restricted deployment identity** before initial
   application secret seeding and initial Fluent Bit user-delegation SAS creation,
   not as the one-time bootstrap operator or the PostgreSQL administrator from
   step 2. These commands use the restricted service principal's Azure CLI/Entra
   authentication and its granted Key Vault secret-management and application
   storage delegation/data permissions. Allow RBAC propagation.
   Seed enabled Key Vault versions with the approved
   provider credentials, RSA key pair, encryption/HMAC material and read-only
   GHCR PAT. Set `KEY_VAULT_URL`, run
   `python -m tirodhan.deployment.seed_secrets deploy/operator-inputs/secrets.json`.
   The private JSON must contain exactly the names declared in that module;
   crypto key maps are JSON **strings**, PEM values retain their newlines.
   Do not commit this file or log values. Then set `LOG_ACCOUNT_NAME` and run
   `python -m tirodhan.deployment.rotate_log_sas` for the initial log SAS version.
4. Configure GitHub variables and protected environments below. Publish private
   GHCR images from reviewed main to `krishnadhoundiyal/tirodhan-nonprod` and
   `krishnadhoundiyal/tirodhan-nonprod-log-sidecar`. The build rejects anonymous
   package access before publishing. Release admission requires anonymous access
   denial and authenticated inspection of both exact commit-tagged manifests.
   For first publication, GitHub creates personal GHCR packages private by default.
   Verify both package visibility settings and repository package-access permission
   after publication. The legacy public packages are outside this release path.
5. The workflow plans/applies migration stage 1 and starts the manual Alembic Job.
   Its successful execution (including sidecar termination) gates runtime planning.
   Existing stages/images are preserved during migrations on subsequent releases.
6. Approve the runtime plan. Terraform dependencies deploy API (stage 2), workers
   (stage 3), then scheduled Jobs (stage 4). Verify acceptance below.

Azure-origin PostgreSQL firewall `0.0.0.0–0.0.0.0` is an explicitly accepted broad
**NONPROD-only** network exception. It is **not** a PROD recommendation. Public
TLS/Entra endpoints, no customer VNET/private endpoints, B1ms/32 GiB/no HA/no geo
backup/7-day backup, one UAMI and all other cost choices must not silently become
PROD defaults. Restore/PITR drills remain required operational work.

## GitHub delivery and rollback

Create `nonprod-plan` and `nonprod` environments restricted to **main**. Under the
owner-approved single-owner model (5 November 2026), `nonprod` requires only
`krishnadhoundiyal` (immutable GitHub user ID `46423210`). Set
`prevent_self_review=false` and `can_admins_bypass=false`. The owner must manually
approve through **Review deployments**, including runs they initiated; allowing
self-review does not automatically approve a job. Do not add another reviewer.
Admission verifies this exact policy and the main execution context. Without repository
environment protection, YAML alone cannot enforce human approval. Both migration
and runtime applies use that environment. Automatic rotation uses main-restricted
`nonprod-plan` so recurring refresh does not wait for deployment approval.

Repository variables: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
`AZURE_NONPROD_RECOVERY_CLIENT_ID`, `AZURE_NONPROD_RECOVERY_PRINCIPAL_ID`,
`AZURE_SUBSCRIPTION_ID`, `NONPROD_RESOURCE_GROUP`, `NONPROD_STATE_ACCOUNT`,
`NONPROD_STATE_RESOURCE_GROUP`, `NONPROD_LOG_ACCOUNT_NAME`,
`NONPROD_KEY_VAULT_URL`, and `NONPROD_TFVARS_JSON` (nonsecret Terraform input object,
excluding stage/images). Federation must match the application/service principal.
Package pushing uses the job's ephemeral `GITHUB_TOKEN`; runtime pulling uses
Key Vault `ghcr-pull-pat`, scoped to `read:packages`. No Azure client password.
The recovery principal variable is the **service-principal object ID**, enrolled
only after an authorized tenant/client/object-ID readback. Offline issuance pins the
captured R identity to that authoritative configuration, following the existing V
principal-pinning model. Every signed workflow carries the same nonsecret variable;
missing or mismatched pins block the applicable deployment operation. This does not
grant R any permission or change its existing federation.

PR CI runs the full PostGIS suite, Ruff, mypy, Terraform fmt/init/validate without
Azure privileges. Cloud plans run only from protected main with environment-bound
OIDC, never `pull_request_target` or untrusted PR code. Saved plans have one-day
artifact retention; review them before approval. Serialized release execution
plus Terraform state locking prevent overlapping deployment pipelines. Terraform
owns images/configuration; there are no unmanaged `az containerapp update` calls.

For rollback, select a previously published immutable SHA through a reviewed
Terraform plan; retain the current stage. Do not automatically downgrade schema.
Check backward compatibility first, then apply/redeploy through approval. A failed
migration blocks rollout; retain its failed execution/Blob logs and fix forward.
Re-running the same workflow is safe; existing DB/domain idempotency stays intact.

## Logging, Jobs and rotation

All replicas include a budgeted Fluent Bit sidecar and shared writable EmptyDir.
The application entrypoint initializes ownership then drops root privileges before
executing the existing command. Hosted JSON uses `TIRODHAN_LOG_FILE_PATH`.
The image sets the application's actual home to `/app`, avoiding root-owned
credential-discovery paths after privilege drop.
No access logging/secret diagnostics, Azure Files, Log Analytics or App Insights.
The pinned Fluent Bit **4.0.11-debug** digest supplies Python for the bounded
supervisor. Its Azure Blob output uses SAS/TLS with certificate/hostname checks,
`auto_create_container off`, compressed block blobs, one-second flush, 1 MiB
buffer threshold, one-minute upload age and five-second HTTP timeout. Plugin exit
flushes remaining buffers; the supervisor allows 15 seconds then kills, so abrupt
termination/network failure can lose a small tail. Suppressed Fluent Bit console
diagnostics prevent accidental SAS-bearing URLs from reaching platform logs.

Finite commands run through `tirodhan.deployment.job`: immediate/periodic
heartbeat, protected stdout/stderr JSON records, exact exit code, done marker.
Arbitrary console content is intentionally redacted, including Alembic/provider
tracebacks; application-controlled JSON still flows directly to the file. Sidecar
exits on done, stale heartbeat (30 s), missing startup heartbeat, or SIGTERM
after bounded final flush. ACA Job sidecars explicitly set `JOB_STARTUP_SECONDS`
to 300 s for migration and 120 s for scheduled Jobs, allowing delayed application
startup without changing normal stale-heartbeat detection. All five Jobs use this
contract; business code unchanged.

Schedules are UTC: outbox/planning/fleet each minute, payment expiry every five
minutes. Parallelism 1 applies to **one execution**, not a no-overlap guarantee.
DB idempotency and planning `session_id=cell_id` remain authoritative. Planning
alone enables queue sessions; all consumers retain PeekLock. Worker apps have no
ingress, min 0, MI-authenticated Azure Container Apps Service Bus scale rules.

The OIDC rotation workflow is scheduled every third day (month boundaries may shorten the
gap), subject to an explicitly signed recurring rotation session. Configure the separate
`NONPROD_LOG_SAS_AUTHORIZATION` and session ID described in the lifecycle contract; renew
on every main commit and before authorization expiry. A missing/expired authorization is
a failed workflow, not a successful rotation. Check workflow failures and the current
`fluent-bit-sas` secret's expiry metadata at least daily while NONPROD is active, and
use an explicitly authorized manual dispatch before expiry if recurrence is blocked.
Each successful run creates a new HTTPS-only **user-delegation**, container-scoped
`app-logs` SAS with write permission only, six-day expiry and five-minute clock
skew allowance (<7 days). Old versions remain usable during overlap. The pinned
plugin skips container checks/creation with auto-create disabled, so no read/list
permission is needed. `media` retains MI and user-delegation upload authorization.

ACA references **versionless** Key Vault URIs. Apps automatically retrieve newer
versions and restart active env-var consumers within about 30 minutes. **Do not
assume Jobs share this lifecycle**: validate a new Job execution independently
after rotation; existing executions may retain their initial secret. No SAS value
is read into Terraform. Rotation failure is actionable before expiry, not a reason
to introduce a hosted rotator or account-key fallback.

## Acceptance / safe verification

Local validation is not Azure acceptance. After an authorized apply:

- Verify `/health` and `/ready` over HTTPS; API can cold-start from min 0.
- Verify PostgreSQL verified TLS/Entra connectivity, PostGIS and Alembic head;
  confirm password auth remains off and remove temporary operator firewall rule.
- Send approved identifier-only test messages through existing workflows. Check
  each worker scales from 0, renews PeekLock and settles correctly; planning uses
  per-cell sessions. Confirm bounded replica counts and no worker ingress.
- Verify GHCR private pulls, UAMI-only Azure access and Key Vault secret references
  without printing secrets. Validate current media registration/upload/finalization
  using an authorized synthetic NONPROD user; do not invent pricing or a download
  API. A storage-level user-delegation read SAS can be tested independently.
- Check API and worker JSON objects reach private `app-logs`. After SAS rotation,
  wait for App secret refresh, exercise/wake apps and confirm **new Blob writes**.
  Separately start the manual migration Job, confirm it ends Succeeded, and confirm
  its `job_completed` records reach Blob using the newly rotated secret. Record
  both outcomes and secret-version times (not values). Do not consider rotation
  accepted until **both** App and new-Job paths work. If Jobs retain a cached
  version, use an approved Terraform-controlled redeployment; do not assume or
  conceal a refresh guarantee the platform has not demonstrated.
- Exercise success, failure and killed/stale Job cases; verify no endless sidecar.
- As the restricted identity, verify listKeys is unavailable at application/state
  account scopes. After every plan/apply, safely inspect state:

```bash
terraform show -json | python -m tirodhan.deployment.check_state
```

The checker reports attribute paths only, never values; Terraform sensitivity and
unknown annotations are excluded. Do not print raw `terraform state pull`, enable
SDK wire logging, use `TF_LOG`, or run `az storage account keys list` for debugging.
Confirm both accounts have Shared Key off and both containers are private.

Track real NONPROD cost from execution duration, cold starts, aggregate resource
usage and Blob operations, **not invocation count alone**. API/planning total
0.75 vCPU/1.5 GiB; other workers and each finite Job 0.5/1 GiB (including sidecar),
valid Consumption allocation ratios. Scheduled invocations are accepted; do not
replace finite Jobs for convenience. PostgreSQL and Service Bus have baseline
charges even when apps scale to zero. Retention/cool-tier inputs require approval.

Reference details: [Fluent Bit Azure Blob](https://docs.fluentbit.io/manual/4.0/data-pipeline/outputs/azure_blob),
[pinned plugin final flush](https://github.com/fluent/fluent-bit/blob/v4.0.11/plugins/out_azure_blob/azure_blob.c),
[ACA Key Vault secret refresh](https://learn.microsoft.com/en-us/azure/container-apps/manage-secrets),
[PostgreSQL Entra principal functions](https://learn.microsoft.com/en-us/azure/postgresql/security/security-manage-entra-users).


## BDEP-01 optional finite-work integration (not activated)

The stage-4 workload map supports opt-in `customer_notifications` and
`routing_availability` ACA Jobs. The schedules default to null, so neither
Job is created during stage 4 without separately approved cron values.
Use `customer_notifications_schedule` and `routing_availability_schedule`
only after documenting expected cadence, cost and operational acceptance.
The former reads durable PostgreSQL pending membership; do not invent a
Service Bus queue. The latter requires an explicit enabled
`TIRODHAN_ROUTING_ORCHESTRATION_ENABLED` setting.

New Key Vault names are `customer-cursor-signing-key`,
`customer-data-encryption-keys`, `customer-data-hmac-key` and
`customer-vapid-private-key-pem`. The existing seeder accepts complete
legacy/customer-data/VAPID batches and approved combinations, never partial
customer-data batches. These names are optional references via the existing
versionless Key Vault scheme. Protected customer data requires matching
`TIRODHAN_CUSTOMER_DATA_ACTIVE_KEY_ID` and explicitly supplied keys.
Enabled secrets are not permission to activate push providers: FCM/Web Push
remain off until platform acceptance and required retention policies are approved.

The 300-second scheduled-Job timeout must be reconciled with enabled Web Push
attempts (up to 22 seconds each) before adopting a schedule/batch size.
The current native routing workers requiring OSRM and solver artifact packaging
must not be auto-scheduled. Consult `docs/NONPROD_RUNTIME_INTEGRATION.md`.
