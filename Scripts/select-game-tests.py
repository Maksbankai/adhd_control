#!/usr/bin/env python3
"""Which tests of the mini activities does a change need?

  select-game-tests.py --base COMMIT   compare with a commit whose activities were all right
  select-game-tests.py --all           everything
  select-game-tests.py --check         every activity has a test (runs on each push)

Prints two lines for $GITHUB_OUTPUT: intel=[{slug, only, leave}...] and arm=[...], lists for a job matrix.
Whatever this script does not know runs everything: it may test too much, never too little.
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAMES_DIR = "Steady/Features/Mini/Games/"
HELPERS_DIR = "Steady/Core/Mini/"
STRINGS = "Steady/Resources/Localizable.xcstrings"
UI_FILES = ["SteadyUITests/MiniUITests.swift", "SteadyUITests/MiniOrderUITests.swift",
            "SteadyUITests/MiniConceptUITests.swift"]

# Nothing here can change an activity. Unit tests, SOS, touches and places have their own jobs on every push.
UNRELATED = ("docs/", "README.md", "SteadyTests/", "SteadyWidgets/", "SteadyUITests/ScreenshotTests.swift",
             "SteadyUITests/EmergencyScenarioTests.swift", "SteadyUITests/TouchUITests.swift",
             "SteadyUITests/NavigationUITests.swift", "SteadyUITests/LocalizationUITests.swift",
             "SteadyUITests/OnboardingNoDiagnosisTests.swift")

# Activities that a test reaches through something seeded, not through its row in the list.
SEEDS = {"letterReady": "waitingRoom", "noReplyReady": "noReply", "repairReady": "repair", "boxReady": "worryBox",
         "listReady": "tomorrow", "postcardReady": "weekAhead", "drawerReady": "onlyOne", "clockRunning": "howLong"}

# These need a fast Mac: they depend on time, or an old Intel Mac runs out of breath in them.
FAST_CLASSES = {"MiniTimingUITests", "MiniOrderUITests", "MiniThoughtsUITests"}
# Runs before the link, with the other SOS tests.
ELSEWHERE = {"test30_pearlOffersASituationAndSOSGivesItBack"}
LEAVE = re.compile(r"^test\d+_.*CanBeLeftAtOnce")

INTEL_SHARDS = 5  # Short ones: after an hour of work GitHub sometimes loses an Intel Mac.
# Seconds on an Intel Mac (25 December 2026), to share the tests out evenly. The rest take about 130.
SECONDS = {"test35": 250, "test45": 180, "test47": 240, "test48": 280, "test49": 490, "test50": 180, "test51": 210,
           "test52": 190, "test57": 320}
PLACES = {"slug": "places", "leave": "", "only": "-only-testing:SteadyUITests/NavigationUITests "
          "-only-testing:SteadyUITests/LocalizationUITests -only-testing:SteadyUITests/OnboardingNoDiagnosisTests"}


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True, text=True).stdout


def all_games():
    text = (ROOT / "Steady/Core/Mini/MiniGame.swift").read_text()
    enum = text[text.index("enum MiniGameID"):]
    enum = enum[:enum.index("var id")]
    return {name.strip() for line in re.findall(r"case (.+)", enum) for name in line.split(",")}


def read_tests(games):
    """{test name: (class, file, first line, last line, activities)}"""
    tests = {}
    for file in UI_FILES:
        cls = None
        lines = (ROOT / file).read_text().splitlines()
        for i, line in enumerate(lines):
            if found := re.search(r"class (\w+): SteadyUITestCase", line):
                cls = found[1]
            if found := re.match(r"    func (test\w+)\(", line):
                end = next(j for j in range(i, len(lines)) if lines[j] == "    }")
                body = "\n".join(lines[i:end + 1])
                used = {g for g in games if re.search(rf'"(mini\.row\.)?{g}"', body)}
                used |= {game for seed, game in SEEDS.items() if f'"{seed}"' in body}
                # From the line with @MainActor to the closing brace.
                tests[found[1]] = (cls, file, i, end + 1, used)
    return tests


def game_of(view):
    name = Path(view).name.removesuffix("View.swift")
    return name[0].lower() + name[1:]


def games_that_use(path, games):
    """The activities that mention a type of this file, or None if something else in the app does."""
    text = (ROOT / path).read_text()
    names = re.findall(r"^(?:@\w+ )*(?:final )?(?:struct|class|enum|protocol|actor) (\w+)", text, re.M)
    # An extension of a type from elsewhere, or a free function: nobody can say who uses it.
    if not names or re.search(r"^(func|let|var) ", text, re.M) or \
            any(e not in names for e in re.findall(r"^extension (\w+)", text, re.M)):
        return None
    pattern = re.compile(r"\b(" + "|".join(names) + r")\b")
    users = set()
    for file in [*ROOT.glob("Steady/**/*.swift"), *ROOT.glob("Shared/*.swift")]:
        rel = file.relative_to(ROOT).as_posix()
        # The host only shows the view; the seeder only feeds tests.
        if rel == path or file.name in ("MiniHost.swift", "TestSeeder.swift") or not pattern.search(file.read_text()):
            continue
        if not rel.startswith(GAMES_DIR):
            return None
        users.add(game_of(rel))
    return users if users <= games else None


def games_of_strings(base, games):
    old = json.loads(git("show", f"{base}:{STRINGS}"))["strings"]
    new = json.loads((ROOT / STRINGS).read_text())["strings"]
    views = {game_of(f): f.read_text() for f in (ROOT / GAMES_DIR).glob("*View.swift")}
    result = set()
    for key in {k for k in old.keys() | new.keys() if old.get(k) != new.get(k)}:
        if not key.startswith("mini."):
            continue  # Words of the other screens: places and SOS have their own tests.
        part = key.split(".")[1]
        users = {part} if part in games else {g for g, text in views.items() if f'"mini.{part}.' in text}
        if len(users) != 1:
            return None
        result |= users
    return result


def tests_of_diff(base, file, tests):
    """The tests whose own lines changed, or None if something between them did."""
    found = set()
    for start, count in re.findall(r"^@@ -\S+ \+(\d+)(?:,(\d+))? @@", git("diff", "-U0", base, "--", file), re.M):
        first, last = int(start), int(start) + max(int(count or 1), 1) - 1
        hit = {name for name, (_, f, a, b, _) in tests.items() if f == file and first <= b and last >= a}
        inside = any(f == file and a <= first and last <= b for _, f, a, b, _ in tests.values())
        if not inside:
            return None
        found |= hit
    return found


def select(base, games, tests):
    """(tests, activities, why)"""
    everything = (set(tests), games)
    chosen, touched = set(), set()
    for path in git("diff", "--name-only", "--no-renames", base).split("\n"):
        if not path or path.startswith(UNRELATED):
            continue
        if not (ROOT / path).exists():
            return *everything, f"{path} is gone"
        if path.startswith(GAMES_DIR):
            users = games_that_use(path, games)
            users = users if users is None else users | {game_of(path)}
        elif path.startswith(HELPERS_DIR):
            users = games_that_use(path, games)
        elif path == STRINGS:
            users = games_of_strings(base, games)
        elif path in UI_FILES:
            changed = tests_of_diff(base, path, tests)
            if changed is None:
                return *everything, f"{path} changed outside a test"
            chosen |= changed
            continue
        else:
            users = None
        if users is None or not users <= games:
            return *everything, f"{path} is shared"
        touched |= users
    chosen |= {name for name, t in tests.items() if t[4] & touched}
    return chosen, touched, "only what changed"


def shard(names, tests, leave, count, slug):
    boxes = [[0, []] for _ in range(max(1, min(count, (len(names) + 3) // 4)))]
    weight = lambda n: SECONDS.get(n.split("_")[0], 130)
    for name in sorted(names, key=lambda n: (-weight(n), n)):
        box = min(boxes, key=lambda b: b[0])
        box[0] += weight(name)
        box[1].append(name)
    return [{"slug": f"{slug}{i + 1}", "leave": leave,
             "only": " ".join(f"-only-testing:SteadyUITests/{tests[n][0]}/{n}" for n in sorted(box[1]))}
            for i, box in enumerate(boxes) if box[1]]


def main():
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--base")
    group.add_argument("--all", action="store_true")
    group.add_argument("--check", action="store_true")
    args = parser.parse_args()
    games = all_games()
    tests = read_tests(games)

    walked = set().union(*(t[4] for name, t in tests.items() if not LEAVE.match(name)))
    left = set().union(*(t[4] for name, t in tests.items() if LEAVE.match(name)))
    views = {game_of(f) for f in (ROOT / GAMES_DIR).glob("*View.swift")}
    if missing := (games - walked) | (views ^ games):
        sys.exit(f"error: no test, or a view with another name: {', '.join(sorted(missing))}")
    if args.check:
        print(f"{len(games)} activities, {len(tests)} tests, every activity has one")
        return

    if args.all:
        chosen, touched, why = set(tests), games, "asked for everything"
    else:
        chosen, touched, why = select(args.base, games, tests)
    # A "leave at once" test that is here for its activity opens only that one; an edited one runs whole.
    edited = any(LEAVE.match(n) and not tests[n][4] & touched for n in chosen)
    leave = "" if edited or set(tests) == chosen else ",".join(sorted(touched & left))
    chosen -= ELSEWHERE
    fast = {n for n in chosen if tests[n][0] in FAST_CLASSES}
    print(f"{len(chosen)} of {len(tests)} tests: {why}. Activities: {', '.join(sorted(touched)) or 'none'}", file=sys.stderr)
    print("intel=" + json.dumps([PLACES] + shard(chosen - fast, tests, leave, INTEL_SHARDS - 1, "games")))
    print("arm=" + json.dumps(shard(fast, tests, leave, 1, "fast")))


if __name__ == "__main__":
    main()
