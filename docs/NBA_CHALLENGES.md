# NBA Star Challenges

Six challenges are inspired by real athletes. Their wording, objectives, and numeric targets are Lactus game design choices. The players are not presented as the authors of quotes or as official project partners.

| Player | In-game objective | Connection to basketball history |
| --- | --- | --- |
| Kobe Bryant | Score 24 points in 90 seconds of game time | The race for points draws on Kobe's scoring ability: his 81-point game took place on January 22, 2006. The 24/90 target is a game rule, not a claim about a record. |
| Stephen Curry | Make 5 perfect landings in one round | The focus is accuracy; on December 14, 2021, Curry became the NBA's all-time leader in made three-pointers. Lactus has no three-point line, so the challenge uses the PERFECT landing in the middle of an island. |
| Michael Jordan | Make 3 perfect landings in a row | The streak of three refers to the Chicago Bulls' three consecutive championships in 1991-1993. This is a game design analogy, not a statement about Jordan's shooting statistics. |
| LeBron James | Make 3 PERFECT landings and 2 wall bounces in one round | Combining different actions reflects versatility: in 2022, LeBron reached career totals of 30,000 points, 10,000 rebounds, and 10,000 assists. |
| Shaquille O’Neal | Score 18 points and bounce off a wall 3 times in one round | “Jump Power” (formerly “Rim Pressure”) uses power play as its design theme. The 18/3 targets and bounces are Lactus rules, not player statistics or records. |
| Dirk Nowitzki | Make 4 PERFECT landings in 60 seconds of game time | “Precision Under Pressure” uses accuracy as its design theme. The 4/60 targets are Lactus rules, not player statistics or records. |

Primary sources:

- [Jr. NBA - The 81-Point Game](https://jr.nba.com/the-81-point-game/).
- [Golden State Warriors - Stephen Curry Becomes NBA’s All-Time 3-Point Leader](https://www.nba.com/warriors/news/curry-nba-3point-leader-20211214).
- [NBA - John Paxson’s 3-pointer seals three-peat for Bulls](https://www.nba.com/news/history-finals-moments-john-paxson-3-pointer-1993).
- [NBA - LeBron James becomes the only member of the 30K-10K-10K club](https://api-hub.nba.com/news/lebron-james-close-to-being-the-only-member-of-the-30k-10k-10k-club).

## Behavior

- Progress updates only after the first landing on a new, higher island.
- Landing back on the same island or on the hill does not advance progress; Jordan's streak resets.
- Time is measured by `simulationTime`: pausing, opening a menu, or putting the app in the background does not consume the time limit.
- A landing exactly at the deadline counts: 90 seconds for Kobe, 60 for Dirk. On the next physics step, an incomplete challenge fails.
- Completion is final and is not revoked if the round ends in a loss afterward. An incomplete challenge is marked `failed` on Game Over.
- A PERFECT landing after a wall bounce counts as both PERFECT and BOUNCE, following the main game rules.
- Challenges do not change the physics or require a persistent internet connection.
- Names, titles, objectives, progress, and results for all six challenges are available in Russian and English. The language is selected in the app settings.

## Photos

Portraits are stored in `assets/players`. All six files were downloaded from Wikimedia Commons after checking each file's page and license. No paid NBA headshots are used. Attribution and links to the license terms are in [assets/players/LICENSES.txt](../assets/players/LICENSES.txt); the file is bundled with the photos in the app.

The files have not been modified locally. Shaquille's and Dirk's portraits use existing Commons thumbnails at a width of 500 px. Their bytes were compared again with the thumbnails at the URLs listed in `LICENSES.txt`: they match exactly. Portraits are cropped for display, with their left and bottom edges fading smoothly into the card color. The result screen uses a circular crop. These display treatments are noted in the attribution; CC BY-SA 2.0 continues to apply to the relevant photos and their adaptations. Attribution is accessible from the challenges screen.

New sources: [Shaquille, Keith Allison, cropped by Nick.mon](https://commons.wikimedia.org/wiki/File:Shaquille_O%27Neal_(cropped).jpg) and [Dirk, Keith Allison, cropped by Wcamp9](https://commons.wikimedia.org/wiki/File:Dirk_Nowitzki_2_(cropped).jpg), both CC BY-SA 2.0.

| File | SHA-256 |
| --- | --- |
| shaq.jpg | e1a7b4722e069e220371eb37162e45c31acf805e4b406b1869be369b2a116a2f |
| dirk.jpg | 381f8903517f178a6606aa05093ee0625418b9eccb2ac2b8eddbc237eaf30474 |

## Verification

The module does not import Flutter or Flame. `test/challenges_test.dart` covers all six objectives, Shaquille's combined score and bounce requirements, Dirk's timer, RU/EN text, streak resets, round completion, both sides of the timer deadline, monotonic time, and preservation of completed challenges. The full analyzer and test suite are run by the main agent as part of UI integration.
