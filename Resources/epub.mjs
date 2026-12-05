import {readFile,mkdir,writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {realpathSync} from 'node:fs';
import {unzipSync} from 'fflate';
import {XMLParser} from 'fast-xml-parser';
export function safePath(root,name){
 const p=path.resolve(root,name);
 if(!p.startsWith(path.resolve(root)+path.sep))throw new Error('EPUB 路径越界');
 return p;
}
export async function unpack(source,destination){
 const zip=await readFile(source);if(zip.length>128*1024*1024)throw new Error('EPUB 压缩包过大');
 let total=0;
 const entries=unzipSync(zip,{filter:f=>{safePath(destination,f.name);total+=f.originalSize;if(f.originalSize>100*1024*1024||total>512*1024*1024)throw new Error('EPUB 解压体积过大');return true;}});
 for(const [name,data] of Object.entries(entries)){if(name.endsWith('/'))continue;const p=safePath(destination,name);await mkdir(path.dirname(p),{recursive:true});await writeFile(p,data);}
 const parser=new XMLParser({ignoreAttributes:false,attributeNamePrefix:'',removeNSPrefix:true,processEntities:false});
 const container=parser.parse(await readFile(safePath(destination,'META-INF/container.xml'),'utf8'));
 const array=x=>Array.isArray(x)?x:[x];const opf=array(container.container.rootfiles.rootfile)[0]['full-path'];
 const book=parser.parse(await readFile(safePath(destination,opf),'utf8')).package;
 const items=new Map(array(book.manifest.item).map(i=>[i.id,i.href]));
 const chapters=array(book.spine.itemref).map(i=>{const href=items.get(i.idref);if(!href)throw new Error('EPUB 章节引用缺失');const n=path.posix.join(path.posix.dirname(opf),decodeURIComponent(href.split('#')[0]));safePath(destination,n);return n;});
 if(!chapters.length)throw new Error('EPUB 没有章节');
 await writeFile(path.join(destination,'chapters.txt'),chapters.join('\n'));
}
if(process.argv[1] && realpathSync(process.argv[1])===realpathSync(fileURLToPath(import.meta.url))){try{await unpack(process.argv[2],process.argv[3]);}catch(e){console.error(e.message);process.exitCode=1;}}
