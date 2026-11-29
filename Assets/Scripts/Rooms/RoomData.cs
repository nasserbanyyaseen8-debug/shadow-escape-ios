using System;
using System.Collections.Generic;
using RootedEchoes.Core;
using UnityEngine;

namespace RootedEchoes.Rooms
{
    public enum RoomPuzzleKind
    {
        Assembly,
        Code
    }

    /// <summary>A clickable first-person hotspot inside a room.</summary>
    public sealed class RoomHotspot
    {
        public string id;
        public string label;
        public string icon;
        public Vector2 position;
        public Vector2 size;
    }

    /// <summary>Everything needed to play one first-person escape room.</summary>
    public sealed class RoomData
    {
        public int chapter;
        public int room;
        public string title;
        public string artPath;
        public RoomPuzzleKind kind;
        public string hiddenItem;
        public string itemA;
        public string itemB;
        public string combinedItem;
        public string combinedName;
        public string code;
        public readonly List<RoomHotspot> hotspots = new List<RoomHotspot>();
    }

    /// <summary>
    /// Deterministic, original room generator. The same chapter/room always
    /// produces the same solvable layout, so progress and hints stay honest.
    /// </summary>
    public static class RoomGenerator
    {
        private static readonly string[] ItemIds =
        {
            "key", "gear", "note", "candle", "lens", "coin", "lever", "bottle",
            "map", "flower", "crystal", "screw", "rope", "clock", "mirror", "seed"
        };

        private static readonly string[] ItemNames =
        {
            "Brass Key", "Toothed Gear", "Folded Note", "Wax Candle", "Clear Lens",
            "Old Coin", "Iron Lever", "Glass Vial", "Hand Map", "Pressed Flower",
            "Crystal Shard", "Silver Screw", "Braided Rope", "Pocket Clock",
            "Polished Mirror", "Quiet Seed"
        };

        private static readonly string[] ContainerLabels =
        {
            "Old drawer", "Dusty shelf", "Carved chest", "Side cabinet", "Woven basket",
            "Stone niche", "Wooden crate", "Velvet case"
        };

        private static readonly string[] HiddenLabels =
        {
            "Loose floorboard", "Rug edge", "Cracked tile", "Behind the curtain", "Under the bench"
        };

        private static readonly string[] AssemblyNames =
        {
            "Root Mechanism", "Moon Dial", "Echo Prism", "Silent Compass", "Garden Key",
            "Threaded Seal", "Second Sun", "Listening Core"
        };

        public static string ItemName(string id)
        {
            int i = Array.IndexOf(ItemIds, id);
            if (i >= 0) return ItemNames[i];
            if (id == "assembly") return "Root Assembly";
            if (id == "note") return "Folded Note";
            return "Curious Object";
        }

        public static string ItemDescription(string id)
        {
            switch (id)
            {
                case "key": return "A small brass key, warm from the drawer.";
                case "gear": return "Its teeth fit a larger mechanism.";
                case "note": return "A faded note with three carefully drawn marks.";
                case "candle": return "It still smells faintly of cedar smoke.";
                case "lens": return "Looking through it, hidden marks appear.";
                case "coin": return "Both sides carry the same root emblem.";
                case "lever": return "It would move something stubborn.";
                case "bottle": return "A little light swirls inside the glass.";
                case "map": return "The corridors are sketched in a careful hand.";
                case "flower": return "Pressed flat, but its colour remains.";
                case "crystal": return "It hums when you hold it still.";
                case "screw": return "Made for one very particular socket.";
                case "rope": return "Strong, with a knot at one end.";
                case "clock": return "Its hands are stopped at the same hour.";
                case "mirror": return "It reflects a room that is not quite this one.";
                case "seed": return "It feels light, as if waiting for soil.";
                case "assembly": return "Two pieces now move as one. It feels complete.";
                default: return "An object that might matter somewhere.";
            }
        }

        public static RoomData Get(int chapter, int room)
        {
            chapter = Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1);
            room = Mathf.Clamp(room, 0, GameConstants.StagesPerChapter - 1);

            var rng = new System.Random(9001 + chapter * 977 + room * 131);
            string hidden = ItemIds[rng.Next(ItemIds.Length)];
            string a = PickDifferent(rng, hidden);
            string b = PickDifferent(rng, hidden, a);
            int assemblyIndex = rng.Next(AssemblyNames.Length);

            var data = new RoomData
            {
                chapter = chapter,
                room = room,
                title = "Room " + (room + 1).ToString("00") + " · " + GameConstants.ChapterTitles[chapter],
                artPath = "Art/Rooms/C" + (chapter + 1) + "_R" + (room + 1).ToString("00"),
                kind = (room % 4 == 3) ? RoomPuzzleKind.Code : RoomPuzzleKind.Assembly,
                hiddenItem = hidden,
                itemA = a,
                itemB = b,
                combinedItem = "assembly",
                combinedName = AssemblyNames[assemblyIndex],
                code = rng.Next(100, 999).ToString("000")
            };

            data.hotspots.Add(new RoomHotspot
            {
                id = "hidden",
                label = HiddenLabels[rng.Next(HiddenLabels.Length)],
                icon = "search",
                position = new Vector2(-520f, -300f),
                size = new Vector2(220f, 220f)
            });
            data.hotspots.Add(new RoomHotspot
            {
                id = "sourceA",
                label = ContainerLabels[rng.Next(ContainerLabels.Length)],
                icon = "search",
                position = new Vector2(-650f, 60f),
                size = new Vector2(230f, 230f)
            });
            data.hotspots.Add(new RoomHotspot
            {
                id = "sourceB",
                label = ContainerLabels[rng.Next(ContainerLabels.Length)],
                icon = "search",
                position = new Vector2(650f, 60f),
                size = new Vector2(230f, 230f)
            });
            data.hotspots.Add(new RoomHotspot
            {
                id = "door",
                label = "Carved door",
                icon = "door",
                position = new Vector2(0f, 40f),
                size = new Vector2(250f, 300f)
            });
            if (data.kind == RoomPuzzleKind.Code)
            {
                data.hotspots.Add(new RoomHotspot
                {
                    id = "note",
                    label = "Torn note",
                    icon = "note",
                    position = new Vector2(-300f, 220f),
                    size = new Vector2(190f, 190f)
                });
            }
            return data;
        }

        private static string PickDifferent(System.Random rng, params string[] excluded)
        {
            for (int attempt = 0; attempt < 64; attempt++)
            {
                string value = ItemIds[rng.Next(ItemIds.Length)];
                bool ok = true;
                for (int i = 0; i < excluded.Length; i++)
                    if (excluded[i] == value) ok = false;
                if (ok) return value;
            }
            return ItemIds[0];
        }
    }
}
