# `lazyx-video` 伴生引擎安装、官方连接器与 WorkBuddy MCP 接入指南

`lazyx-video` 是 **LazyX 映码工坊（`LazyX CodeReel`）** 的免费伴生本地渲染与可视化工作台引擎（基于 100% 纯 OSI `MIT / Apache-2.0` 洁净技术栈构建，公网通过 `https://github.com/lazyaix/lazyx-video-workbuddy` 分发预编译单二进制与 `SHA256SUMS.txt` 校验文件）：

- **零 Node.js 依赖**：内置纯 Safe Rust 原生 Chrome CDP（RFC 6455 WebSocket）与 L1.5 DOM-Oracle 传感器；
- **内置 `LazyX Video Studio v2` 可视化工作台**：运行 `lazyx-video studio <dir> --open --detach` 即在本地浏览器开启四栏中心舞台工作台（多项目切换、16:9/9:16/1:1 画幅、5 平台安全区 HUD、10 套动态 SVG 版式所见即所得实时预览、拖拽上传 Logo 自动提色与 WCAG AA 校色、网页 60fps 波形录音 + 本地开源与自备正规云配音、Descript 式口播删除线精剪、500ms 双向热同步、可随时取消导出与内置 MP4 回放）；
- **平台支持与签名状态**：
  - **macOS（Apple Silicon / Intel）**：正式版支持，CI 自动通过 Apple Developer ID 完成 `codesign + notarytool` 公证，零 Gatekeeper 弹窗；
  - **Windows（x64）**：公测支持（CI `windows-latest` 自动化 E2E 验证），首次运行若遇 Windows SmartScreen 提示，核对 `SHA256SUMS.txt` 后点击「更多信息 → 仍要运行」即可；
- **31 工具 1:1 MCP 全对齐**：通过标准 stdio JSON-RPC 2.0 接入 WorkBuddy，完整覆盖品牌包与预览样卡、本人授权声音样本、多档 4K/60fps 与极速渲染、5 平台封面矩阵/软字幕/合规检查、EPUB/MD 摄入及 NLE 导出。

---

## 1. 推荐接入方式：WorkBuddy 官方连接器（一键启用）

在 WorkBuddy 客户端点击输入框下方 **「连接器」** → 搜索并启用免费官方连接器 **`LazyX Video 渲染引擎`**（`lazyx-video`），由 WorkBuddy 自动完成 CLI 安装与版本校验，零命令行门槛。

---

## 2. 命令行一键安装（附 SHA-256 校验）

### macOS（Apple Silicon / Intel，Apple 官方公证）与 Linux

```bash
# 从公开 Release 安装并自动注册至 WorkBuddy 全局 ~/.workbuddy/mcp.json
curl -fsSL https://github.com/lazyaix/lazyx-video-workbuddy/releases/latest/download/install.sh | bash -s -- --register-workbuddy --print-mcp

# 离线/本地构建压缩包安装（自动校验同目录 SHA256SUMS.txt）
./scripts/install.sh --from-archive ./dist/release/lazyx-video-v0.1.0-macos-arm64.tar.gz --register-workbuddy --print-mcp
```

### Windows（PowerShell，公测支持）

```powershell
# 从公开 Release 安装并自动注册至 %USERPROFILE%\.workbuddy\mcp.json
.\scripts\install.ps1 -Version 0.1.0 -RegisterWorkBuddy -PrintMcp

# 或离线本地安装包：
.\scripts\install.ps1 -FromArchive .\dist\release\lazyx-video-v0.1.0-windows-x64.zip -RegisterWorkBuddy -PrintMcp
```

> 如需切换至国内高速镜像，安装前设置环境变量 `LAZYX_RELEASE_BASE_URL` 即可，全程强制校验 `SHA256SUMS.txt`。

---

## 3. WorkBuddy MCP 配置文件路径（全局与项目级）

WorkBuddy 桌面端支持两处 MCP 配置文件（修改后请重启 WorkBuddy 客户端生效）：

1. **用户全局配置（推荐）**：
   - macOS / Linux：`~/.workbuddy/mcp.json`（若设置了 `WORKBUDDY_CONFIG_DIR` 则在该目录下）
   - Windows：`%USERPROFILE%\.workbuddy\mcp.json`
