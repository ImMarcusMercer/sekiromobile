"""Fail CI when backend feature metadata drifts from the existing game contract."""
from pathlib import Path
import re
import unittest

class BackendContractTests(unittest.TestCase):
    def test_advertised_contract_matches_client(self):
        root = Path(__file__).resolve().parents[2]
        client = re.search(r'BUILD_COMPATIBILITY\s*:=\s*"([^"]+)"', (root / 'scripts/network_manager.gd').read_text())[1]
        backend = re.search(r'MB_CONTRACT\s*=\s*"([^"]+)"', (root / 'backend/modules/main.js').read_text())[1]
        self.assertEqual(client, backend, "Backend metadata must advertise the unchanged client's current contract")
