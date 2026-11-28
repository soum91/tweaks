"""Register the verified local package without dropping existing catalog sources."""
import json,pathlib,subprocess
root=pathlib.Path(__file__).resolve().parents[3]
version=next(x.split(': ',1)[1] for x in (root/'projects/luminaod/packaging/control').read_text().splitlines() if x.startswith('Version:'))
path=root/f'sileo/local/com.soum91.luminaod_{version}_iphoneos-arm64.deb'
subprocess.run(['python3',str(pathlib.Path(__file__).with_name('validate.py')),str(path)],check=True)
file=root/'sileo/sources.json'; config=json.loads(file.read_text())
entry={'name':'LuminAOD','local_deb':str(path.relative_to(root)),'packages':['com.soum91.luminaod']}
for i, source in enumerate(config['sources']):
 if 'com.soum91.luminaod' in source['packages']:
  config['sources'][i]=entry; break
else: config['sources'].append(entry)
file.write_text(json.dumps(config,indent=2)+'\n')
