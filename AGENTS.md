# AGENTS.md

这份说明给在 MineruPress 仓库中协作的 coding agent 使用。目标不是记录某个开发者的本地习惯，而是帮助 agent 正确支持两类任务：

- 使用者：安装 MineruPress，创建图书工作区，把 MinerU 结果导出成 MkDocs Material 站点。
- 贡献者：修改 MineruPress 工具链、文档、模板、测试、发布流程。

## 项目定位

MineruPress 是通用的 `MinerU -> Markdown -> MkDocs Material` 图书发布工具链。

核心流程：

1. 从 `book.yml` 读取图书配置、来源模式、逻辑分册 UID、章节边界、插件列表和可选部署配置。
2. 按 `source` 准备或读取 MinerU 输出。
3. 从 `resources/mineru/` 下读取 `*_content_list.json` 和图片；同一个逻辑 UID 可以对应多个拆分 part。
4. 按章节边界导出 Markdown 到 `docs/chapters/`，图片复制到 `docs/images/`。
5. 可选插件处理图片、文本、整章后处理和导出完成后的部署。

## 正确使用工作流

普通用户优先使用发布包，不需要 clone 工具链仓库：

```bash
pip install "minerupress[all]"
pip install mkdocs mkdocs-material
minerupress init my-book
cd my-book
```

每个图书工作区只选择一种来源模式：

- `uploaded_result`：已有 MinerU 解析结果。模板默认模式，把结果放到 `resources/mineru/` 后运行 `minerupress export book.yml`。
- `official_api`：从 PDF 走 MinerU 官方 API。配置 `api.sources` 和 `MINERU_API_TOKEN` 后运行 `minerupress fetch book.yml`。
- `local_toolchain`：调用用户单独安装的本地 `mineru` CLI。配置 `local_toolchain.sources` 后运行 `minerupress fetch book.yml`。

`local_toolchain` 是外部可选能力。MineruPress 不内置 MinerU，也不应把 MinerU 作为强依赖；安装方式和 CLI 参数以 MinerU 官方文档为准。

稳定跑书通常分两轮：

1. 准备来源，拿到 `resources/mineru/`。
2. 运行 `minerupress headings resources/mineru --volume-uid <uid> --format yaml --body-only`，根据真实标题结构修 `chapters`。
3. 运行 `minerupress export book.yml`。
4. 运行 `mkdocs build --strict`。
5. 需要留痕时运行 `minerupress fingerprint --docs-dir docs --out reports/fingerprints.json`。

## 贡献者工作流

只有在修改 MineruPress 自身时才使用源码安装：

```bash
git clone https://github.com/aronnaxlin/minerupress.git
cd minerupress
pip install -e ".[dev]"
```

修改后至少运行：

```bash
python -m compileall minerupress
pytest
```

如果本地没有测试依赖，至少运行 `python -m compileall minerupress`，并在交付说明中明确说明哪些验证没有执行。

## Git 版本管理与自动提交

- 默认由 agent 自动管理本地 Git 版本。完成用户要求的修改并通过相应验证后，主动整理变更、暂存并创建提交，无需再次询问是否提交；用户明确要求暂不提交时遵从用户要求。
- 开始任务时检查 `git status` 和已有差异，识别用户或其他任务留下的修改。仅提交当前任务及用户明确授权整理的内容，不覆盖、丢弃或擅自并入无关修改。
- 提交前检查差异、暂存文件清单及 `git diff --cached --check`，按变更范围完成构建、测试或页面检查。验证失败时先修复；无法完成时说明原因，不把未通过验证的工作描述为已完成。
- 按完整且可审阅的工作单元提交，使用简明中文说明修改目的。避免为无实质内容的变更创建空提交，也不在每次编辑后零碎提交。
- 清理当前任务产生且已确认可再生成的临时文件，例如 `course/mkdocs_*/`、临时构建副本和校对脚本，并维护正确的 `.gitignore`。删除前确认实际路径和用途；仍在使用的预览目录可保留在忽略范围内。
- `.env`、密钥、访问令牌、缓存、构建产物及临时报告不进入提交。本仓库已明确维护的 `course/` 图书正文、原始讲义和必要资源，按现有追踪与忽略规则保留。
- 使用已配置的 Git 提交者身份，不从历史提交猜测或借用其他人的身份；确实缺失时向用户索取。
- 默认使用普通提交保留历史；未经用户明确要求，不执行强制推送、重写历史、破坏性重置或丢弃用户修改。发布版本号、标签与发行包仅在发布任务明确需要时更新，不为普通内容修改自动升级包版本。
- 自动提交仅指本地版本留痕。推送远程、发布或部署需要用户明确授权，并遵守本文件中本地预览确认后才能部署的要求。
- 交付时报告提交短哈希、验证结果和工作区状态；如有未提交内容，说明保留原因。没有实际变更时不创建提交。

