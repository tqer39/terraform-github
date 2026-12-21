"""開発依存の glob 互換性と深い入力の拒否を検証する。"""
import os
import json
from pathlib import Path
import re
import subprocess
import tempfile
import tomllib
import unittest

PROJECT = Path(__file__).resolve().parents[1]


class RenovateValidatorTests(unittest.TestCase):
    """固定版の更新検出と CI キャッシュの無効化を検証する。"""

    def test_pnpm_toolchain_uses_one_version(self):
        tools = tomllib.loads((PROJECT / "mise.toml").read_text())["tools"]
        manifest = json.loads((PROJECT / "package.json").read_text())
        self.assertEqual(manifest["packageManager"], "pnpm@" + tools["aqua:pnpm/pnpm"])

    def test_renovate_manager_detects_pinned_hook_and_future_updates(self):
        config = json.loads((PROJECT / "renovate.json5").read_text())
        manager, = config["customManagers"]
        pattern = manager["matchStrings"][0].replace("(?<currentValue>",
                                                   "(?P<currentValue>")
        hook = (PROJECT / "lefthook.yml").read_text()
        version, = re.findall(pattern, hook)
        self.assertRegex(version, r"^\d+\.\d+\.\d+$")
        updated = re.sub(pattern, "--package=renovate@99.1.2", hook)
        self.assertEqual(re.findall(pattern, updated), ["99.1.2"])
        file_pattern = manager["managerFilePatterns"][0][1:-1]
        self.assertIsNotNone(re.search(file_pattern, "lefthook.yml"))
        self.assertIsNone(re.search(file_pattern, "nested/lefthook.yml"))
        self.assertEqual(manager["datasourceTemplate"], "npm")
        self.assertEqual(manager["depNameTemplate"], "renovate")

    def test_ci_cache_key_tracks_the_hook_version_and_rejects_unpinned_hook(self):
        workflow = (PROJECT / ".github/workflows/terraform-github.yml").read_text()
        script = workflow.split("          import { readFileSync }", 1)[1]
        script = "import { readFileSync }" + script.split("          NODE", 1)[0]
        hook = (PROJECT / "lefthook.yml").read_text()
        version = re.search(r"--package=renovate@(\d+\.\d+\.\d+)", hook)[1]
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "lefthook.yml"
            for content, expected in ((hook, version),
                                      (hook.replace(version, "99.1.2"), "99.1.2"),
                                      (hook.replace("@" + version, ""), None)):
                path.write_text(content)
                result = subprocess.run(["node", "--input-type=module", "-e", script],
                                        cwd=temp, text=True, capture_output=True)
                if expected:
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertIn("renovate=" + expected, result.stdout)
                    self.assertRegex(result.stdout, r"node=v\d+\.\d+\.\d+")
                else:
                    self.assertNotEqual(result.returncode, 0)


