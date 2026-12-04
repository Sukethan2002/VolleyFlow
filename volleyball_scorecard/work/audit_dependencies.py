import json
import re
from pathlib import Path
from urllib.request import Request, urlopen

lock = Path('pubspec.lock').read_text(encoding='utf-8')
packages = []
for match in re.finditer(r'^  ([A-Za-z0-9_]+):\n(.*?)(?=^  [A-Za-z0-9_]+:|\Z)', lock, re.M | re.S):
    name, body = match.groups()
    if 'source: hosted' not in body:
        continue
    version = re.search(r'^    version: "([^"]+)"', body, re.M).group(1)
    packages.append({'name': name, 'version': version})

queries = [{'package': {'name': p['name'], 'ecosystem': 'Pub'}, 'version': p['version']} for p in packages]
found = [set() for _ in queries]
pending = list(enumerate(queries))
rounds = 0
while pending:
    rounds += 1
    if rounds > 20:
        raise RuntimeError('OSV pagination did not finish; audit is incomplete.')
    request = Request('https://api.osv.dev/v1/querybatch', data=json.dumps({'queries': [q for _, q in pending]}).encode(),
                      headers={'Content-Type': 'application/json'}, method='POST')
    with urlopen(request, timeout=40) as response:
        results = json.load(response)['results']
    if len(results) != len(pending):
        raise RuntimeError('Incomplete OSV response.')
    next_page = []
    for (index, query), result in zip(pending, results):
        found[index].update(v['id'] for v in result.get('vulns', []))
        if result.get('next_page_token'):
            next_page.append((index, {**query, 'page_token': result['next_page_token']}))
    pending = next_page

report = {'source': 'https://api.osv.dev/v1/querybatch', 'ecosystem': 'Pub', 'packagesChecked': len(packages),
          'packages': [{**p, 'advisories': sorted(ids)} for p, ids in zip(packages, found)]}
Path('work/osv-audit.json').write_text(json.dumps(report, indent=2), encoding='utf-8')
affected = [p for p in report['packages'] if p['advisories']]
print(json.dumps({'packagesChecked': len(packages), 'affected': affected}))