## 主要目录

- `minerupress/`：Python 包源码。
- `minerupress/core.py`：导出引擎，负责分册发现、章节边界查找、item 转 Markdown、图片复制和插件 hook。
- `minerupress/loader.py`：解析 `book.yml`，组装 `BookConfig`、插件实例和 `SourceConfig`。
- `minerupress/cli.py`：统一 CLI 入口，支持 `minerupress init|export|fetch|headings|fingerprint`，并兼容旧命令。
- `minerupress/api_client.py`：MinerU API 客户端，包含上传、轮询、下载和 PDF 分片。
- `minerupress/fingerprint.py`：对 `docs/` 下 Markdown 生成 SHA-256 指纹并输出差异。
- `minerupress/plugins/`：内置插件和 `ExportPlugin` 基类。
- `book_template/`：仓库内的新书模板副本。
- `minerupress/book_template/`：随 PyPI 包发布的模板副本，供 `minerupress init` 复制。
- `docs/`：项目文档，不是某一本书的生成目录。
- `skills/minerupress/`：给外部 AI agent 安装的 MineruPress Skill。

## 仓库边界

这个仓库是工具链。真实图书工作区、源 PDF、MinerU 输出、站点构建结果和敏感配置不要提交进工具链仓库，除非用户明确要求维护的是某个独立图书仓库。

通常不要提交：

- `.env`
- `resources/`
- `site/`
- `reports/`
- `.wrangler/`
- 临时图书运行目录

注意：项目文档使用的 `docs/` 是仓库文档目录；新书工作区中的 `docs/` 是生成/维护站点内容的目录。不要把两者混淆。

## `book.yml` 约定

关键字段：

- `source`：`uploaded_result`、`official_api` 或 `local_toolchain`。
- `mineru_root`：MinerU 输出根目录，默认 `resources/mineru`。
- `docs_out`：MkDocs 文档目录，默认 `docs`。
- `volume_uid`：顶层默认逻辑分册 UID。章节不写 `volume_uid` 时继承它。
- `toc_max_page`：查找每个逻辑 UID 的第一个章节边界时跳过的目录页阈值；`0` 表示不跳过。
- `allow_missing_boundaries`：默认 `false`。严格模式下任一章节边界缺失会失败。
- `plugins`：内置插件名或自定义插件 dotted import 路径。
- `chapters`：章节列表，必须包含 `slug` 和 `title`。

`volume_uid` 是 MinerU 输出目录名的可匹配前缀，不一定是完整 UUID。单 PDF 自动拆分后会形成 `volume_uid_part1`、`volume_uid_part2` 等目录，章节仍使用同一个逻辑 `volume_uid`。

章节边界优先从 `title` 自动推导；只有 MinerU 标题异常、目录页抢先命中或存在歧义时，再写 `aliases`、`start_pattern` 或 `start_patterns`。

所有相对路径按 `book.yml` 所在目录解析，不依赖调用命令时的当前工作目录。

## 插件开发约定

插件继承 `minerupress.plugins.base.ExportPlugin`，按需覆盖：

- `on_image(item, img_path) -> bool`：返回 `False` 丢弃图片。
- `on_text(item, text) -> str`：处理文本、caption、alt 等。
- `on_chapter_done(slug, lines) -> list[str]`：整章后处理。
- `on_export_done(docs_out) -> None`：导出完成后的副作用，例如部署。

新增内置插件时：

1. 放在 `minerupress/plugins/`。
2. 在 `loader.py` 的 `_BUILTIN_PLUGINS` 注册短名。
3. 如需公开导入，再更新 `minerupress/plugins/__init__.py` 或 `minerupress/__init__.py`。
4. 更新 README、`docs/`、模板 `book.yml`、`AGENTS.md` 和 `skills/minerupress/`。

插件应尽量容错：缺可选依赖时警告并退化为 no-op，避免让普通导出流程崩掉。

## 代码与文档风格

- 使用标准库 `pathlib.Path` 处理路径。
- 保持现有 dataclass 配置风格，不为简单字段引入重型配置框架。
- 导出引擎应尽量保持书籍无关；书籍差异放在 `book.yml` 或插件中。
- 不要把特定教材的清洗规则写死进 `core.py`。
- 对会触发网络、上传、部署或大量生成文件的命令保持克制，先确认用户意图。
- 用户文档先讲发布包和 `minerupress init`，再讲贡献者源码安装。
- CLI 主流程统一使用 `minerupress <subcommand>`；旧入口只作为兼容说明出现。

