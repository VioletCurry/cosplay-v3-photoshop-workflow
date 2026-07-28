[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [string]$JobsFile,

    [Parameter(Mandatory)]
    [string]$OutputDirectory,

    [switch]$Overwrite
)

$ErrorActionPreference = 'Stop'

function Get-NumberSetting {
    param($Settings, [string]$Name, [double]$Default, [double]$Minimum, [double]$Maximum)

    $property = if ($null -eq $Settings) { $null } else { $Settings.PSObject.Properties[$Name] }
    $value = if ($null -eq $property -or $null -eq $property.Value) { $Default } else { [double]$property.Value }
    if ($value -lt $Minimum -or $value -gt $Maximum) {
        throw "settings.$Name must be between $Minimum and $Maximum."
    }
    return $value
}

function Get-ChoiceSetting {
    param($Settings, [string]$Name, [string]$Default, [string[]]$Allowed)

    $property = if ($null -eq $Settings) { $null } else { $Settings.PSObject.Properties[$Name] }
    $value = if ($null -eq $property -or [string]::IsNullOrWhiteSpace([string]$property.Value)) { $Default } else { [string]$property.Value }
    if ($Allowed -notcontains $value) {
        throw "settings.$Name must be one of: $($Allowed -join ', ')."
    }
    return $value
}

function Get-NormalizedJobs {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Jobs file not found: $Path"
    }

    $rawJobs = @(Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json)
    if ($rawJobs.Count -eq 0) {
        throw 'Jobs file contains no jobs.'
    }

    $normalized = foreach ($job in $rawJobs) {
        if ([string]::IsNullOrWhiteSpace($job.input)) {
            throw 'Every job requires an input path.'
        }

        $inputPath = [System.IO.Path]::GetFullPath([string]$job.input)
        $stem = if ([string]::IsNullOrWhiteSpace($job.outputStem)) {
            [System.IO.Path]::GetFileNameWithoutExtension($inputPath)
        } else {
            [System.IO.Path]::GetFileNameWithoutExtension([string]$job.outputStem)
        }
        if ([string]::IsNullOrWhiteSpace($stem)) {
            throw "Could not derive an output stem for: $inputPath"
        }

        $zones = @()
        if ($null -ne $job.faceContourZones) {
            foreach ($zone in @($job.faceContourZones)) {
                foreach ($property in 'x', 'y', 'rx', 'ry') {
                    if ($null -eq $zone.$property) {
                        throw "Face contour zones require x, y, rx, and ry for: $inputPath"
                    }
                }
                $values = @([double]$zone.x, [double]$zone.y, [double]$zone.rx, [double]$zone.ry)
                if (($values | Where-Object { $_ -le 0 -or $_ -ge 1 }).Count -gt 0) {
                    throw "Face contour values must be normalized numbers between 0 and 1 for: $inputPath"
                }
                $zones += [PSCustomObject]@{ x = $values[0]; y = $values[1]; rx = $values[2]; ry = $values[3] }
            }
        }

        $settings = $job.settings
        [PSCustomObject]@{
            input = $inputPath.Replace('\', '/')
            outputStem = $stem
            faceContourZones = $zones
            settings = [PSCustomObject]@{
                style = Get-ChoiceSetting $settings 'style' 'natural' @('natural', 'cool', 'warm')
                baseBrightness = Get-NumberSetting $settings 'baseBrightness' 1 -20 20
                baseContrast = Get-NumberSetting $settings 'baseContrast' 3 -20 20
                backgroundDim = Get-NumberSetting $settings 'backgroundDim' 0 0 0.4
                faceContourOpacity = Get-NumberSetting $settings 'faceContourOpacity' 9 0 20
                sharpenOpacity = Get-NumberSetting $settings 'sharpenOpacity' 26 0 50
                sharpenAmount = Get-NumberSetting $settings 'sharpenAmount' 45 0 150
                sharpenRadius = Get-NumberSetting $settings 'sharpenRadius' 0.7 0.1 3
                liquify = Get-ChoiceSetting $settings 'liquify' 'none' @('none', 'manual')
            }
        }
    }

    return @($normalized)
}

[object[]]$jobs = @(Get-NormalizedJobs -Path $JobsFile)
$outputPath = [System.IO.Path]::GetFullPath($OutputDirectory)

