"""The actual Realm Tools publisher requires both offline client compilers."""
from importlib import import_module
from unittest import mock
import unittest
import publication
import lua_compat


class RealmCompilerCompatibilityTests(unittest.TestCase):
    def test_realm_publisher_calls_required_compilers(self):
        with mock.patch.object(lua_compat, 'validate_lua', side_effect=ValueError('synthetic compiler rejection')) as check:
            with self.assertRaisesRegex(ValueError, 'synthetic compiler rejection'):
                publication.validate()
        self.assertEqual(1, check.call_count)
        self.assertIn('Mortoizes_RealmTools/Core/Bootstrap.lua', check.call_args.args[0])

    def test_realm_payload_compiles_on_both_backends(self):
        _, payload = publication.validate()
        result = lua_compat.validate_lua(payload)
        self.assertEqual({'lua51', 'luajit21'}, set(result))
        self.assertGreater(result['luajit21']['units'], 0)
        self.assertLessEqual(result['luajit21']['gc'], 32768)

    def test_missing_backend_rejects_realm_payload(self):
        def missing(name):
            if name == 'lupa.luajit21': raise ImportError('synthetic unavailable backend')
            return import_module(name)
        with mock.patch.object(lua_compat, 'import_module', side_effect=missing):
            with self.assertRaisesRegex(ValueError, 'luajit21.*required'):
                publication.validate()


if __name__ == '__main__': unittest.main()
