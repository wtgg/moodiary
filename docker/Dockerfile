# Moodiary Web 端 Docker 多阶段构建
# 镜像大小预估: ~50MB (Alpine + Nginx + Flutter build/web)
# 构建: docker build -t moodiary-web:latest .
# 运行: docker run -d -p 8080:80 --name moodiary-web moodiary-web:latest

# ====== 阶段 1:Flutter 构建 ======
FROM ghcr.io/cirruslabs/flutter:3.32.0 AS build

WORKDIR /app

# 先复制 pubspec 文件,利用 Docker 缓存
COPY pubspec.* ./
RUN flutter pub get

# 复制源码
COPY . .

# 启用 Web 编译
RUN flutter config --enable-web

# 构建 release 版(canvaskit 渲染器,兼容性最好)
RUN flutter build web --release --web-renderer canvaskit

# ====== 阶段 2:Nginx 静态托管 ======
FROM nginx:1.27-alpine

# 删除默认配置
RUN rm -rf /usr/share/nginx/html/* /etc/nginx/conf.d/default.conf

# 复制 Flutter build 产物
COPY --from=build /app/build/web /usr/share/nginx/html

# 复制 nginx 配置
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf

# 暴露端口
EXPOSE 80

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s \
  CMD wget -q --spider http://localhost/ || exit 1

# 启动 Nginx
CMD ["nginx", "-g", "daemon off;"]