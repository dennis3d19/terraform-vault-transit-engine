"""
Tests for the terraform-vault-transit-engine module.

These tests validate Terraform HCL structure and configuration logic
without requiring a live Vault instance.

Approach:
- Parse HCL files using python-hcl2
- Validate variable definitions, output definitions, and resource structure
- Validate example configurations
- Validate policy logic
"""

import os
from pathlib import Path

import hcl2
import pytest

ROOT = Path(__file__).parent.parent
EXAMPLES = ROOT / "examples"


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------


def _strip_quotes(key: str) -> str:
    """python-hcl2 wraps block labels in double-quotes; strip them."""
    return key.strip('"')


def load_hcl(path: Path) -> dict:
    """Load and parse an HCL file."""
    with open(path) as f:
        return hcl2.load(f)


def load_all_tf_in(directory: Path) -> dict:
    """Merge all .tf files in a directory into a single dict."""
    merged: dict = {}
    for tf_file in sorted(directory.glob("*.tf")):
        data = load_hcl(tf_file)
        for key, value in data.items():
            if key in merged:
                if isinstance(merged[key], list) and isinstance(value, list):
                    merged[key].extend(value)
                elif isinstance(merged[key], dict) and isinstance(value, dict):
                    merged[key].update(value)
            else:
                merged[key] = value
    return merged


def extract_variables(data: dict) -> dict:
    """Extract a {name: attrs} dict from parsed HCL variable blocks."""
    return {
        _strip_quotes(list(v.keys())[0]): list(v.values())[0]
        for v in data.get("variable", [])
    }


def extract_outputs(data: dict) -> dict:
    """Extract a {name: attrs} dict from parsed HCL output blocks."""
    return {
        _strip_quotes(list(o.keys())[0]): list(o.values())[0]
        for o in data.get("output", [])
    }


def extract_modules(data: dict) -> dict:
    """Extract module blocks; handle both list-of-dicts and flat-dict forms."""
    raw = data.get("module", [])
    if isinstance(raw, dict):
        return {_strip_quotes(k): v for k, v in raw.items()}
    # list of single-key dicts
    result = {}
    for item in raw:
        for k, v in item.items():
            result[_strip_quotes(k)] = v
    return result


def extract_resources(data: dict) -> list:
    """Return a list of resource type strings (unquoted)."""
    return [_strip_quotes(list(r.keys())[0]) for r in data.get("resource", [])]


# ---------------------------------------------------------------------------
# Module root — variables.tf
# ---------------------------------------------------------------------------


class TestVariables:
    """Validate variables.tf contents."""

    def setup_method(self):
        self.data = load_hcl(ROOT / "variables.tf")
        self.variables = extract_variables(self.data)

    def test_engine_path_variable_exists(self):
        assert "engine_path" in self.variables

    def test_engine_path_has_default(self):
        default = self.variables["engine_path"].get("default")
        # python-hcl2 may return the string with or without extra quotes
        assert default in ("transit", '"transit"')

    def test_engine_path_has_description(self):
        assert self.variables["engine_path"].get("description")

    def test_keys_variable_exists(self):
        assert "keys" in self.variables

    def test_keys_variable_has_description(self):
        assert self.variables["keys"].get("description")

    def test_enable_policies_variable_exists(self):
        assert "enable_policies" in self.variables

    def test_enable_policies_default_true(self):
        assert self.variables["enable_policies"].get("default") is True

    def test_enable_groups_variable_exists(self):
        assert "enable_groups" in self.variables

    def test_enable_groups_default_false(self):
        assert self.variables["enable_groups"].get("default") is False

    def test_namespace_variable_exists(self):
        assert "namespace" in self.variables

    def test_namespace_default_null(self):
        assert self.variables["namespace"].get("default") is None

    def test_tags_variable_exists(self):
        assert "tags" in self.variables

    def test_description_variable_exists(self):
        assert "description" in self.variables

    def test_all_variables_have_descriptions(self):
        for name, var in self.variables.items():
            assert var.get("description"), f"Variable '{name}' is missing a description"


