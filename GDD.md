# Emberfall: the design document

For anybody who picks this up with fresh eyes, a new Claude first of all. Read this, then `CLAUDE.md` (what the maker has said, in their own words, and what must never come back), then `README.md` (how it is built and tested). `docs/GAME.md` and the first half of the README describe an older version that the maker threw out: do not design from them.

Three kinds of statements are kept apart here. **Maker:** said by the maker, holds. **Built:** in the game now. **Idea:** proposed by Claude, not judged yet, ask first.

"Emberfall" is only a working title.

## The game in one breath

**You have been put to death five times, and it never took. The Devil is getting tired of you dropping in.** A top-down metroidvania drawn like an inked comic: grim places, tight sword fights, wide ground to roam, and people down there who are much funnier than they should be.

## The angle: it looks like a nightmare and talks like a comedy

**Maker:** "this like joke feeling thing of like ironic pun, cheeky, funny sort of dialogue", "mischievous and sarcastic", "real funny charm", "this whimsical thing. This sarcasm, this pun to it". About the world: "a demented world", "a demented travel".

Both halves have to be there. How we get there (**Claude's rules of thumb**, drawn from that):

- **The picture is serious, the people are not.** The graveyard is really dark, the drop really deep, the creature really wants you dead. Nobody who talks behaves as if any of it were a big deal. The bigger the horror, the smaller the complaint: opening hours, draughts, paperwork, knees.
- **The joke comes from who is talking.** The Devil is vain, lazy and bored, a landlord with one guest. The clerk is dry and only cares about his columns. The doorman on the barrel is a pig of a demon who begs to be hit. The Tailor sells you things and knows too much.
- **Puns yes, one at a time, thrown away and never explained.** "A bird sat on you, and you died of it. Poultry in motion."
- **The joke never costs the player anything.** What a key does and what a thing costs is said straight, in one sentence. No jokes in the middle of a fight. No joke twice: everything important is said once, small talk goes round.
- **It is never about the player being bad**, only about how silly it is what killed them.
- **Under the jokes something is true.** Everybody says one true thing about whoever did this to you. The last place is not funny any more.
- Short words, short sentences, a balloon holds two lines. No modern brands, no memes, no real people. No bells, anywhere.

How it sounds (**built**): "Oh, for Hell's sake. You again." / "Not in the book, not my problem. Death cannot get a grip on you. It is embarrassing. For Death." / "I would smite you, but then I would have to get up." / clerk: "You have died five times and have none. You are ruining my column."

## The story: Five deaths

**Maker** picked it out of three, and said that the game starts in Hell. **Built** as far as the end of Lowlight.

- They put you to death five times up there. It never worked. You walk back through the five places where it happened, and whoever did it waits there.
- The game begins on the floor in front of the Devil's throne. You are not in his book, so he cannot keep you. You climb up and crawl out of your own grave, in the graveyard: the first place.
- The teeth you collect, and pay with, are your own. The Tailor sewed you up every time.
- Nothing rushes you: you cannot stay dead.
- **Idea**, what is behind it: somebody else was due that day, did not want to go, and sent you instead. His line in the book is still open, nobody after him gets in, and the whole world above is the queue for Hell. The full version is in `CLAUDE.md`, "How to fill the story in". Whoever you beat turns up in Hell afterwards and is nice to you (**built** for the first boss).

## The hero: still open

**Maker:** "too clean", should be an "unlikely hero", "maybe like an ironic hero", "I was almost thinking like a Jesus character, but that's like almost too on the nose for like death can't hold him or he defeats hell. But it almost kind of makes sense." "I can't really form the idea of who this hero is."

**Built** now is a small figure with white hair, a red cape and a sword, whom nobody has decided on. **Ideas**, to be talked about before anything is modelled:

1. **The accidental saint** (Claude's favourite). A nobody who was sent to die by mistake and keeps turning up again. Up there they have begun to worship him for it: pilgrims, fake relics, a tin halo that somebody nailed on and that he cannot get off. He only wants to lie down. Everybody makes the comparison, he waves it away. So the "death cannot hold him" idea is in the game as a running joke that others make, not as who he is. Looks: burial shirt, toe tag, one sandal, bed hair and beard, more seams than skin, a sword borrowed from a tomb.
2. **The gravedigger.** Dug everybody's grave including his own, five times now, and it annoys him, because it is always the same hole. Shovel instead of a sword.
3. **The stand-in.** Died for other people for money, at a fair price. The fifth time nobody paid.

## The world

**Maker** showed five pictures: one colour of light per place, everything near the camera black, something hanging, clear stone where you fight. The pictures are the measure of how full and how dark a place is.

| | Place | Light | Who waits there (**idea**) | State |
|---|---|---|---|---|
| 0 | Hell, home: throne, clerk, doorman, the Tailor's shop | red and orange | nobody, the one friendly place | **built** |
| 1 | The graveyard, with the leaf courts to the west of it | cold blue in violet fog, red in the cracks | the Hart, who carried the dead away (**built**) | **built**, to be made much larger |
| 2 | The gallows wood: crooked huts, plank bridges, people in hanging cages | teal | the Hangman, fighting on his own rope | idea |
| 3 | The drop: cages, barred cells, wheels, mushrooms | violet | the jailer with a cage for a chest | idea |
| 4 | The pit of embers, the old deep part of Hell behind the shut gate | red | the crowd that came to watch, burnt into one | idea |
| 5 | The hall of bones: ribs as arches, tall broken windows | green | the one who sent you | idea |

No hard cuts: the next place begins to show in light and air while you walk towards it.

## What you do in it

**Maker:** "Gaining abilities to open ability gates is not the goal of a metroidvania." What is fun is running around, the combat, exploring, getting stronger. Nothing on the road is locked by an ability. Nothing hurries you.

- **Move** (built, loved): quick, no run-up, a short dash over gaps in the ground.
- **Fight** (built, tempo and hits accepted): one sword, three blows, a held great swing, shots struck back, a dash through an attack for one long cut. Every creature has one attack with a long breath before it, and asks one question the others do not. What it asks and how to answer: table in the README.
- **Explore**: loops, prizes seen before they can be reached, secrets behind the dark leaves nearest the camera, cracked walls, trees that fall into bridges, a raven that finds things for you.
- **Get stronger**, slowly: teeth buy things from the Tailor, patches are sewn into a coat with too little room, so what you wear is a choice.
- **Rest** at a grindstone: whole again, saved, and everything you put down gets up. A crack beside it leads home to Hell and back.
- **Creatures**: Wick (beak on legs, spits), Burr (thorn bush, rolls), Mock (raven too big, drops), Hermit (statue, turns with arms of shots). The Hart is the first boss and is not to be changed.

## What the maker wants next

Said after playing the opening ("So far, really good direction. It looks really dope. I like it."). Done already: the darker graveyard with fog, figures and hands in it; Hell a little darker, with fog; the Devil's new tongue. **Still to do:**

1. **A much larger graveyard.** "This is where most of the dead go." Expansive, "cruising around more before you find these things", mysterious, an adventure. Grindstones and finds are too close together and too many in one place: today it is 63 units on foot from the grave to the first grindstone, 117 to the second, 190 to the third, and five finds lie in the graveyard alone. **Idea:** about three times the ground, one grindstone where you start and the next only after a long round, one find per part, and long quiet stretches with something to look at. The layout comes from the kit's generator (`world.js`, `check.js`), then rooms are redrawn by hand.
2. **More to do in it.** **Ideas:** headstones you can read, each a joke or a hint; the dead who still wait and want one thing from you, with no arrow pointing at it; crypts to go down into; a mourner who follows you; a chapel you see from everywhere and reach late; graves with names that somebody in Hell asks about.
3. **Creepier creatures**, in the spirit of the doorman in Hell: "that like pig demon thing … stuff like that would be cool to have in the game, I like those guys". The four there are stay. **Ideas:** a fat gravedigger pig who throws earth and buries you; a mourner whose veil hides what is under it; pall-bearers, four legs and one coffin, that charge with the lid open; a choir boy without a face who makes the others braver.
4. **The hero**, see above. **The name of the game.**
5. **Everything a finished game has:** start menu, pause menu, settings, sound and music on a high level. The maker has ElevenLabs and has connected it to Claude: sound effects, music loops, character voices, no key needed (start with its guide for game assets). It spends the maker's credits, about 230,000 a month, new ones on the 7th. All sounds so far are computed by `art/audio/make_first.py`.

Before big changes we talk, with pictures. A stretch at a time, the maker plays each one.

## The game jam

Asmongold's AI Game Jam, [joinaigamejam.com](https://joinaigamejam.com/), rules, questions and draft terms read twice on December 31, 2026. The terms are still a draft: read them again.

- **This game cannot be entered.** The rules: "Existing games are ineligible." "Continuing an earlier prototype, reskinning a release or remastering an existing game is ineligible." The FAQ adds that rewriting the same project, new assets or a new page do not reset its start date. Entering it anyway would mean telling the organizers something untrue, and they may ask for the version history.
- **A new game can.** Work on it starts January 1, 2027, 00:00 Central Time (06:00 UTC), not before: no design document, no prompts, no art, no menus, no levels. Before that only broad ideas, learning tools, collecting general assets. A sequel or spin-off counts only as "a genuinely new game begun during the jam".
- General tools may be reused if we have the rights, and substantial reuse has to be disclosed. How much of what is in this repository counts as a tool is for the organizers to say (#submission-support on their Discord). Levels made for this game do not.
- **Submit by January 28, 23:59 Central Time**: a free Windows or browser game with at least 30 minutes of play, a clear beginning and an end, on a new itch.io page as one ZIP of at most 512 MiB; a trailer of at least 60 seconds with at least 30 seconds of uncut play; a list of every AI tool used. Nobody real in it, neither name nor face nor voice, Asmongold included, without written permission. Fit for a livestream.
- **Prizes:** $50,000, $25,000 and $15,000 by community vote, $10,000 from the judges. **The voters see only the trailer.** The judges: fun 40, new ideas 20, finish 15, look and sound 15, playing it again 10.
- **Who may enter:** 18 or older, a Discord account made before December 1, 2026, a linked Twitch account, one game per person.
- If the maker enters: a new, empty repository from the first minute, commits from day one as proof, and no design of that game in this file.

## How we work

- The maker plays and judges; they want to see pictures out of the game next to their own, and to hear plainly what is not done.
- Never invent that something is fun because a test passed. The tests prove that it works.
- Two skills for metroidvanias are to be followed closely. They belong to the maker and are never committed.
- Work goes to the branch, no pull request unless asked. The playable version is a private page, rebuilt with `web/build_first.sh`.
- Start: `godot -- --area=lowlight`. Prove a change: `--play=whole`, `--play=hell`, `--play=reach`, `--play=meet` (README, Tests). Photograph a place: `--play=tour`.
