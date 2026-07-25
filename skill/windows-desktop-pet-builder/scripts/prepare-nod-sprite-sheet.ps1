param(
    [Parameter(Mandatory = $true)]
    [string] $SourcePath,

    [Parameter(Mandatory = $true)]
    [string] $IdleReferencePath,

    [Parameter(Mandatory = $true)]
    [string] $OutputDirectory,

    [string] $PreviewPath,

    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')]
    [string] $FramePrefix = 'music-nod'
)

$ErrorActionPreference = 'Stop'

function Get-SafePngDimensions {
    param(
        [Parameter(Mandatory = $true)]
        [string] $LiteralPath,

        [Parameter(Mandatory = $true)]
        [long] $MaximumPixels
    )

    $header = [byte[]]::new(24)
    $stream = [IO.File]::Open(
        $LiteralPath,
        [IO.FileMode]::Open,
        [IO.FileAccess]::Read,
        [IO.FileShare]::Read
    )
    try {
        $offset = 0
        while ($offset -lt $header.Length) {
            $read = $stream.Read(
                $header,
                $offset,
                $header.Length - $offset
            )
            if ($read -eq 0) {
                throw "PNG header is incomplete: $LiteralPath"
            }
            $offset += $read
        }
    }
    finally {
        $stream.Dispose()
    }

    $signature = [byte[]](137, 80, 78, 71, 13, 10, 26, 10)
    for ($index = 0; $index -lt $signature.Length; $index++) {
        if ($header[$index] -ne $signature[$index]) {
            throw "Only PNG input is supported: $LiteralPath"
        }
    }
    if (
        $header[12] -ne 73 -or
        $header[13] -ne 72 -or
        $header[14] -ne 68 -or
        $header[15] -ne 82
    ) {
        throw "PNG is missing its IHDR header: $LiteralPath"
    }

    [uint64] $width =
        [uint64]$header[16] * 16777216 +
        [uint64]$header[17] * 65536 +
        [uint64]$header[18] * 256 +
        [uint64]$header[19]
    [uint64] $height =
        [uint64]$header[20] * 16777216 +
        [uint64]$header[21] * 65536 +
        [uint64]$header[22] * 256 +
        [uint64]$header[23]
    [uint64] $pixels = $width * $height
    if (
        $width -lt 1 -or
        $height -lt 1 -or
        $width -gt [int]::MaxValue -or
        $height -gt [int]::MaxValue -or
        $pixels -gt [uint64]$MaximumPixels
    ) {
        throw "PNG dimensions exceed the pixel safety limit: $LiteralPath"
    }

    [pscustomobject]@{
        Width = [int]$width
        Height = [int]$height
        Pixels = [long]$pixels
    }
}

$resolvedSource = [IO.Path]::GetFullPath($SourcePath)
$resolvedIdle = [IO.Path]::GetFullPath($IdleReferencePath)
$resolvedOutput = [IO.Path]::GetFullPath($OutputDirectory)
$resolvedPreview = if ($PreviewPath) {
    [IO.Path]::GetFullPath($PreviewPath)
}
else {
    $null
}

if (-not (Test-Path -LiteralPath $resolvedSource -PathType Leaf)) {
    throw "Sprite sheet not found: $resolvedSource"
}
if (-not (Test-Path -LiteralPath $resolvedIdle -PathType Leaf)) {
    throw "Idle reference not found: $resolvedIdle"
}
if ((Get-Item -LiteralPath $resolvedSource).Length -gt 100MB) {
    throw 'Sprite sheet exceeds the 100 MB safety limit.'
}
if ((Get-Item -LiteralPath $resolvedIdle).Length -gt 100MB) {
    throw 'Idle reference exceeds the 100 MB safety limit.'
}
$null = Get-SafePngDimensions `
    -LiteralPath $resolvedSource `
    -MaximumPixels 50000000
$null = Get-SafePngDimensions `
    -LiteralPath $resolvedIdle `
    -MaximumPixels 16000000

