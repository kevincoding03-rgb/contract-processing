<div align="center">

# 法律文书智能处理平台
# Legal Document Intelligent Processing Platform

**AI-powered contract risk analysis · Smart Q&A chat · OCR for images & scanned PDFs · Local LLM (Ollama)**

[中文](#中文) · [English](#english)

</div>

---

## 中文

一个基于本地大模型（Ollama）的合同法律风险智能分析平台。上传合同文件（txt / pdf / docx / 图片），AI 会自动识别法律风险点、生成专业分析报告，并支持历史记录查询。**新增智能问答模式**：可直接向 AI 法律顾问提问，或上传/粘贴合同后针对合同内容进行多轮追问。

> 🔧 **v1.1 架构升级**：后端单端口同时托管 API 和前端页面（无需 Node.js 运行时），新增无黑窗启动器、安装包构建脚本，Supabase 异常时自动降级不阻断主功能。

### ✨ 功能特性

- 📄 **多格式文件支持**：txt、PDF、Word（docx）、图片（jpg/png/gif/bmp/webp）
- 🔍 **图片 OCR 识别**：上传合同照片，视觉模型自动提取文字再分析
- 🖼️ **文档内嵌图片识别**：自动提取 PDF / Word 中的图片并 OCR，扫描版合同也能分析
- ⚖️ **专业法律风险分析**：识别合同主体、权利义务、违约责任、争议解决、潜在风险点
- 🎯 **风险等级评估**：高 / 中 / 低 三级风险标注，逐条给出修改建议
- 💬 **智能法律问答**：独立问答页面，支持通用法律问答 + 基于合同的多轮追问（三模式切换：通用问答 / 粘贴合同 / 上传合同）
- 💾 **历史记录**：基于 Supabase 存储分析记录，可随时回看（可选，网络异常时自动降级）
- 🧹 **启动自动清理**：每次启动自动清空云端历史记录，保障隐私
- 🏠 **全本地部署**：使用 Ollama 本地模型，数据不离开你的电脑
- 🪟 **一键启动**：双击 `start_app.vbs` 无黑窗启动，首次自动建 venv + 装依赖
- 📦 **安装包支持**：提供 Inno Setup 脚本，可一键生成 Windows 安装程序
- 🌐 **中英文切换**：页面右上角 `EN / 中` 按钮一键切换界面语言，基于 React i18n 实现

### 🧠 工作原理 / 架构

```
┌─────────────┐
│  上传文件    │  txt / pdf / docx / 图片
└──────┬──────┘
       │
       ▼
┌─────────────────────────────────────────┐
│  文件解析 (file_parser.py)               │
│  · 文档 → 提取正文文字 + 内嵌图片        │
│  · 图片 → 直接作为视觉输入               │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│  视觉模型 OCR (minicpm-v)                │  ← 只负责"看图识字"
│  · 图片 / 扫描页 → 纯文字                 │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│  文本模型分析 (qwen2.5)                  │  ← 负责专业法律推理
│  · 合并后的完整文字 → 风险分析报告(JSON)  │
└──────┬──────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────┐
│  前端展示 (React + Tailwind)             │
│  · 由后端单端口托管，无需 Node.js 运行时  │
│  · 风险等级、风险点列表、修改建议        │
└─────────────────────────────────────────┘
```

**核心设计**：
- **单端口模式**：后端（FastAPI）在 8000 端口同时提供 API 和前端静态文件，前端用相对路径 `/api/*` 直连后端，无需双端口、无需 Node.js 运行时
- **模型分工**：视觉模型（minicpm-v）只做 OCR 把图变文字，法律风险分析统一交给文本模型（qwen2.5），各司其职、质量更高
- **优雅降级**：Supabase 未配置或网络异常时，历史记录功能自动降级为空列表，不影响合同分析和问答主功能

### 📁 项目结构

```
法律/
├── backend/                        # 后端 - FastAPI
│   ├── api/
│   │   └── index.py                # API 路由 + 前端静态托管 + SPA 回退
│   ├── services/
│   │   ├── ai_service.py           # AI 模型调用（文本分析 + 图片 OCR + 问答）
│   │   ├── file_parser.py          # 文件解析（PDF/Word/图片 文字+图片提取）
│   │   └── supabase_client.py      # Supabase 数据库客户端
│   ├── _startup_cleanup.py         # 启动时自动清理云端历史（直接调 supabase_client）
│   ├── requirements.txt
│   └── .env.example                # 环境变量示例
├── frontend/                       # 前端 - React + Vite + Tailwind
│   ├── dist/                       # 构建产物（由后端托管，运行时不需要 Node.js）
│   ├── src/
│   │   ├── pages/                  # 页面（Home / Chat / History）
│   │   ├── components/             # 组件（Header / FileUpload / RiskReport / HistoryList）
│   │   ├── api/client.js           # API 请求封装（相对路径 /api/*）
│   │   ├── App.jsx                 # 路由配置（BrowserRouter）
│   │   └── main.jsx                # 入口文件
│   ├── vite.config.js             # Vite 配置
│   └── package.json
├── supabase_init.sql               # 数据库初始化 SQL
├── run.bat                         # 生产启动脚本（建 venv + 装依赖 + 启动服务）
├── stop.bat                        # 停止服务
├── start_app.vbs                   # 无黑窗启动器（推荐，双击即用）
├── stop_app.vbs                    # 无黑窗停止器
├── installer.iss                   # Inno Setup 安装包脚本
└── build.bat                       # 一键构建安装包
```

### 🚀 快速开始

#### 前置要求

- **Python 3.8+**（必须，后端运行时）
- **[Ollama](https://ollama.com)** 已安装并运行（AI 模型）
- ~~Node.js~~（**不再需要**，前端已构建好由后端托管；仅在重新构建前端时需要）

#### 1. 拉取 AI 模型

```bash
# 文本模型（法律分析 + 问答）
ollama pull qwen2.5:3b

# 视觉模型（图片 OCR）
ollama pull minicpm-v4.6:latest
```

#### 2. 一键启动（Windows，推荐）

**双击 `start_app.vbs`** 即可。首次运行会显示窗口（创建 venv + 安装依赖，需联网），之后静默无黑窗启动。

启动器自动完成：
1. 查找 Python（py launcher 或 python）
2. 创建虚拟环境 `backend\venv`（首次）
3. 安装后端依赖（首次，用 `.deps_installed` 标记避免重复安装）
4. 生成 `.env` 配置文件（如不存在）
5. 检测并启动 Ollama
6. 释放 8000 端口
7. 清空云端历史记录
8. 启动服务并打开浏览器 **http://localhost:8000**

> 💡 也可直接运行 `run.bat`（会显示控制台窗口，便于排错）。启动日志写入 `startup.log`。

#### 3. 停止服务

双击 `stop_app.vbs`，或运行 `stop.bat`。

#### 4. 手动启动（开发/调试）

```bash
cd backend
python -m venv venv
venv\Scripts\activate              # Windows
# source venv/bin/activate         # Linux/Mac

pip install -r requirements.txt
copy .env.example .env             # 按需修改
python -m uvicorn api.index:app --host 0.0.0.0 --port 8000
```

打开 http://localhost:8000 即可使用（后端同时提供前端页面）。

#### 5. 重新构建前端（可选）

仅当修改了前端代码时需要：

```bash
cd frontend
npm install
npm run build      # 产物输出到 dist/，由后端托管
```

> ⚠️ **重要**：`frontend/.env`（或 `.env.example`）里的 `VITE_API_BASE_URL` 必须留空，前端才能用相对路径 `/api/*` 直连同源后端。若填了 `http://localhost:8000`，会把地址硬编码进 dist，导致局域网其他机器访问失败。

### 📦 制作 Windows 安装包

可将程序打包为标准的 `.exe` 安装程序：

1. 安装 [Inno Setup 6](https://jrsoftware.org/isdl.php)
2. 双击 `build.bat`（自动清理临时文件 + 调用 ISCC 编译）
   - 或用 Inno Setup Compiler 打开 `installer.iss`，按 `Ctrl+F9`
3. 生成的安装包在 `Output\法律文书平台_Setup_1.0.0.exe`

安装包特性：
- 安装到 `C:\Program Files\法律文书智能处理平台`
- 自动创建桌面/开始菜单快捷方式（指向 `start_app.vbs`）
- 可选开机自启
- 安装时检测 Python / Ollama 并提示
- 卸载前自动停止服务，卸载后清理整个目录

### ⚙️ 配置说明

#### 后端环境变量（`backend/.env`）

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `LEGAL_MODEL_BASE_URL` | Ollama API 地址 | `http://localhost:11434/v1` |
| `LEGAL_MODEL_NAME` | 文本模型名（法律分析 + 问答） | `qwen2.5:3b` |
| `LEGAL_VISION_MODEL_NAME` | 视觉模型名（OCR） | `minicpm-v4.6:latest` |
| `LEGAL_MODEL_API_KEY` | API Key（Ollama 任意值即可） | `ollama` |
| `SUPABASE_URL` | Supabase 项目地址（留空则禁用历史记录） | 空 |
| `SUPABASE_KEY` | Supabase 密钥（留空则禁用历史记录） | 空 |

> 💡 Supabase 未配置或网络异常时，历史记录功能自动降级（返回空列表），不影响分析功能。

### 📡 API 接口

| 方法 | 路径 | 说明 |
|------|------|------|
| `GET` | `/` | 前端页面（由后端托管） |
| `POST` | `/api/analyze` | 上传文件并分析（核心接口） |
| `POST` | `/api/chat` | 智能问答（多轮对话，可选合同上下文） |
| `GET` | `/api/health` | 健康检查 |
| `GET` | `/api/history/{user_id}` | 查询历史记录 |
| `GET` | `/api/record/{record_id}` | 查询单条记录 |
| `DELETE` | `/api/clear-history` | 清空所有历史记录 |
| `GET` | `/docs` | Swagger API 文档 |

### 🛠️ 故障排查

| 问题 | 解决方案 |
|------|----------|
| `'python' 不是内部或外部命令` | 安装 Python 3.8+ 并勾选 "Add to PATH" |
| venv 创建失败 | 改用 [python.org](https://www.python.org/downloads/) 官方版（非 Microsoft Store 版） |
| 依赖安装失败 | 检查网络，或手动执行 `pip install -r backend\requirements.txt` |
| 分析功能报 502 | 确认 Ollama 已运行并拉取模型（`ollama list` 查看） |
| 图片 OCR 失败 | 确认已拉取视觉模型 `ollama pull minicpm-v4.6:latest` |
| 历史记录为空 | Supabase 未配置或网络异常，属正常降级，不影响主功能 |
| 端口 8000 被占用 | `stop.bat` 停止旧进程，或修改 `run.bat` 里的端口号 |
| `.bat` 脚本报乱码错误 | 确保脚本文件为 CRLF 换行（非 LF） |

---

## English

An AI-powered legal contract risk analysis platform built on local LLMs (Ollama). Upload contract files (txt / pdf / docx / images), and the AI will automatically identify legal risks, generate a professional analysis report, and optionally save history. **Smart Q&A mode**: Ask legal questions directly to an AI counselor, or upload/paste a contract and engage in multi-turn follow-up questions based on it.

> 🔧 **v1.1 Architecture Upgrade**: Backend now serves both API and frontend on a single port (no Node.js runtime needed). Added windowless launcher, installer build script, and automatic graceful degradation when Supabase is unavailable.

### ✨ Features

- 📄 **Multi-format support**: txt, PDF, Word (docx), images (jpg/png/gif/bmp/webp)
- 🔍 **Image OCR**: Upload contract photos — the vision model extracts text automatically
- 🖼️ **Embedded image recognition**: Automatically extracts and OCRs images inside PDF/Word files (works with scanned contracts)
- ⚖️ **Professional legal risk analysis**: Identifies parties, rights & obligations, breach clauses, dispute resolution, and potential risks
- 🎯 **Risk grading**: High / Medium / Low levels with per-item suggestions
- 💬 **Smart Q&A**: Dedicated chat page supporting general legal Q&A + multi-turn contract follow-ups (three modes: general / paste contract / upload contract)
- 💾 **History**: Supabase-backed record storage (optional, auto-degrades on network failure)
- 🧹 **Auto cleanup on startup**: Automatically clears cloud history on each launch for privacy
- 🏠 **Fully local**: Uses Ollama local models — your data never leaves your machine
- 🪟 **One-click launch**: Double-click `start_app.vbs` for windowless startup; auto-creates venv + installs deps on first run
- 📦 **Installer support**: Inno Setup script included to generate a Windows installer
- 🌐 **Bilingual UI**: Toggle between Chinese and English via the `EN / 中` button at the top-right (React i18n)

### 🧠 How It Works

```
┌─────────────┐
│  Upload     │  txt / pdf / docx / image
└──────┬──────┘
       ▼
┌─────────────────────────────────────────┐
│  File Parser (file_parser.py)           │
│  · Documents → text + embedded images   │
│  · Images → used as visual input        │
└──────┬──────────────────────────────────┘
       ▼
┌─────────────────────────────────────────┐
│  Vision OCR (minicpm-v)                 │  ← Only "reads" images
│  · Images / scanned pages → plain text  │
└──────┬──────────────────────────────────┘
       ▼
┌─────────────────────────────────────────┐
│  Text Analysis (qwen2.5)                │  ← Does the legal reasoning
│  · Combined text → risk report (JSON)   │
└──────┬──────────────────────────────────┘
       ▼
┌─────────────────────────────────────────┐
│  Frontend (React + Tailwind)            │
│  · Hosted by backend, no Node.js needed │
│  · Risk level, risk items, suggestions  │
└─────────────────────────────────────────┘
```

**Key design**:
- **Single-port mode**: Backend (FastAPI) serves both API and frontend static files on port 8000; frontend uses relative `/api/*` paths — no dual ports, no Node.js runtime
- **Model separation**: Vision model (minicpm-v) only does OCR; all legal analysis is handled by the text model (qwen2.5) — clear separation for higher quality
- **Graceful degradation**: When Supabase is unconfigured or network fails, history features auto-degrade to empty lists without blocking core analysis

### 📁 Project Structure

```
法律/
├── backend/                        # Backend - FastAPI
│   ├── api/index.py                # API routes + frontend hosting + SPA fallback
│   ├── services/
│   │   ├── ai_service.py           # AI calls (text analysis + image OCR + chat)
│   │   ├── file_parser.py          # File parsing (text + image extraction)
│   │   └── supabase_client.py      # Supabase client
│   ├── _startup_cleanup.py         # Auto-clear cloud history on startup
│   ├── requirements.txt
│   └── .env.example
├── frontend/                       # Frontend - React + Vite + Tailwind
│   ├── dist/                       # Build output (hosted by backend, no Node.js at runtime)
│   ├── src/
│   │   ├── pages/                  # Pages (Home / Chat / History)
│   │   ├── components/             # Components
│   │   ├── api/client.js           # API client (relative /api/* paths)
│   │   ├── App.jsx                 # Router (BrowserRouter)
│   │   └── main.jsx                # Entry point
│   ├── vite.config.js
│   └── package.json
├── supabase_init.sql               # Database init SQL
├── run.bat                         # Production launcher (venv + deps + service)
├── stop.bat                        # Stop service
├── start_app.vbs                   # Windowless launcher (recommended)
├── stop_app.vbs                    # Windowless stopper
├── installer.iss                   # Inno Setup installer script
└── build.bat                       # One-click installer builder
```

### 🚀 Quick Start

#### Prerequisites

- **Python 3.8+** (required, backend runtime)
- **[Ollama](https://ollama.com)** installed and running (AI models)
- ~~Node.js~~ (**No longer required**; frontend is pre-built and hosted by backend. Needed only for rebuilding frontend.)

#### 1. Pull AI Models

```bash
# Text model (legal analysis + chat)
ollama pull qwen2.5:3b

# Vision model (image OCR)
ollama pull minicpm-v4.6:latest
```

#### 2. One-click Launch (Windows, recommended)

**Double-click `start_app.vbs`**. First run shows a window (creates venv + installs deps, needs internet); subsequent runs start silently without a console window.

The launcher automatically:
1. Finds Python (py launcher or python)
2. Creates virtualenv `backend\venv` (first run)
3. Installs backend deps (first run, uses `.deps_installed` marker to skip re-installs)
4. Generates `.env` config if missing
5. Checks and starts Ollama
6. Frees port 8000
7. Clears cloud history
8. Starts service and opens browser at **http://localhost:8000**

> 💡 You can also run `run.bat` directly (shows console window for debugging). Startup log is written to `startup.log`.

#### 3. Stop Service

Double-click `stop_app.vbs`, or run `stop.bat`.

#### 4. Manual Launch (dev/debug)

```bash
cd backend
python -m venv venv
venv\Scripts\activate              # Windows
# source venv/bin/activate         # Linux/Mac

pip install -r requirements.txt
copy .env.example .env             # Edit as needed
python -m uvicorn api.index:app --host 0.0.0.0 --port 8000
```

Open http://localhost:8000 (backend serves the frontend too).

#### 5. Rebuild Frontend (optional)

Only needed if you modified frontend code:

```bash
cd frontend
npm install
npm run build      # Output to dist/, hosted by backend
```

> ⚠️ **Important**: `VITE_API_BASE_URL` in `frontend/.env` (or `.env.example`) must be left empty so the frontend uses relative `/api/*` paths to reach the same-origin backend. Setting it to `http://localhost:8000` hardcodes the URL into the dist bundle and breaks access from other machines on the LAN.

### 📦 Build Windows Installer

Package the app as a standard `.exe` installer:

1. Install [Inno Setup 6](https://jrsoftware.org/isdl.php)
2. Double-click `build.bat` (auto-cleans temp files + runs ISCC)
   - Or open `installer.iss` in Inno Setup Compiler, press `Ctrl+F9`
3. Installer is generated at `Output\法律文书平台_Setup_1.0.0.exe`

Installer features:
- Installs to `C:\Program Files\法律文书智能处理平台`
- Auto-creates desktop/start-menu shortcuts (pointing to `start_app.vbs`)
- Optional auto-start on boot
- Detects Python / Ollama at install time and prompts user
- Auto-stops service before uninstall, cleans entire directory after uninstall

### ⚙️ Configuration

#### Backend (`backend/.env`)

| Variable | Description | Default |
|----------|-------------|---------|
| `LEGAL_MODEL_BASE_URL` | Ollama API URL | `http://localhost:11434/v1` |
| `LEGAL_MODEL_NAME` | Text model name (legal analysis + chat) | `qwen2.5:3b` |
| `LEGAL_VISION_MODEL_NAME` | Vision model name (OCR) | `minicpm-v4.6:latest` |
| `LEGAL_MODEL_API_KEY` | API key (any value for Ollama) | `ollama` |
| `SUPABASE_URL` | Supabase project URL (empty = disable history) | empty |
| `SUPABASE_KEY` | Supabase key (empty = disable history) | empty |

> 💡 When Supabase is unconfigured or network fails, history features auto-degrade (return empty lists) without affecting analysis.

### 📡 API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| `GET` | `/` | Frontend page (hosted by backend) |
| `POST` | `/api/analyze` | Upload file and analyze (core endpoint) |
| `POST` | `/api/chat` | Smart Q&A (multi-turn chat, optional contract context) |
| `GET` | `/api/health` | Health check |
| `GET` | `/api/history/{user_id}` | Query history |
| `GET` | `/api/record/{record_id}` | Query a single record |
| `DELETE` | `/api/clear-history` | Clear all history records |
| `GET` | `/docs` | Swagger API docs |

### 🛠️ Troubleshooting

| Issue | Solution |
|-------|----------|
| `'python' is not recognized` | Install Python 3.8+ and check "Add to PATH" |
| venv creation fails | Use [python.org](https://www.python.org/downloads/) official build (not Microsoft Store version) |
| Deps install fails | Check network, or run `pip install -r backend\requirements.txt` manually |
| Analysis returns 502 | Ensure Ollama is running and models pulled (`ollama list`) |
| Image OCR fails | Ensure vision model is pulled: `ollama pull minicpm-v4.6:latest` |
| History is empty | Supabase unconfigured or network issue — normal degradation, doesn't affect core features |
| Port 8000 in use | Run `stop.bat` to kill old process, or change port in `run.bat` |
| `.bat` script garbled errors | Ensure scripts use CRLF line endings (not LF) |

---

<div align="center">

<sub>Built with FastAPI · React · Vite · Tailwind CSS · Ollama · Supabase</sub>

<div align="center">

Three pages: <strong>Contract Analysis</strong> · <strong>Smart Q&A</strong> · <strong>History</strong>

</div>
