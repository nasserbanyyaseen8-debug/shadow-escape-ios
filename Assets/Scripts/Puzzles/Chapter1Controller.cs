namespace RootedEchoes.Puzzles
{
    /// <summary>Chapter 1 — original observation, echo tracing, beam routing and gate locks.</summary>
    public sealed class Chapter1Controller : PuzzleChapterController
    {
        public override int ChapterIndex => 0;

        public override PuzzleStage[] Stages => WithGenerated(new[]
        {
            Sequence("The First Echo", "Four roots answer in the order the light touches them.", 3, 3,
                new[] { 0, 1, 5, 8 },
                Hints("Begin where the morning enters.", "Read the upper-left root, then follow the glow downward.",
                      "Trace 1, 2, 6, 9.")),

            Cycle("Mirror Angle", "Turn each mirror until the beam rests on its quiet mark.", 3, 3, 3,
                (r, c) => (r + c) % 3,
                Hints("Every mirror has three rests, not four.", "The mark number rises diagonally from the top-left.",
                      "Target pattern is 0-1-2 / 1-2-0 / 2-0-1.")),

            PathStage("Root Thread", "Connect the seed to the deep root without crossing empty soil.", 4, 4,
                new[] { 0, 1, 2, 6, 10, 11, 15 },
                Hints("Stay on neighbouring stones.", "Travel right twice, then descend twice, then right, then descend.",
                      "Route: 1, 2, 3, 7, 11, 12, 16.")),

            Sequence("Layered Gate", "The gate opens to the colors remembered by three old rings.", 3, 4,
                new[] { 2, 6, 7, 11, 10 },
                Hints("The gate reads from the top ring outward.", "Two upper echoes, then two lower, then one returning.",
                      "Trace 3, 7, 8, 12, 11.")),

            Cycle("Rooted Lock", "Four layers of bark hold four different counts.", 4, 4, 4,
                (r, c) => (r * 2 + c) % 4,
                Hints("A layer's count depends on its row.", "Double the row, add the column, then wrap at four.",
                      "Target rows: 0123 / 2301 / 0123 / 2301.")),

            Synthesis("Awakening Gate", "Echo, mirror and root must agree before the first door remembers you.", 4, 4,
                new[] { 0, 5, 10, 15, 11, 7, 2 },
                Hints("One long diagonal, then a shorter return.", "Down the diagonal, back up the neighbour diagonal.",
                      "Trace 1, 6, 11, 16, 12, 8, 3."))
        });
    }
}