New-Item -ItemType Directory -Force -Path $resolvedOutput | Out-Null
if ($resolvedPreview) {
    New-Item -ItemType Directory -Force -Path (
        Split-Path -Parent $resolvedPreview
    ) | Out-Null
}

$frameNames = @('up', 'down-1', 'down-2', 'down-3', 'rebound')
$finalFramePaths = @(
    $frameNames | ForEach-Object {
        Join-Path $resolvedOutput "$FramePrefix-$_.png"
    }
)
$finalPaths = @($finalFramePaths)
if ($resolvedPreview) {
    $finalPaths += $resolvedPreview
}
$duplicateTargets = @(
    $finalPaths |
        Group-Object -Property { $_.ToUpperInvariant() } |
        Where-Object Count -gt 1
)
if ($duplicateTargets.Count -gt 0) {
    throw 'Preview path must not match a generated frame path.'
}
$existingTargets = @(
    $finalPaths | Where-Object { Test-Path -LiteralPath $_ }
)
if ($existingTargets.Count -gt 0) {
    throw (
        "Refusing to overwrite existing output:`n" +
        ($existingTargets -join "`n")
    )
}

$transactionDirectory = Join-Path $resolvedOutput (
    '.nod-build-' + [guid]::NewGuid().ToString('N')
)
New-Item -ItemType Directory -Path $transactionDirectory | Out-Null
$temporaryPreview = if ($resolvedPreview) {
    Join-Path $transactionDirectory 'preview.png'
}
else {
    $null
}

Add-Type -AssemblyName System.Drawing

