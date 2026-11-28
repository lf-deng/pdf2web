# 高级工程数学（全日制）课程讲义

本站使用仓库根目录的 MineruPress 工具链和 MkDocs Material 模板。`resources/pdfs/` 是原始讲义，`resources/mineru/` 是 MinerU 解析结果，`docs/` 是导出的 Markdown 和图片，`site/` 是生成的静态站点。

Windows 本地预览：双击本目录的 `一键预览.bat`。脚本使用根目录 `.venv`，每次启动都严格重新构建并自动打开浏览器，修改正文后也会自动刷新。预览期间保持窗口打开，按 `Ctrl+C` 停止。

默认从端口 `8000` 开始寻找。端口被占用时，仅当进程命令行明确指向本项目 `course/mkdocs.yml` 的绝对路径、且确认为 MkDocs 预览服务时才重启；其他服务或无法核实归属的进程会保留，并自动探测下一个端口，最多检查 100 个。再次点击可重建并重启已有预览。临时构建文件放在被 Git 忽略的 `.tmp/preview/`，无需加载 `.env`。

也可在 PowerShell 中运行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\preview.ps1 -Port 8100` 指定起始端口；加 `-NoBrowser` 可关闭自动打开浏览器。此入口仅供本地预览。

在本目录运行：

```sh
../.venv/bin/minerupress export book.yml
../.venv/bin/mkdocs build --strict
../.venv/bin/mkdocs serve
```

重新上传 PDF 解析需要先在 `.env` 填入 MinerU API Token，再显式加载此文件：

```sh
../.venv/bin/python -c 'from dotenv import load_dotenv; load_dotenv(".env", override=True); from minerupress.cli import main; main()' fetch book.yml
```

该命令会把配置中的 PDF 上传到 MinerU 并覆盖解析结果，再重建导出内容。日常构建可用 `minerupress export book.yml` 直接读取已经校对过的解析结果。重新解析后，请检查 `book.yml` 的章节边界，并重新校对动画页、公式、图片和表格。`.env` 含密钥，不应提交或发布。

全日制版发布至 Cloudflare Pages 项目 `engineering-math-2026-fulltime`。部署前请先在本地预览并确认内容。Windows 可在本目录的 `.env` 或当前环境中设置 `CLOUDFLARE_ACCOUNT_ID` 和 `CLOUDFLARE_API_TOKEN`，再运行 `一键发布.bat`。

Git 保存源 PDF、章节 Markdown、站点图片，以及重新导出所需的 MinerU content list 和引用图片。原始解析包中重复的 PDF 和其他临时结果只保留在本地。
