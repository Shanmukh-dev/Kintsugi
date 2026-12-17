# HOW TO WRITE DIALOGUE (writers: read this first)
#
# Every block starts with === and a name. The game refers to blocks by name,
# so don't rename a block without telling the programmer.
#
#   @bg street_night            -> which background or still image to show
#   Haru: Table two is waiting. -> a line. "Name: text". No name = narration.
#   ? cross_street              -> a choice; the answer is saved as cross_street
#   - Cross the street. = yes   -> an option: "what the player reads = saved value"
#   [if cross_street=yes] Haru: Are you here about the sign?
#   {draft_1_text}              -> repeats what the player chose earlier
#   @set met_haru yes           -> remember something for later
#
# Everything here is a FIRST DRAFT by the programmer. Rewrite freely.
