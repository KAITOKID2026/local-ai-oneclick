# Local AI Oneclick for Windows

[简体中文](README.md) | English

## Three deployment options

| Option | Inference engine | Status |
| --- | --- | --- |
| Classic | Docker + Ollama | Existing one-click installer |
| V2 Native | Basalt | Native tools preview |
| V2 LM Studio | LM Studio | Native tools preview |

The main branch contains all three options. Development branches: [v2-native](../../tree/v2-native) and [v2-lmstudio](../../tree/v2-lmstudio).

## V2: Windows-native tools

Both V2 options are designed to run directly on Windows, without Docker, WSL or Ollama. Install your chosen engine and start its local API yourself. Adjust the JSON configuration to match your installation; unknown paths may remain null.

```powershell
# Basalt
.\scripts\diagnose.ps1 -ConfigPath .\config\services.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.json

# LM Studio
.\scripts\diagnose.ps1 -ConfigPath .\config\services.lmstudio.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.lmstudio.json
```

Basalt defaults to http://127.0.0.1:8090; LM Studio defaults to http://127.0.0.1:1234/v1. Configuration backup and rollback scripts accept an explicit ConfigPath; rollback supports WhatIf. Do not commit private backups.

Diagnostics, API probes, configuration backup and rollback are implemented. Full native installation, service lifecycle management, GUI, resource scheduling and real inference validation are still pending. Passing CI does not establish successful model inference. See [native tools documentation](docs/native.md) (Chinese).

## Classic deployment (Docker + Ollama only)

The original installer combines Docker Desktop, Ollama, Open WebUI, SearXNG, OpenTerminal, OpenClaw and an optional WeChat plugin. It does not include API keys.

### Quick start

1. Keep the entire downloaded folder together.
2. Double-click `本地AI部署.bat` and approve the administrator prompt.
3. Wait for the environment checks. Green indicates an existing component; yellow indicates a missing component.
4. Select missing models or images as needed, optionally enter your own DeepSeek API key, and start deployment.

The legacy BAT is **not** the V2 native installer.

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