## 当前实现注意事项

- `book_template/` 和 `minerupress/book_template/` 需要保持同步；修改模板时同步两处，并运行相关测试。
- `book_template/Makefile` 是给新书工作区使用的，不代表仓库根目录有 `make` 工作流。
- `api_client.fetch()` 返回 `list[Path]`，顺序必须与原始 PDF chunk 顺序一致。
- `minerupress fetch` 会按 `source` 准备内容后自动导出。
- `minerupress export --fetch` 是兼容/便捷入口；用户文档主流程优先讲清楚 `fetch` 和 `export` 的区别。
- `core.export()` 会根据 UID 前缀在 `mineru_root` 下自动发现一个或多个分册目录，并按自然顺序顺推章节边界。
- `core.export()` 每次都会重建 `docs/chapters/` 和 `docs/images/`，不要在这些目录里放手工长期维护内容。

## 图书工作区 Markdown 规范

在图书工作区里整理章节 Markdown 时，默认按“最终站点可读”标准处理，不保留 PDF/OCR 中的残留结构噪声。

- 章节正文优先保留标题层级、公式、图片和必要的强调，不要把单页 PDF 里的碎片化标题机械升成 `##` / `###`。
- 目录页、分页残片、重复标题、重复段落、`证明（续）`、`（续）`、页眉页脚、页码、扫描提示语这类内容，若只是 PDF 拆分或拼接造成的重复，一律清理掉。
- 同一章内多个 PDF 拼接时，按“连续正文”处理，不要为了分页痕迹额外制造章节断点。
- 公式如果被 OCR 成标题或普通文本，优先还原为行内公式或独立公式块，避免目录和正文层级被污染。
- 若某节只有标题意义、没有独立正文内容，可以降级为加粗小节名，而不是保留错误的标题级别。
- 新增章节导出后，至少人工通读一遍当前章的 Markdown，检查标题层级、重复内容、公式渲染、图片引用和目录跳转是否合理。
- 完成本地构建和预览后，由用户自行检查最终页面；只有用户明确确认效果无误后才能发布或部署，不得把“本地验证通过”视为发布授权。

### 面向网页阅读的内容检查

- 目录只保留便于定位的正式章节和主要课程主题；幻灯片上的重复标题、例题标签、解释性句子（如“数学归纳法需要满足 2 个条件”）和过细的条目应降为正文或加粗小标题。不要只依靠隐藏目录层级来掩盖正文中的错误标题。
- 检查图片在网页中的实际用途：保留与公式、证明、例题、几何或概念有关的图；去掉无助于理解的头像、标志、会议界面、二维码等装饰或课堂临时内容。不能确定用途时先对照原 PDF，避免误删有教学价值的图。
- 清理无上下文的孤立数字、页码、文字截断、OCR 乱码和重复幻灯片片段；如果片段涉及必要的数学内容，优先对照原 PDF 恢复，无法确认时保留并标明疑点，不得凭猜测编造内容。
- 逐一检查表格是否有错位、合并单元格混入正文、缺列缺行或重复。根据原稿重排成清晰的 Markdown 表格或正文与公式；对真值表等可核验的内容检查每一行的正确性。
- 检查公式是否被当成普通文本、代码块或损坏的 HTML，修复显然的识别和渲染错误；涉及数学含义或原稿可能有误时，对照原 PDF，无法确认的矛盾向用户说明，不要悄悄推断修改。
- 完成本地严格构建后，使用浏览器查看新增或变更页面的正文、目录、图片、表格与公式，必要时检查数学渲染错误；单纯构建成功不能代替实际网页检查。报告无法确认或未检查的部分。
- 检查范围按变更增量确定：新增讲义时，仅人工通读和网页检查新增讲义，以及导航、共享资源或其他受影响页面；未修改的旧讲义不重复全面检查。用户明确要求全站检查或发现跨页面问题时，再扩大范围。
- 导出会重建章节和图片目录；已有的人工校订必须先安全保留并在导出后恢复或重新合并，不能让新增讲义的导出覆盖已校订内容。

## 网站数学公式规范

- 所有新增或修改的网站展示内容，包括由 PDF、Word 等文件转换的正文和表格，数学公式、变量、上下标及运算表达式均使用 Markdown 的 LaTeX 数学语法：行内用 `$...$`，独立公式用 `$$...$$`，与现有课件保持一致。
- 不以原始 MathML、纯文本上下标或丢失分子分母结构的文本替代 LaTeX 公式。转换后对照原文检查公式及表格，构建并在浏览器检查渲染；有无法可靠转换的内容须说明。
