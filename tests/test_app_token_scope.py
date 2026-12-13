"""Regressions for repository-scoped credentials and apply restrictions."""
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    "app_token_scope", Path(__file__).resolve().parents[1] / ".github/scripts/app_token_scope.py")
policy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(policy)


class AppTokenScopeTests(unittest.TestCase):
    def test_omnodi_root_uses_current_token_target_and_existing_state(self):
        project = Path(__file__).resolve().parents[1]
        root = project / "terraform/src/repositories/omnodi"
        # root名が実リポジトリ名と異なるとApp token発行が404になる。
        with tempfile.TemporaryDirectory() as temporary:
            output = Path(temporary) / "output"
            result = subprocess.run(
                [sys.executable, str(project / ".github/scripts/app_token_scope.py")],
                cwd=project, env=dict(
                    os.environ, REPOSITORIES=json.dumps(["omnodi"]),
                    EVENT_NAME="pull_request", GITHUB_REF="refs/pull/1/merge",
                    MANUAL_APPLY="false", REQUIRE_MANUAL_APPLY="false",
                    GITHUB_OUTPUT=str(output)),
                text=True, capture_output=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            scope = dict(line.split("=", 1) for line in output.read_text().splitlines())
            self.assertEqual(scope["repositories"], "omnodi")
            self.assertEqual(scope["contents"], "read")
            self.assertTrue(all(scope[p] == "" for p in ("environments", "secrets", "variables")))
        self.assertIn('repository     = "omnodi"', (root / "main.tf").read_text())
        # 既存リポジトリのStateを新規Stateに切り替えない。
        self.assertIn('"terraform-github/repositories/infra-canvas.tfstate"',
                      (root / "terraform.tf").read_text())

    def scope(self, roots=("local-video-gen-lab", "tts-partner"),
              event="pull_request", ref="refs/pull/1/merge", manual="false", shared="false"):
        return policy.token_scope(list(roots), event, ref, manual, shared)

    def test_pr_limits_permissions_even_with_apply_input(self):
        scope = self.scope(manual="true")
        self.assertEqual(scope["administration"], "write")
        self.assertEqual(scope["contents"], "read")
        self.assertEqual(scope["actions"], "")
        self.assertEqual(scope["repositories"], "local-video-gen-lab,tts-partner")
        self.assertTrue(all(scope[p] == "" for p in ("environments", "secrets", "variables")))

    def test_hidden_repository_root_requests_actual_repository_name(self):
        # .github は隠しディレクトリ名を避けた root で管理する。
        scope = self.scope(roots=("dot-github", "tts-partner"))
        self.assertEqual(scope["repositories"], ".github,tts-partner")
        self.assertIn('repository     = ".github"', (
            Path(__file__).resolve().parents[1]
            / "terraform/src/repositories/dot-github/main.tf").read_text())

    def test_manual_import_uses_resolved_repository_name(self):
        # 手動 Import でも root 名ではなく実リポジトリ名を import ID と API に渡す。
        workflow = (Path(__file__).resolve().parents[1]
                    / ".github/workflows/terraform-import.yml").read_text()
        self.assertEqual(workflow.count("REPO_NAME: ${{ steps.app-scope.outputs.repositories }}"), 2)
        import_lines = [line for line in workflow.splitlines()
                        if "terraform -chdir" in line and " import " in line or "gh api" in line]
        self.assertTrue(import_lines)
        self.assertTrue(all("${REPO_NAME}" in line and "${REPO}" not in line
                            for line in import_lines))

    def test_shared_change_push_is_plan_only(self):
        self.assertEqual(self.scope(event="push", ref="refs/heads/main", shared="true")
                         ["administration"], "write")

    def test_main_apply_requests_write(self):
        for event, manual in (("push", "false"), ("workflow_dispatch", "true")):
            scope = self.scope(event=event, ref="refs/heads/main", manual=manual)
            self.assertEqual(scope["administration"], "write")
            self.assertEqual(scope["contents"], "read")

    def test_non_main_apply_is_rejected(self):
        for ref in ("refs/heads/feature", "refs/tags/main", ""):
            with self.assertRaises(ValueError):
                self.scope(event="workflow_dispatch", ref=ref, manual="true")

    def test_kazokubi_release_permissions_only_write_on_manual_apply(self):
        scope = self.scope(roots=("kazokubi",), event="push", ref="refs/heads/main")
        self.assertEqual(scope["administration"], "write")
        self.assertEqual(scope["secrets"], "read")
        self.assertEqual(scope["actions"], "read")
        scope = self.scope(roots=("kazokubi", "media-server"), event="push", ref="refs/heads/main")
        self.assertEqual(scope["administration"], "write")
        self.assertEqual(scope["secrets"], "read")
        self.assertEqual(scope["actions"], "read")
        scope = self.scope(roots=("kazokubi",), event="workflow_dispatch",
                           ref="refs/heads/main", manual="true")
        self.assertTrue(all(scope[p] == "write" for p in ("environments", "secrets", "variables")))

    def test_untrusted_repository_names_and_policies_are_rejected(self):
        for roots in ([], ["one", "one"], ["../one"], ["one\npermissions=write"], [3], "one"):
            with self.assertRaises(ValueError):
                policy.token_scope(roots, "pull_request", "refs/pull/1/merge", "false", "false")
        with self.assertRaises(ValueError):
            self.scope(event="pull_request_target")
        with self.assertRaises(ValueError):
            self.scope(shared="yes")
