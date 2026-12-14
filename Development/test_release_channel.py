"""Current shared release policy; candidate status never fabricates native acceptance."""
import unittest
from publication import release_channel


class ReleaseChannelTests(unittest.TestCase):
    def test_numbered_candidates_keep_native_acceptance_pending(self):
        for version in ["0.6.0-RC1","0.6.0-beta2","0.5.0-alpha1"]:
            data=dict(version=version,prerelease=True,native_acceptance="pending")
            self.assertEqual(release_channel(data),"prerelease")
            self.assertEqual(data['native_acceptance'],"pending")

    def test_stable_requires_actual_native_acceptance_and_correct_channel(self):
        for version,prerelease,acceptance in [("0.6.0",False,"pending"),("0.6.0-RC1",False,"pending"),("0.6.0",True,"accepted"),("0.6.0-RC",True,"pending"),("0.6.0-RC0",True,"pending")]:
            with self.assertRaises(ValueError):release_channel(dict(version=version,prerelease=prerelease,native_acceptance=acceptance))
        self.assertEqual(release_channel(dict(version="0.6.0",prerelease=False,native_acceptance="accepted")),"stable")
