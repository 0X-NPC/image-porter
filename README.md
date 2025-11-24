# 📦 Image-Porter

> **跨越网络隔离的镜像搬运工**
> *Your reliable carrier for bridging the air-gap.*

**Image-Porter** 是一款专为 **离线（Air-gapped）环境** 打造的容器镜像同步工具。

在企业级交付中，将容器镜像从互联网安全、完整地迁移到内网隔离环境通常是一项繁琐的工作。**Image-Porter** 就像一位不知疲倦的搬运工，帮助您自动化完成从互联网拉取、本地缓存打包、到内网推送的全过程。

它底层基于 `Skopeo` 技术，摒弃了传统的 `docker save/load` 大包模式，采用更高效、支持断点续传的文件系统存储结构。

### ✨ 核心特性

* **☁️ 跨越气隙 (Air-gap Ready)**：专为无互联网连接的服务器设计，打通在线与离线的最后“一公里”。
* **🏗️ 多架构支持 (Multi-Arch)**：支持在 x86 机器上轻松下载 **ARM64 (鲲鹏/飞腾/M1)** 架构镜像，无需寻找特定硬件。
* **🛡️ 认证支持 (Secure)**：完美支持 Docker Hub、Quay.io 以及企业私有仓库（Harbor/Nexus）的账号认证下载。
* **⚡ 高效可靠**：支持断点续传、失败自动重试、错误记录与一键补录，拒绝因网络波动导致的重复劳动。

---

## 📂 目录结构
在使用前，请确保您的目录结构如下所示：

```text
.
├── start_download.sh       # [入口] 下载启动脚本 (在有网环境运行)
├── start_upload.sh         # [入口] 上传启动脚本 (在离线环境运行)
├── image-list.txt          # [配置] 待下载的镜像列表文件
├── README.md               #说明文档
└── scripts/                # 内部逻辑脚本 (无需修改)
    ├── pull.sh             # 容器内运行的下载逻辑
    └── push.sh             # 容器内运行的上传逻辑
```
# 一、环境准备 (重要)
本工具依赖 Docker 容器运行。**在离线环境首次使用前，必须先 pull 工具镜像。**
```shell
docker pull rancher/mirrored-skopeo-skopeo:v1.13.2
```
> **验证**：执行 `docker images`，确保看到 `rancher/mirrored-skopeo-skopeo:v1.13.2` 镜像存在。

# 🚀 二、下载镜像 (在线环境)
在具备互联网访问的机器上执行此步骤。

## 1. 准备镜像列表

编辑 `image-list.txt` 文件，定义需要下载的镜像。每行一个镜像地址，支持 # 注释。

**示例内容：**
```
# Kubernetes/RKE2 基础组件
docker.io/rancher/rke2-runtime:v1.31.13-rke2r1
docker.io/rancher/hardened-etcd:v3.5.21-k3s1-build20250910

# 业务应用镜像
quay.io/prometheus/node-exporter:v1.5.0
docker.io/library/nginx:alpine
```

**2. 执行下载命令**

使用 `start_download.sh` 脚本启动 Docker 容器进行下载。脚本支持 `--参数名 参数值` 或 `--参数名=参数值` 两种格式。

**参数说明表**

| 参数名 | 别名 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- |
| `--list` | `--file` | `image-list.txt` | 指定输入的镜像列表文件路径 |
| `--dir` | `--output` | `image_caches` | 指定本地下载缓存目录 |
| `--arch` | - | `amd64` | 目标镜像架构 (`amd64` 或 `arm64`) |
| `--mirror` | - | `registry-1.docker.io` | 镜像加速/代理地址 (设为空 `""` 则直连) |
| `--user` | `--username` | (空) | 源仓库认证用户名 (如下载私有镜像) |
| `--pass` | `--password` | (空) | 源仓库认证密码 |


**使用示例**

**场景 A：默认运行 (下载 amd64 架构)**
```shell
./start_download.sh
```

**场景 B：下载 ARM64 架构镜像 (用于鲲鹏/飞腾/M1环境)**
```shell
./start_download.sh --arch arm64
```

**场景 C：指定特定的列表文件和输出目录**
```shell
./start_download.sh --list my-project-images.txt --dir dist-pkg
```

**场景 D：下载需要认证的私有镜像**
```
./start_download.sh --user myuser --pass 'MyP@ssw0rd'
```

**场景 E：不使用代理 (直连 Docker Hub)**
```
./start_download.sh --mirror ""
```

**注意**：下载完成后，镜像将保存在 image_caches (或您指定的目录) 中。请将该目录打包拷贝至离线环境。


# 📤 三、上传镜像 (离线环境)
将下载好的目录拷贝到离线服务器后，执行此步骤将镜像推送到私有 Nexus 仓库。

**1. 前置条件**

- 目标 Nexus 服务已启动。
- 已创建 Hosted (本地托管) 类型的 Docker 仓库（例如端口 8082 或 8083）。
- 注意： 请确保推送到 Hosted 端口，而不是 Group 端口。

**2. 执行上传命令**

使用 `start_upload.sh` 脚本。

**参数说明表**
| 参数名 | 别名 | 默认值 | 说明 |
| :--- | :--- | :--- | :--- |
| `--dir` | `--input` | `image_caches` | 本地镜像缓存目录 |
| `--nexus` | `--target` | `127.0.0.1:8083` | 目标 Nexus 地址 (格式 `IP:Port`) |
| `--user` | - | `` | Nexus 用户名 |
| `--pass` | - | `` | Nexus 密码 |

**使用示例**

**场景 A：推送到本机测试环境**
```
./start_upload.sh
```

**场景 B：推送到生产环境 Nexus (推荐)**
```
./start_upload.sh --nexus 192.168.128.100:8083 --user admin --pass admin123
```

**场景 C：指定上传特定的目录**
```
./start_upload.sh --dir dist-pkg --nexus 192.168.128.100:8083
```

# 🛠 三、常见问题与故障排查
**1. 下载失败与重试**

如果因网络波动导致部分镜像下载失败，脚本会在目录下生成一个 `failed-images.txt` 文件。 您无需手动筛选，直接将该文件作为输入列表即可重试：

```
./start_download.sh --list failed-images.txt
```

**2. 权限问题**

脚本运行结束后，会自动将 image_caches 目录的权限修正为 777。如果在宿主机上仍然遇到 Permission denied 问题，请手动执行：
```
sudo chmod -R 777 image_caches
```

**3. 关于 Nexus 的上传端口**

- **错误做法**：推送到 Group 类型仓库的端口（通常 Group 只读，不支持推送）。

- **正确做法**：必须推送到 Hosted 类型仓库的端口。请在 Nexus 界面 -> Repositories -> 选择你的 Hosted 库 -> 确认 HTTP Connector 端口。

**4. 密码安全**

为了避免密码记录在 Shell 历史命令 (history) 中，建议在执行带密码的命令时，在命令最前面加一个空格（大多数 Linux Shell 默认不记录以空格开头的命令）。