2. **项目级配置（当前工作区优先）**：
   - `<workspace>/.mcp.json`（若宿主启用了项目级 MCP 审批白名单，可在 `settings.json` 中加入 `"enabledMcpjsonServers": ["lazyx-video"]`）

标准配置内容（若已加入 `PATH` 可直接写 `"lazyx-video"`，否则填绝对路径）：

```json
{
  "mcpServers": {
    "lazyx-video": {
      "command": "lazyx-video",
      "args": ["mcp"]
    }
  }
}
```

验证本机渲染环境或直接打开可视化工作台：

```bash
lazyx-video preflight
lazyx-video studio ./my-video --open --detach
```

---

## 4. 31 项 MCP 工具矩阵（与 CLI 1:1 全对齐）

| 分类 | MCP 工具名 | 对应 CLI 命令 |
| :--- | :--- | :--- |
| 环境、摄入与入口 | `lazyx_preflight`、`lazyx_probe_intake`、`lazyx_ingest` | `preflight` / `probe` / `ingest` |
| 个人品牌包与授权声音库 | `lazyx_brand_list`、`lazyx_brand_save`、`lazyx_brand_apply`、`lazyx_brand_preview`、`lazyx_voice_list`、`lazyx_voice_register` | `brand <list\|create\|apply\|preview>` / `voice <list\|register>` |
| IR 与确定性门禁 | `lazyx_init_workspace`、`lazyx_solve_timeline`、`lazyx_check_gates` | `init` / `solve` / `check` |
| 纯 Rust CDP 视觉与多档渲染 | `lazyx_dom_oracle`、`lazyx_render_mp4`（支持 `draft\|hd\|hd60\|uhd4k`、`workers`、`subtitles`、`contact_sheet`） | `oracle` / `render --quality <draft\|hd\|hd60\|uhd4k>` |
| 5 平台分发、软字幕与封面矩阵 | `lazyx_export_subs`、`lazyx_plate`、`lazyx_check_dist` | `export-subs` / `plate` / `check-dist` |
| 口播 `C3` 执行闭环 | `lazyx_edl_plan`、`lazyx_splice_audio`、`lazyx_compose_2tier` | `edl-plan` / `splice-audio` / `compose-2tier` |
| 双输出与 NLE 导出 | `lazyx_export_html`、`lazyx_export_otio`、`lazyx_export_fcpxml`、`lazyx_export_jianying` | `export-html` / `export-otio` / `export-fcpxml` / `export-jianying` |
| 纯 OSI 模型与离线推理 | `lazyx_models_catalog`、`lazyx_models_status`、`lazyx_models_download`、`lazyx_voiceover_plan`、`lazyx_models_asr_plan`、`lazyx_transcribe_local`、`lazyx_tts_local` | `models <catalog\|status\|download\|voice-plan\|asr-plan>` / `transcribe` / `speak` |

---

## 5. 个人品牌包与本人授权声线快速命令

- **保存个人品牌包并生成离线视觉样卡（永久存入 `~/.lazyx/brand-kits/`）**：
  ```bash
  lazyx-video brand create --id my-brand --name "我的科技频道" --base handcrafted-sketch-light --accent "#B84A2C" --logo ./logo.png --watermark "@MyChannel" --set-default --preview-out ./brand-preview.html
  lazyx-video brand apply my-brand ./my-project
  ```
- **注册本人/已授权参考音频（不限大小与时长，永久存入 `~/.lazyx/voice-profiles/`）**：
  ```bash
  lazyx-video voice register --id my-voice --name "我的旁白声线" --ref-audio ./my_5s_sample.wav --ref-text "你好，欢迎收看今天的视频" --confirm-self-or-authorized
  ```
- **离线口播转写（MIT `whisper.cpp`）**：
  ```bash
  brew install whisper-cpp
  lazyx-video models download whisper-cpp-small-q5 --allow-download
  lazyx-video transcribe talk.mp4 --srt-out dist/talk.srt --edl-input-out ir/edl_input.json
  ```
- **离线中文神经配音（Apache-2.0 `llama-tts` Qwen3-TTS Base 或 `sherpa-onnx-offline-tts`）**：
  ```bash
  lazyx-video speak --workspace ./my-project --out-dir ./my-project/dist/vo --voice-profile my-voice
  ```
