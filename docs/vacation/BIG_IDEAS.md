# Big ideas research (Dec 12, 2026)

**For:** "Lose/Gain a Brain Cell", version 1.9.8 "Brain Road".
**How this was made:** 3 research helpers searched about 60 web pages, mostly Roblox's own docs and DevForum posts from 2025-2026, plus news about the big hits. Gemini (gemini-3.5-flash) gave a second opinion, and I filtered everything against the game's rules: kid-safe, honest money, parodies only, no romance, both paths equal, phone first.
**Phone page:** https://claude.ai/artifact/3bsGrC6wJQT5TLvJ5tBuSR

Nothing here is built yet. It's a list to pick from. Ideas the game already has (Daily Spin, meteor shower, Prestige, Brain Road, leaderboards, Inventions Lab) are only listed when the research says to change them.

---

## ⚠️ Read first: one real risk found

**Roblox now removes games that reward scrolling a video feed.** In late August 2026 Roblox briefly took down "Steal an Egg" (a 14-million-player hit) because it paid players for scrolling a short-video feed. Roblox said that rewarding "a continuous feed of content without natural stopping points is not appropriate for younger users", and it is now removing that kind of feature from games for kids.

Our Lose path does something close to this: BrainTok swipes give brain points, and the fun review found swiping is the best-paying Lose action. It's a joke, but it could be read as the real thing. **Idea #1 below fixes it.** This is the most important finding.

