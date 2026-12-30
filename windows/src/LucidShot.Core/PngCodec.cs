using System.Buffers.Binary;
using System.IO.Compression;

namespace LucidShot.Core;

/// <summary>
/// Lightweight, zero-dependency RGBA pixel image buffer (4 bytes per pixel: R, G, B, A).
/// </summary>
public sealed class RgbaImage
{
    public int Width { get; }
    public int Height { get; }
    public byte[] Pixels { get; }

    public RgbaImage(int width, int height, byte[]? pixels = null)
    {
        if (width <= 0 || height <= 0) throw new ArgumentOutOfRangeException(nameof(width));
        Width = width;
        Height = height;
        Pixels = pixels ?? new byte[width * height * 4];
        if (Pixels.Length != width * height * 4)
        {
            throw new ArgumentException("Pixel buffer length mismatch.", nameof(pixels));
        }
    }

    public static RgbaImage CreateSolid(int width, int height, byte r, byte g, byte b, byte a = 255)
    {
        var img = new RgbaImage(width, height);
        var p = img.Pixels;
        for (int i = 0; i < p.Length; i += 4)
        {
            p[i] = r;
            p[i + 1] = g;
            p[i + 2] = b;
            p[i + 3] = a;
        }
        return img;
    }

    public void SetPixel(int x, int y, byte r, byte g, byte b, byte a = 255)
    {
        if ((uint)x >= (uint)Width || (uint)y >= (uint)Height) return;
        int idx = (y * Width + x) * 4;
        Pixels[idx] = r;
        Pixels[idx + 1] = g;
        Pixels[idx + 2] = b;
        Pixels[idx + 3] = a;
    }

    public void BlendPixel(int x, int y, byte r, byte g, byte b, byte a)
    {
        if ((uint)x >= (uint)Width || (uint)y >= (uint)Height || a == 0) return;
        int idx = (y * Width + x) * 4;
        if (a == 255)
        {
            Pixels[idx] = r;
            Pixels[idx + 1] = g;
            Pixels[idx + 2] = b;
            Pixels[idx + 3] = 255;
            return;
        }
        float sa = a / 255f;
        float da = Pixels[idx + 3] / 255f;
        float outA = sa + da * (1f - sa);
        if (outA <= 0f) return;
        Pixels[idx] = (byte)Math.Clamp((r * sa + Pixels[idx] * da * (1f - sa)) / outA, 0f, 255f);
        Pixels[idx + 1] = (byte)Math.Clamp((g * sa + Pixels[idx + 1] * da * (1f - sa)) / outA, 0f, 255f);
        Pixels[idx + 2] = (byte)Math.Clamp((b * sa + Pixels[idx + 2] * da * (1f - sa)) / outA, 0f, 255f);
        Pixels[idx + 3] = (byte)Math.Clamp(outA * 255f, 0f, 255f);
    }

    public RgbaImage ResizeBilinear(int newW, int newH)
    {
        if (newW == Width && newH == Height)
        {
            var copy = new byte[Pixels.Length];
            Buffer.BlockCopy(Pixels, 0, copy, 0, Pixels.Length);
            return new RgbaImage(Width, Height, copy);
        }

        var dst = new RgbaImage(newW, newH);
        float scaleX = (float)Width / newW;
        float scaleY = (float)Height / newH;

        for (int y = 0; y < newH; y++)
        {
            float sy = Math.Clamp((y + 0.5f) * scaleY - 0.5f, 0f, Width > 0 ? Height - 1f : 0f);
            int y0 = (int)sy;
            int y1 = Math.Min(y0 + 1, Height - 1);
            float fy = sy - y0;

            for (int x = 0; x < newW; x++)
            {
                float sx = Math.Clamp((x + 0.5f) * scaleX - 0.5f, 0f, Width - 1f);
                int x0 = (int)sx;
                int x1 = Math.Min(x0 + 1, Width - 1);
                float fx = sx - x0;

                int i00 = (y0 * Width + x0) * 4;
                int i10 = (y0 * Width + x1) * 4;
                int i01 = (y1 * Width + x0) * 4;
                int i11 = (y1 * Width + x1) * 4;
                int di = (y * newW + x) * 4;

                for (int c = 0; c < 4; c++)
                {
                    float top = Pixels[i00 + c] * (1f - fx) + Pixels[i10 + c] * fx;
                    float bot = Pixels[i01 + c] * (1f - fx) + Pixels[i11 + c] * fx;
                    dst.Pixels[di + c] = (byte)Math.Clamp(top * (1f - fy) + bot * fy, 0f, 255f);
                }
            }
        }
        return dst;
    }

