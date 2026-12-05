import Cocoa
import WebKit
import PDFKit
import UniformTypeIdentifiers

func run(_ exe:String,_ args:[String]) throws -> String {
 let p=Process();p.executableURL=URL(fileURLWithPath:exe);p.arguments=args
 p.environment = ProcessInfo.processInfo.environment.merging(["LIGHTPDF_FONTPACK":FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/LightPDF/caj2pdf-fonts-v1.bin").path]) {_,new in new}
 let pipe=Pipe();p.standardOutput=pipe;p.standardError=pipe
 try p.run();let data=pipe.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit()
 let s=String(data:data,encoding:.utf8) ?? ""
 if p.terminationStatus != 0 {throw NSError(domain:"转换",code:1,userInfo:[NSLocalizedDescriptionKey:s])};return s
}
class App:NSObject,NSApplicationDelegate,WKNavigationDelegate {
 var window:NSWindow!;var log:NSTextView!;var button:NSButton!;var web:WKWebView!;var loaded:CheckedContinuation<Void,Error>?
 let fm=FileManager.default
 var resources:URL {Bundle.main.resourceURL!}
 func applicationDidFinishLaunching(_ n:Notification){
 let menu=NSMenu();let root=NSMenuItem();menu.addItem(root);let appMenu=NSMenu();appMenu.addItem(withTitle:"退出轻简pdf转换器",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q");root.submenu=appMenu;NSApp.mainMenu=menu

 window=NSWindow(contentRect:NSRect(x:0,y:0,width:650,height:450),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false);window.title="轻简pdf转换器";window.center()
 let title=NSTextField(labelWithString:"Word · EPUB · CAJ → PDF");title.font = .systemFont(ofSize:24,weight:.semibold);title.frame=NSRect(x:28,y:384,width:590,height:34);window.contentView!.addSubview(title)
 let sub=NSTextField(wrappingLabelWithString:"本地转换 · 支持多选 · 输出到桌面「PDF转换结果」\nWord 使用 Pages；EPUB 按章节重新分页；CAJ 部分变体可能失败。");sub.frame=NSRect(x:28,y:322,width:590,height:52);window.contentView!.addSubview(sub)
 button=NSButton(title:"选择文件并转换…",target:self,action:#selector(choose));button.bezelStyle = .rounded;button.frame=NSRect(x:25,y:268,width:180,height:36);window.contentView!.addSubview(button)
 let reveal=NSButton(title:"打开结果文件夹",target:self,action:#selector(show));reveal.bezelStyle = .rounded;reveal.frame=NSRect(x:220,y:268,width:170,height:36);window.contentView!.addSubview(reveal)
 let scroll=NSScrollView(frame:NSRect(x:28,y:25,width:594,height:225));scroll.hasVerticalScroller=true;log=NSTextView(frame:scroll.bounds);log.isEditable=false;log.font = .systemFont(ofSize:13);scroll.documentView=log;window.contentView!.addSubview(scroll)
 web=WKWebView(frame:NSRect(x:0,y:0,width:720,height:960));web.navigationDelegate=self
 window.makeKeyAndOrderFront(nil);NSApp.activate(ignoringOtherApps:true)
 if CommandLine.arguments.count>1 {Task {await convert(CommandLine.arguments.dropFirst().map{URL(fileURLWithPath:$0)});print(log.string);NSApp.terminate(nil)}}
 }
 var output:URL {if let test=ProcessInfo.processInfo.environment["LIGHTPDF_OUTPUT_DIR"] {return URL(fileURLWithPath:test)};return fm.homeDirectoryForCurrentUser.appendingPathComponent("Desktop/PDF转换结果")}
 func say(_ s:String){log.string += s+"\n";log.scrollToEndOfDocument(nil)}
 @objc func show(){try? fm.createDirectory(at:output,withIntermediateDirectories:true);NSWorkspace.shared.open(output)}
 @objc func choose(){let p=NSOpenPanel();p.allowsMultipleSelection=true;p.canChooseDirectories=false;p.allowedContentTypes=["doc","docx","epub","caj"].compactMap{UTType(filenameExtension:$0)};if p.runModal() == .OK {Task {await convert(p.urls)}}}
 func webView(_ w:WKWebView,didFinish n:WKNavigation!){loaded?.resume();loaded=nil}
 func webView(_ w:WKWebView,didFail n:WKNavigation!,withError e:Error){loaded?.resume(throwing:e);loaded=nil}
 func webView(_ w:WKWebView,didFailProvisionalNavigation n:WKNavigation!,withError e:Error){loaded?.resume(throwing:e);loaded=nil}
 func load(_ url:URL,_ root:URL) async throws {try await withCheckedThrowingContinuation {c in loaded=c;web.loadFileURL(url,allowingReadAccessTo:root)}}
 func convert(_ files:[URL]) async {
 button.isEnabled=false;defer{button.isEnabled=true};
 let rules:WKContentRuleList? = await withCheckedContinuation {c in WKContentRuleListStore.default().compileContentRuleList(forIdentifier:"offline",encodedContentRuleList:"[{\"trigger\":{\"url-filter\":\"^https?://\"},\"action\":{\"type\":\"block\"}}]") {r,e in c.resume(returning:r)}}
 guard let rules=rules else {say("无法启用离线保护，转换已停止。");return};web.configuration.userContentController.add(rules)
try? fm.createDirectory(at:output,withIntermediateDirectories:true)
 for input in files {
 say("正在转换："+input.lastPathComponent)
 let res=resources
 let temp=fm.temporaryDirectory.appendingPathComponent(UUID().uuidString);try? fm.createDirectory(at:temp,withIntermediateDirectories:true)
 defer{try? fm.removeItem(at:temp)}
 let dest=temp.appendingPathComponent("result.pdf")
 do {
 switch input.pathExtension.lowercased(){
 case "doc","docx":
 let script="""
 on run argv
 tell application "Pages"
 set oldIDs to id of every document
open (POSIX file (item 1 of argv))
set d to missing value
repeat 120 times
repeat with candidate in documents
if (name of candidate is (item 3 of argv)) or (name of candidate is (item 4 of argv)) then
set d to candidate
exit repeat
end if
end repeat
if d is not missing value then exit repeat
delay 0.5
end repeat
if d is missing value then error "Pages 未能打开文档，请先用 Pages 检查该文件。"
set wasOpen to (id of d is in oldIDs)
 try
 export d to (POSIX file (item 2 of argv)) as PDF
 on error msg number num
 if not wasOpen then close d saving no
 error msg number num
 end try
 if not wasOpen then close d saving no
 end tell
 end run
"""
 _ = try await Task.detached {try run("/usr/bin/osascript",["-e",script,input.path,dest.path,input.lastPathComponent,input.deletingPathExtension().lastPathComponent])}.value
 case "caj":
 let node=res.appendingPathComponent("runtime/node").path
 let needs = try await Task.detached {try run(node,[res.appendingPathComponent("caj.mjs").path,"--needs-fonts",input.path])}.value
 let cache=fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/LightPDF/caj2pdf-fonts-v1.bin")
 if needs.trimmingCharacters(in:.whitespacesAndNewlines)=="yes" && !fm.fileExists(atPath:cache.path) {
 let alert=NSAlert();alert.messageText="下载 CAJ 兼容资源";alert.informativeText="首次处理此类文件需从 npm 下载约 31 MB 第三方兼容资源。文档不会上传；资源缓存后可离线使用。第三方字体适用其各自使用条款。";alert.addButton(withTitle:"下载并继续");alert.addButton(withTitle:"取消")
 guard alert.runModal() == .alertFirstButtonReturn else {say("已取消该文件。");continue}
 _ = try await Task.detached {try run(node,[res.appendingPathComponent("prepare-fonts.mjs").path,cache.path])}.value
 }
 _ = try await Task.detached {try run(node,[res.appendingPathComponent("caj.mjs").path,input.path,dest.path])}.value
 case "epub":
 _ = try await Task.detached {try run(res.appendingPathComponent("runtime/node").path,[res.appendingPathComponent("epub.mjs").path,input.path,temp.path])}.value
 let paths=try String(contentsOf:temp.appendingPathComponent("chapters.txt"),encoding:.utf8).split(separator:"\n")
 let merged=PDFDocument()
 for (i,path) in paths.enumerated(){
 try await load(temp.appendingPathComponent(String(path)),temp)
 try await Task.sleep(nanoseconds:300_000_000)
 let chapter=temp.appendingPathComponent("chapter-\(i).pdf")
 let height = try await web.evaluateJavaScript("Math.max(document.body.scrollHeight,document.documentElement.scrollHeight)") as? Double ?? 960
 let cfg=WKPDFConfiguration();cfg.rect=CGRect(x:0,y:0,width:720,height:height)
 let data = try await web.pdf(configuration:cfg)
 guard let source=CGDataProvider(data:data as CFData),let longPDF=CGPDFDocument(source),let page=longPDF.page(at:1) else {throw NSError(domain:"EPUB",code:1)}
 let bounds=page.getBoxRect(.mediaBox);let scale:CGFloat=523/bounds.width;let segment:CGFloat=770/scale
 let buffer=NSMutableData();let consumer=CGDataConsumer(data:buffer as CFMutableData)!;var paper=CGRect(x:0,y:0,width:595,height:842);let ctx=CGContext(consumer:consumer,mediaBox:&paper,nil)!
 let lines = (try? await web.evaluateJavaScript("""
(()=>{let a=[],w=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);while(w.nextNode()){let r=document.createRange();r.selectNodeContents(w.currentNode);for(let b of r.getClientRects())if(b.height>0)a.push([b.top+scrollY,b.bottom+scrollY]);}return a;})()
""")) as? [[Double]] ?? []
 var cuts:[CGFloat]=[0];var top:CGFloat=0
 while top < bounds.height {var end=min(top+segment,bounds.height);if end<bounds.height {for _ in 0..<40 {let crossing=lines.filter{CGFloat($0[0]) < end && CGFloat($0[1]) > end};guard let previous=crossing.map({CGFloat($0[0])}).min(),previous>top+segment*0.5 else {break};end=previous-0.5}};if end<=top {end=min(top+segment,bounds.height)};cuts.append(end);top=end}
 for k in 0..<(cuts.count-1) {ctx.beginPDFPage(nil);ctx.saveGState();ctx.clip(to:CGRect(x:36,y:806-(cuts[k+1]-cuts[k])*scale,width:523,height:(cuts[k+1]-cuts[k])*scale));ctx.translateBy(x:36,y:842-36-bounds.height*scale+cuts[k]*scale);ctx.scaleBy(x:scale,y:scale);ctx.drawPDFPage(page);ctx.restoreGState();ctx.endPDFPage()};ctx.closePDF()
 try (buffer as Data).write(to:chapter)
 guard let pdf=PDFDocument(url:chapter),pdf.pageCount>0 else {throw NSError(domain:"EPUB",code:1)}
 for j in 0..<pdf.pageCount {merged.insert(pdf.page(at:j)!,at:merged.pageCount)}
 }
 guard merged.pageCount>0,merged.write(to:dest) else {throw NSError(domain:"EPUB",code:2,userInfo:[NSLocalizedDescriptionKey:"没有可转换的章节"])}
 default:continue
 }
 guard let pdf=PDFDocument(url:dest),pdf.pageCount>0 else {throw NSError(domain:"PDF",code:1,userInfo:[NSLocalizedDescriptionKey:"输出不是有效 PDF"])}
 var target=output.appendingPathComponent(input.deletingPathExtension().lastPathComponent+".pdf");var index=2
 while fm.fileExists(atPath:target.path){target=output.appendingPathComponent(input.deletingPathExtension().lastPathComponent+" (\(index)).pdf");index+=1}
 try fm.moveItem(at:dest,to:target);say("✓ \(target.lastPathComponent)（\(pdf.pageCount) 页）")
 } catch {say("✗ \(input.lastPathComponent)：\(error.localizedDescription.prefix(1200))")}
 }
 say("处理结束。原文件保留，已有结果不会覆盖。")
 }
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{true}
}
let app=NSApplication.shared;app.setActivationPolicy(.regular);let delegate=App();app.delegate=delegate;app.run()
