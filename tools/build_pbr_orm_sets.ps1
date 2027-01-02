<#
.SYNOPSIS
    Engine-agnostic AI PBR Texture Processor, 1K/2K Downscaler, ORM Channel Packer & glTF 2.0 Exporter.

.DESCRIPTION
    Takes AI-generated photorealistic albedo textures and builds standard engine-agnostic PBR PNG texture sets:
      - albedo.png : Color-balanced, downscaled (1K for props/background, 1K/2K configurable) base color
      - normal.png : Tangent-space OpenGL (+Y) normal map derived from multi-scale Sobel height gradients
      - orm.png    : Console/glTF 2.0 standard packed RGB texture:
                     R = Ambient Occlusion (cavity darkening)
                     G = Roughness (per-material physical range modulated by micro-relief)
                     B = Metallic (metal mask with subtle crevice/patina attenuation)
    Also exports a standard glTF 2.0 (.gltf) material library referencing all generated PNG texture sets
    so the exact same PBR assets import cleanly into Godot, Unreal, Unity, or Blender.
#>
param(
    [string]$ManifestPath = "tools/pbr_sources.json",
    [string]$OutputRoot = "assets/textures/pbr",
    [int]$PropSize = 2048,
    [int]$HeroSize = 2048
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$csharpCode = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class PbrProcessor
{
    public static void ProcessTextureSet(
        string srcPath,
        string outDir,
        int targetSize,
        float normalStrength,
        float roughBase,
        float roughSpread,
        float metalBase,
        float metalCreviceDrop,
        float aoStrength,
        bool neutralizeAlbedo
    )
    {
        System.IO.Directory.CreateDirectory(outDir);

        using (Bitmap srcOrig = new Bitmap(srcPath))
        using (Bitmap resized = new Bitmap(targetSize, targetSize, PixelFormat.Format24bppRgb))
        {
            using (Graphics g = Graphics.FromImage(resized))
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.DrawImage(srcOrig, 0, 0, targetSize, targetSize);
            }

            int w = targetSize;
            int h = targetSize;
            int count = w * h;

            byte[] rgb = ExtractRgb(resized);
            float[] lum = new float[count];

            double avgLum = 0.0;
            for (int i = 0; i < count; i++)
            {
                int idx = i * 3;
                float b = rgb[idx] / 255.0f;
                float g = rgb[idx + 1] / 255.0f;
                float r = rgb[idx + 2] / 255.0f;
                float l = 0.2126f * r + 0.7152f * g + 0.0722f * b;
                lum[i] = l;
                avgLum += l;
            }
            avgLum /= Math.Max(1, count);

            // Optional neutral albedo normalization for tintable cloth/stone so in-engine albedo_color tints cleanly
            if (neutralizeAlbedo)
            {
                float gain = (float)Math.Min(1.35, Math.Max(0.75, 0.78 / Math.Max(0.15, avgLum)));
                for (int i = 0; i < count; i++)
                {
                    int idx = i * 3;
                    for (int c = 0; c < 3; c++)
                    {
                        float v = (rgb[idx + c] / 255.0f) * gain;
                        v = 0.5f + (v - 0.5f) * 0.85f;
                        rgb[idx + c] = ClampByte(v * 255.0f);
                    }
                }
            }

            // Subtle noise-reduction pass on albedo so AI photographic micro-grain doesn't shimmer in 3D
            float[] rCh = new float[count];
            float[] gCh = new float[count];
            float[] bCh = new float[count];
            for (int i = 0; i < count; i++)
            {
                int idx = i * 3;
                bCh[i] = rgb[idx] / 255.0f;
                gCh[i] = rgb[idx + 1] / 255.0f;
                rCh[i] = rgb[idx + 2] / 255.0f;
            }
            float[] rSm = SeparableBoxBlur(rCh, w, h, 1);
            float[] gSm = SeparableBoxBlur(gCh, w, h, 1);
            float[] bSm = SeparableBoxBlur(bCh, w, h, 1);
            for (int i = 0; i < count; i++)
            {
                int idx = i * 3;
                rgb[idx]     = ClampByte((bCh[i] * 0.40f + bSm[i] * 0.60f) * 255.0f);
                rgb[idx + 1] = ClampByte((gCh[i] * 0.40f + gSm[i] * 0.60f) * 255.0f);
                rgb[idx + 2] = ClampByte((rCh[i] * 0.40f + rSm[i] * 0.60f) * 255.0f);
            }

            // Save downscaled, denoised Albedo PNG
            using (Bitmap albedoBmp = BuildBitmapFromRgb(rgb, w, h))
            {
                albedoBmp.Save(System.IO.Path.Combine(outDir, "albedo.png"), ImageFormat.Png);
            }

            // Multi-pass smoothing so normal maps capture true macro/meso carved relief without noisy pixel grain
            float[] blur1 = SeparableBoxBlur(lum, w, h, 3);
            float[] blur2 = SeparableBoxBlur(blur1, w, h, 7);
            float[] blur3 = SeparableBoxBlur(blur2, w, h, 12);

            byte[] normalRgb = new byte[count * 3];
            byte[] ormRgb = new byte[count * 3];
            byte[] heightRgb = new byte[count * 3];

            for (int y = 0; y < h; y++)
            {
                int ym1 = (y - 1 + h) % h;
                int yp1 = (y + 1) % h;
                int ym2 = (y - 2 + h) % h;
                int yp2 = (y + 2) % h;

                for (int x = 0; x < w; x++)
                {
                    int xm1 = (x - 1 + w) % w;
                    int xp1 = (x + 1) % w;
                    int xm2 = (x - 2 + w) % w;
                    int xp2 = (x + 2) % w;

                    int i = y * w + x;

                    // Smooth multi-scale Sobel gradient on pre-filtered heights (zero high-frequency pixel sparkle)
                    float gxFine =
                        (blur1[ym1 * w + xp1] + 2.0f * blur1[y * w + xp1] + blur1[yp1 * w + xp1]) -
                        (blur1[ym1 * w + xm1] + 2.0f * blur1[y * w + xm1] + blur1[yp1 * w + xm1]);
                    float gyFine =
                        (blur1[yp1 * w + xm1] + 2.0f * blur1[yp1 * w + x] + blur1[yp1 * w + xp1]) -
                        (blur1[ym1 * w + xm1] + 2.0f * blur1[ym1 * w + x] + blur1[ym1 * w + xp1]);

                    float gxMed =
                        (blur2[ym2 * w + xp2] + 2.0f * blur2[y * w + xp2] + blur2[yp2 * w + xp2]) -
                        (blur2[ym2 * w + xm2] + 2.0f * blur2[y * w + xm2] + blur2[yp2 * w + xm2]);
                    float gyMed =
                        (blur2[yp2 * w + xm2] + 2.0f * blur2[yp2 * w + x] + blur2[yp2 * w + xp2]) -
                        (blur2[ym2 * w + xm2] + 2.0f * blur2[ym2 * w + x] + blur2[ym2 * w + xp2]);

                    float dx = (gxFine * 0.42f + gxMed * 0.58f) * normalStrength;
                    float dy = (gyFine * 0.42f + gyMed * 0.58f) * normalStrength;

                    // Tangent-space OpenGL (+Y) normal vector
                    float nx = -dx;
                    float ny = dy;
                    float nz = 1.0f;
                    float invLen = 1.0f / (float)Math.Sqrt(nx * nx + ny * ny + nz * nz);
                    nx *= invLen;
                    ny *= invLen;
                    nz *= invLen;

                    int idx = i * 3;
                    // Bitmap Format24bppRgb stores B, G, R
                    normalRgb[idx]     = ClampByte((nz * 0.5f + 0.5f) * 255.0f); // B = Z
                    normalRgb[idx + 1] = ClampByte((ny * 0.5f + 0.5f) * 255.0f); // G = Y
                    normalRgb[idx + 2] = ClampByte((nx * 0.5f + 0.5f) * 255.0f); // R = X

                    // Cavity Ambient Occlusion (R channel in ORM)
                    float cavity = Math.Max(0.0f, blur3[i] - blur1[i]);
                    float microCav = Math.Max(0.0f, blur2[i] - blur1[i]);
                    float ao = Clamp01(1.0f - (cavity * 2.0f + microCav * 1.1f) * aoStrength);

                    // Roughness (G channel in ORM): smooth, realistic range without sparkly noise
                    float deltaH = blur1[i] - blur3[i];
                    float rough = Clamp01(roughBase - deltaH * roughSpread + (1.0f - ao) * 0.18f);

                    // Metallic (B channel in ORM): patina/dust in crevices slightly reduces metalness
                    float metal = metalBase > 0.01f
                        ? Clamp01(metalBase - (1.0f - ao) * metalCreviceDrop)
                        : 0.0f;

                    // Pack ORM into RGB: R = AO, G = Roughness, B = Metallic (stored as B, G, R in 24bpp bitmap)
                    ormRgb[idx]     = ClampByte(metal * 255.0f); // B = Metallic
                    ormRgb[idx + 1] = ClampByte(rough * 255.0f); // G = Roughness
                    ormRgb[idx + 2] = ClampByte(ao * 255.0f);    // R = Ambient Occlusion

                    // Normalized Height map for Godot 4 Deep Parallax Occlusion Mapping
                    float hNorm = Clamp01(0.5f + (blur1[i] - blur3[i]) * 2.6f + (blur2[i] - 0.5f) * 0.45f);
                    byte hb = ClampByte(hNorm * 255.0f);
                    heightRgb[idx]     = hb;
                    heightRgb[idx + 1] = hb;
                    heightRgb[idx + 2] = hb;
                }
            }

            using (Bitmap normalBmp = BuildBitmapFromRgb(normalRgb, w, h))
            {
                normalBmp.Save(System.IO.Path.Combine(outDir, "normal.png"), ImageFormat.Png);
            }
            using (Bitmap ormBmp = BuildBitmapFromRgb(ormRgb, w, h))
            {
                ormBmp.Save(System.IO.Path.Combine(outDir, "orm.png"), ImageFormat.Png);
            }
            using (Bitmap heightBmp = BuildBitmapFromRgb(heightRgb, w, h))
            {
                heightBmp.Save(System.IO.Path.Combine(outDir, "height.png"), ImageFormat.Png);
            }
        }
    }

    private static float[] SeparableBoxBlur(float[] src, int w, int h, int radius)
    {
        float[] tmp = new float[w * h];
        float[] dst = new float[w * h];
        float inv = 1.0f / (radius * 2 + 1);

        for (int y = 0; y < h; y++)
        {
            int row = y * w;
            float sum = 0.0f;
            for (int k = -radius; k <= radius; k++)
            {
                sum += src[row + ((k + w) % w)];
            }
            for (int x = 0; x < w; x++)
            {
                tmp[row + x] = sum * inv;
                int sub = (x - radius + w) % w;
                int add = (x + radius + 1) % w;
                sum += src[row + add] - src[row + sub];
            }
        }

        for (int x = 0; x < w; x++)
        {
            float sum = 0.0f;
            for (int k = -radius; k <= radius; k++)
            {
                sum += tmp[((k + h) % h) * w + x];
            }
            for (int y = 0; y < h; y++)
            {
                dst[y * w + x] = sum * inv;
                int sub = (y - radius + h) % h;
                int add = (y + radius + 1) % h;
                sum += tmp[add * w + x] - tmp[sub * w + x];
            }
        }

        return dst;
    }

    private static byte[] ExtractRgb(Bitmap bmp)
    {
        int w = bmp.Width;
        int h = bmp.Height;
        BitmapData data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
        try
        {
            int stride = data.Stride;
            byte[] raw = new byte[stride * h];
            Marshal.Copy(data.Scan0, raw, 0, raw.Length);
            byte[] packed = new byte[w * h * 3];
            for (int y = 0; y < h; y++)
            {
                Buffer.BlockCopy(raw, y * stride, packed, y * w * 3, w * 3);
            }
            return packed;
        }
        finally
        {
            bmp.UnlockBits(data);
        }
    }

    private static Bitmap BuildBitmapFromRgb(byte[] packed, int w, int h)
    {
        Bitmap bmp = new Bitmap(w, h, PixelFormat.Format24bppRgb);
        BitmapData data = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        try
        {
            int stride = data.Stride;
            byte[] raw = new byte[stride * h];
            for (int y = 0; y < h; y++)
            {
                Buffer.BlockCopy(packed, y * w * 3, raw, y * stride, w * 3);
            }
            Marshal.Copy(raw, 0, data.Scan0, raw.Length);
        }
        finally
        {
            bmp.UnlockBits(data);
        }
        return bmp;
    }

    private static float Clamp01(float v) { return v < 0.0f ? 0.0f : (v > 1.0f ? 1.0f : v); }
    private static byte ClampByte(float v) { return v <= 0.0f ? (byte)0 : (v >= 255.0f ? (byte)255 : (byte)Math.Round(v)); }
}
"@

Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies System.Drawing

