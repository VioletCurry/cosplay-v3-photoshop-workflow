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
3. 在每张图的 `settings` 中按用户要求配置风格、明暗、背景压暗、轮廓与锐化；只在查看图片并征得相关人物同意后，添加 `faceContourZones`。坐标和半径均为 `0–1` 的归一化数值；不需要时可省略该字段。
4. 先试运行：

```powershell
pwsh -File .\skill\cosplay-v3-photoshop\scripts\run-v3-retouch.ps1 `
  -JobsFile .\jobs.json `
  -OutputDirectory C:\Photos\retouched `
  -WhatIf
```

5. 确认输出目录与文件名正确后，移除 `-WhatIf` 执行。脚本默认拒绝覆盖现有成片；只有明确传入 `-Overwrite` 才会替换同名输出。

## 每张图可配置的效果

`settings` 是可选字段；不写时使用自然 V3 默认值。

```json
"settings": {
  "style": "natural",
  "baseBrightness": 1,
  "baseContrast": 3,
  "backgroundDim": 0,
  "faceContourOpacity": 9,
  "sharpenOpacity": 26,
  "sharpenAmount": 45,
  "sharpenRadius": 0.7,
  "liquify": "none"
}
```

- `style`：`natural`、`cool` 或 `warm`。
- `backgroundDim`：`0–0.4`，通过 Photoshop 的“选择主体”压低背景；功能不可用时会停止并报错。
- `faceContourOpacity`：`0–20`，只影响给出的 `faceContourZones`。
- `liquify`：`none` 或 `manual`。`manual` 会仅输出带提示图层的 PSD，不导出 JPG，必须由 Agent 在 Photoshop 中完成并复核液化后再导出。

## V3 的默认效果

基础层微提亮并增加一点对比；可选的人像轮廓层只做极轻的明暗收束；锐化只作用于明度。工作流刻意不默认磨皮、不改变妆容、服装颜色或人物身体比例。

每次导出后请检查白色假发、高光金属、皮肤纹理和头发边缘。满意 JPG 后，PSD 可作为可编辑备份保留或清理。
