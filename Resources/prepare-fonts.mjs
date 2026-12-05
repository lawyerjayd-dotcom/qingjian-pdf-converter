import {readFile,mkdir,writeFile,rename} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {gunzipSync} from 'node:zlib';
import path from 'node:path';
import {FONT_PACK} from './node_modules/caj2pdf-rust/internal/font-pack.mjs';
const target=process.argv[2];
try{
 const lock=JSON.parse(await readFile(new URL('./vendor-lock.json',import.meta.url),'utf8'));
 const response=await fetch(lock.url,{signal:AbortSignal.timeout(90000)});if(!response.ok)throw new Error('资源下载失败');
 const parts=[];let size=0;for await(const part of response.body){size+=part.length;if(size>40*1024*1024)throw new Error('资源包超过上限');parts.push(part);}
 const archive=Buffer.concat(parts);const digest='sha512-'+createHash('sha512').update(archive).digest('base64');if(digest!==lock.integrity)throw new Error('资源包校验失败');
 const tar=gunzipSync(archive,{maxOutputLength:90*1024*1024});let found;
 for(let at=0;at+512<=tar.length;){const name=tar.subarray(at,at+100).toString().replace(/\0.*$/s,'');const n=parseInt(tar.subarray(at+124,at+136).toString().replace(/\0.*$/s,'').trim()||'0',8);if(!Number.isFinite(n)||n<0||at+512+n>tar.length)throw new Error('资源包结构异常');if(name==='package/caj2pdf-fonts-v1.bin'){found=tar.subarray(at+512,at+512+n);break;}at+=512+Math.ceil(n/512)*512;}
 if(!found||found.length!==FONT_PACK.size||createHash('sha256').update(found).digest('hex')!==FONT_PACK.sha256)throw new Error('字体资源校验失败');
 await mkdir(path.dirname(target),{recursive:true});const temp=target+'.'+process.pid+'.tmp';await writeFile(temp,found,{flag:'wx'});await rename(temp,target);console.log('兼容资源已缓存');
}catch(e){console.error(e.message);process.exitCode=1;}