# ---------------------------------------------------------------------------
# Module root — outputs.tf
# ---------------------------------------------------------------------------


class TestOutputs:
    """Validate outputs.tf contents."""

    def setup_method(self):
        self.data = load_hcl(ROOT / "outputs.tf")
        self.outputs = extract_outputs(self.data)

    def test_engine_path_output_exists(self):
        assert "engine_path" in self.outputs

    def test_key_names_output_exists(self):
        assert "key_names" in self.outputs

    def test_key_ids_output_exists(self):
        assert "key_ids" in self.outputs

    def test_policy_names_output_exists(self):
        assert "policy_names" in self.outputs

    def test_group_ids_output_exists(self):
        assert "group_ids" in self.outputs

    def test_all_outputs_have_descriptions(self):
        for name, out in self.outputs.items():
            assert out.get("description"), f"Output '{name}' is missing a description"


# ---------------------------------------------------------------------------
# Module root — versions.tf
# ---------------------------------------------------------------------------


class TestVersions:
    """Validate versions.tf contents."""

    def setup_method(self):
        self.data = load_hcl(ROOT / "versions.tf")

    def test_required_version_exists(self):
        terraform_block = self.data.get("terraform", [{}])[0]
        assert "required_version" in terraform_block

    def test_required_version_constraint(self):
        terraform_block = self.data.get("terraform", [{}])[0]
        version = str(terraform_block["required_version"])
        assert ">= 1." in version

    def test_vault_provider_declared(self):
        terraform_block = self.data.get("terraform", [{}])[0]
        providers = terraform_block.get("required_providers", [{}])[0]
        assert "vault" in providers

    def test_vault_provider_source(self):
        terraform_block = self.data.get("terraform", [{}])[0]
        providers = terraform_block.get("required_providers", [{}])[0]
        vault_provider = providers["vault"]
        source = vault_provider.get("source", "")
        # python-hcl2 may wrap the string value in extra quotes
        assert "hashicorp/vault" in source


# ---------------------------------------------------------------------------
# Module root — main.tf structure
# ---------------------------------------------------------------------------


class TestMainTf:
    """Validate main.tf resource structure."""

    def setup_method(self):
        self.data = load_hcl(ROOT / "main.tf")
        self.resource_types = extract_resources(self.data)

    def test_vault_mount_resource_defined(self):
        assert "vault_mount" in self.resource_types

    def test_vault_transit_key_resource_defined(self):
        assert "vault_transit_secret_backend_key" in self.resource_types

    def test_vault_policy_encrypt_defined(self):
        assert "vault_policy" in self.resource_types

    def test_vault_identity_group_defined(self):
        assert "vault_identity_group" in self.resource_types

    def test_locals_defined(self):
        locals_blocks = self.data.get("locals", [])
        assert len(locals_blocks) > 0


# ---------------------------------------------------------------------------
# Examples — basic
# ---------------------------------------------------------------------------


class TestBasicExample:
    """Validate the basic example configuration."""

    def setup_method(self):
        self.data = load_all_tf_in(EXAMPLES / "basic")
        self.modules = extract_modules(self.data)

    def test_module_transit_defined(self):
        assert "transit" in self.modules

    def test_module_source_is_relative(self):
        source = _strip_quotes(self.modules["transit"].get("source", ""))
        assert source.startswith("../../")

    def test_module_has_engine_path(self):
        assert "engine_path" in self.modules["transit"]

    def test_module_has_keys(self):
        assert "keys" in self.modules["transit"]

    def test_enable_policies_true(self):
        assert self.modules["transit"].get("enable_policies") is True


# ---------------------------------------------------------------------------
# Examples — multi-tenant
# ---------------------------------------------------------------------------


