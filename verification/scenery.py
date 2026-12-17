"""Offline regression test for the 32 compiled landscapes (see tools/requirements.txt)."""
import hashlib
import json
from pathlib import Path
import struct

import zstandard


MESHES = Path(__file__).resolve().parents[1] / 'game' / 'meshes'
# Fingerprints of the original 0.3.0 race lines and gameplay features, in route order.
ALIGNMENT = '46aaf076005b5e66c105562d5b63277634cfd41a265c9f621ab8c1fdc9b99f7d'
FEATURES = '053ac1959b229e4ada294f2e8381f767aecc17308a7416561cdfb8ac92479cf3'


def read(name):
    data = (MESHES / (name + '.ride')).read_bytes()
    if data[:4] == b'FTZ3':
        length, = struct.unpack_from('<I', data, 4)
        assert 0 < length < 67108864, name
        data = zstandard.ZstdDecompressor().decompress(data[8:], max_output_size=length)
        assert len(data) == length, name
    assert data[:4] == b'FTR2', name
    size, = struct.unpack_from('<I', data, 4)
    return json.loads(data[8:8+size]), data


def verify():
    alignment = hashlib.sha256()
    features = hashlib.sha256()
    near = far = small = 0
    for route in range(32):
        suffix = '_%02d' % (route+1) if route else ''
        ridge, data = read('ridge' + suffix)
        trees, _ = read('trees' + suffix)
        zone = route // 8
        assert ridge['data']['route'] == route
        assert ridge['arrays'] == {'alignment': [5089, 18]}
        alignment.update(data[-5089*18*4:])
        features.update(json.dumps(ridge['data'], sort_keys=True, separators=(',', ':')).encode())
        hills = []
        basins = []
        for key, section, tier, shadow in ridge['direct']:
            if key.startswith('hill'):
                assert tier == 4 and not shadow
                hills.append(section)
            if key.startswith('basin'):
                assert tier == 5 and not shadow
                assert {s[0] for s in ridge['meshes'][key]} == {'lake', 'foothill'}
                basins.append(section)
        assert sorted(hills) == list(range(-1, 52))
        # No gaps in the streamed bank between the start and finish.
        assert sorted(basins) == list(range(-9, 68, 8))
        landmark = ('chalet', 'beacon', 'chalet', 'tor')[zone]
        assert any(k.startswith(landmark) and tier == 5 and count > 0
                   for k, _, tier, _, count in ridge['mm']), route
        # Guard against accidentally shipping the original dense trees*.ride.
        counts = [0, 0, 0]
        for k, _, _, _, count in trees['mm']:
            if k.startswith('fir'):
                counts[0 if int(k[-1]) < 4 else 1] += count
            if k.startswith('far'):
                counts[2] += count
        assert sum(counts) <= (4600, 640, 1950, 0)[zone], (route, counts)
        if zone != 3:
            assert min(counts) > 0, (route, counts)
        near += counts[0]
        small += counts[1]
        far += counts[2]
    assert alignment.hexdigest() == ALIGNMENT, 'Changed race alignment'
    assert features.hexdigest() == FEATURES, 'Changed race features'
    print(f'SCENERY TEST: 32 landscapes | {near} tall firs, {small} saplings, '
          f'{far} distant trees | gameplay data unchanged')


if __name__ == '__main__':
    verify()
