"""Measure tama new against disposable stores. Run after make."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from time import gmtime, monotonic, sleep, strftime, time
import re

TAMA = Path(__file__).resolve().parents[1] / 'build/tama'


def trial(mode, count):
    with TemporaryDirectory() as root:
        run([TAMA, 'init'], cwd=root, check=True, capture_output=True)
        store = Path(root) / 'tasks'
        expected = {}
        if mode == 'occupied':
            sleep(1.05 - time() % 1)
            seed = run([TAMA, 'new', 'seed'], cwd=root, check=True,
                       capture_output=True, text=True)
            path = Path(root) / seed.stdout.strip()
            expected[path] = path.read_bytes()
            assert path.parent.name == strftime('%Y%m%d-%H%M%S', gmtime())

        def create(i):
            start = monotonic()
            result = run([TAMA, 'new', f'trial-{i}'], cwd=root,
                         text=True, capture_output=True)
            return result, monotonic() - start

        start = monotonic()
        with ThreadPoolExecutor(count if mode == 'parallel' else 1) as pool:
            results = list(pool.map(create, range(count)))
        elapsed = monotonic() - start
        for i, (result, _) in enumerate(results):
            if result.returncode:
                print('error', result.returncode, result.stderr.strip())
                continue
            assert re.fullmatch(r'tasks/[0-9]{8}-[0-9]{6}/TASK.md\n', result.stdout)
            path = Path(root) / result.stdout.strip()
            assert path not in expected
            expected[path] = (f'# trial-{i}\n\n- STATUS: OPEN\n'
                              '- PRIORITY: 100\n- TAGS:\n').encode()
        assert {p: p.read_bytes() for p in store.glob('*/TASK.md')} == expected
        assert {p for p in store.iterdir() if p.is_dir()} == {p.parent for p in expected}
        print(mode, round(elapsed, 4), [(r.returncode, round(t, 4)) for r, t in results])


for scenario, size in [('single', 1), ('serial', 4), ('parallel', 6), ('occupied', 1)]:
    for _ in range(3):
        trial(scenario, size)
