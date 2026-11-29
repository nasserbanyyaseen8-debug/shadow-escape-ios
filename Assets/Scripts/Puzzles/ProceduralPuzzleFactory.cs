using System;
using System.Collections.Generic;
using RootedEchoes.Core;

namespace RootedEchoes.Puzzles
{
    /// <summary>
    /// Deterministically extends each chapter's hand-authored opening stages with original,
    /// data-only puzzle stages. The generator uses a fixed seed per chapter/stage so every
    /// install receives exactly the same 60-stage campaign without external assets.
    /// </summary>
    public static class ProceduralPuzzleFactory
    {
        private struct SeededRandom
        {
            private ulong seed;

            public SeededRandom(ulong initialSeed)
            {
                seed = initialSeed;
            }

            public ulong Next()
            {
                unchecked
                {
                    seed = seed * 6364136223846793005UL + 1442695040888963407UL;
                }
                return seed >> 33;
            }

            public int Int(int upper)
            {
                if (upper <= 0) return 0;
                return (int)(Next() % (ulong)upper);
            }
        }

        private static readonly PuzzleMode[] ModeOrder =
        {
            PuzzleMode.Sequence,
            PuzzleMode.CycleMatch,
            PuzzleMode.Path,
            PuzzleMode.PhaseNetwork,
            PuzzleMode.Memory,
            PuzzleMode.Synthesis
        };

        private static readonly string[][] GeneratedNouns =
        {
            new[] { "Root", "Echo", "Mirror", "Thread", "Gate", "Bark", "Seed", "Grove", "Ring", "Hollow", "Glow", "Bloom" },
            new[] { "Tide", "Current", "Sluice", "Stone", "Resonance", "Chime", "Wave", "Pool", "Reed", "Basin", "Foam", "Harbor" },
            new[] { "Twilight", "Glyph", "Shadow", "Seam", "Lattice", "Constellation", "Dial", "Mark", "Shade", "Silver", "Moon", "Star" },
            new[] { "Branch", "Canopy", "Loom", "Season", "Temporal", "Fracture", "Weave", "Spindle", "Pattern", "Cycle", "Fiber", "Turn" },
            new[] { "Sanctum", "Heart", "Final", "Synthesis", "Sanctuary", "Crown", "Rootway", "Halo", "Vault", "Beacon", "Garden", "Key" }
        };

        private static readonly string[][] GeneratedFlavors =
        {
            new[] { "morning root", "quiet beam", "old bark", "first light", "hidden seam" },
            new[] { "slow tide", "deep current", "stone song", "low basin", "silver foam" },
            new[] { "twilight mark", "astral glyph", "shadow seam", "moon dial", "quiet star" },
            new[] { "fractured branch", "temporal loom", "woven season", "patient cycle", "living fiber" },
            new[] { "final sanctuary", "temporal heart", "last rootway", "quiet halo", "grand key" }
        };

        /// <summary>Fills a chapter up to GameConstants.StagesPerChapter with generated stages.</summary>
        public static PuzzleStage[] Extend(int chapter, PuzzleStage[] authored)
        {
            int total = GameConstants.StagesPerChapter;
            var all = new PuzzleStage[total];
            int copyCount = authored == null ? 0 : Math.Min(authored.Length, total);

            if (copyCount > 0) Array.Copy(authored, all, copyCount);
            for (int stage = copyCount; stage < total; stage++)
                all[stage] = Generate(chapter, stage);

            return all;
        }