if (-not ('DesktopPetNodSheetProcessor' -as [type])) {
    $processorSource = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class DesktopPetNodSheetProcessor
{
    private static int OutputWidth;
    private static int OutputHeight;
    private static readonly string[] FrameNames =
    {
        "up", "down-1", "down-2", "down-3", "rebound"
    };

    public static void Build(
        string sourcePath,
        string idleReferencePath,
        string outputDirectory,
        string previewPath,
        string framePrefix)
    {
        using (Bitmap source = new Bitmap(sourcePath))
        using (Bitmap idleReference = new Bitmap(idleReferencePath))
        {
            long sourcePixels = (long)source.Width * source.Height;
            long idlePixels =
                (long)idleReference.Width * idleReference.Height;
            if (sourcePixels > 50000000L || idlePixels > 16000000L)
            {
                throw new InvalidDataException(
                    "Input image dimensions exceed the pixel safety limit.");
            }
            if (idleReference.Width < 2 || idleReference.Height < 2)
            {
                throw new InvalidDataException(
                    "The idle reference canvas is too small.");
            }
            OutputWidth = idleReference.Width;
            OutputHeight = idleReference.Height;

            if (source.Width < FrameNames.Length * 32 ||
                source.Height < 32)
            {
                throw new InvalidDataException(
                    "The sprite sheet must contain five usable horizontal cells.");
            }
            double averageCellWidth =
                source.Width / (double)FrameNames.Length;
            double cellAspect = averageCellWidth / source.Height;
            double idleAspect =
                idleReference.Width / (double)idleReference.Height;
            double aspectRatio = cellAspect / idleAspect;
            if (aspectRatio < 0.5 || aspectRatio > 2.0)
            {
                throw new InvalidDataException(
                    "Sprite cells do not resemble the idle canvas aspect.");
            }

            List<Bitmap> frames = new List<Bitmap>();
            try
            {
                for (int index = 0; index < FrameNames.Length; index++)
                {
                    int left = (int)Math.Round(
                        index * source.Width / (double)FrameNames.Length);
                    int right = (int)Math.Round(
                        (index + 1) * source.Width /
                        (double)FrameNames.Length);
                    Bitmap frame = CropCell(
                        source,
                        new Rectangle(left, 0, right - left, source.Height));
                    PrepareBackground(frame, index);
                    Bitmap connected = KeepLargestComponent(frame);
                    frame.Dispose();
                    Bitmap centered = CenterHorizontally(connected);
                    connected.Dispose();
                    frames.Add(centered);
                }

                ValidateFrameSet(frames);
                List<Bitmap> fitted = FitToIdleReference(frames, idleReference);
                foreach (Bitmap frame in frames)
                {
                    frame.Dispose();
                }
                frames = fitted;

                int minimumBaseline = Int32.MaxValue;
                int maximumBaseline = Int32.MinValue;
                List<Rectangle> boundsByFrame = new List<Rectangle>();
                for (int index = 0; index < frames.Count; index++)
                {
                    Rectangle bounds = GetAlphaBounds(frames[index], 20);
                    boundsByFrame.Add(bounds);
                    minimumBaseline = Math.Min(
                        minimumBaseline, bounds.Bottom - 1);
                    maximumBaseline = Math.Max(
                        maximumBaseline, bounds.Bottom - 1);
                }

                if (maximumBaseline - minimumBaseline > 3)
                {
                    throw new InvalidDataException(
                        "Foot baseline spread exceeds 3 px.");
                }

                for (int index = 0; index < frames.Count; index++)
                {
                    string outputPath = Path.Combine(
                        outputDirectory,
                        framePrefix + "-" + FrameNames[index] + ".png");
                    frames[index].Save(outputPath, ImageFormat.Png);
                    Console.WriteLine(
                        "frame " + FrameNames[index] + " bounds=" +
                        boundsByFrame[index].ToString());
                }

                if (!String.IsNullOrWhiteSpace(previewPath))
                {
                    SavePreview(frames, previewPath);
                    Console.WriteLine("preview ready");
                }
            }
            finally
            {
                foreach (Bitmap frame in frames)
                {
                    frame.Dispose();
                }
            }
        }
    }

    private static Bitmap CropCell(Bitmap source, Rectangle sourceRectangle)
    {
        Bitmap output = NewTransparentBitmap(
            sourceRectangle.Width, sourceRectangle.Height);
        using (Graphics graphics = Graphics.FromImage(output))
        {
            graphics.CompositingMode = CompositingMode.SourceCopy;
            graphics.DrawImage(
                source,
                new Rectangle(
                    0, 0, sourceRectangle.Width, sourceRectangle.Height),
                sourceRectangle,
                GraphicsUnit.Pixel);
        }
        return output;
    }

    private static void PrepareBackground(Bitmap bitmap, int frameIndex)
    {
        int transparent = 0;
        int green = 0;
        int samples = 0;
        Action<int, int> sample = delegate(int x, int y)
        {
            Color color = bitmap.GetPixel(x, y);
            samples++;
            if (color.A <= 16)
            {
                transparent++;
            }
            if (color.A >= 128 &&
                color.G >= 80 &&
                color.G - Math.Max(color.R, color.B) >= 20)
            {
                green++;
            }
        };

        for (int x = 0; x < bitmap.Width; x++)
        {
            sample(x, 0);
            sample(x, bitmap.Height - 1);
        }
        for (int y = 1; y < bitmap.Height - 1; y++)
        {
            sample(0, y);
            sample(bitmap.Width - 1, y);
        }

        double transparentRatio = transparent / (double)samples;
        double greenRatio = green / (double)samples;
        if (transparentRatio >= 0.65)
        {
            Console.WriteLine(
                "frame " + FrameNames[frameIndex] +
                " background=transparent");
            return;
        }
        if (greenRatio >= 0.80)
        {
            ApplyGreenKey(bitmap);
            Console.WriteLine(
                "frame " + FrameNames[frameIndex] +
                " background=green-key");
            return;
        }

        throw new InvalidDataException(
            "Frame " + FrameNames[frameIndex] +
            " needs a transparent or uniform green border.");
    }

    private static void ApplyGreenKey(Bitmap bitmap)
    {
        for (int y = 0; y < bitmap.Height; y++)
        {
            for (int x = 0; x < bitmap.Width; x++)
            {
                Color color = bitmap.GetPixel(x, y);
                double greenLevel = (color.G - 96.0) / 120.0;
                double greenDominance =
                    (color.G - Math.Max(color.R, color.B) - 12.0) / 86.0;
                double background = Clamp(
                    Math.Min(greenLevel, greenDominance), 0.0, 1.0);
                int alpha = (int)Math.Round(
                    color.A * (1.0 - background));
                int deSpilledGreen = Math.Min(
                    color.G, Math.Max(color.R, color.B));
                bitmap.SetPixel(
                    x,
                    y,
                    Color.FromArgb(
                        ClampByte(alpha),
                        color.R,
                        deSpilledGreen,
                        color.B));
            }
        }
    }

    private static Bitmap KeepLargestComponent(Bitmap source)
    {
        int width = source.Width;
        int height = source.Height;
        bool[,] foreground = new bool[height, width];
        bool[,] visited = new bool[height, width];
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                foreground[y, x] = source.GetPixel(x, y).A >= 6;
            }
        }

        List<Point> largest = new List<Point>();
        int[] offsets = { -1, 0, 1 };
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                if (!foreground[y, x] || visited[y, x])
                {
                    continue;
                }

                List<Point> component = new List<Point>();
                Queue<Point> queue = new Queue<Point>();
                queue.Enqueue(new Point(x, y));
                visited[y, x] = true;
                while (queue.Count > 0)
                {
                    Point point = queue.Dequeue();
                    component.Add(point);
                    foreach (int offsetY in offsets)
                    {
                        foreach (int offsetX in offsets)
                        {
                            int nextX = point.X + offsetX;
                            int nextY = point.Y + offsetY;
                            if (nextX < 0 || nextY < 0 ||
                                nextX >= width || nextY >= height ||
                                visited[nextY, nextX] ||
                                !foreground[nextY, nextX])
                            {
                                continue;
                            }
                            visited[nextY, nextX] = true;
                            queue.Enqueue(new Point(nextX, nextY));
                        }
                    }
                }

                if (component.Count > largest.Count)
                {
                    largest = component;
                }
            }
        }

        if (largest.Count == 0)
        {
            throw new InvalidDataException(
                "No foreground character remained after chroma keying.");
        }

        bool[,] keep = new bool[height, width];
        foreach (Point point in largest)
        {
            keep[point.Y, point.X] = true;
        }

        Bitmap output = NewTransparentBitmap(width, height);
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                if (keep[y, x])
                {
                    output.SetPixel(x, y, source.GetPixel(x, y));
                }
            }
        }
        return output;
    }

    private static Bitmap CenterHorizontally(Bitmap source)
    {
        Rectangle bounds = GetAlphaBounds(source, 20);
        double currentCenter = (bounds.Left + bounds.Right - 1) / 2.0;
        double desiredCenter = (source.Width - 1) / 2.0;
        int shiftX = (int)Math.Round(desiredCenter - currentCenter);
        Bitmap output = NewTransparentBitmap(source.Width, source.Height);
        using (Graphics graphics = Graphics.FromImage(output))
        {
            graphics.CompositingMode = CompositingMode.SourceCopy;
            graphics.DrawImageUnscaled(source, shiftX, 0);
        }
        return output;
    }

    private static void ValidateFrameSet(List<Bitmap> frames)
    {
        Rectangle upBounds = GetAlphaBounds(frames[0], 20);
        for (int index = 0; index < frames.Count; index++)
        {
            Rectangle bounds = GetAlphaBounds(frames[index], 20);
            double widthRatio = bounds.Width / (double)upBounds.Width;
            double heightRatio = bounds.Height / (double)upBounds.Height;
            if (bounds.Width < frames[index].Width * 0.10 ||
                bounds.Height < frames[index].Height * 0.10 ||
                widthRatio < 0.65 || widthRatio > 1.35 ||
                heightRatio < 0.65 || heightRatio > 1.35)
            {
                throw new InvalidDataException(
                    "Frame " + FrameNames[index] +
                    " does not contain a consistent full-body silhouette.");
            }
        }
    }

    private static List<Bitmap> FitToIdleReference(
        List<Bitmap> frames,
        Bitmap idleReference)
    {
        Rectangle idleBounds = GetAlphaBounds(idleReference, 20);
        Rectangle upBounds = GetAlphaBounds(frames[0], 20);
        double scaleX = idleBounds.Width / (double)upBounds.Width;
        double scaleY = idleBounds.Height / (double)upBounds.Height;
        double scale = Math.Min(scaleX, scaleY);
        double sourceCenter = (upBounds.Left + upBounds.Right - 1) / 2.0;
        double targetCenter =
            (idleBounds.Left + idleBounds.Right - 1) / 2.0;
        int destinationX = (int)Math.Round(
            targetCenter - sourceCenter * scale);
        int destinationY = (int)Math.Round(
            idleBounds.Bottom - 1 - (upBounds.Bottom - 1) * scale);

        List<Bitmap> fitted = new List<Bitmap>();
        foreach (Bitmap frame in frames)
        {
            int scaledWidth = (int)Math.Round(frame.Width * scale);
            int scaledHeight = (int)Math.Round(frame.Height * scale);
            Bitmap output = NewTransparentBitmap(OutputWidth, OutputHeight);
            using (Graphics graphics = Graphics.FromImage(output))
            {
                ConfigureGraphics(graphics);
                graphics.DrawImage(
                    frame,
                    new Rectangle(
                        destinationX,
                        destinationY,
                        scaledWidth,
                        scaledHeight),
                    new Rectangle(0, 0, frame.Width, frame.Height),
                    GraphicsUnit.Pixel);
            }
            fitted.Add(output);
        }
        return fitted;
    }

    private static Rectangle GetAlphaBounds(Bitmap bitmap, int threshold)
    {
        int minimumX = bitmap.Width;
        int minimumY = bitmap.Height;
        int maximumX = -1;
        int maximumY = -1;
        for (int y = 0; y < bitmap.Height; y++)
        {
            for (int x = 0; x < bitmap.Width; x++)
            {
                if (bitmap.GetPixel(x, y).A < threshold)
                {
                    continue;
                }
                minimumX = Math.Min(minimumX, x);
                minimumY = Math.Min(minimumY, y);
                maximumX = Math.Max(maximumX, x);
                maximumY = Math.Max(maximumY, y);
            }
        }
        if (maximumX < minimumX || maximumY < minimumY)
        {
            throw new InvalidDataException(
                "The image has no visible alpha bounds.");
        }
        return Rectangle.FromLTRB(
            minimumX, minimumY, maximumX + 1, maximumY + 1);
    }

    private static void SavePreview(
        List<Bitmap> frames,
        string previewPath)
    {
        const int padding = 14;
        int scaleByWidth =
            (12000 / frames.Count - padding * 2) / OutputWidth;
        int scaleByHeight = (8000 - 50) / OutputHeight;
        int scale = Math.Min(3, Math.Min(scaleByWidth, scaleByHeight));
        if (scale < 1)
        {
            throw new InvalidDataException(
                "Idle canvas is too large for a safe preview.");
        }
        int cellWidth = checked(OutputWidth * scale + padding * 2);
        int cellHeight = checked(OutputHeight * scale + 50);
        int previewWidth = checked(cellWidth * frames.Count);
        long previewPixels = (long)previewWidth * cellHeight;
        if (previewPixels > 100000000L)
        {
            throw new InvalidDataException(
                "Preview dimensions exceed the pixel safety limit.");
        }
        using (Bitmap preview = new Bitmap(
            previewWidth,
            cellHeight,
            PixelFormat.Format32bppArgb))
        using (Graphics graphics = Graphics.FromImage(preview))
        using (Brush label = new SolidBrush(Color.White))
        using (Font font = new Font("Arial", 10.0f))
        {
            graphics.Clear(Color.FromArgb(255, 16, 28, 43));
            graphics.CompositingMode = CompositingMode.SourceOver;
            graphics.CompositingQuality = CompositingQuality.HighQuality;
            graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
            graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
            graphics.SmoothingMode = SmoothingMode.HighQuality;
            for (int index = 0; index < frames.Count; index++)
            {
                int left = index * cellWidth + padding;
                graphics.DrawImage(
                    frames[index],
                    new Rectangle(
                        left,
                        padding,
                        OutputWidth * scale,
                        OutputHeight * scale));
                graphics.DrawString(
                    FrameNames[index],
                    font,
                    label,
                    left,
                    padding + OutputHeight * scale + 8);
            }
            preview.Save(previewPath, ImageFormat.Png);
        }
    }

    private static Bitmap NewTransparentBitmap(int width, int height)
    {
        Bitmap bitmap = new Bitmap(
            width, height, PixelFormat.Format32bppArgb);
        using (Graphics graphics = Graphics.FromImage(bitmap))
        {
            graphics.Clear(Color.Transparent);
        }
        return bitmap;
    }

    private static void ConfigureGraphics(Graphics graphics)
    {
        graphics.CompositingMode = CompositingMode.SourceCopy;
        graphics.CompositingQuality = CompositingQuality.HighQuality;
        graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
        graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
        graphics.SmoothingMode = SmoothingMode.HighQuality;
    }

    private static double Clamp(double value, double minimum, double maximum)
    {
        return Math.Max(minimum, Math.Min(maximum, value));
    }

    private static int ClampByte(int value)
    {
        return Math.Max(0, Math.Min(255, value));
    }
}
'@

    Add-Type -TypeDefinition $processorSource -Language CSharp `
        -ReferencedAssemblies 'System.Drawing.dll'
}

$movedPaths = [System.Collections.Generic.List[string]]::new()
try {
    [DesktopPetNodSheetProcessor]::Build(
        $resolvedSource,
        $resolvedIdle,
        $transactionDirectory,
        $temporaryPreview,
        $FramePrefix
    )

    $moves = for ($index = 0; $index -lt $frameNames.Count; $index++) {
        [pscustomobject]@{
            Temporary = Join-Path $transactionDirectory (
                "$FramePrefix-$($frameNames[$index]).png"
            )
            Final = $finalFramePaths[$index]
        }
    }
    if ($resolvedPreview) {
        $moves += [pscustomobject]@{
            Temporary = $temporaryPreview
            Final = $resolvedPreview
        }
    }

    foreach ($move in $moves) {
        Move-Item -LiteralPath $move.Temporary -Destination $move.Final
        $movedPaths.Add($move.Final)
        Write-Output $move.Final
    }
}
catch {
    foreach ($movedPath in $movedPaths) {
        if (Test-Path -LiteralPath $movedPath -PathType Leaf) {
            Remove-Item -LiteralPath $movedPath -Force
        }
    }
    throw
}
finally {
    $temporaryPaths = @(
        $frameNames | ForEach-Object {
            Join-Path $transactionDirectory "$FramePrefix-$_.png"
        }
    )
    if ($temporaryPreview) {
        $temporaryPaths += $temporaryPreview
    }
    foreach ($temporaryPath in $temporaryPaths) {
        if (Test-Path -LiteralPath $temporaryPath -PathType Leaf) {
            Remove-Item -LiteralPath $temporaryPath -Force
        }
    }
    if (
        (Test-Path -LiteralPath $transactionDirectory -PathType Container) -and
        @(Get-ChildItem -LiteralPath $transactionDirectory -Force).Count -eq 0
    ) {
        Remove-Item -LiteralPath $transactionDirectory -Force
    }
}
