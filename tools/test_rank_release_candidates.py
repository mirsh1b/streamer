import unittest
from rank_release_candidates import rank

class Rank(unittest.TestCase):
    def test_newer_source_beats_later_rerun(self):
        old, new, foreign = "a"*40, "b"*40, "c"*40
        self.assertEqual(list(rank([f"99 {old}", f"10 {new}", f"101 {foreign}", f"10 {new}", "invalid"], [new,old])), [f"10\t{new}", f"99\t{old}"])

    def test_same_commit_multiple_artifacts(self):
        sha = "a"*40
        self.assertEqual(list(rank([f"1 {sha}", f"2 {sha}"], [sha])), [f"2\t{sha}", f"1\t{sha}"])

if __name__ == "__main__":
    unittest.main()
