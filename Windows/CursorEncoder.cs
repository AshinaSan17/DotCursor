using System;
using System.IO;
using System.Text;

namespace DotCursor
{
    // RIFF ACON animation with complete multi-size CUR frames. No system API is called here.
    internal static class CursorEncoder
    {
        // The Windows ANI loader rejects some multi-size frames with large image offsets.
        // Smallest first keeps all six starting offsets below 64 KiB.
        public static readonly int[] Sizes = { 32, 40, 48, 64, 80, 96 };

        public static byte[] Encode(Sprite sprite, byte[] data, bool still, bool edge)
        {
            if (!sprite.Animated(still)) return Frame(sprite, data, 0, edge);
            using (var stream = new MemoryStream())
            using (var w = new BinaryWriter(stream))
            {
                int count = sprite.Count;
                Chunk(w, "RIFF", () =>
                {
                    Tag(w, "ACON");
                    Chunk(w, "anih", () =>
                    {
                        foreach (int n in new[] { 36, count, count, 0, 0, 0, 0, sprite.Duration(0), 1 }) w.Write(n);
                    });
                    Chunk(w, "rate", () =>
                    {
                        for (int i = 0; i < count; i++) w.Write(sprite.Duration(i));
                    });
                    Chunk(w, "LIST", () =>
                    {
                        Tag(w, "fram");
                        for (int i = 0; i < count; i++)
                            Chunk(w, "icon", () => w.Write(Frame(sprite, data, i, edge)));
                    });
                });
                return stream.ToArray();
            }
        }

        private static void Tag(BinaryWriter w, string tag) => w.Write(Encoding.ASCII.GetBytes(tag));
        private static void Chunk(BinaryWriter w, string name, Action body)
        {
            Tag(w, name);
            Stream stream = w.BaseStream;
            long at = stream.Position;
            w.Write(0);
            body();
            int size = checked((int)(stream.Position - at - 4));
            stream.Position = at;
            w.Write(size);
            stream.Position = at + 4 + size;
            if ((size & 1) == 1) w.Write((byte)0);
        }

        private static byte[] Frame(Sprite s, byte[] pixels, int index, bool edge)
        {
            using (var stream = new MemoryStream())
            using (var w = new BinaryWriter(stream))
            {
                w.Write((ushort)0); w.Write((ushort)2); w.Write((ushort)Sizes.Length);
                int offset = 6 + Sizes.Length * 16;
                foreach (int n in Sizes)
                {
                    int bytes = 40 + 4 * n * n + ((n + 31) / 32) * 4 * n;
                    w.Write((byte)n); w.Write((byte)n); w.Write((ushort)0);
                    w.Write((ushort)Math.Round(s.X * n)); w.Write((ushort)Math.Round(s.Y * n));
                    w.Write(bytes); w.Write(offset);
                    offset += bytes;
                }
                foreach (int n in Sizes)
                {
                    int maskWidth = ((n + 31) / 32) * 4;
                    byte[] mask = new byte[n * maskWidth];
                    byte[] image = Scale(pixels, index * Sprite.Bytes, n);
                    if (edge) Outline(image, n);
                    w.Write(40); w.Write(n); w.Write(n * 2); w.Write((ushort)1); w.Write((ushort)32);
                    w.Write(0); w.Write(n * n * 4);
                    for (int i = 0; i < 4; i++) w.Write(0);
                    // CUR uses bottom-up, straight-alpha BGRA, plus a padded monochrome AND mask.
                    for (int row = 0; row < n; row++)
                    {
                        int line = (n - row - 1) * n * 4;
                        for (int x = 0; x < n; x++)
                        {
                            int p = line + 4 * x, alpha = image[p + 3];
                            if (alpha == 0) mask[row * maskWidth + x / 8] |= (byte)(128 >> (x & 7));
                            else if (alpha < 255)
                                for (int c = 0; c < 3; c++)
                                    image[p + c] = (byte)Math.Min(255, (image[p + c] * 255 + alpha / 2) / alpha);
                        }
                        w.Write(image, line, n * 4);
                    }
                    w.Write(mask);
                }
                if (stream.Length != offset) throw new InvalidDataException("CUR length mismatch");
                return stream.ToArray();
            }
        }

        private static byte[] Scale(byte[] source, int start, int n)
        {
            const int side = Sprite.Side, area = side * side;
            byte[] dest = new byte[n * n * 4];
            // Area filtering in premultiplied alpha avoids dark halos around the cloud.
            for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++)
                {
                    int x0 = x * side, x1 = x0 + side, y0 = y * side, y1 = y0 + side;
                    int b = 0, g = 0, r = 0, a = 0;
                    for (int v = y0 / n; v * n < y1; v++)
                    {
                        int h = Math.Min(y1, (v + 1) * n) - Math.Max(y0, v * n);
                        for (int u = x0 / n; u * n < x1; u++)
                        {
                            int weight = h * (Math.Min(x1, (u + 1) * n) - Math.Max(x0, u * n));
                            int p = start + (v * side + u) * 4;
                            b += source[p] * weight; g += source[p + 1] * weight;
                            r += source[p + 2] * weight; a += source[p + 3] * weight;
                        }
                    }
                    int i = (y * n + x) * 4;
                    dest[i] = (byte)((b + area / 2) / area); dest[i + 1] = (byte)((g + area / 2) / area);
                    dest[i + 2] = (byte)((r + area / 2) / area); dest[i + 3] = (byte)((a + area / 2) / area);
                }
            return dest;
        }

        internal static void Outline(byte[] image, int n)
        {
            byte[] source = (byte[])image.Clone();
            for (int i = 0; i < n * n; i++)
            {
                int p = i * 4 + 3, top = 0;
                if (i % n > 0) top = Math.Max(top, source[p - 4]);
                if (i % n < n - 1) top = Math.Max(top, source[p + 4]);
                if (i >= n) top = Math.Max(top, source[p - 4 * n]);
                if (i < n * (n - 1)) top = Math.Max(top, source[p + 4 * n]);
                int extra = (top * 168 * (255 - source[p]) + 32512) / 65025;
                for (int c = p - 3; c <= p; c++) image[c] = (byte)Math.Min(255, source[c] + extra);
            }
        }
    }
}
