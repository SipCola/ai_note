# 网页包构建

完整导出（需安装与引擎版本一致的 Web 导出模板）：

```powershell
./build.ps1 -Godot "Godot 控制台程序的完整路径"
```

已有 `web/index.js`、`web/index.html` 和引擎文件时，可只重新导出资源并复用引擎：

```powershell
./build.ps1 -Godot ./.godot/bin/godot.exe -ReuseRuntime
```

两种方式都会生成压缩后的 `web` 目录及 `.godot/SwordStory-web.zip`。
ZIP 根目录直接包含 `index.html`，可用于上传。只部署 `web` 目录，不上传项目源文件或 `.godot` 缓存目录。

`index.wasm.gz` 和 `index.pck.gz` 为无损 gzip 文件，网页会自动解压，无需配置服务器响应头。
`compressed_assets.js` 记录解压前的文件大小，`compressed_loader.js` 负责加载。
缺少原生流式解压接口的浏览器使用附带的 Pako 解压组件，请一并部署该脚本及许可证。

导出保留当前运行需要的资源，排除已废弃的 `town.png`、`town_vertical.png` 和 `world.png`。
原始引擎与资源副本保存在 `.godot/web-runtime`，不会进入上传包。