class YamlParserTests(unittest.TestCase):
    def yaml_cli(self, *args, input_text=""):
        resolved = subprocess.run(
            ["node", "--input-type=module", "-e", """
import { createRequire } from 'node:module';
const require = createRequire(process.cwd() + '/package.json');
const rulesRequire = createRequire(require.resolve('rulesync'));
const matterRequire = createRequire(rulesRequire.resolve('gray-matter/package.json'));
const yamlRequire = createRequire(matterRequire.resolve('js-yaml/package.json'));
console.log(yamlRequire.resolve('./bin/js-yaml.js'));
"""], cwd=PROJECT, text=True, capture_output=True, check=True)
        return subprocess.run(["node", resolved.stdout.strip(), *args],
                              input=input_text, text=True, capture_output=True, timeout=20)

    def test_yaml_cli_keeps_legacy_help_version_and_conversion(self):
        help_result = self.yaml_cli("--help")
        self.assertEqual(help_result.returncode, 0, help_result.stderr)
        self.assertIn("usage:", help_result.stdout)
        version = self.yaml_cli("--version")
        self.assertEqual(version.returncode, 0, version.stderr)
        self.assertRegex(version.stdout.strip(), r"^3\.\d+\.\d+$")
        parsed = self.yaml_cli(input_text="name: sample\nenabled: true\n")
        self.assertEqual(parsed.returncode, 0, parsed.stderr)
        self.assertEqual(json.loads(parsed.stdout), {"name": "sample", "enabled": True})
        dumped = self.yaml_cli(input_text='{"name":"sample","enabled":true}')
        self.assertEqual(dumped.returncode, 0, dumped.stderr)
        self.assertIn("name: sample", dumped.stdout)

    def test_yaml_cli_rejects_bad_input_and_missing_file(self):
        malformed = self.yaml_cli("--compact", input_text="name: [broken\n")
        self.assertEqual(malformed.returncode, 1, malformed.stdout + malformed.stderr)
        self.assertIn("YAMLException", malformed.stderr)
        with tempfile.TemporaryDirectory() as temp:
            missing = self.yaml_cli(str(Path(temp) / "missing.yaml"))
            self.assertEqual(missing.returncode, 2, missing.stdout + missing.stderr)
            self.assertIn("File not found:", missing.stderr)

    def test_frontmatter_parser_has_no_sprintf_dependency(self):
        result = subprocess.run(["node", "--input-type=module", "-e", """
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const require = createRequire(process.cwd() + '/package.json');
const rulesRequire = createRequire(require.resolve('rulesync'));
const matter = rulesRequire('gray-matter');
assert.deepEqual(matter('---\\nname: sample\\n---\\nbody').data, {name: 'sample'});
const matterRequire = createRequire(rulesRequire.resolve('gray-matter/package.json'));
const yamlRequire = createRequire(matterRequire.resolve('js-yaml/package.json'));
const argparseRequire = createRequire(yamlRequire.resolve('argparse/package.json'));
assert.equal(argparseRequire('./package.json').version, '2.0.1');
assert.throws(() => argparseRequire.resolve('sprintf-js'), {code: 'MODULE_NOT_FOUND'});
"""], cwd=PROJECT, text=True, capture_output=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


class BracesTests(unittest.TestCase):
    def node(self, script):
        result = subprocess.run(
            ["node", "--input-type=module", "-e", """
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const require = createRequire(process.cwd() + '/package.json');
const cliRequire = createRequire(require.resolve('markdownlint-cli2'));
const mmRequire = createRequire(cliRequire.resolve('micromatch'));
const braces = mmRequire('braces');
""" + script], cwd=PROJECT, text=True, capture_output=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_normal_brace_patterns_keep_expected_results(self):
        self.node(r"""
assert.deepEqual(braces('*.{md,markdown}'), ['*.(md|markdown)']);
assert.deepEqual(braces.expand('a/{b,{c,d}}/{1..3}'), [
  'a/b/1', 'a/b/2', 'a/b/3', 'a/c/1', 'a/c/2', 'a/c/3',
  'a/d/1', 'a/d/2', 'a/d/3'
]);
assert.deepEqual(braces.expand('{03..01}'), ['03', '02', '01']);
assert.deepEqual(braces.expand('{a,a,b}', { nodupes: true }), ['a', 'b']);
assert.equal(braces.stringify(braces.parse('a/{b,c}')), 'a/{b,c}');
const escaped = String.raw`\{`.repeat(200) + 'x' + String.raw`\}`.repeat(200);
assert.doesNotThrow(() => braces.compile(escaped));
""")

    def test_deep_strings_are_rejected_before_stack_exhaustion(self):
        self.node("""
for (const [open, close] of [['{', '}'], ['(', ')'], ['{(', ')}']]) {
  const nesting = open.length;
  const allowed = open.repeat(100 / nesting) + 'x' + close.repeat(100 / nesting);
  const excessive = open.repeat(101) + 'x' + close.repeat(101);
  const attack = open.repeat(2000) + 'x' + close.repeat(2000);
  for (const operation of ['parse', 'compile', 'expand', 'stringify']) {
    assert.doesNotThrow(() => braces[operation](allowed));
    for (const pattern of [excessive, attack]) {
      assert.throws(() => braces[operation](pattern), {
        name: 'SyntaxError', message: /exceeds max depth/
      });
    }
  }
}
assert.throws(() => braces.compile('{'.repeat(101) + 'x' + '}'.repeat(101),
  { maxDepth: Infinity }), /exceeds max depth/);
""")

    def test_direct_ast_traversal_is_also_bounded(self):
        self.node("""
const tree = () => {
  let node = { type: 'text', value: 'x' };
  for (let i = 0; i < 2000; i++) node = { type: 'brace', nodes: [node] };
  return { type: 'root', nodes: [node] };
};
for (const operation of ['compile', 'expand', 'stringify']) {
  assert.throws(() => braces[operation](tree()), {
    name: 'RangeError', message: /AST depth .*exceeds max depth/
  });
}
""")

    def test_both_consumers_resolve_the_guarded_package(self):
        self.node("""
const rulesRequire = createRequire(require.resolve('rulesync'));
const globRequire = createRequire(rulesRequire.resolve('globby'));
const rulesMmRequire = createRequire(globRequire.resolve('micromatch'));
assert.equal(rulesMmRequire.resolve('braces'), mmRequire.resolve('braces'));
assert.equal(mmRequire('braces/package.json').name, '@dieub/braces-depth-guard');
const { globby } = await import(cliRequire.resolve('globby'));
const files = await globby(['docs/rules/*.{md,markdown}', '!**/project.md']);
assert.deepEqual(files.sort(), [
  'docs/rules/coding-standards.md', 'docs/rules/development.md',
  'docs/rules/documentation.md'
]);
const hostile = '{'.repeat(2000) + 'x' + '}'.repeat(2000);
assert.throws(() => cliRequire('micromatch').braceExpand(hostile), /exceeds max depth/);
await assert.rejects(globby(hostile), /exceeds max depth/);
""")

    def markdownlint(self, *args):
        return subprocess.run(
            ["pnpm", "exec", "markdownlint-cli2", *map(str, args)], cwd=PROJECT,
            env=dict(os.environ, NO_COLOR="1"), text=True, capture_output=True,
            timeout=20)

    def test_markdown_lint_fix_and_unfixable_errors(self):
        with tempfile.TemporaryDirectory(dir=PROJECT) as temp:
            path = Path(temp) / "ordinary file.md"
            path.write_text("#Title\n")
            failed = self.markdownlint(path)
            self.assertNotEqual(failed.returncode, 0, failed.stdout + failed.stderr)
            fixed = self.markdownlint("--fix", path)
            self.assertEqual(fixed.returncode, 0, fixed.stdout + fixed.stderr)
            self.assertEqual(path.read_text(), "# Title\n")
            path.write_text("# Title\n\n<script>bad</script>\n")
            failed = self.markdownlint("--fix", path)
            self.assertNotEqual(failed.returncode, 0, failed.stdout + failed.stderr)
            self.assertIn("MD033", failed.stdout + failed.stderr)

    def test_external_filename_does_not_exhaust_stack(self):
        with tempfile.TemporaryDirectory(dir=PROJECT) as temp:
            path = Path(temp) / ("{" * 110 + "x" + "}" * 110 + ".md")
            path.write_text("# Title\n")
            result = self.markdownlint("--fix", path)
            self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("exceeds max depth", result.stdout + result.stderr)
            self.assertNotIn("Maximum call stack", result.stdout + result.stderr)
            self.assertEqual(path.read_text(), "# Title\n")


class TextlintGlobTests(unittest.TestCase):
    """textlint の glob を 14 に上げても、検査対象を見つけることを検証する。"""

    def textlint(self, *args):
        return subprocess.run(
            ["pnpm", "exec", "textlint", "--format", "json", *map(str, args)],
            cwd=PROJECT, text=True, capture_output=True, timeout=60)

    def test_textlint_resolves_patched_glob_and_minimatch(self):
        result = subprocess.run(["node", "--input-type=module", "-e", """
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
const require = createRequire(process.cwd() + '/package.json');
const textlintRequire = createRequire(require.resolve('textlint/package.json'));
const globRequire = createRequire(textlintRequire.resolve('glob'));
const version = (name, from) => from.resolve(name).match(
  new RegExp(`/${name}@(\\\\d+)\\\\.(\\\\d+)\\\\.(\\\\d+)`)).slice(1).map(Number);
assert.equal(version('glob', textlintRequire)[0], 14);
const [m, minor, patch] = version('minimatch', globRequire);
// GHSA-g3hv-75wg-m249 の修正版は 11.0.1 以上。
assert.ok(m > 11 || (m === 11 && (minor > 0 || patch >= 1)), `${m}.${minor}.${patch}`);
"""], cwd=PROJECT, text=True, capture_output=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_textlint_glob_bundle_includes_fixed_minimatch(self):
        # glob 14 の実行用バンドルは minimatch を同梱するため、外部の minimatch の版では
        # 判断できない。14.0.7 までは 11.0.5 相当を同梱し、14.0.8 から修正版を同梱する。
        result = subprocess.run(["node", "-e", """
const assert = require('node:assert/strict');
const { createRequire } = require('node:module');
const textlintRequire = createRequire(
  createRequire(process.cwd() + '/package.json').resolve('textlint/package.json'));
const globPath = textlintRequire.resolve('glob');
const glob = require(globPath);
// minimatch 11.0.8 以降の escape は、先頭の ! と # もエスケープする。
assert.equal(glob.escape('!a'), '\\\\!a');
assert.equal(glob.escape('#a'), '\\\\#a');
console.log(require(globPath.replace(/\\/dist\\/.*$/, '/package.json')).version);
"""], cwd=PROJECT, text=True, capture_output=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        version = result.stdout.strip()
        self.assertGreaterEqual(tuple(map(int, version.split("."))), (14, 0, 8))
        # 入っている glob が lockfile と同じ配布物から来たことを integrity で確かめる。
        def integrity(path):
            return re.search(
                rf"^  glob@{re.escape(version)}:\n    resolution: \{{integrity: (\S+)\}}$",
                (PROJECT / path).read_text(), re.M).group(1)
        self.assertEqual(
            integrity("node_modules/.pnpm/lock.yaml"), integrity("pnpm-lock.yaml"))

    def test_directory_glob_and_filenames_find_the_same_files(self):
        with tempfile.TemporaryDirectory(dir=PROJECT) as temp:
            names = ["bad.md", "with space.md", "sub/deep/note.txt", ".hidden.md"]
            for name in names:
                path = Path(temp) / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("# 見出し\n\nこれは食べれる。\n")
            (Path(temp) / "node_modules").mkdir()
            (Path(temp) / "node_modules/skip.md").write_text("これは食べれる。\n")
            expected = sorted(str(Path(temp) / name) for name in names)
            # ディレクトリを渡す経路と、lefthook のようにファイル名を渡す経路。
            for args in ([temp], expected):
                result = self.textlint(*args)
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                files = json.loads(result.stdout)
                self.assertEqual(sorted(f["filePath"] for f in files), expected)
                for found in files:
                    self.assertEqual([m["ruleId"] for m in found["messages"]],
                                     ["no-dropping-the-ra"])


if __name__ == "__main__":
    unittest.main()
