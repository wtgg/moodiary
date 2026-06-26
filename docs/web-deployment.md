# Moodiary Web 部署文档

## 概述

Moodiary Web 端是 Flutter Web 构建的静态网站,通过 Nginx 容器化部署。
镜像大小约 **50MB**(Alpine + Nginx + Flutter build/web)。

## 前置条件

- Docker ≥ 24.0
- Docker Compose (可选)

## 快速启动 (Docker Compose)

```bash
# 构建并启动
cd docker
docker compose up -d

# 查看日志
docker compose logs -f

# 访问
open http://localhost:8080
```

## 手动构建 (Docker)

```bash
# 构建镜像
docker build -t moodiary-web:latest -f docker/Dockerfile .

# 运行容器
docker run -d \
  --name moodiary-web \
  -p 8080:80 \
  --restart unless-stopped \
  moodiary-web:latest
```

## 环境说明

| 参数 | 说明 | 默认值 |
|---|---|---|
| 端口映射 | `-p 8080:80` 将宿主机 8080 映射到容器 80 | 80 |
| 程序路径 | `/usr/share/nginx/html` | — |
| Nginx 配置 | `/etc/nginx/conf.d/default.conf` | 见 `docker/nginx.conf` |

## Nginx 配置要点

配置文件位于 `docker/nginx.conf`,关键配置:

1. **SPA fallback**:所有未匹配路由指向 `/index.html`,确保 GetX 路由在浏览器刷新后正常工作
2. **缓存策略**:`.wasm`/`.js`/`.css` 等编译产物缓存 1 年;图片/图标缓存 7 天
3. **gzip**:对 `text/css`、`application/javascript`、`application/wasm` 等类型启用压缩
4. **安全头**:
   - `X-Content-Type-Options: nosniff`
   - `X-Frame-Options: SAMEORIGIN`
   - `Referrer-Policy: strict-origin-when-cross-origin`
5. **CORS**:WebDAV 同步的反代配置不在此处设置,建议在 NAS 主站反代侧配置

## WebDAV 同步配置

Moodiary Web 通过 WebDAV 协议与 Android 端双向同步。

### 群晖 NAS

1. 安装 WebDAV Server 套件
2. 启用 HTTPS（默认端口 5006）
3. 在 CORS 反代配置中添加 `Access-Control-Allow-Origin: *`
4. 在 Moodiary Web 设置页输入:
   - WebDAV 地址: `https://your-nas:5006`
   - 用户名: 群晖账号
   - 密码: 群晖密码
   - 加密密钥: 与 Android 端一致的 userKey

### Nginx 反代 (其他 NAS)

```nginx
location /webdav/ {
    proxy_pass https://webdav-server:5006/;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;

    # WebDAV 方法
    limit_except GET HEAD POST {
        proxy_pass https://webdav-server:5006/;
    }

    # CORS(必须)
    add_header Access-Control-Allow-Origin "*" always;
    add_header Access-Control-Allow-Methods "GET, PUT, DELETE, PROPFIND, MKCOL, MOVE, COPY" always;
    add_header Access-Control-Allow-Headers "Authorization, Content-Type, Depth" always;
    add_header Access-Control-Expose-Headers "DAV" always;

    if ($request_method = OPTIONS) {
        return 204;
    }
}
```

## 性能优化

- 使用 Canvaskit 渲染器（已配置）
- 首屏加载冷启动约 1-3s
- 自定义 `web/index.html` 启动 loader 缓解白屏
- 1000 条日记加载 < 2s

## 浏览器兼容

- Chrome / Edge 110+
- Safari 16+
- Firefox 110+

## 常见问题

### 1. 刷新后 404

确认 nginx.conf 中已配置 SPA fallback (`try_files $uri $uri/ /index.html`)。

### 2. WebDAV 同步失败

- 检查网络连通性:在容器内执行 `wget http://webdav-server:5006`
- 检查 CORS 配置:浏览器开发者工具 → 控制台查看 CORS 错误
- 确认 WebDAV 地址格式正确(含 `http://` 或 `https://`)

### 3. 图片不显示

- P5 阶段前 WebFileService 使用内存缓存,刷新页面后数据丢失
- 完整媒体支持需要等待 P5 MVP 完成 IndexedDB 集成
- 已通过 WebDAV 同步的图片可在重新下载后显示

### 4. 容器时间不对

```bash
docker run -v /etc/localtime:/etc/localtime:ro ...
```
