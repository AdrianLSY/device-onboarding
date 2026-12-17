import json
import tempfile
import unittest
from pathlib import Path

import install_skills


class InstallSkillsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.vault = self.root / "vault with spaces"
        self.config = self.root / "opencode"
        self.source = self.add_plugin(
            "software-skills",
            {
                "ticket-router": "description: Route tickets only when asked.\n",
                "ask-matt": (
                    "description: Choose a workflow.\n"
                    "disable-model-invocation: true\n"
                ),
                "openspec-propose": "description: Propose a change.\n",
            },
        )

    def add_plugin(self, name, skills, roots=None):
        plugin = self.vault / ".claude" / "skills" / name
        manifest = plugin / ".claude-plugin" / "plugin.json"
        manifest.parent.mkdir(parents=True)
        manifest.write_text(
            json.dumps({"name": name, "skills": roots or "./.claude/skills/"})
        )
        for skill, metadata in skills.items():
            target = plugin / ".claude" / "skills" / skill / "SKILL.md"
            target.parent.mkdir(parents=True)
            target.write_text(
                f"---\nname: {skill}\n{metadata}---\n\nCanonical {skill} workflow.\n"
            )
        return plugin

    def test_discovers_declared_departments_and_personal_skills(self):
        self.add_plugin("hardware-skills", {"kicad-design": "description: Boards.\n"})
        self.add_plugin("personal-skills", {"email-sorter": "description: Sort mail.\n"})
        skills = install_skills.discover(self.vault)
        self.assertIn("software-skills:ticket-router", skills)
        self.assertIn("hardware-skills:kicad-design", skills)
        self.assertIn("personal-skills:email-sorter", skills)

    def test_keeps_duplicate_bare_names_in_their_namespaces(self):
        self.add_plugin("org-skills", {"ask-matt": "description: Another workflow.\n"})
        skills = install_skills.discover(self.vault)
        self.assertIn("software-skills:ask-matt", skills)
        self.assertIn("org-skills:ask-matt", skills)

    def test_exports_matching_slash_commands_and_explicit_skill_ids(self):
        result = install_skills.install(self.vault, self.config)
        self.assertEqual(result["skills"], 3)
        command = self.config / "commands/software-skills:ticket-router.md"
        self.assertIn("software-skills:ticket-router", command.read_text())
        self.assertIn("$ARGUMENTS", command.read_text())
        self.assertIn("subagent: false", command.read_text())
        self.assertTrue((self.config / "commands/ticket-router.md").is_file())
        self.assertIn(
            "software-skills:openspec-propose",
            (self.config / "commands/opsx:propose.md").read_text(),
        )

    def test_wrapper_preserves_manual_invocation_and_canonical_reference_base(self):
        install_skills.install(self.vault, self.config)
        wrapper = self.config / "skills/software-skills:ask-matt/SKILL.md"
        content = wrapper.read_text()
        self.assertIn("disable-model-invocation: true", content)
        self.assertIn(str(self.source / ".claude/skills/ask-matt/SKILL.md"), content)
        self.assertIn("RUNTIME.md", content)
        self.assertNotIn("Canonical ask-matt workflow.", content)

    def test_router_loads_opencode_adapter_and_correct_vault(self):
        install_skills.install(self.vault, self.config)
        wrapper = self.config / "skills/software-skills:ticket-router/SKILL.md"
        content = wrapper.read_text()
        self.assertIn("ticket-router.md", content)
        self.assertIn(str(self.vault), content)
        self.assertIn("disable-model-invocation: true", content)

    def test_preserves_config_unmanaged_files_and_all_source_content(self):
        self.config.mkdir()
        config = self.config / "opencode.jsonc"
        config.write_text('// user comment\n{"model": "custom/model"}\n')
        unmanaged = self.config / "commands/my-command.md"
        unmanaged.parent.mkdir()
        unmanaged.write_text("My own command.\n")
        before = {
            str(p): p.read_bytes()
            for p in self.vault.rglob("*")
            if p.is_file()
        }
        install_skills.install(self.vault, self.config)
        self.assertEqual(config.read_text(), '// user comment\n{"model": "custom/model"}\n')
        self.assertEqual(unmanaged.read_text(), "My own command.\n")
        self.assertEqual(
            before,
            {str(p): p.read_bytes() for p in self.vault.rglob("*") if p.is_file()},
        )

    def test_second_install_is_a_no_op(self):
        install_skills.install(self.vault, self.config)
        before = {
            str(p): p.stat().st_mtime_ns
            for p in self.config.rglob("*")
            if p.is_file()
        }
        result = install_skills.install(self.vault, self.config)
        self.assertEqual(result["changed"], 0)
        self.assertEqual(
            before,
            {str(p): p.stat().st_mtime_ns for p in self.config.rglob("*") if p.is_file()},
        )

    def test_backs_up_a_conflicting_command(self):
        command = self.config / "commands/software-skills:ticket-router.md"
        command.parent.mkdir(parents=True)
        command.write_text("User's existing command.\n")
        install_skills.install(self.vault, self.config)
        backups = list((self.config / "shared-skills-backups").rglob(command.name))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_text(), "User's existing command.\n")

    def test_retired_exports_are_backed_up_and_modified_retired_exports_kept(self):
        install_skills.install(self.vault, self.config)
        command = self.config / "commands/software-skills:ask-matt.md"
        command.write_text("User customised this command.\n")
        (self.source / ".claude/skills/ask-matt/SKILL.md").unlink()
        result = install_skills.install(self.vault, self.config)
        self.assertEqual(command.read_text(), "User customised this command.\n")
        self.assertIn(str(command), result["preserved"])
        self.assertFalse(
            (self.config / "skills/software-skills:ask-matt/SKILL.md").exists()
        )

    def test_rejects_missing_library_before_creating_anything(self):
        with self.assertRaises(ValueError):
            install_skills.install(self.root / "missing", self.config)
        self.assertFalse(self.config.exists())

    def test_rejects_manifest_paths_outside_department(self):
        manifest = self.source / ".claude-plugin/plugin.json"
        manifest.write_text(
            json.dumps({"name": "software-skills", "skills": "../../outside"})
        )
        with self.assertRaises(ValueError):
            install_skills.install(self.vault, self.config)
        self.assertFalse(self.config.exists())

    def test_supports_manifest_skill_path_arrays(self):
        self.add_plugin(
            "ops-skills",
            {"deploy": "description: Deploy.\n"},
            roots=["./.claude/skills/"],
        )
        self.assertIn("ops-skills:deploy", install_skills.discover(self.vault))

    def test_private_subskills_are_not_registered_as_independent_skills(self):
        nested = self.source / ".claude/skills/ask-matt/sub-skills/private/SKILL.md"
        nested.parent.mkdir(parents=True)
        nested.write_text("---\nname: private\ndescription: Private helper.\n---\n")
        self.assertNotIn("software-skills:private", install_skills.discover(self.vault))

    def test_unsafe_receipt_cannot_move_unrelated_paths(self):
        self.config.mkdir()
        (self.config / install_skills.STATE).write_text(
            json.dumps({"files": {"../important.txt": "anything"}})
        )
        with self.assertRaises(ValueError):
            install_skills.install(self.vault, self.config)
        self.assertFalse((self.config / "commands").exists())


if __name__ == "__main__":
    unittest.main()
