# 轻简pdf转换器 / LightPDF

本地运行的 macOS 文档转 PDF 小工具，支持 Word、EPUB 和部分 CAJ/C8 文件。文档不会上传到转换服务器。

## 使用范围

- macOS 13 或以上；构建脚本分别生成 Apple Silicon（arm64）和 Intel（x86_64）版本。
- Word：调用本机 Pages，因此需安装 Pages。首次转换时可能需要允许控制 Pages。本次本机验证中自动打开样本发生 Pages 超时，尚未解决，不能将这条路径视为验证通过。详情见 [KNOWN_ISSUES.md](KNOWN_ISSUES.md)。字体差异也可能改变分页。
- EPUB：按 spine 顺序读取章节，由 WebKit 排版为 PDF。DRM 加密书籍不支持；特殊书籍版式需实际验证。
- CAJ：使用固定版本 caj2pdf-rust 0.8.1，附带可审查的 C8 字形兼容补丁。已增加大字号全角冒号与常规字号书名号支持；不保证所有 CAJ/C8 变体都可转换。
- 输出写入当前用户桌面的“PDF转换结果”；同名结果自动另存。原文件不改写，临时解包目录在每个任务结束后清理。

## 获取软件

正式版本安装包保存在 [Releases 发布页](https://github.com/lawyerjayd-dotcom/qingjian-pdf-converter/releases)。Apple 芯片选择 arm64，Intel 芯片选择 x86_64。

GitHub Actions 的 **Build macOS** 工作流会分别构建两种芯片的 ZIP 安装包。工作流成功后，在对应运行的 Artifacts 区域下载所需版本，解压后打开应用。也可以按下面步骤在本机构建。

这些构建使用临时签名，尚无 Apple Developer ID 签名与公证；系统可能要求通过“隐私与安全性”确认打开。请只运行来自可信源码及构建的版本，不关闭系统整体安全保护。

应用自带对应芯片的 Node.js，运行不依赖开发者电脑的目录，也不要求用户安装 Python、Rust 或 Node.js。Word 仍需要 Pages。

### CAJ 兼容资源

仓库及安装包不包含第三方专有字体。部分 C8/HN 文件首次转换时，会先询问是否从 npm 固定版本资源包下载约 31 MB 兼容资源。下载会核对 npm 完整性和资源 SHA-256，文件缓存在 `~/Library/Application Support/LightPDF/`；文档不会上传。下载后可离线转换。

转换组件源代码适用 MIT；兼容字体适用各自条款，不能把项目的 MIT 许可证理解为字体授权。见 [THIRD_PARTY.md](THIRD_PARTY.md)。

## 本地构建

开发机器需要 Xcode Command Line Tools、Git、Python 3.9+、Node.js 22+、npm、Rust 1.98.1。

```sh
xcode-select --install
rustup toolchain install 1.98.1 --profile minimal --target wasm32-unknown-unknown
npm ci --ignore-scripts --no-audit --no-fund
npm test
python3 scripts/build.py --arch arm64 --test-engine
# Intel 构建：
python3 scripts/build.py --arch x86_64 --test-engine
```

产物位于 `dist/<架构>/`。初次构建需要联网下载依赖和 Node.js；Rust 编译缓存位于用户缓存目录，Git 检出及下载过程目录自动清理。构建固定使用上游提交 `5d5b3e4c6d6a1014b9a5c0ed70b9ef30634728e5`，应用本仓库补丁后重新编译 WASM，不依赖无法追溯的预编译修补文件。

## 给接手 AI 的入口

先阅读 [AGENTS.md](AGENTS.md)，再看 `Sources/main.swift`、`Resources/`、`patches/c8-compatibility.patch` 和 `scripts/build.py`。所有依赖由锁文件、上游提交和补丁追溯。不要把真实论文、用户文档、凭据、本机绝对路径或转换结果提交到仓库。

本项目当前提供 macOS 原生界面。Windows/Linux 需要另行实现界面、Word 转换和打包，不能把 macOS 安装包直接用于这些系统。Node 转换脚本和 Rust C8 补丁可作为后续移植基础。

## 验证与限制

`npm test` 检查 EPUB 章节顺序、中文保留及路径越界；`--test-engine` 运行受补丁影响的上游字形回归测试。真实文档兼容性必须另用用户授权的本地样本验证，不能把单一成功样本推断为全格式兼容。此前 C8 六页文档已验证完整页数、逐页非空白字符计数及页面显示；该私人样本不随源码分发。

当前 EPUB 使用章节长页面切片，复杂跨页图片或表格可能需要改进。字体下载需要网络；CAJ 资源的分发条款没有被本项目的许可证替代。应用不提供 OCR、DRM 解密或 Windows/Linux 桌面安装包。

## 发布新版

在测试通过后创建并推送 `v` 开头的版本标签（例如 `v1.3.0`），两种架构都构建成功后会自动创建 GitHub Release 并附上安装包。普通代码更新只执行构建，不发布正式版。源码版本和安装包可通过标签对应。

开发时可用 `python3 scripts/build.py --arch arm64 --use-local-node` 暂时复用本机同架构 Node；这种本地开发构建的 Node 版本可能不同于正式 CI。正式发布固定下载并校验 Node.js 22.21.1。