    public byte[] ToPngBytes() => PngCodec.Encode(this);
}

/// <summary>
/// Pure .NET 8 PNG encoder (RGBA8, zlib deflate, CRC32) with zero OS/native library dependencies.
/// </summary>
public static class PngCodec
{
    private static readonly byte[] Signature = [137, 80, 78, 71, 13, 10, 26, 10];
    private static readonly uint[] CrcTable = BuildCrcTable();

    public static byte[] Encode(RgbaImage img)
    {
        using var ms = new MemoryStream(img.Width * img.Height + 1024);
        ms.Write(Signature);

        // IHDR
        Span<byte> ihdr = stackalloc byte[13];
        BinaryPrimitives.WriteInt32BigEndian(ihdr[0..4], img.Width);
        BinaryPrimitives.WriteInt32BigEndian(ihdr[4..8], img.Height);
        ihdr[8] = 8;  // bit depth
        ihdr[9] = 6;  // color type: RGBA
        ihdr[10] = 0; // compression
        ihdr[11] = 0; // filter
        ihdr[12] = 0; // interlace
        WriteChunk(ms, "IHDR"u8, ihdr);

        // IDAT (filter byte 1 = Sub per scanline for better compression)
        int stride = img.Width * 4;
        var raw = new byte[(stride + 1) * img.Height];
        for (int y = 0; y < img.Height; y++)
        {
            int dstRow = y * (stride + 1);
            int srcRow = y * stride;
            raw[dstRow] = 1; // Sub filter
            for (int i = 0; i < stride; i++)
            {
                byte cur = img.Pixels[srcRow + i];
                byte left = i >= 4 ? img.Pixels[srcRow + i - 4] : (byte)0;
                raw[dstRow + 1 + i] = unchecked((byte)(cur - left));
            }
        }

        byte[] compressed;
        using (var cms = new MemoryStream())
        {
            using (var z = new ZLibStream(cms, CompressionLevel.Fastest, leaveOpen: true))
            {
                z.Write(raw, 0, raw.Length);
            }
            compressed = cms.ToArray();
        }
        WriteChunk(ms, "IDAT"u8, compressed);
        WriteChunk(ms, "IEND"u8, ReadOnlySpan<byte>.Empty);
        return ms.ToArray();
    }

    private static void WriteChunk(Stream s, ReadOnlySpan<byte> type, ReadOnlySpan<byte> data)
    {
        Span<byte> lenBytes = stackalloc byte[4];
        BinaryPrimitives.WriteInt32BigEndian(lenBytes, data.Length);
        s.Write(lenBytes);
        s.Write(type);
        if (!data.IsEmpty) s.Write(data);

        uint crc = 0xFFFFFFFFu;
        crc = UpdateCrc(crc, type);
        crc = UpdateCrc(crc, data);
        crc ^= 0xFFFFFFFFu;

        Span<byte> crcBytes = stackalloc byte[4];
        BinaryPrimitives.WriteUInt32BigEndian(crcBytes, crc);
        s.Write(crcBytes);
    }

    private static uint[] BuildCrcTable()
    {
        var table = new uint[256];
        for (uint n = 0; n < 256; n++)
        {
            uint c = n;
            for (int k = 0; k < 8; k++)
            {
                c = (c & 1) != 0 ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
            }
            table[n] = c;
        }
        return table;
    }

    private static uint UpdateCrc(uint crc, ReadOnlySpan<byte> buf)
    {
        foreach (byte b in buf)
        {
            crc = CrcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
        }
        return crc;
    }
}