Sources: [GamesRadar](https://www.gamesradar.com/games/simulation/roblox-takes-down-controversial-doomscrolling-game-promises-to-remove-others-that-reward-watching-a-continuous-feed-of-content-as-theyre-not-appropriate-for-younger-users/), [Roblox DevForum: new restrictions on reward-driven media feeds](https://devforum.roblox.com/t/roblox-kids-and-select-new-restrictions-on-reward-driven-media-feeds/4829188).

---

## Top 10

### 1. Turn BrainTok scrolling into short "Brainrot Rush" rounds
- **Bottom line:** keep the joke, lose the risk. Swipes stop paying, and short rounds with a clear end pay instead.
- **For players:** instead of endless swiping, BrainTok opens a 30-second round: tap the dumbest clip, build a combo, get a big result screen ("Brain melted: 92%!"), then a natural stop ("Go outside? 🐶"). The feed can still be scrolled for laughs, but it pays nothing.
- **Size:** small to medium (BrainTok and the reward numbers in Config).
- **Why:** Roblox's new rule (above). The fun review also found that swiping is "spam one button" play, and a skill round is more fun.

### 2. Play in 10 seconds, read later
- **Bottom line:** the first 3 minutes decide whether Roblox shows the game to anyone.
- **For players:** no reading cards before playing. Pick a door, and within 10 seconds something big happens: the first number pop, the town changing colour, a sound. Within 2-3 minutes: Lose players become a Dog (or get a clear "Dog: 70%" bar), Gain players finish a first job round and see the first new look. Tips appear one line at a time, only when needed.
- **Size:** medium (the tutorial, the first-minute flow, pacing numbers).
- **Why:** Roblox's ranking treats players who leave in under 60 seconds, or in 1-3 minutes, as a strong bad signal. Roblox's own guide says get players "to the fun" fast and teach by doing. Our playtest rated the first 60 seconds 3/10: 9 cards and about 1,600 characters before playing. Steal a Brainrot gives a reward within seconds; Grow a Garden's first minute is "plant a seed, watch it grow".

### 3. Bring a Brain Buddy (invites that reward both players)
- **Bottom line:** playing with friends is now something Roblox ranks on, and the game has no invite button yet.
- **For players:** a big "Invite a friend 🧠" button. When a friend joins, both players get the same free cosmetic (a "Brain Buddies" hat or trail). Friends on opposite paths get a pair bonus: a smart and a dumb player standing together see a split-brain effect between them and earn a little extra.
- **Size:** small to medium (Roblox's ready-made invite prompt and Friend Referral system, plus one reward).
- **Why:** "Intentional co-play days" (coming back to play with friends) is an "important" ranking signal in Roblox's docs. Roblox's Friend Referral System (April 2025) rewards both the inviter and the new player. The code has no `PromptGameInvite` today.

### 4. Smart vs Dumb: the server's brain changes the whole town
- **Bottom line:** one giant team game that every player is part of, on either path or as an animal.
- **For players:** a "Server Brain" meter in the sky. Every Gain action pushes it up, every Lose action pushes it down. At the ends, the whole server gets a short event: "Genius Hour" (flying cars, holograms) or "Brainrot Storm" (wobbly cartoon chaos, raining rubber ducks). Weekly global score: "This week Team Smart won 52%" on a plaza board. Animals count on the Dumb side but with their own powers.
- **Size:** big (server meter, two world events, weekly board).
- **Why:** it makes every player's choice matter to everyone, gives a reason to recruit friends to your side, and creates clip moments. It was Gemini's top idea, and big "everyone at once" events are what pushed Grow a Garden and Steal a Brainrot past 20 million players at once.

### 5. A weekly "Brain Storm" at a fixed time, plus a weekly update
- **Bottom line:** give players an appointment.
- **For players:** every Saturday at the same time, a 15-minute live event in every server: a giant brain lands in the plaza, meteors double, a secret place opens, a one-week cosmetic is free to earn. A countdown board in town and in the phone. A small update every week (one new feed clip set, one new job round, one secret), listed with Roblox's Events tool.
- **Size:** small to medium (mostly a timer and toggles for things that already exist, like the meteor shower; then a steady habit).
- **Why:** both 2025 mega-hits shipped weekly at fixed times with live "admin" events. Roblox ranks on how many days a player comes back (day 1, days 2-7, days 8-28), and on a newer 7-day signal. Events show on the game page and can be submitted for featuring by Roblox.

### 6. The Brain Zoo: a collection book of original parody critters
- **Bottom line:** ride the brainrot trend safely with our own made-up creatures.
- **For players:** silly original "brainrot critters" (a toaster-shark, a sock-octopus) pop up around town and in the Brainrot Mall. Lose players collect them; Gain players study them in the Inventions Lab and turn them into inventions. Each has a card with ??? until found, and rare shiny versions. Free to earn by playing only, never sold in random packs.
- **Size:** medium.
- **Why:** collections with rare versions keep Plants vs Brainrots and Steal a Brainrot players coming back. Real meme characters are a legal minefield right now (a lawsuit over "Tung Tung Tung Sahur" is still in court), so only original characters, never named meme ones. Kids love the format: a child psychologist calls brainrot "novel, silly, socially contagious".

### 7. Secret animal world
- **Bottom line:** being a dog, fly or worm should feel like a superpower, not a punishment.
- **For players:** doggy doors into buildings, vents only a fly fits through, worm tunnels to a glowing underground "Worm Kingdom" with its own puzzles and a hidden throne. Smart players can't go there at all, so animals have secrets to brag about.
- **Size:** medium to big (start with doggy doors and one tunnel).
- **Why:** it was already on the "not picked yet" list from batch 4, and Gemini suggested it again. The game rule "being dumb changes the gameplay" works best when it opens places, not only closes them. Secret-hunting guides are a classic way Roblox games spread on YouTube.

### 8. Opposites team up: two-player doors and rescues
- **Bottom line:** moments only a smart player and a dumb player can do together.
- **For players:** co-op doors with two buttons, one for a Gain player and one for a Lose player or animal (the secret castle could use one). A "jailbreak": when the truant officer catches a Lose player, a Gain friend can solve a 5-second puzzle on the school door to free them. A dog can be a smart friend's "sniffer" to find hidden things.
- **Size:** medium.
- **Why:** it makes both paths matter equally, which is a core rule. It gives a real reason to invite friends (idea #3) and counts as co-play for Roblox's ranking. Co-op doors were already planned.

### 9. Moments made for sharing
- **Bottom line:** make the big moments easy to clip and screenshot.
- **For players:** a "Brain Card" photo after big moments (the first animal form, a promotion, an ending): your avatar half genius, half brainrot, with funny stats ("86B → 3 cells, now a worm"). A server-wide shout and a short golden statue when someone reaches an ending. Roblox's capture prompt pops up right at those moments.
- **Size:** small to medium (the photo camera already exists in the browser version).
- **Why:** Roblox added "Moments" (a clip feed with a Join button) in 2025 and an API to suggest captures at highlights. Short clips are how Grow a Garden spread (one TikTok got about 11M views in 2 days), and Steal a Brainrot only took off once YouTubers covered it.

### 10. A game page that wins the click
- **Bottom line:** Roblox tests your thumbnails for you, but only if you upload several.
- **For players and parents:** 4-5 thumbnails in Roblox's thumbnail personalization: big faces, at most 3 words, real gameplay (the split town, a worm vs a genius, the dog transformation). An icon that reads at 150 px. A plain title and description that say what you do ("Get smarter or dumber. Become a genius or a worm."). A real-gameplay video preview. Nominate the game for Roblox's "Standout Games" list, which is made for unusual games.
- **Size:** small (art and settings; the user uploads them).
- **Why:** personalized thumbnails raise qualified clicks by 8.5% on average (up to 50%). A custom thumbnail is required to be recommended at all. Gameplay video previews gave +47% quality plays in Roblox's tests. Thumbnails v2 already exist in `marketing/thumbnails-v2/` but aren't uploaded yet.

---

## The longer list

### Hooks and coming back
- **Offline growth:** a "brain plant" at home (Gain grows a bonsai of books, Lose grows a pile of junk), ready to collect next visit. Grow a Garden's "keeps growing while you're away" was called key to its success.
- **Restocking stall:** the Brainrot Mall and the Phone Shop restock silly cosmetics every 10 minutes, for coins only.
- **Streak calendar:** 7 days of small free rewards, with no loss-scare messages if you miss one.
- **Experience notifications** (only after a win, at most 1 a day): "Your brain plant is ready", "Saturday Brain Storm starts in 1 hour".
- **Faster number feel:** short numbers (86.2B), and "+0.6 IQ" pops (still open from the fun review).

### Core loop: both paths, animals, endgame
- **Gain = superhero inventing, not homework** (Gemini's biggest risk): inventions you can really use in town (spring shoes, a bridge gun, a hover board), not only quizzes.
- **Lose = slapstick skill:** a trash-ball you roll that grows as it picks up junk (from Gemini), "BrainTok dance" rhythm taps on street corners.
- **Fly vision:** compound-eye camera, walking on walls, a "heist" to steal shiny scraps from a smart player's lab (free-for-all stealing stays out: it's for NPC labs only).
- **Galaxy-brain wave:** a top smart player can turn nearby animals back into humans for 15 seconds, as a fun moment, with the animal allowed to say no (preset "Nope! 🐶" button).
- **Courtroom scene:** truant officer cases in a silly court, with preset defences ("The dog ate my homework", said by an actual dog).
- **Prestige crossover:** after an ending, start the other path with a visible badge; trophies for finishing both.
- **Vs Mode open to everyone:** at least one role at every brain level (the playtest found every role locked at IQ 75).

### World, events, seasons, story
- **Seasons, every 6-8 weeks:** "Back to Brain School", "Spooky Average Files" (opt-in creepy), "Winter Brain Freeze" (snowball fights: smart players build forts, dumb players eat snow).
- **The Average Files part 2,** a "Vault 43B" office mystery that only opens at exactly half your brain cells, with no jump scares unless "Full" horror is on.
- **Mayor of the week:** players vote with preset choices on a silly rule for the week ("Low gravity Tuesday", "Everyone walks backwards").
- **Dimension bus:** riding the bus shows each player a different ride: a hyperloop for smart players, a cardboard bus on square wheels for dumb ones.
- **Lore secrets:** who runs Perfectly Average Inc.? Clues hidden in both paths, so lore channels have something to explain.

### Social
- **Visit a friend's home** (homes already exist): rate it with preset stickers.
- **Trophy gallery** in the plaza, showing off, with no trading (trading brings scams; see complaints).
- **Animal rides:** a dog can let a smart friend ride along (both faster). Both must agree.

---

## Fair money (follows the rules)

**Must-do first:**
- **Fix the Store contradiction:** the "VIP Library Card" sells +10% brain cells while the Store says "passes never buy brain cells". Make it cosmetic, or a clearly labelled time-saver, and change the text.
- **Before any paid random item ever:** Roblox tightened the rules on May 26, 2026 (exact odds adding up to 100%, shown before buying, updated live during boosts). Several countries ban paid random items, so the game must check `PolicyService` and offer a fixed-price option. Today the fortune teller and Daily Spin are free, which is fine.

**Good ideas:**
- **Cosmetic skins for animal forms** (cyber dog, neon fly, golden worm): same powers, just a look.
- **Phone skins** (retro arcade, glass, gold) for the phone OS.
- **Party bus skin** for your bus rides; the bus timetable is the same for everyone.
- **Supporter subscription:** a monthly cosmetic plus a daily free spin. Roblox says games that add subscriptions saw spending rise 7% on average.
- **Private servers** (cheap), so friends can play together; this also helps co-play.
- **Rewarded video ads:** only through Roblox's own system, which hides them from players under 13. Never required.

**Never:** countdown "buy now" timers, fake "was 999" prices, purchase pop-ups in the middle of play, offers right after a loss, paid power over other players. A May 2026 University of Sydney study found tricks like these in 14 of 15 popular Roblox games, so parents are watching.

---

## Growth (getting found)

1. Fix the first 60 seconds before spending on anything else (idea #2).
2. Upload 4-5 thumbnails into personalization (idea #10).
3. Title and description: plain words, at most one emoji, no "[UPDATE]" (one developer's game vanished from search over it), and never "Roblox" or "Blox" in the name.
4. Add a gameplay video preview: real footage, no narration.
5. Short clips on TikTok and YouTube Shorts, often; send the game to 10-20 small Roblox YouTubers.
6. Update weekly at a fixed time; use the Events tool (up to 10 events at once).
7. Turn on the invite prompt and Friend Referral (idea #3).
8. Experience notifications, used gently.
9. Ads only once players stay: Roblox's average cost is about $0.007-0.02 per play. Start small ($10-20 a day for a few days). Ads don't hurt ranking, but they don't count toward it either.
10. Nominate the game for "Standout Games".

---

## What players complain about (avoid these)

- **Pay-to-win and money grabs:** parent reviews of Adopt Me call out its "shift towards pay-to-win".
- **Purchase prompts mid-play:** one player said pressing jump confirmed a purchase. Never put a buy button where the jump or action button is.
- **Trading scams:** Grow a Garden and Steal a Brainrot both have big scam problems. If trading ever comes, use a two-sided confirm window only.
- **Too much reading, tutorials too fast:** Roblox's own guide says phone text is often too small, so use pictures.
- **Lag on cheap phones:** most Roblox players are on low-end phones. Keep the Low detail mode strong, and test it.
- **Lost progress:** keep session locking and backups, and never wipe saves in an update.
- **Copycat and meme-character games:** players dislike "slop" clones, and meme characters bring legal fights. Original parodies only.
- **Fake "admin abuse" scams:** exploiters fake events. Show official events only from the game itself (a board and a banner).
- **No chat for many kids:** since January 2026, chat needs an age check, and under-9s have chat off by default. Our preset-text design already fits; make sure nothing needs chat.

---

## Gemini's ideas: what was kept and what was dropped

- **Kept** (in the lists above): the server IQ meter and weekly IQ war, the dimension bus, the worm under-city, the courtroom, the fly heist (NPC labs only), the opposites' castle door, the trash-ball, BrainTok dance, the split-brain photo, the jailbreak, the mayor vote, Vault 43B, animal skins, phone skins, the party bus skin, a golden ceremony and statue at endings.
- **Changed:** the galaxy-brain wave: the animal must agree. Animal mounts: both players must agree.
- **Dropped:** players coding the AI mayor (too complex for kids on phones); patent royalties between players (a hidden economy between players invites begging and scams); the trophy trading post (trading means scams). Note that Gemini named some real game mechanics; only the general idea is borrowed, never the look or names.

---

## Sources

**Roblox official**
- Discovery and ranking signals: https://create.roblox.com/docs/production/promotion/discovery
- Discovery FAQ: https://create.roblox.com/docs/discovery-faq
- How Roblox is improving Home in 2026 (deep play-through, 7-day sessions, Standout Games, video previews): https://devforum.roblox.com/t/how-we-are-improving-home-this-year/4502571
- Improved Recommended For You and analytics: https://devforum.roblox.com/t/boost-your-discovery-with-the-improved-recommended-for-you-algorithm-and-analytics-for-creators/3587441
- Thumbnail personalization: https://devforum.roblox.com/t/live-now-personalize-your-thumbnails-to-attract-more-users/3257233 and https://devforum.roblox.com/t/5-tips-from-roblox-staff-to-get-the-most-out-of-thumbnail-personalization/3471689
- Thumbnails and icons: https://create.roblox.com/docs/production/publishing/thumbnails and https://create.roblox.com/docs/production/publishing/experience-icons
- Onboarding: https://create.roblox.com/docs/production/game-design/onboarding and https://create.roblox.com/docs/en-us/production/game-design/onboarding-techniques
- Retention: https://create.roblox.com/docs/production/analytics/retention
- Invite prompts: https://create.roblox.com/docs/production/promotion/invite-prompts
- Friend Referral System: https://create.roblox.com/docs/production/promotion/referral-system
- Experience notifications: https://create.roblox.com/docs/production/promotion/experience-notifications
- Events: https://create.roblox.com/docs/production/promotion/events-platform and https://devforum.roblox.com/t/introducing-off-platform-featuring-for-creator-events/4142230
- Roblox Moments: https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813
- Reward-driven media feeds rule: https://devforum.roblox.com/t/roblox-kids-and-select-new-restrictions-on-reward-driven-media-feeds/4829188
- Paid random items: https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622 and https://create.roblox.com/docs/production/monetization/paid-random-items
- Managed pricing: https://create.roblox.com/docs/en-us/production/monetization/managed-pricing
- Subscriptions: https://devforum.roblox.com/t/increased-payouts-for-subscriptions-within-experiences/2963619
- Rewarded video ads: https://devforum.roblox.com/t/rewarded-video-ads-are-now-available-to-all-ads-eligible-creators/4063278
- Age checks for chat: https://about.roblox.com/newsroom/2026/01/roblox-age-checks-required-to-chat
- Parental controls: https://about.roblox.com/newsroom/2025/04/new-parental-controls-on-roblox
- Kid-safe page rules: https://devforum.roblox.com/t/updating-experience-guideline-policies-to-keep-our-younger-users-safe/3249079
- RDC 2025 announcements: https://devforum.roblox.com/t/rdc25-what-we-announced/3920245

**News and case studies**
- Steal an Egg taken down: https://www.gamesradar.com/games/simulation/roblox-takes-down-controversial-doomscrolling-game-promises-to-remove-others-that-reward-watching-a-continuous-feed-of-content-as-theyre-not-appropriate-for-younger-users/
- Grow a Garden (weekly updates, offline growth): https://gamesbeat.com/janzen-madsen-interview/ and https://en.wikipedia.org/wiki/Grow_a_Garden
- Steal a Brainrot (25M concurrent players): https://www.pocketgamer.biz/robloxs-steal-a-brainrot-becomes-first-game-to-surpass-25m-concurrent-players and https://en.wikipedia.org/wiki/Steal_a_Brainrot
- Steal a Brainrot's first minute: https://www.pcgamer.com/games/sim/one-of-robloxs-biggest-experiences-right-now-is-a-bizarre-italian-brainrot-character-stealing-simulator-and-lord-help-me-i-now-understand-why-its-so-popular
- Brainrot copyright case: https://www.npr.org/2026/08/19/nx-s1-5867638/artificial-intelligence-brainrot-memes-copyright-spyder-tung-tung-sahur
- Copycats: https://www.thestar.com.my/tech/tech-news/2026/03/25/robloxs-hit-game-steal-a-brainrot-battles-its-many-imitators
- Why kids like brainrot: https://www.rte.ie/culture/2025/0920/1534148-what-is-italian-brainrot-and-should-parents-be-wary-of-it
- 2026 player tracker: https://statroblox.com/top-100/2026
- Tricky purchases study: https://www.sydney.edu.au/news-opinion/news/2026/05/17/inside-the-pay-to-play-world-of-roblox-targeting-children-.html
- Ad costs (third-party): https://clipclip.io/guides/roblox-ads-cost
- Parent reviews: https://www.commonsensemedia.org/website-reviews/adopt-me/user-reviews/child
- Trading scams: https://www.gamezebo.com/walkthroughs/what-happens-if-you-get-scammed-in-grow-a-garden/
- "[UPDATE]" title trouble: https://devforum.roblox.com/t/improvements-to-game-search-ranking/673608

**Second opinion:** Gemini (gemini-3.5-flash), asked on Dec 12, 2026; answer filtered as described above.
