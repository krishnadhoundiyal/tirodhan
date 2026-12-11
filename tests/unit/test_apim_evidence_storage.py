from copy import deepcopy

import pytest

from tirodhan.deployment import apim_evidence_storage as storage
from tirodhan.deployment.deployment_admission import AdmissionDenied

ACCOUNT = (
    "/subscriptions/example/resourceGroups/tirodhan-np-tdnp01"
    "/providers/Microsoft.Storage/storageAccounts/tirodhannptdnp01"
)
CONTAINER_ID = ACCOUNT + "/blobServices/default/containers/apim-evidence"
PRINCIPAL = "15486230-092b-4d9f-a01d-fedbcb055aec"


def storage_plan():
    before = {
        "storage_account_id": ACCOUNT,
        "rule": [
            {"name": "media", "filters": [{"prefix_match": ["media/"]}]},
            {
                "name": "logs",
                "enabled": True,
                "filters": [{"prefix_match": ["app-logs/"]}],
                "actions": [
                    {"base_blob": [{"delete_after_days_since_modification_greater_than": 30}]}
                ],
            },
        ],
    }
    after = deepcopy(before)
    after["rule"][1]["filters"][0]["prefix_match"].append("apim-evidence/")
    changes = (
        (
            storage.CONTAINER,
            ["create"],
            None,
            {
                "name": "apim-evidence",
                "storage_account_id": ACCOUNT,
                "container_access_type": "private",
            },
        ),
        (
            storage.WRITER,
            ["create"],
            None,
            {
                "scope": CONTAINER_ID,
                "principal_id": PRINCIPAL,
                "principal_type": "ServicePrincipal",
                "role_definition_name": storage.WRITER_ROLE,
            },
        ),
        (storage.RETENTION, ["update"], before, after),
    )
    return {
        "resource_changes": [
            {
                "address": address,
                "mode": "managed",
                "change": {"actions": actions, "before": prior, "after": current},
            }
            for address, actions, prior, current in changes
        ]
    }


def test_accepts_scoped_create_and_resumes_after_container_creation():
    plan = storage_plan()
    storage.validate(plan, {storage.STORAGE: ACCOUNT}, PRINCIPAL, 30)
    plan["resource_changes"][0]["change"]["actions"] = ["no-op"]
    storage.validate(
        plan, {storage.STORAGE: ACCOUNT, storage.CONTAINER: CONTAINER_ID}, PRINCIPAL, 30
    )


@pytest.mark.parametrize(
    "mutation", ["public", "wrong_identity", "account_scope", "retention", "gateway"]
)
def test_rejects_changes_outside_the_authorized_storage_delta(mutation):
    plan = storage_plan()
    changes = plan["resource_changes"]
    if mutation == "public":
        changes[0]["change"]["after"]["container_access_type"] = "blob"
    elif mutation == "wrong_identity":
        changes[1]["change"]["after"]["principal_id"] = "other"
    elif mutation == "account_scope":
        changes[1]["change"]["after"]["scope"] = ACCOUNT
    elif mutation == "retention":
        changes[2]["change"]["after"]["rule"][0]["filters"][0]["prefix_match"] = ["other/"]
    else:
        changes.append(
            {
                "address": "azurerm_api_management_api_policy.web",
                "mode": "managed",
                "change": {"actions": ["update"]},
            }
        )
    with pytest.raises(AdmissionDenied, match="APIM_EVIDENCE_PLAN"):
        storage.validate(plan, {storage.STORAGE: ACCOUNT}, PRINCIPAL, 30)