class TestMultiTenantExample:
    """Validate the multi-tenant example configuration."""

    def setup_method(self):
        self.data = load_all_tf_in(EXAMPLES / "multi-tenant")
        self.modules = extract_modules(self.data)

    def test_multiple_engines_defined(self):
        assert len(self.modules) >= 2

    def test_tenant_paths_are_unique(self):
        paths = [m.get("engine_path") for m in self.modules.values()]
        assert len(paths) == len(set(paths)), "engine_path values must be unique per tenant"

    def test_all_modules_have_keys(self):
        for name, module in self.modules.items():
            assert "keys" in module, f"Module '{name}' is missing 'keys'"

    def test_all_modules_have_tags(self):
        for name, module in self.modules.items():
            assert "tags" in module, f"Module '{name}' is missing 'tags'"


# ---------------------------------------------------------------------------
# Examples — dtap
# ---------------------------------------------------------------------------


class TestDtapExample:
    """Validate the DTAP example configuration."""

    def setup_method(self):
        self.data = load_all_tf_in(EXAMPLES / "dtap")

    def test_environment_variable_exists(self):
        variables = extract_variables(self.data)
        assert "environment" in variables

    def test_environment_has_validation(self):
        variables = extract_variables(self.data)
        env_var = variables["environment"]
        assert "validation" in env_var

    def test_locals_env_config_defined(self):
        locals_blocks = self.data.get("locals", [])
        all_locals = {}
        for block in locals_blocks:
            all_locals.update(block)
        assert "env_config" in all_locals

    def test_module_defined(self):
        modules = extract_modules(self.data)
        assert len(modules) >= 1


# ---------------------------------------------------------------------------
# Examples — enterprise
# ---------------------------------------------------------------------------


class TestEnterpriseExample:
    """Validate the enterprise example configuration."""

    def setup_method(self):
        self.data = load_all_tf_in(EXAMPLES / "enterprise")
        self.modules = extract_modules(self.data)

    def test_multiple_engines_defined(self):
        assert len(self.modules) >= 3

    def test_platform_engine_defined(self):
        assert any("platform" in name for name in self.modules)

    def test_signing_engine_defined(self):
        assert any("signing" in name for name in self.modules)

    def test_data_protection_engine_defined(self):
        assert any("data_protection" in name or "data-protection" in name for name in self.modules)

    def test_all_modules_enable_policies(self):
        for name, module in self.modules.items():
            assert module.get("enable_policies") is True, (
                f"Module '{name}' should have enable_policies = true"
            )

    def test_asymmetric_key_types_used(self):
        """Verify the enterprise example uses asymmetric key types."""
        all_key_types = []
        for module in self.modules.values():
            keys = module.get("keys", {})
            if not isinstance(keys, dict):
                continue
            for key_def in keys.values():
                if isinstance(key_def, dict) and "type" in key_def:
                    all_key_types.append(_strip_quotes(str(key_def["type"])))

        asymmetric_types = {"rsa-2048", "rsa-3072", "rsa-4096", "ecdsa-p256", "ecdsa-p384", "ecdsa-p521", "ed25519"}
        assert any(t in asymmetric_types for t in all_key_types), (
            "Enterprise example should use at least one asymmetric key type"
        )


# ---------------------------------------------------------------------------
# Pre-commit config
# ---------------------------------------------------------------------------


class TestPreCommitConfig:
    """Validate .pre-commit-config.yaml structure."""

    def setup_method(self):
        import yaml

        with open(ROOT / ".pre-commit-config.yaml") as f:
            self.config = yaml.safe_load(f)

    def test_repos_key_exists(self):
        assert "repos" in self.config

    def test_has_multiple_repos(self):
        assert len(self.config["repos"]) >= 3

    def test_pre_commit_hooks_included(self):
        repo_urls = [r["repo"] for r in self.config["repos"]]
        assert any("pre-commit-hooks" in url for url in repo_urls)

    def test_yamllint_included(self):
        repo_urls = [r["repo"] for r in self.config["repos"]]
        assert any("yamllint" in url for url in repo_urls)

    def test_detect_secrets_included(self):
        repo_urls = [r["repo"] for r in self.config["repos"]]
        assert any("detect-secrets" in url for url in repo_urls)

    def test_terraform_hooks_included(self):
        repo_urls = [r["repo"] for r in self.config["repos"]]
        assert any("pre-commit-terraform" in url for url in repo_urls)