foreach ($job in $jobs) {
    $psdPath = Join-Path $outputPath ($job.outputStem + '-v03.psd')
    $jpgPath = Join-Path $outputPath ($job.outputStem + '-v03.jpg')
    if (-not $WhatIfPreference -and -not (Test-Path -LiteralPath $job.input.Replace('/', '\') -PathType Leaf)) {
        throw "Source image not found: $($job.input)"
    }
    if (-not $Overwrite -and ((Test-Path -LiteralPath $psdPath) -or (Test-Path -LiteralPath $jpgPath))) {
        throw "Output already exists for '$($job.outputStem)'. Choose another output directory or use -Overwrite explicitly."
    }
}

if ($WhatIfPreference) {
    $jobs | ForEach-Object {
        "Would retouch '$($_.input)' with style=$($_.settings.style), backgroundDim=$($_.settings.backgroundDim), liquify=$($_.settings.liquify) to '$outputPath' as '$($_.outputStem)-v03.psd/.jpg'"
    }
    return
}

if (-not $PSCmdlet.ShouldProcess($outputPath, 'Create configured V3 Photoshop PSD and JPG deliverables')) {
    return
}

New-Item -ItemType Directory -Force -Path $outputPath | Out-Null
$jobsJson = ConvertTo-Json -InputObject @($jobs) -Depth 8 -Compress
$jsOutputPath = ($outputPath.Replace('\', '/') | ConvertTo-Json -Compress)
$jsOverwrite = if ($Overwrite) { 'true' } else { 'false' }

$jsx = @"
#target photoshop
app.displayDialogs = DialogModes.NO;
var outputDir = new Folder($jsOutputPath);
var jobs = $jobsJson;
var allowOverwrite = $jsOverwrite;
if (!outputDir.exists && !outputDir.create()) throw new Error("Cannot create output directory: " + outputDir.fsName);

function ellipse(cx, cy, rx, ry) {
  var points = [], count = 24;
  for (var i = 0; i < count; i++) {
    var angle = (2 * Math.PI * i) / count;
    points.push([cx + rx * Math.cos(angle), cy + ry * Math.sin(angle)]);
  }
  return points;
}

function addStyle(layer, style) {
  if (style === "cool") layer.adjustColorBalance([0, 0, 4], [0, 0, 2], [0, 0, 0], true);
  if (style === "warm") layer.adjustColorBalance([0, 0, -3], [0, 0, -2], [0, 0, 0], true);
}

function addBackgroundDim(doc, amount) {
  if (amount <= 0) return;
  try {
    executeAction(stringIDToTypeID("autoCutout"), new ActionDescriptor(), DialogModes.NO);
  } catch (error) {
    throw new Error("backgroundDim requires Photoshop Select Subject: " + error.message);
  }
  doc.selection.invert();
  var dim = doc.artLayers.add();
  dim.name = "02 Background dim (Select Subject)";
  dim.blendMode = BlendMode.MULTIPLY;
  dim.opacity = Math.round(amount * 100);
  var black = new SolidColor(); black.rgb.red = 0; black.rgb.green = 0; black.rgb.blue = 0;
  doc.selection.fill(black, ColorBlendMode.NORMAL, 100, false);
  doc.selection.deselect();
}

function addFaceContour(doc, zones, opacity) {
  if (!zones || zones.length === 0 || opacity <= 0) return;
  var contour = doc.artLayers.add();
  contour.name = "03 Face contour balance";
  contour.blendMode = BlendMode.MULTIPLY;
  contour.opacity = opacity;
  var shade = new SolidColor();
  shade.rgb.red = 72; shade.rgb.green = 55; shade.rgb.blue = 52;
  var width = doc.width.as("px"), height = doc.height.as("px");
  var feather = Math.round(Math.min(width, height) * 0.037);
  for (var i = 0; i < zones.length; i++) {
    var z = zones[i];
    doc.selection.select(ellipse(z.x * width, z.y * height, z.rx * width, z.ry * height), SelectionType.REPLACE, feather, true);
    doc.selection.fill(shade, ColorBlendMode.NORMAL, 100, false);
  }
  doc.selection.deselect();
}

var jpgCount = 0, manualLiquify = [];
for (var i = 0; i < jobs.length; i++) {
  var job = jobs[i], settings = job.settings;
  var source = new File(job.input);
  if (!source.exists) throw new Error("Missing source image: " + source.fsName);
  var psd = new File(outputDir.fsName + "/" + job.outputStem + "-v03.psd");
  var jpg = new File(outputDir.fsName + "/" + job.outputStem + "-v03.jpg");
  if (!allowOverwrite && (psd.exists || jpg.exists)) throw new Error("Refusing to overwrite: " + job.outputStem);
  if (allowOverwrite) { if (psd.exists) psd.remove(); if (jpg.exists) jpg.remove(); }

  var doc = app.open(source);
  var original = doc.activeLayer;
  original.name = "00 Original locked";
  original.allLocked = true;

  var base = original.duplicate();
  base.allLocked = false;
  base.name = "01 Base light and tone (" + settings.style + ")";
  doc.activeLayer = base;
  base.adjustBrightnessContrast(settings.baseBrightness, settings.baseContrast);
  addStyle(base, settings.style);

  addBackgroundDim(doc, settings.backgroundDim);
  addFaceContour(doc, job.faceContourZones, settings.faceContourOpacity);

  doc.activeLayer = base;
  var detail = base.duplicate();
  detail.name = "04 Detail sharpen subtle";
  detail.blendMode = BlendMode.LUMINOSITY;
  detail.opacity = settings.sharpenOpacity;
  detail.applyUnSharpMask(settings.sharpenAmount, settings.sharpenRadius, 2);
  detail.move(doc, ElementPlacement.PLACEATBEGINNING);

  if (settings.liquify === "manual") {
    var manualGroup = doc.layerSets.add();
    manualGroup.name = "05 Liquify (manual requested before JPG export)";
  }

  var psdOptions = new PhotoshopSaveOptions();
  psdOptions.layers = true;
  psdOptions.embedColorProfile = true;
  psdOptions.maximizeCompatibility = true;
  doc.saveAs(psd, psdOptions, false, Extension.LOWERCASE);

  if (settings.liquify === "manual") {
    manualLiquify.push(psd.name);
    doc.close(SaveOptions.DONOTSAVECHANGES);
    continue;
  }

  var jpgOptions = new ExportOptionsSaveForWeb();
  jpgOptions.format = SaveDocumentType.JPEG;
  jpgOptions.quality = 90;
  jpgOptions.includeProfile = true;
  jpgOptions.optimized = true;
  jpgOptions.interlaced = false;
  doc.exportDocument(jpg, ExportType.SAVEFORWEB, jpgOptions);
  jpgCount++;
  doc.close(SaveOptions.DONOTSAVECHANGES);
}
"Saved " + jobs.length + " PSD(s), exported " + jpgCount + " JPG(s). Manual Liquify PSD(s): " + manualLiquify.join(", ");
"@

$photoshop = New-Object -ComObject Photoshop.Application
$photoshop.Visible = $true
$result = $photoshop.DoJavaScript($jsx)
Write-Output $result
