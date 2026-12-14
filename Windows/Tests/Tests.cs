using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Xml.Linq;

namespace DotCursor
{
    internal sealed class FakeStore : ICursorStore
    {
        public Dictionary<string, Value> Registry = new Dictionary<string, Value>();
        public Snapshot Saved = new Snapshot();
        public int FailWrite = -1;
        public int FailRefresh = -1;
        public int FailSave = -1;
        public Value Read(string role) => Registry.TryGetValue(role, out var v) ? v : new Value(0, "");
        public void Write(string role, Value value)
        {
            if (--FailWrite == 0) throw new IOException("write");
            if (value.Kind == 0) Registry.Remove(role);
            else Registry[role] = value;
        }
        public void Refresh() { if (--FailRefresh == 0) throw new IOException("refresh"); }
        public void Save(Snapshot s)
        {
            if (--FailSave == 0) throw new IOException("snapshot");
            Saved = Snapshot.Parse(XElement.Parse(s.ToXml().ToString()));
        }
    }

    internal static class Tests
    {
        private static void Check(bool ok, string test)
        {
            if (!ok) throw new InvalidDataException("Failed: " + test);
        }
        private static void Simulate()
        {
            var store = new FakeStore();
            store.Registry.Add("Arrow", new Value(2, @"%SystemRoot%\Cursors\aero_arrow.cur"));
            store.Registry.Add("No", new Value(1, ""));
            store.Registry.Add("IBeam", new Value(1, @"D:\我的指针\custom.cur"));
            store.Registry.Add("Wait", new Value(1, "untouched"));
            var orig = store.Registry.ToDictionary(p => p.Key, p => p.Value);
            Snapshot Apply(int count, string name = "A") =>
                Changes.Commit(store, store.Saved, new Snapshot(), Artwork.Roles.Take(count).ToDictionary(x => x, x => name + x));
            void AssertOrig()
            {
                Check(store.Registry.Count == orig.Count && orig.All(p => p.Value.Same(store.Read(p.Key))), "restore original kinds and paths");
            }
            Apply(12); Apply(12, "B"); Apply(5, "C");
            Check(store.Read("IBeam").Same(orig["IBeam"]) && store.Saved.Entries.Count == 5, "narrower scope");
            Apply(0); AssertOrig(); Apply(0); AssertOrig();
            Apply(12);
            store.Registry["Hand"] = new Value(1, "third-party");
            Apply(0);
            Check(store.Read("Hand").Text == "third-party", "preserve external change");
            Apply(5); Apply(0);
            Check(store.Read("Hand").Text == "third-party", "capture new original");
            store.Registry.Remove("Hand");
            for (int i = 1; i <= 15; i++)
            {
                if (i <= 12) store.FailWrite = i;
                else if (i == 13) store.FailRefresh = 1;
                else store.FailSave = i - 13;
                bool failed = false;
                try { Apply(12); } catch (IOException) { failed = true; }
                Check(failed, "failure injection");
                AssertOrig();
            }
            Apply(12);
            store.FailWrite = 5;
            try { Apply(12, "D"); } catch (IOException) { }
            Check(store.Read("Arrow").Text == "AArrow", "rollback previous choice");
            Apply(0); AssertOrig();
            Console.WriteLine("Passed restore, scope, concurrent customization, backup and rollback simulations.");
        }

        private static void Languages()
        {
            var folder = Path.Combine(Path.GetTempPath(), "dotcursor-" + Guid.NewGuid().ToString("N"));
            var path = Path.Combine(folder, "Language.txt");
            try
            {
                Check(Lang.Resolve(LanguageChoice.System, "zh-Hans-CA") == LanguageChoice.Chinese, "system Chinese");
                Check(Lang.Resolve(LanguageChoice.System, "en-US") == LanguageChoice.English, "system English");
                Check(Lang.Resolve(LanguageChoice.System, "fr-CA") == LanguageChoice.English, "fallback");
                Check(Lang.Resolve(LanguageChoice.Chinese, "en-GB") == LanguageChoice.Chinese, "manual choice");
                var art = new Artwork();
                foreach (var mode in new[] { LanguageChoice.English, LanguageChoice.Chinese, LanguageChoice.System })
                {
                    Lang.Select(mode, path);
                    Lang.Select(LanguageChoice.System);
                    Lang.Load(path);
                    Check(Lang.Mode == mode, "language persisted");
                    if (mode == LanguageChoice.System) continue;
                    bool english = mode == LanguageChoice.English;
                    foreach (var d in art.Designs)
                    {
                        Check((Lang.T(d.Title) != d.Title) == english && (Lang.T(d.Note) != d.Note) == english, d.Id);
                        Check((Lang.T(d.Group) != d.Group) == english, d.Group);
                    }
                    Check(Artwork.Names.All(k => (Lang.T(k) != k) == english), "translated roles");
                    Check(Lang.T("上次应用 · {0} / {1}", "A", "B") ==
                        (english ? "Last applied · A / B" : "上次应用 · A / B"), "formatted text");
                }
                Check(!File.Exists(path), "system mode clears override");
                Console.WriteLine("Passed language detection, persistence, 24 design names and notes, roles and formatting.");
            }
            finally
            {
                if (File.Exists(path)) File.Delete(path);
                if (Directory.Exists(folder)) Directory.Delete(folder);
            }
        }

        public static void Main(string[] args)
        {
            Languages();
            Simulate();
            var art = new Artwork();
            Check(art.Designs.Count == 24 && art.Designs.GroupBy(x => x.Group).Count() == 6, "designs");
            var ids = new HashSet<string>();
            foreach (var d in art.Designs)
                foreach (var role in Artwork.Roles)
                {
                    Check(art.Sprites.ContainsKey(d.Key(role)), "role");
                    ids.Add(d.Key(role));
                }
            Check(ids.Count == 46, "assets");
            string folder = args.Length == 1 ? args[0] : null;
            var toc = new List<string>();
            foreach (var id in ids.OrderBy(x => x, StringComparer.Ordinal))
            {
                var s = art.Sprites[id];
                byte[] first = art.FileBytes(id, true, false);
                byte[] moving = art.FileBytes(id, false, false);
                byte[] lined = art.FileBytes(id, false, true);
                byte[] linedFirst = art.FileBytes(id, true, true);
                int key = 6 + CursorEncoder.Sizes.Length * 16;
                Check(first[2] == 2 && first[4] == 6 && first.Length > key, "CUR header");
                Check(!linedFirst.SequenceEqual(first), "keyline");
                if (s.Count > 1)
                {
                    Check(moving[0] == 'R' && BitConverter.ToUInt32(moving, 4) == moving.Length - 8 && moving.Length == lined.Length, "RIFF");
                    Check(Enumerable.Range(0, s.Count).Sum(s.Duration) == s.Ticks, "timing");
                }
                if (folder == null) continue;
                bool primary = art.Designs.Any(d => d.Id == id);
                string stem = primary ? "Arrows/" + id.Substring(4) :
                    (id.StartsWith("sky-wind-") ? "Roles/" : "Gentle/") + id.Substring(9);
                string path = Path.Combine(folder, stem);
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                File.WriteAllBytes(path + ".cur", first);
                if (s.Count > 1) File.WriteAllBytes(path + ".ani", moving);
                toc.Add(stem + "\t" + id + "\t" + s.Count + "\t" + s.Ticks);
            }
            if (folder != null) File.WriteAllLines(Path.Combine(folder, "Index.tsv"), toc);
            Console.WriteLine("Passed all 46 sprites, each with 6 sizes, animation, static and keyline variants.");
        }
    }
}
