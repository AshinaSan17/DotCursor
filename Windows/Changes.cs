using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Xml.Linq;

namespace DotCursor
{
    internal sealed class Value
    {
        // Keep missing entries distinct from empty strings and retain unexpanded %SystemRoot% paths.
        public readonly int Kind;
        public readonly string Text;
        public Value(int kind, string text)
        {
            if (kind < 0 || kind > 2 || text == null) throw new InvalidDataException(Lang.T("无法读取指针路径。"));
            Kind = kind; Text = text;
        }
        public bool Same(Value other) => Kind == other.Kind && Text == other.Text;
    }

    internal sealed class Record
    {
        public Value Original;
        public List<string> Owned = new List<string>();
        public bool Owns(Value value) => value.Kind == 1 && Owned.Contains(value.Text, StringComparer.OrdinalIgnoreCase);
    }

    internal sealed class Snapshot
    {
        public string Choice = "sky-breeze";
        public int Scope = 2;
        public bool Still, Edge;
        public readonly Dictionary<string, Record> Entries = new Dictionary<string, Record>();

        public XElement ToXml()
        {
            var doc = new XElement("DotCursor", new XAttribute("version", 1), new XAttribute("choice", Choice),
                new XAttribute("scope", Scope), new XAttribute("still", Still), new XAttribute("edge", Edge));
            foreach (var item in Entries)
            {
                var v = item.Value.Original;
                doc.Add(new XElement("entry", new XAttribute("name", item.Key), new XAttribute("kind", v.Kind),
                    new XElement("original", v.Text), item.Value.Owned.Select(p => new XElement("owned", p))));
            }
            return doc;
        }

        public static Snapshot Parse(XElement doc)
        {
            var state = new Snapshot
            {
                Choice = (string)doc.Attribute("choice"),
                Scope = (int)doc.Attribute("scope"),
                Still = (bool)doc.Attribute("still"),
                Edge = (bool)doc.Attribute("edge")
            };
            if (doc.Name != "DotCursor" || (int)doc.Attribute("version") != 1 || state.Scope < 0 || state.Scope > 2)
                throw new InvalidDataException(Lang.T("备份版本不匹配。"));
            foreach (var x in doc.Elements("entry"))
            {
                var key = (string)x.Attribute("name");
                if (!Artwork.Roles.Contains(key)) throw new InvalidDataException(Lang.T("备份中的指针名称无效。"));
                var record = new Record
                {
                    Original = new Value((int)x.Attribute("kind"), (string)x.Element("original")),
                    Owned = x.Elements("owned").Select(e => e.Value).ToList()
                };
                if (record.Owned.Count == 0 || record.Owned.Any(string.IsNullOrWhiteSpace))
                    throw new InvalidDataException(Lang.T("备份不完整。"));
                state.Entries.Add(key, record);
            }
            return state;
        }
    }

    internal interface ICursorStore
    {
        Value Read(string role);
        void Write(string role, Value value);
        void Refresh();
        void Save(Snapshot state);
    }

    internal static class Changes
    {
        // An interrupted write may leave either path in use. Save both before writing any settings.
        public static Snapshot Commit(ICursorStore store, Snapshot previous, Snapshot settings,
                                      IDictionary<string, string> targets)
        {
            var pending = new Snapshot { Choice = settings.Choice, Scope = settings.Scope, Still = settings.Still, Edge = settings.Edge };
            var next = new Snapshot { Choice = settings.Choice, Scope = settings.Scope, Still = settings.Still, Edge = settings.Edge };
            var before = new Dictionary<string, Value>();
            var desired = new Dictionary<string, Value>();
            foreach (var role in Artwork.Roles)
            {
                previous.Entries.TryGetValue(role, out var old);
                bool apply = targets.TryGetValue(role, out var path);
                if (old == null && !apply) continue;
                var current = store.Read(role);
                bool ours = old != null && old.Owns(current);
                if (!apply && !ours) continue;
                var original = ours ? old.Original : current;
                var entry = new Record { Original = original };
                if (ours) entry.Owned.Add(current.Text);
                var value = original;
                if (apply)
                {
                    if (!entry.Owned.Contains(path)) entry.Owned.Add(path);
                    next.Entries.Add(role, new Record { Original = original, Owned = new List<string> { path } });
                    value = new Value(1, path);
                }
                pending.Entries.Add(role, entry);
                if (!current.Same(value)) { before.Add(role, current); desired.Add(role, value); }
            }
            store.Save(pending);
            var written = new Stack<string>();
            try
            {
                foreach (var pair in desired)
                {
                    if (!before[pair.Key].Same(store.Read(pair.Key)))
                        throw new IOException(Lang.T("系统指针已在其他地方更改，请重试。"));
                    written.Push(pair.Key);
                    store.Write(pair.Key, pair.Value);
                    if (!pair.Value.Same(store.Read(pair.Key))) throw new IOException(Lang.T("系统没有保存指针设置。"));
                }
                if (written.Count > 0 || targets.Count > 0) store.Refresh();
                store.Save(next);
                return next;
            }
            catch (Exception error)
            {
                bool rollback = true;
                foreach (string role in written)
                {
                    try
                    {
                        if (store.Read(role).Same(desired[role])) store.Write(role, before[role]);
                        if (!store.Read(role).Same(before[role])) rollback = false;
                    }
                    catch { rollback = false; }
                }
                try { if (written.Count > 0) store.Refresh(); } catch { rollback = false; }
                if (rollback) { try { store.Save(previous); } catch { rollback = false; } }
                throw new IOException(error.Message + (rollback ? Lang.T(" 已撤回本次更改。") : Lang.T(" 已保留备份，请重试恢复。")), error);
            }
        }
    }
}
