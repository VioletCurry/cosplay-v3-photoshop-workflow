---
name: cosplay-v3-photoshop
description: Apply the natural V3 Photoshop workflow to cosplay or convention portrait JPGs when the user wants direct desktop editing, subtle tone/detail improvement, optional gentle face contouring for every consented subject, and separate editable PSD plus shareable JPG deliverables.
---

# Cosplay V3 Photoshop

Use this skill for natural cosplay-photo retouching in Photoshop. Preserve each original; create a new PSD and JPG beside it in a chosen output directory.

## Workflow

1. Inspect every supplied image before editing. Identify clipped highlights, mixed exhibition lighting, distracting background density, and the people the user has asked to retouch.
2. Confirm the output directory and keep it separate from the source directory. Never overwrite a source JPG.
3. Use `scripts/run-v3-retouch.ps1` for the repeatable baseline. Give it a jobs JSON file with each source photo, optional per-image `settings`, and, only after inspecting the photo, normalized `faceContourZones` for gentle cheek-edge contouring.
4. Review the exported JPG at fit-to-screen and 100%. Check white wigs, metallic props, makeup edges, skin texture, and color fringing before delivery.
5. Deliver the JPGs individually. Keep PSDs only as editable backups; do not delete them unless the user confirms the JPGs are satisfactory.

## V3 baseline

The script creates these editable layers:

1. `00 Original locked`
2. `01 Base light and tone` — configurable brightness, contrast, and natural / cool / warm balance
3. `02 Background dim` — optional Select Subject-based background darkening
4. `03 Face contour balance` — optional neutral, low-opacity contour zones
5. `04 Detail sharpen subtle` — configurable luminosity-only Unsharp Mask

Use face zones only for people the user explicitly wants retouched. They improve perceived contour with light/shadow; they do not reshape anatomy. Set `settings.liquify` to `manual` only when the user asks for a shape change: the script saves a PSD and deliberately withholds the JPG until an agent performs and reviews Face-Aware Liquify manually.

## Per-image settings

Add an optional `settings` object to each job. Omitted values use the natural V3 defaults.

```json
{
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

Use `style` values `natural`, `cool`, or `warm`. Keep `backgroundDim` between `0` and `0.4`; it needs Photoshop Select Subject and fails visibly if the selection feature is unavailable. Keep `liquify` as `none` or `manual`; the script never pretends to automate a geometric face change.

## Script contract

Run a dry run first:

```powershell
pwsh -File .\scripts\run-v3-retouch.ps1 `
  -JobsFile ..\..\examples\jobs.example.json `
  -OutputDirectory C:\Photos\retouched `
  -WhatIf
```

Then run without `-WhatIf`. The script refuses to overwrite existing JPG or PSD files unless `-Overwrite` is explicitly supplied. It requires a locally installed, licensed Windows Photoshop with COM automation available.

## Quality bar

- Keep pores, makeup edges, wigs, embroidery, and prop detail intact.
- Do not use smoothing as a default step.
- Keep white materials neutral and avoid blue spill on skin.
- Make background changes only when they do not create halos around hair, costume, or hands.
