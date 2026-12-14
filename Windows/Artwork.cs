using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Reflection;
using System.Xml.Linq;

namespace DotCursor
{
    internal sealed class Sprite
    {
        public string Id;
        public int Count, Ticks;
        public double X, Y;
        public const int Side = 128;
        public const int Bytes = Side * Side * 4;
        public bool Animated(bool still) => Count > 1 && !still;
        // Round the accumulated time, to avoid losing a few ticks on every loop.
        public int Duration(int frame) => ((frame + 1) * Ticks + Count / 2) / Count
                                         - (frame * Ticks + Count / 2) / Count;
    }

    internal sealed class Design
    {
        public string Id, Group, Title, Note;
        public int Poster;
        public string Key(string role) => role == "Arrow" ? Id :
            (HasWindRoles ? "sky-wind-" : "sky-role-") + role;
        public bool HasWindRoles => Group == "灵动" || Group == "四季" || (Group == "互动" && Id != "sky-look");
    }

    internal sealed class Artwork
    {
        public static readonly string[] Roles = { "Arrow", "Hand", "No", "AppStarting", "Help",
            "IBeam", "Crosshair", "SizeAll", "SizeWE", "SizeNS", "SizeNWSE", "SizeNESW" };
        public static readonly string[] Names = { "箭头", "链接", "禁止", "加载", "帮助", "文本",
            "十字", "四向", "水平", "垂直", "斜向 ↘", "斜向 ↗" };
        public static readonly int[] Counts = { 1, 5, 12 };
        public readonly List<Design> Designs;
        public readonly Dictionary<string, string> RoleNotes;
        public readonly Dictionary<string, Sprite> Sprites;
        public readonly byte[] Logo;
        private readonly Dictionary<string, byte[]> frames = new Dictionary<string, byte[]>();

        public Artwork()
        {
            using (Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("DotCursor.pack"))
            using (var pack = new ZipArchive(stream, ZipArchiveMode.Read))
            {
                XElement doc;
                using (var input = pack.GetEntry("catalog.xml").Open()) doc = XElement.Load(input);
                if ((int)doc.Attribute("side") != Sprite.Side || (int)doc.Attribute("version") != 1)
                    throw new InvalidDataException(Lang.T("素材格式错误。"));
                Designs = doc.Elements("design").Select(x => new Design
                {
                    Id = (string)x.Attribute("id"),
                    Group = (string)x.Attribute("group"),
                    Title = (string)x.Attribute("title"),
                    Note = (string)x.Attribute("note"),
                    Poster = (int)x.Attribute("poster")
                }).ToList();
                RoleNotes = doc.Elements("role").ToDictionary(x => (string)x.Attribute("id"), x => (string)x.Attribute("note"));
                Sprites = doc.Elements("sprite").Select(x => new Sprite
                {
                    Id = (string)x.Attribute("id"),
                    Count = (int)x.Attribute("count"),
                    Ticks = (int)x.Attribute("ticks"),
                    X = (double)x.Attribute("x"),
                    Y = (double)x.Attribute("y")
                }).ToDictionary(x => x.Id);
                Logo = Data(pack, "Dot.png");
                foreach (var s in Sprites.Values)
                {
                    byte[] bytes = Data(pack, s.Id + ".bgra");
                    if (s.Count < 1 || s.Count > 24 || bytes.Length != s.Count * Sprite.Bytes ||
                        s.X < 0 || s.X >= 1 || s.Y < 0 || s.Y >= 1 || (s.Count > 1 && s.Ticks < s.Count))
                        throw new InvalidDataException(Lang.T("指针帧数据错误。"));
                    frames.Add(s.Id, bytes);
                }
            }
        }

        private static byte[] Data(ZipArchive pack, string name)
        {
            using (var file = pack.GetEntry(name).Open())
            using (var buffer = new MemoryStream()) { file.CopyTo(buffer); return buffer.ToArray(); }
        }

        public byte[] Pixels(string id) => frames[id];
        public byte[] FileBytes(string id, bool still, bool edge) =>
            CursorEncoder.Encode(Sprites[id], Pixels(id), still, edge);
    }
}
