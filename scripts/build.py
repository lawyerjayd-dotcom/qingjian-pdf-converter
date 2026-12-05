#!/usr/bin/env python3
"""Build a portable macOS bundle; intermediate files live in a temporary folder."""
import argparse, hashlib, json, os, pathlib, plistlib, shutil, subprocess, tarfile, tempfile, urllib.request
ROOT=pathlib.Path(__file__).resolve().parent.parent
UPSTREAM='5d5b3e4c6d6a1014b9a5c0ed70b9ef30634728e5'
def run(*args,cwd=ROOT,env=None):subprocess.run(args,cwd=cwd,env=env,check=True)
def build():
 p=argparse.ArgumentParser();p.add_argument('--arch',choices=['arm64','x86_64'],default=os.uname().machine);p.add_argument('--test-engine',action='store_true');p.add_argument('--use-local-node',action='store_true',help='Development only: use installed Node of the same architecture');a=p.parse_args()
 arch=a.arch;nodearch={'arm64':'arm64','x86_64':'x64'}[arch];version='22.21.1'
 run('npm','ci','--ignore-scripts','--no-audit','--no-fund')
 out=ROOT/'dist'/arch;out.mkdir(parents=True,exist_ok=True);app=out/'轻简pdf转换器.app'
 if app.exists():shutil.rmtree(app)
 res=app/'Contents/Resources';exe=app/'Contents/MacOS';res.mkdir(parents=True);exe.mkdir()
 for name in ['caj.mjs','epub.mjs','prepare-fonts.mjs']:shutil.copy2(ROOT/'Resources'/name,res/name)
 shutil.copytree(ROOT/'node_modules',res/'node_modules',ignore=shutil.ignore_patterns('caj2pdf-fonts-v1.bin'))
 glue=res/'node_modules/caj2pdf-rust/internal/bundled-fonts.mjs';s=glue.read_text();needle='const packUrl = new URL("../caj2pdf-fonts-v1.bin", import.meta.url);';assert needle in s
 glue.write_text('import {pathToFileURL} from \"node:url\";\n'+s.replace(needle,'const packUrl = process.env.LIGHTPDF_FONTPACK ? pathToFileURL(process.env.LIGHTPDF_FONTPACK) : new URL("../caj2pdf-fonts-v1.bin", import.meta.url);'))
 lock=json.loads((ROOT/'package-lock.json').read_text())['packages']['node_modules/caj2pdf-rust'];(res/'vendor-lock.json').write_text(json.dumps({'url':lock['resolved'],'integrity':lock['integrity']}))
 with tempfile.TemporaryDirectory(prefix='lightpdf-build-') as tmp:
  tmp=pathlib.Path(tmp);repo=tmp/'engine';run('git','clone','--quiet','https://github.com/rwv/caj2pdf-rust.git',str(repo));run('git','checkout','--quiet',UPSTREAM,cwd=repo);run('git','apply',str(ROOT/'patches/c8-compatibility.patch'),cwd=repo)
  env=os.environ.copy();env['CARGO_TARGET_DIR']=str(pathlib.Path.home()/'Library/Caches/LightPDF/rust-target')
  if a.test_engine:run('cargo','test','--locked','-p','caj2pdf-core','--lib','hnc8::native_page::tests',cwd=repo,env=env)
  run('cargo','build','--locked','--release','--all-features','-p','caj2pdf-wasm','--target','wasm32-unknown-unknown',cwd=repo,env=env)
  shutil.copy2(pathlib.Path(env['CARGO_TARGET_DIR'])/'wasm32-unknown-unknown/release/caj2pdf_wasm.wasm',res/'node_modules/caj2pdf-rust/caj2pdf_wasm.wasm')
  if a.use_local_node:
   if arch!=os.uname().machine:raise RuntimeError('Local Node architecture differs from target')
   node=pathlib.Path(shutil.which('node')).resolve();(res/'runtime').mkdir();shutil.copy2(node,res/'runtime/node');license=node.parent.parent/'LICENSE'
   if not license.exists():raise RuntimeError('Local Node LICENSE missing')
   shutil.copy2(license,res/'runtime/NODE-LICENSE')
  else:
   name=f'node-v{version}-darwin-{nodearch}.tar.gz';base=f'https://nodejs.org/dist/v{version}/';archive=tmp/name;run('curl','--fail','--location','--retry','3','--max-time','180','--output',str(archive),base+name);data=archive.read_bytes();checks=subprocess.check_output(['curl','--fail','--location','--retry','3','--max-time','45',base+'SHASUMS256.txt'],text=True);expected=next(line.split()[0] for line in checks.splitlines() if line.split()[-1]==name)
   if hashlib.sha256(data).hexdigest()!=expected:raise RuntimeError('Node checksum mismatch')
   archive=tmp/name;archive.write_bytes(data)
   with tarfile.open(archive) as tar:
    prefix=name.removesuffix('.tar.gz');(res/'runtime').mkdir()
    for member,dest in [(prefix+'/bin/node',res/'runtime/node'),(prefix+'/LICENSE',res/'runtime/NODE-LICENSE')]:dest.write_bytes(tar.extractfile(member).read())
   (res/'runtime/node').chmod(0o755)
 info=plistlib.loads((ROOT/'Resources/Info.plist').read_bytes());info.update(CFBundleShortVersionString='1.3.0',CFBundleVersion='4',LSMinimumSystemVersion='13.0');(app/'Contents/Info.plist').write_bytes(plistlib.dumps(info));shutil.copy2(ROOT/'assets/AppIcon.icns',res/'AppIcon.icns')
 run('swiftc','-O','-target',f'{arch}-apple-macosx13.0',str(ROOT/'Sources/main.swift'),'-o',str(exe/'LightPDF'),'-framework','Cocoa','-framework','WebKit','-framework','PDFKit')
 run('codesign','--force','--deep','--sign','-',str(app));run('codesign','--verify','--deep','--strict',str(app))
 run('ditto','-c','-k','--keepParent',str(app),str(out/f'LightPDF-macOS-{arch}.zip'))
 print(app)
if __name__=='__main__':build()