        /// <summary>Creates one deterministic stage for a chapter/stage pair.</summary>
        public static PuzzleStage Generate(int chapter, int stage)
        {
            int safeChapter = Math.Max(0, Math.Min(chapter, GeneratedNouns.Length - 1));
            var rng = new SeededRandom((ulong)(safeChapter + 1) * 1000003UL + (ulong)(stage + 1) * 97UL);

            string[] nouns = GeneratedNouns[safeChapter];
            string title = string.Format("{0} {1}.{2}", nouns[stage % nouns.Length], safeChapter + 1, stage + 1);
            string[] flavors = GeneratedFlavors[safeChapter];
            string flavor = flavors[stage % flavors.Length];

            PuzzleMode mode = stage == GameConstants.StagesPerChapter - 1
                ? PuzzleMode.Synthesis
                : ModeOrder[(stage + safeChapter) % ModeOrder.Length];

            int rows = 4;
            int cols = 4;
            if (stage > 0 && stage % 12 == 0)
            {
                // A short breather stage every dozen puzzles.
                rows = 3;
                cols = 4;
            }
            else if (stage < 12)
            {
                rows = 4;
                cols = 4;
            }
            else if (stage < 40)
            {
                rows = 5;
                cols = 5;
            }
            else
            {
                rows = 6;
                cols = 6;
            }

            int total = rows * cols;
            int[] statesPerNode = { 4, 5, 6 };
            int states = statesPerNode[(stage + safeChapter) % statesPerNode.Length];

            switch (mode)
            {
                case PuzzleMode.Sequence:
                {
                    int count = Math.Min(10 + (stage % 11), total);
                    int[] answer = DistinctSequence(rows, cols, count, rng.Next());
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "The " + flavor + " rings its stones in a remembered order.",
                        mode = PuzzleMode.Sequence,
                        rows = rows,
                        cols = cols,
                        stateCount = 4,
                        solution = answer,
                        path = new int[0],
                        hintLevels = Hints(
                            "Read the clue from the first stone it names.",
                            "The answer touches " + count + " stones; the first is " + (answer[0] + 1) + ".",
                            "Trace " + ListText(answer) + "."),
                        revealSeconds = 1.4f
                    };
                }

                case PuzzleMode.CycleMatch:
                {
                    int baseState = rng.Int(states);
                    int rowStep = 1 + rng.Int(states - 1);
                    int colStep = rng.Int(states);
                    int[] target = Grid(rows, cols, (r, c) => (baseState + r * rowStep + c * colStep) % states);
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "Each stone rests in one of " + states + " quiet positions.",
                        mode = PuzzleMode.CycleMatch,
                        rows = rows,
                        cols = cols,
                        stateCount = states,
                        solution = target,
                        path = new int[0],
                        hintLevels = Hints(
                            "Every stone has " + states + " resting positions.",
                            "Rows advance by " + rowStep + "; columns advance by " + colStep + ".",
                            "Target rows: " + PatternText(target, cols) + "."),
                        revealSeconds = 1.4f
                    };
                }

                case PuzzleMode.Path:
                {
                    int wanted = Math.Min(8 + (stage % 10), total);
                    int[] route = WalkPath(rows, cols, wanted, rng.Next());
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "Follow the " + flavor + " from the first stone to the last.",
                        mode = PuzzleMode.Path,
                        rows = rows,
                        cols = cols,
                        stateCount = 4,
                        solution = route,
                        path = route,
                        hintLevels = Hints(
                            "Neighbours only; there are no diagonal steps.",
                            "The route has " + route.Length + " stones and begins at " + (route[0] + 1) + ".",
                            "Route: " + ListText(route) + "."),
                        revealSeconds = 1.4f
                    };
                }

