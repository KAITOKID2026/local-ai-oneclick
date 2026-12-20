# 本地 AI 一键部署 · Local AI Oneclick for Windows

[![Release](https://img.shields.io/github/v/release/KAITOKID2026/local-ai-oneclick?label=release)](https://github.com/KAITOKID2026/local-ai-oneclick/releases)
![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![License](https://img.shields.io/badge/license-MIT-green)

![启动器界面：四种部署方案、可选组件与彩色运行输出](docs/screenshot-launcher-v2.0.1.png)

在 Windows 上把本地 AI 全家桶一次装好：Docker/WSL 运行环境、Open WebUI 聊天界面、SearXNG 联网搜索、ComfyUI 出图、LangGraph、知识库/向量嵌入；也可以走原生引擎路线（Basalt / LM Studio / Strata）。启动器自带环境检测、一键部署与部署计划，不内置任何 API Key，数据全部放在 D 盘。

- **四种部署方案**：经典版（Docker + Ollama）/ Basalt 原生 / LM Studio 原生 / Strata 原生
- **一键部署**：检测环境 → 缺 Docker/WSL 自动安装 → 拉取组件 → 启动服务，日志实时回显
- **先看清再动手**：只读诊断、健康检查、部署计划，一键生成
- **中英双语界面**；第三方资源均来自公开上游，许可归各自权利人

## 下载与开发

- [下载 Windows 预览版（Releases）](https://github.com/KAITOKID2026/local-ai-oneclick/releases)
- [完整源代码与开发分支（dev）](https://github.com/KAITOKID2026/local-ai-oneclick/tree/dev)

请下载 Release 压缩包并完整解压后运行 BAT。原生自动部署仍在开发中。


简体中文 | [English](README.en.md)

## 项目定位、来源与免责声明

本项目为个人维护的公开网络资源整合项目。第三方软件、模型及相关资料来自公开上游渠道；本仓库的部署脚本、配置及文档包含整合与适配工作，并非第三方组件的原创发行方或官方代理。各组件的版权、商标及许可证归各自权利人所有。公开可下载不等于允许任意再分发；仅在许可允许时分发第三方资源，并保留所需版权及许可声明。

本项目按现状提供，不保证兼容性、安全性、可用性或模型输出准确性。使用前请核对来源、许可、校验值及硬件要求，备份重要数据，不要公开 API 密钥。维护者在适用法律允许范围内不承担因使用本项目产生的损失；本声明不排除依法不可排除的责任。如发现权利或来源问题，请通过 Issues 联系维护者。

## Basalt 模型资源

- [上游模型及许可证](https://huggingface.co/jesdga/Qwen4-35B-A3B-Basalt)
- [Basalt 引擎](https://github.com/jesdga95/basalt)
- [Qwen 原始模型](https://huggingface.co/Qwen/Qwen4-35B-A3B)
- [LM Studio 官网](https://lmstudio.ai/)

推荐资源：Qwen4-35B-A3B-NVFP4.basalt，34.4 GB，Apache-2.0，Basalt 0.7.0+。2026-12-07 更新 MTP 权重。该文件由第三方量化封装，并非 Qwen 官方 Basalt 发行。请参见 [下载及校验说明](docs/model-download.md)。模型不随仓库或源码压缩包分发。


## Strata 模型与引擎资源

[上游项目（MIT）](https://github.com/Niko1221/Strata) · [官方安装包](https://github.com/Niko1221/Strata/releases/latest)

使用 Windows 原生安装包，不依赖 Docker、WSL 或 Ollama。安装后按上游界面选择模型并启用本地 API，将实际路径、端口和模型填入 `config/services.strata.json`。目前仅提供配置及诊断入口，API 探测、自动安装与实机测试尚未完成。

```powershell
.\scripts\diagnose.ps1 -ConfigPath .\config\services.strata.json
```

## 四种部署方案

| 方案 | 推理引擎 | 当前状态 |
| --- | --- | --- |
| 经典版 | Docker + Ollama | 原有一键部署 |
| V2 Native | Basalt | 原生工具预览 |
| V2 LM Studio | LM Studio | 原生工具预览 |
| V2 Strata | Strata | 原生工具预览 |

main 汇集四种方案；开发分支 [v2-native](../../tree/v2-native) 与 [v2-lmstudio](../../tree/v2-lmstudio) 用于独立开发。

### V2 原生工具快速开始

先自行安装所需引擎并启动本地 API。Basalt、LM Studio 与 Strata 均采用 Windows 原生方案，不依赖 Docker、WSL 或 Ollama，不自动下载模型。根据实际安装位置修改对应 JSON；未知路径可保留 null。

```powershell
# Basalt
.\scripts\diagnose.ps1 -ConfigPath .\config\services.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.json

# LM Studio
.\scripts\diagnose.ps1 -ConfigPath .\config\services.lmstudio.json
.\scripts\healthcheck.ps1 -ConfigPath .\config\services.lmstudio.json
```

Basalt 默认 API 为 http://127.0.0.1:8090，LM Studio 为 http://127.0.0.1:1234/v1。配置备份和恢复脚本支持显式 ConfigPath，恢复支持 WhatIf。备份文件请勿提交到公开仓库。

V2 已完成基础诊断、API 探测、配置备份和恢复工具；完整安装、服务启停、资源调度及真实推理验收仍待完成。CI 通过不代表模型实际运行成功。参见 [原生工具说明](docs/native.md)。

## 经典版使用说明（仅 Docker + Ollama）

以下 BAT 安装说明仅适用于经典版，不适用于 V2 原生方案。


> **One-click local AI stack for Windows** — Docker + Ollama + Open WebUI + SearXNG + terminal + WeChat plugin.  
> No built-in API keys, all data on D: drive.
>
> 双击一个 `.bat`，在自己的 Windows 电脑上跑起一套完整的本地 AI 助手。  
> 不用命令行，不用敲代码，十几秒检查完，缺什么勾什么。

![平台](https://img.shields.io/badge/平台-Windows%2010%20%7C%2011-0078D6)
![内存](https://img.shields.io/badge/内存-16GB%2B-important)
![磁盘](https://img.shields.io/badge/磁盘-50GB%2B-yellow)
![Node](https://img.shields.io/badge/Node.js-LTS-339933)
![版本](https://img.shields.io/badge/版本-2026--12--01-blue)

---

## 这是什么

一套装在**你自己电脑上**的本地 AI 环境。双击运行，它会自动检查、自动配置，
把 Docker 容器、本地大模型、聊天界面、搜索、终端、微信插件全部串起来。

- 不内置任何 API Key，想接 DeepSeek 自己填，不想接就用本地 Ollama
- 大文件全放 D 盘（没有 D 盘退 E 盘），不往 C 盘塞几十 GB
- 密钥只写在本机 `%USERPROFILE%\.openclaw\openclaw.json`，不上传任何地方

---

## 一分钟上手

1. 双击 **`本地AI部署.bat`**，选择 Classic，再确认管理员权限提示
2. 等十几秒，左侧自动检查完成：
   - 🟢 绿点 = 已有
   - 🟡 黄点 = 还缺
3. 缺什么勾什么，填上自己的 DeepSeek Key，点 **开始部署**

| 情况 | 怎么勾 |
| --- | --- |
| 第一次装 | 勾「下载缺失模型」+「拉取缺失镜像」 |
| 以前装过 | 什么都不勾，直接点「开始部署」 |

---

## 关于 API Key

工具**不内置 Key**，需要你自己申请，否则只能用本地模型（慢一点，但免费）。

**申请步骤：**

1. 打开 <https://platform.deepseek.com>
2. 注册 / 登录 → 左侧 **API keys** → 创建 API key
3. 复制那串 `sk-...`，填到界面右下角的 **DeepSeek Key** 输入框

> 💡 新账号一般有赠送额度，个人用够撑一阵。
> 💡 **留空也能装** —— 不接 DeepSeek，聊天走本地 Ollama。
> 💡 已经有 Key 的机器，这里留空**不会覆盖**原来的。

---

## 数据都在 D 盘

工具会自己建好这些目录，不往 C 盘塞大文件：

| 目录 | 放什么 |
| --- | --- |
| `D:\AI\models` | 模型文件，几十 GB |
| `D:\AI\workplace` | AI 的工作目录，聊天和它写的文件 |
| `D:\AI\ai-oneclick` | 容器配置和密钥 |
| `D:\AI\logs` | 运行日志 |

> 没有 D 盘会退到 E 盘，再没有才用 C 盘，并在日志里提醒。

---

## 界面怎么看

**左边**是一列检查结果，每行前面一个圆点：

- 🟢 **绿点**：已经有了，不用管
- 🟡 **黄点**：还缺着，右边会写缺什么

**右边**是运行日志：

- 🟢 绿字：正常完成
- 🟡 黄字：提醒，通常是缺东西但被跳过了
- 🔴 红字：出错，看这一行就知道原因

**右下角**四个勾选框（默认全不勾）：

| 勾选框 | 什么时候勾 |
| --- | --- |
| 下载缺失模型 | 少模型才勾，会下几 GB 到 D 盘 |
| 拉取缺失镜像 | 少镜像才勾；不勾就不会启动容器，也不会偷偷下载 |
| 安装微信插件 | 想在微信里用它才勾 |
| 覆盖已有配置 | 想恢复默认设置才勾 |

---

## 装之前确认

- [ ] Windows 10 / 11，64 位
- [ ] 内存 **16GB 以上**
- [ ] D 盘至少留 **50GB**
- [ ] 有 NVIDIA 显卡就先装好驱动（没有也能用，只是慢）
- [ ] 电脑里有 **Node.js**，没有就去 <https://nodejs.org> 下 LTS 版
- [ ] 装的时候**别让电脑休眠**

---

## 装好之后

| 服务 | 地址 |
| --- | --- |
| AI 聊天 | <http://localhost:3000> |
| OpenClaw | <http://localhost:18789> |

打开聊天页面随便问一句，能回话就是装好了。

---

## 出问题先看这两步

1. 看右边日志里**红色那一行**，那就是原因
2. 点右下角「日志目录」，把日志发出来

**三种最常见：**

| 现象 | 解决 |
| --- | --- |
| Docker 没启动 | 开始菜单打开 Docker Desktop，等它变绿，再点「开始部署」 |
| 提示缺少模型或镜像 | 勾上对应的框，再点一次「开始部署」 |
| 窗口一闪就没了 | 右键 `本地AI部署.bat` → **以管理员身份运行** |

---

## ⚠️ 三个千万别做

1. **别**把压缩包里的文件单独拖出来，要整个文件夹一起用
2. **别**同时开两个窗口一起装
3. 下载时**别**关窗口

---

## 它都装了什么

| 组件 | 作用 |
| --- | --- |
| Docker Desktop | 容器底座 |
| Ollama | 本地大模型引擎，开机静默自启 |
| Open WebUI | 聊天界面 |
| SearXNG | 搜索 |
| OpenTerminal | 网页终端 |
| OpenClaw | AI 助手本体，装在电脑上，不在容器里 |
| 微信插件 | 让你在微信里也能找到它 |

---

## 卸载

先删容器（加 `-v` 会连聊天记录一起删）：

```bash
docker compose -f D:\AI\ai-oneclick\docker-compose.yml down -v
```

再删目录：

- `D:\AI\ai-oneclick` —— 配置和密钥
- `D:\AI\models` —— 模型，几十 GB
- `D:\AI\logs` —— 日志

最后到「设置 → 应用」卸载 **Docker Desktop** 和 **Ollama**。

---

## 免责

本工具只是把一堆开源组件串起来，**不提供任何模型和 API 额度**。
DeepSeek Key 请自行申请，模型和镜像请遵守各自的开源许可。
使用前请确认你的电脑满足上面的要求，出问题先看日志。