if (-not (Test-Path $ManifestPath)) {
    throw "Manifest not found: $ManifestPath"
}

$manifest = Get-Content -Path $ManifestPath -Raw | ConvertFrom-Json
New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null

$gltfImages = @()
$gltfTextures = @()
$gltfMaterials = @()

foreach ($entry in $manifest.materials) {
    $id = [string]$entry.id
    $src = [string]$entry.source
    $tier = [string]$entry.tier
    $size = if ($tier -eq "hero") { $HeroSize } else { $PropSize }
    $outDir = Join-Path $OutputRoot $id
    if (-not (Test-Path $src)) {
        Write-Warning "Skipping '$id': source not found at $src"
        continue
    }
    $resolvedSrc = (Resolve-Path $src).Path
    $tmpCopy = Join-Path $env:TEMP ("pbr_src_" + $id + [System.IO.Path]::GetExtension($resolvedSrc))
    Copy-Item -Path $resolvedSrc -Destination $tmpCopy -Force
    $src = $tmpCopy

    Write-Host "Processing PBR set '$id' ($($size)x$($size), ORM + Height) from $src ..."
    [PbrProcessor]::ProcessTextureSet(
        $src,
        $outDir,
        $size,
        [float]$entry.normal_strength,
        [float]$entry.roughness_base,
        [float]$entry.roughness_spread,
        [float]$entry.metallic_base,
        [float]$entry.metallic_crevice_drop,
        [float]$entry.ao_strength,
        [bool]$entry.neutralize_albedo
    )

    # Register in engine-agnostic glTF 2.0 material library (standard ORM occlusion + metallicRoughness)
    $imgAlbedoIdx = $gltfImages.Count
    $gltfImages += @{ uri = "$id/albedo.png" }
    $gltfTextures += @{ source = $imgAlbedoIdx; sampler = 0 }

    $imgNormalIdx = $gltfImages.Count
    $gltfImages += @{ uri = "$id/normal.png" }
    $gltfTextures += @{ source = $imgNormalIdx; sampler = 0 }

    $imgOrmIdx = $gltfImages.Count
    $gltfImages += @{ uri = "$id/orm.png" }
    $gltfTextures += @{ source = $imgOrmIdx; sampler = 0 }

    $gltfMaterials += @{
        name = $id
        pbrMetallicRoughness = @{
            baseColorTexture = @{ index = $imgAlbedoIdx }
            metallicRoughnessTexture = @{ index = $imgOrmIdx }
            metallicFactor = if ([float]$entry.metallic_base -gt 0.01) { 1.0 } else { 0.0 }
            roughnessFactor = 1.0
        }
        normalTexture = @{ index = $imgNormalIdx; scale = 1.0 }
        occlusionTexture = @{ index = $imgOrmIdx; strength = 1.0 }
    }
}

# Export standard engine-agnostic glTF 2.0 PBR Material Library
$gltf = [ordered]@{
    asset = @{
        version = "2.0"
        generator = "Tiny Dungeon Engine-Agnostic AI PBR & ORM Pipeline"
    }
    samplers = @(
        @{
            magFilter = 9729
            minFilter = 9987
            wrapS = 10497
            wrapT = 10497
        }
    )
    images = $gltfImages
    textures = $gltfTextures
    materials = $gltfMaterials
}

$gltfPath = Join-Path $OutputRoot "tiny_dungeon_pbr_materials.gltf"
$gltf | ConvertTo-Json -Depth 8 | Set-Content -Path $gltfPath -Encoding UTF8
Write-Host "Exported glTF 2.0 PBR Material Library: $gltfPath"