                case PuzzleMode.PhaseNetwork:
                {
                    int taps = 5 + (stage % 7);
                    int[] target = PhaseSolution(rows, cols, states, taps, rng.Next());
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "A touch turns this stone and the ones right and below it.",
                        mode = PuzzleMode.PhaseNetwork,
                        rows = rows,
                        cols = cols,
                        stateCount = states,
                        solution = target,
                        path = new int[0],
                        hintLevels = Hints(
                            "A touch also turns the right and lower neighbours.",
                            "Work backwards from the final pattern, one tap at a time.",
                            "Final pattern rows: " + PatternText(target, cols) + "."),
                        revealSeconds = 1.4f
                    };
                }

                case PuzzleMode.Memory:
                {
                    int count = Math.Min(8 + (stage % 9), total);
                    int[] answer = DistinctSequence(rows, cols, count, rng.Next());
                    float reveal = 2.4f + (stage % 5) * 0.35f;
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "The " + flavor + " flashes a short order. Hold it, then repeat it.",
                        mode = PuzzleMode.Memory,
                        rows = rows,
                        cols = cols,
                        stateCount = 4,
                        solution = answer,
                        path = new int[0],
                        hintLevels = Hints(
                            "Watch the reveal before touching anything.",
                            "It begins at stone " + (answer[0] + 1) + " and uses " + count + " steps.",
                            "Order: " + ListText(answer) + "."),
                        revealSeconds = reveal
                    };
                }

                default:
                {
                    int count = Math.Min(12 + (stage % 13), total);
                    int[] answer = DistinctSequence(rows, cols, count, rng.Next());
                    return new PuzzleStage
                    {
                        title = title,
                        clue = "Earlier echoes gather at the " + flavor + " into one long key.",
                        mode = PuzzleMode.Synthesis,
                        rows = rows,
                        cols = cols,
                        stateCount = 4,
                        solution = answer,
                        path = new int[0],
                        hintLevels = Hints(
                            "The long key uses every kind of echo you have learned.",
                            "It touches " + count + " stones; the first is " + (answer[0] + 1) + ".",
                            "Trace " + ListText(answer) + "."),
                        revealSeconds = 1.4f
                    };
                }
            }
        }

        private static string[] Hints(string a, string b, string c)
        {
            return new[] { a, b, c };
        }

        private static int[] Grid(int rows, int cols, Func<int, int, int> formula)
        {
            var values = new int[rows * cols];
            for (int r = 0; r < rows; r++)
                for (int c = 0; c < cols; c++)
                    values[r * cols + c] = formula(r, c);
            return values;
        }

        private static string ListText(IList<int> values)
        {
            var parts = new string[values.Count];
            for (int i = 0; i < values.Count; i++) parts[i] = (values[i] + 1).ToString();
            return string.Join(", ", parts);
        }

        private static string PatternText(int[] values, int cols)
        {
            if (cols <= 0) return string.Empty;
            var rows = new List<string>();
            for (int i = 0; i < values.Length; i += cols)
            {
                int end = Math.Min(i + cols, values.Length);
                var parts = new string[end - i];
                for (int j = i; j < end; j++) parts[j - i] = values[j].ToString();
                rows.Add(string.Join(string.Empty, parts));
            }
            return string.Join(" / ", rows.ToArray());
        }

        private static int[] DistinctSequence(int rows, int cols, int count, ulong seed)
        {
            var rng = new SeededRandom(seed);
            int total = rows * cols;
            var used = new HashSet<int>();
            var result = new List<int>();
            int wanted = Math.Min(count, total);

            while (result.Count < wanted)
            {
                int candidate = rng.Int(total);
                if (used.Add(candidate)) result.Add(candidate);
            }
            return result.ToArray();
        }

        private static void RotatePhase(int[] values, int index, int rows, int cols, int states)
        {
            int row = index / cols;
            int col = index % cols;
            values[index] = (values[index] + 1) % states;

            if (col + 1 < cols)
            {
                int right = index + 1;
                values[right] = (values[right] + 1) % states;
            }

            if (row + 1 < rows)
            {
                int down = index + cols;
                values[down] = (values[down] + 1) % states;
            }
        }

        private static int[] PhaseSolution(int rows, int cols, int states, int taps, ulong seed)
        {
            var rng = new SeededRandom(seed);
            var values = new int[rows * cols];
            for (int i = 0; i < taps; i++)
                RotatePhase(values, rng.Int(values.Length), rows, cols, states);

            bool allZero = true;
            for (int i = 0; i < values.Length; i++)
                if (values[i] != 0) { allZero = false; break; }

            if (allZero)
                RotatePhase(values, rng.Int(values.Length), rows, cols, states);

            return values;
        }

        private static int[] WalkPath(int rows, int cols, int length, ulong seed)
        {
            var rng = new SeededRandom(seed);
            int total = rows * cols;
            int start = rng.Int(total);

            var route = new List<int> { start };
            var used = new HashSet<int> { start };
            int wanted = Math.Min(length, total);

            while (route.Count < wanted)
            {
                int current = route[route.Count - 1];
                int row = current / cols;
                int col = current % cols;

                var neighbours = new List<int>();
                if (col > 0) neighbours.Add(current - 1);
                if (col + 1 < cols) neighbours.Add(current + 1);
                if (row > 0) neighbours.Add(current - cols);
                if (row + 1 < rows) neighbours.Add(current + cols);

                var available = new List<int>();
                for (int i = 0; i < neighbours.Count; i++)
                    if (!used.Contains(neighbours[i])) available.Add(neighbours[i]);

                if (available.Count == 0) break;

                int next = available[rng.Int(available.Count)];
                route.Add(next);
                used.Add(next);
            }
            return route.ToArray();
        }
    }
}
