import {convert,inspect,loadModule,nodeWritableSink} from 'caj2pdf-rust/node';
import {createWriteStream} from 'node:fs';
import {open,unlink,copyFile,constants} from 'node:fs/promises';
import {finished} from 'node:stream/promises';
if(process.argv[2]==='--needs-fonts'){
 const info=await inspect(await loadModule(),process.argv[3]);console.log(['c8','hn','hn-b'].includes(info.format)?'yes':'no');process.exit(0);
}
const source=process.argv[2],destination=process.argv[3];
let output,info;
try {
 // Some .caj downloads are already PDFs. Preserve their original bytes.
 const file=await open(source,'r');const header=Buffer.alloc(5);await file.read(header,0,5,0);await file.close();
 if(header.toString()==='%PDF-'){await copyFile(source,destination,constants.COPYFILE_EXCL);console.log('PDF 封装，已直接保存。');}
 else {
  const wasm=await loadModule();info=await inspect(wasm,source);
  output=createWriteStream(destination,{flags:'wx'});
  output.on('error',()=>{});
  const options=['c8','hn'].includes(info.format)?{includeBookmarks:false}:{};
  const report=await convert(wasm,source,nodeWritableSink(output),options);
  output.end();await finished(output);
  if(report.pagesConverted!==info.pageCount || report.omittedPages?.length || BigInt(report.substitutedGlyphs??0)>0n){
   throw new Error(`完整性检查未通过：原文件 ${info.pageCount} 页，转换 ${report.pagesConverted} 页；存在漏页或替代字形时不保存结果。`);
  }
  console.log(JSON.stringify(report,(_,v)=>typeof v==='bigint'?v.toString():v));
 }
} catch(e){
 if(output){output.destroy();try {await finished(output)}catch{};await unlink(destination).catch(()=>{});}
 const raw=String(e.message ?? e);
 if(raw.includes('unverified large native glyph class')) {
  console.error(`此文件内部为 ${String(info?.format??'C8').toUpperCase()} 格式（${info?.pageCount??'未知'} 页）。转换组件遇到尚不支持的字形编码，已停止，未生成不完整的 PDF。这并不能证明原文件损坏。建议用官方 CAJViewer 打开后尝试打印为 PDF。\n技术详情：${raw}`);
 } else if(raw.includes('HNC8')||raw.includes('HN/C8')){
  console.error(`此 CAJ 文件的内部编码暂不兼容，转换已停止。可用官方 CAJViewer 尝试导出或打印为 PDF。\n技术详情：${raw}`);
 } else {console.error(`CAJ 转换失败：${raw}`);}
 process.exitCode=1;
}
