namespace RootedEchoes.Puzzles
{
    /// <summary>Chapter 4 — networks, cyclic phases and multi-move planning.</summary>
    public sealed class Chapter4Controller : PuzzleChapterController
    {
        public override int ChapterIndex => 3;

        public override PuzzleStage[] Stages => WithGenerated(new[]
        {
            Phase("Cyclic Seed", "Every turn changes this stone, the one beside it and the one below it.", 3, 3, 4,
                (r, c) => (r + c * 3) % 4,
                Hints("Look for the smallest cycle first.", "Columns advance three steps; rows advance one.",
                      "Final pattern rows: 0321 / 1032 / 2103.")),

            PathStage("Fractured Branch", "Cross the break by stepping only to neighbouring limbs.", 4, 4,
                new[] { 0, 1, 5, 9, 8, 12, 13, 14, 15 },
                Hints("A short detour returns left before the final climb.", "Right, down twice, left, down, then right to the end.",
                      "Route: 1, 2, 6, 10, 9, 13, 14, 15, 16.")),

            Cycle("Five Seasons", "The loom holds five phases, not four.", 4, 4, 5,
                (r, c) => (r * 3 + c) % 5,
                Hints("There are five resting places.", "Triple the row, then count across.",
                      "Target rows: 0123 / 3401 / 1234 / 4012.")),

            Sequence("Loom Thread", "The thread crosses the loom in seven patient moves.", 4, 4,
                new[] { 0, 4, 5, 9, 10, 14, 15 },
                Hints("The thread begins at the first stone.", "Down, right, down, right, down, right.",
                      "Trace 1, 5, 6, 10, 11, 15, 16.")),

            Phase("Temporal Grid", "Three phases repeat; touching one stone nudges its neighbours.", 4, 4, 3,
                (r, c) => (r * 2 + c) % 3,
                Hints("Rows advance twice as fast as columns.", "A tap also advances right and down neighbours.",
                      "Final pattern rows: 0120 / 2012 / 1201 / 0120.")),

            Synthesis("Canopy Loom", "The whole canopy answers only to a long, woven route.", 5, 5,
                new[] { 0, 1, 2, 7, 12, 11, 16, 17, 18, 23, 24 },
                Hints("The weave crosses itself once.", "Across the top, down the middle, left, down, then across the base.",
                      "Trace 1, 2, 3, 8, 13, 12, 17, 18, 19, 24, 25."))
        });
    }
}
