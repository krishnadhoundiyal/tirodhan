"""Constrain the signed APIM evidence-storage release."""

from __future__ import annotations

from copy import deepcopy
from typing import Any

from tirodhan.deployment.deployment_admission import AdmissionDenied

OPERATION = "evidence-storage"
STORAGE = "azurerm_storage_account.application"
CONTAINER = "azurerm_storage_container.apim_evidence[0]"
WRITER = "azurerm_role_assignment.apim_evidence_writer[0]"
RETENTION = "azurerm_storage_management_policy.lifecycle"
TARGETS = (CONTAINER, WRITER, RETENTION)
WRITER_ROLE = "Storage Blob Data Contributor"
WRITER_ROLE_ID = "ba92f5b4-2d11-453d-a403-e96b0029c9fe"


def expected_retention(before: dict[str, Any], days: int) -> dict[str, Any]:
    result = deepcopy(before)
    (logs,) = (rule for rule in result["rule"] if rule["name"] == "logs")
    (filters,) = logs["filters"]
    (actions,) = logs["actions"]
    (base_blob,) = actions["base_blob"]
    prefixes = set(filters["prefix_match"])
    if (
        prefixes not in ({"app-logs/"}, {"app-logs/", "apim-evidence/"})
        or logs["enabled"] is not True
        or base_blob["delete_after_days_since_modification_greater_than"] != days
    ):
        raise AdmissionDenied("APIM_EVIDENCE_RETENTION_BASELINE_CHANGED")
    if "apim-evidence/" not in prefixes:
        filters["prefix_match"] = sorted(prefixes | {"apim-evidence/"})
    return result


def validate(plan: dict[str, Any], resources: dict[str, str], principal: str, days: int) -> None:
    container_id = resources[STORAGE] + "/blobServices/default/containers/apim-evidence"
    expected_actions = {
        CONTAINER: ["no-op"] if CONTAINER in resources else ["create"],
        WRITER: ["no-op"] if WRITER in resources else ["create"],
    }
    by_address = {
        row["address"]: row["change"]
        for row in plan["resource_changes"]
        if row["mode"] == "managed"
    }
    if (
        any(
            change["actions"] != ["no-op"]
            for address, change in by_address.items()
            if address not in TARGETS
        )
        or any(change["actions"] != ["no-op"] for change in plan.get("output_changes", {}).values())
        or any(
            by_address[address]["actions"] != actions
            for address, actions in expected_actions.items()
        )
    ):
        raise AdmissionDenied("APIM_EVIDENCE_PLAN_SCOPE_MISMATCH")
    container = by_address[CONTAINER]["after"]
    writer = by_address[WRITER]["after"]
    if (
        container["name"] != "apim-evidence"
        or container["container_access_type"] != "private"
        or container["storage_account_id"].casefold() != resources[STORAGE].casefold()
        or writer["scope"].casefold() != container_id.casefold()
        or writer["principal_id"].casefold() != principal.casefold()
        or writer["principal_type"] != "ServicePrincipal"
        or writer["role_definition_name"] != WRITER_ROLE
    ):
        raise AdmissionDenied("APIM_EVIDENCE_PLAN_IDENTITY_MISMATCH")
    retention = by_address[RETENTION]
    expected = expected_retention(retention["before"], days)
    retention_actions = ["update"] if expected != retention["before"] else ["no-op"]
    after = deepcopy(retention["after"])
    # AzureRM models policy rules and their prefixes as sets.
    for value in (expected, after):
        value["rule"].sort(key=lambda item: item["name"])
        for rule in value["rule"]:
            for filters in rule["filters"]:
                filters["prefix_match"].sort()
    if retention["actions"] != retention_actions or after != expected:
        raise AdmissionDenied("APIM_EVIDENCE_PLAN_RETENTION_MISMATCH")
