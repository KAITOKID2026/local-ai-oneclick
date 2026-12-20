# Local AI Oneclick for Windows

[![Release](https://img.shields.io/github/v/release/KAITOKID2026/local-ai-oneclick?label=release)](https://github.com/KAITOKID2026/local-ai-oneclick/releases)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![License](https://img.shields.io/badge/license-MIT-green)

![Launcher UI: four deployment modes, component selection and colored run output](docs/screenshot-launcher-v2.0.1.png)

One-click local AI stack for Windows: Docker/WSL runtime, Open WebUI chat, SearXNG web search, ComfyUI image generation, LangGraph and knowledge-base embeddings — or native engine modes (Basalt / LM Studio / Strata). The launcher ships with environment checks, one-click deployment and deploy plans. No API keys bundled; all data lives on your D drive.

- **Four deployment modes**: classic (Docker + Ollama) / Basalt native / LM Studio native / Strata native
- **One-click deploy**: detect environment → install missing Docker/WSL → pull components → start services, with live log streaming
- **Look before you act**: read-only diagnostics, health checks and deploy plans
- **Bilingual UI** (Chinese/English); third-party resources come from public upstreams, licenses belong to their owners

## Downloads and development

- [Download Windows previews (Releases)](https://github.com/KAITOKID2026/local-ai-oneclick/releases)
- [Full source and development branch (dev)](https://github.com/KAITOKID2026/local-ai-oneclick/tree/dev)

Download and extract the complete release ZIP before running the BAT. Native automatic deployment remains under development.


[简体中文](README.md) | English

## Project scope, attribution and disclaimer

This independently maintained project integrates publicly available third-party resources with deployment scripts, configuration and documentation. It is not an official distribution or representative of the upstream projects. Copyrights, trademarks and licenses remain with their respective owners. Public availability does not grant unrestricted redistribution rights; third-party assets may be redistributed only where permitted, with required notices and licenses preserved.

The project is provided as is, without guarantees of compatibility, security, availability or model accuracy. Verify sources, licenses, checksums and hardware requirements, back up important data, and keep API keys private. To the extent permitted by applicable law, the maintainer is not liable for losses arising from use; this does not exclude liability that cannot legally be excluded. Report attribution or rights concerns through Issues.

## Basalt model resources

- [Upstream model and license](https://huggingface.co/jesdga/Qwen4-35B-A3B-Basalt)
- [Basalt engine](https://github.com/jesdga95/basalt)
- [Original Qwen model](https://huggingface.co/Qwen/Qwen4-35B-A3B)
- [LM Studio](https://lmstudio.ai/)

Qwen4-35B-A3B-NVFP4.basalt is a 34.4 GB Apache-2.0 third-party quantized pack requiring Basalt 0.7.0 or later, with MTP weights updated on 2026-12-07. It is not an official Qwen Basalt release. See [download and verification](docs/model-download.md). Model weights are not bundled in the repository or source archives.


## Strata model and engine resources

[Upstream project (MIT)](https://github.com/Niko1221/Strata) · [Official installers](https://github.com/Niko1221/Strata/releases/latest)

Use the native Windows installer without Docker, WSL or Ollama. Configure the actual local API port, model and installation path in `config/services.strata.json`. Configuration and diagnostics only; API probes, automatic installation and hardware validation are pending.

```powershell
.\scripts\diagnose.ps1 -ConfigPath .\config\services.strata.json
```

## Four deployment options

| Option | Inference engine | Status |
| --- | --- | --- |
| Classic | Docker + Ollama | Existing one-click installer |
| V2 Native | Basalt | Native tools preview |
| V2 LM Studio | LM Studio | Native tools preview |
| V2 Strata | Strata | Native tools preview |

The main branch contains all four options. Development branches: [v2-native](../../tree/v2-native) and [v2-lmstudio](../../tree/v2-lmstudio).

## V2: Windows-native tools

All V2 options are designed to run directly on Windows, without Docker, WSL or Ollama. Install your chosen engine and start its local API yourself. Adjust the JSON configuration to match your installation; unknown paths may remain null.

```powershell
# Basalt
.\scripts\diagnose.ps1 -ConfigPath .\config\services.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.json

# LM Studio
.\scripts\diagnose.ps1 -ConfigPath .\config\services.lmstudio.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.lmstudio.json
```

Basalt defaults to http://127.0.0.1:8090; LM Studio defaults to http://127.0.0.1:1234/v1. Configuration backup and rollback scripts accept an explicit ConfigPath; rollback supports WhatIf. Do not commit private backups.

Diagnostics, API probes, configuration backup and rollback are implemented. Full native installation, service lifecycle management, resource scheduling and real inference validation are still pending. Passing CI does not establish successful model inference. See [native tools documentation](docs/native.md) (Chinese).

## Classic deployment (Docker + Ollama only)

The original installer combines Docker Desktop, Ollama, Open WebUI, SearXNG, OpenTerminal, OpenClaw and an optional WeChat plugin. It does not include API keys.

### Quick start

1. Keep the entire downloaded folder together.
2. Double-click `本地AI部署.bat`, select Classic, then approve the administrator prompt.
3. Wait for the environment checks. Green indicates an existing component; yellow indicates a missing component.
4. Select missing models or images as needed, optionally enter your own DeepSeek API key, and start deployment.

The BAT opens a unified selector. Native options currently offer diagnostics and upstream download links, not full automatic installation.

### Requirements

Windows 10/11 64-bit, at least 16 GB RAM, 50 GB free disk space, Node.js LTS and current GPU drivers if applicable. Keep the computer awake during installation.

### Data and services

| Path | Purpose |
| --- | --- |
| `D:\AI\models` | Model files |
| `D:\AI\workplace` | AI workspace |
| `D:\AI\ai-oneclick` | Container configuration |
| `D:\AI\logs` | Logs |

The classic installer prefers D:, then E:, then C:. OpenClaw credentials may be stored locally in `%USERPROFILE%\.openclaw\openclaw.json`. Never share keys or unredacted logs.

| Service | URL |
| --- | --- |
| Open WebUI | http://localhost:3000 |
| OpenClaw | http://localhost:18789 |

### Troubleshooting and removal

Check the red error lines in the installer log. If Docker is not running, start Docker Desktop. If models or images are missing, select the corresponding download options. Do not run two installer instances simultaneously.

To stop classic containers without deleting volumes:

```powershell
docker compose -f D:\AI\ai-oneclick\docker-compose.yml down
```

Adding `-v` deletes associated volumes and may erase chat history. Back up data before deleting directories or uninstalling Docker Desktop and Ollama. These instructions apply only to the classic edition.

## Disclaimer

This project integrates third-party components and does not provide model weights or API credits. Follow each component's license. Review requirements and configuration before deployment.

[CI results](../../actions)
