# Cosplay V3 Photoshop Workflow

一个为漫展 / Cos 图设计的自然修图工作流。它通过 Windows 上已安装的 Photoshop 生成：

- 不改动的原始 JPG
- 有图层、可回退的 `-v03.psd`
- 可直接分享的 `-v03.jpg`

它不包含也不会上传任何照片。

## 使用前提

- Windows PowerShell 5.1 或 PowerShell 7
- 已安装并可打开 Adobe Photoshop（Windows COM 自动化）
- Codex 可安装本仓库中的 Skill，或直接运行脚本

## 快速开始

1. 克隆仓库，并将 `skill/cosplay-v3-photoshop` 复制到 `C:\Users\<你的用户名>\.codex\skills\`。
2. 复制 `examples/jobs.example.json`，为每张原图填入 `input` 路径。
3. 仅在查看图片并征得相关人物同意后，添加 `faceContourZones`。坐标和半径均为 `0–1` 的归一化数值；不需要时可省略该字段。
4. 先试运行：

```powershell
pwsh -File .\skill\cosplay-v3-photoshop\scripts\run-v3-retouch.ps1 `
  -JobsFile .\jobs.json `
  -OutputDirectory C:\Photos\retouched `
  -WhatIf
```

5. 确认输出目录与文件名正确后，移除 `-WhatIf` 执行。脚本默认拒绝覆盖现有成片；只有明确传入 `-Overwrite` 才会替换同名输出。

## V3 的默认效果

基础层微提亮并增加一点对比；可选的人像轮廓层只做极轻的明暗收束；锐化只作用于明度。工作流刻意不默认磨皮、不改变妆容、服装颜色或人物身体比例。

每次导出后请检查白色假发、高光金属、皮肤纹理和头发边缘。满意 JPG 后，PSD 可作为可编辑备份保留或清理。
