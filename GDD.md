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
| 1 | The graveyard, with the leaf courts to the west of it | cold blue in violet fog, red in the cracks | the Hart, who carried the dead away (**built**) | **built**, and three times as large since |
| 2 | The gallows wood: crooked huts, plank bridges, people in hanging cages | teal | the Hangman, fighting on his own rope | idea |
| 3 | The drop: cages, barred cells, wheels, mushrooms | violet | the jailer with a cage for a chest | idea |
| 4 | The pit of embers, the old deep part of Hell behind the shut gate | red | the crowd that came to watch, burnt into one | idea |
| 5 | The hall of bones: ribs as arches, tall broken windows | green | the one who sent you | idea |

No hard cuts: the next place begins to show in light and air while you walk towards it.

## What you do in it

**Maker:** "Gaining abilities to open ability gates is not the goal of a metroidvania." What is fun is running around, the combat, exploring, getting stronger. Nothing on the road is locked by an ability. Nothing hurries you.

- **Move** (built, loved): quick, no run-up, a short dash over gaps in the ground.
- **Fight** (built, tempo and hits accepted): one sword, three blows, a held great swing, shots struck back, a dash through an attack for one long cut. Every creature has one attack with a long breath before it, and asks one question the others do not. What it asks and how to answer: table in the README.
- **Meet the dead**: whoever is up there waits to be let in, says one true thing, and now and then wants something. Stones can be read. Nothing points at any of it.
- **Explore**: loops, prizes seen before they can be reached, secrets behind the dark leaves nearest the camera, cracked walls, trees that fall into bridges, a raven that finds things for you.
- **Get stronger**, slowly: teeth buy things from the Tailor, patches are sewn into a coat with too little room, so what you wear is a choice.
- **Rest** at a grindstone: whole again, saved, and everything you put down gets up. A crack beside it leads home to Hell and back.
- **Creatures**: Wick (beak on legs, spits), Burr (thorn bush, rolls), Mock (raven too big, drops), Sow (gravedigger pig, brings her spade down), Hermit (statue, turns with arms of shots). The Hart is the first boss and is not to be changed.

## What the maker wants next

Said after playing the opening ("So far, really good direction. It looks really dope. I like it."). **Done, and waiting for the maker's verdict:** the darker graveyard with fog, figures and hands in it; Hell a little darker, with fog; the Devil's new tongue; **the much larger graveyard** with grindstones and finds far apart, things to do in it, and the first of the creepier creatures, the Sow. **Still to do:**

1. **More creepy creatures**, in the spirit of the doorman in Hell: "stuff like that would be cool to have in the game, I like those guys". The ones there are stay. **Ideas:** a mourner whose veil hides what is under it; pall-bearers, four legs and one coffin, that charge with the lid open; a choir boy without a face who makes the others braver.
2. **More to do in the graveyard, if the maker wants it.** **Ideas:** crypts to go down into; graves with names that somebody in Hell asks about.
3. **The hero**, see above. **The name of the game.**
4. **Sound and music on a high level.** The maker has ElevenLabs and has connected it to Claude: sound effects, music loops, character voices, no key needed (start with its guide for game assets). It spends the maker's credits, about 230,000 a month, new ones on the 7th. All sounds so far are computed by `art/audio/make_first.py`.

**Not here:** menus. "don't create menus right now because I'm going to create it for my new game."

Before big changes we talk, with pictures. A stretch at a time, the maker plays each one.

## The game jam

Asmongold's AI Game Jam, [joinaigamejam.com](https://joinaigamejam.com/), rules, questions and draft terms read on December 31, 2026. The terms are still a draft: read them again.

**Maker:** "I'll start a new git on the 1st and create the new game", "we will call it not emberfall", "i have a new game idea that uses this same sort of world idea", "I want everything we have in this game", "the rules say for the game jam you can use game assets from other projects".

- **This game cannot be entered** by the written rules: "Existing games are ineligible", and rewriting the same project, new assets or a new page do not reset its start date. The maker heard on stream that games are permitted. If that is so, get it in writing (#submission-support on their Discord) and enter it openly, with this repository's whole history. Never hide when it was begun.
- **A new game can**, begun January 1, 2027, 00:00 Central Time (06:00 UTC) or later. Before that only broad ideas: no design document, prompts, art, menus, levels or code for it.
- **What it may take from here**, in the words of the FAQ: "general-purpose tools, libraries and assets you have rights to use, including sounds or 3D models you made in the past", with substantial reuse disclosed in the credits. Our reading:

| Can come along, and is listed in the credits | Has to be made new from January 1 |
|---|---|
| The ink look: outline and toon shaders, fog, paper, the tools that build models (`inkkit.py`, `darkkit.py`) | Levels. "Bringing over levels built for this game does not" qualify |
| The camera, screen shake, sound player, save file, touch controls, web page and build script | Characters, the story and everything anybody says |
| Single models without a story of their own: headstones, crosses, urns, trees, fences, rocks | What the game is about, its rules and its gameplay logic |
| Sounds | Menus |

- **Ask first**, because it lies in between: the movement and the sword fight (`hunter.gd`, `field.gd`), the creatures, a world that resembles this one. "A sequel, prequel or spin-off must be a genuinely new game begun during the jam", so the new game needs its own hero, its own story and its own idea.
- **Submit by January 28, 23:59 Central Time**: a free Windows or browser game with at least 30 minutes of play, a clear beginning and an end, on a new itch.io page as one ZIP of at most 512 MiB; a trailer of at least 60 seconds with at least 30 seconds of uncut play; a list of every AI tool used. Nobody real in it, neither name nor face nor voice, Asmongold included, without written permission. Fit for a livestream.
- **Prizes:** $50,000, $25,000 and $15,000 by community vote, $10,000 from the judges. **The voters see only the trailer.** The judges: fun 40, new ideas 20, finish 15, look and sound 15, playing it again 10.
- **Who may enter:** 18 or older, a Discord account made before December 1, 2026, a linked Twitch account, one game per person.
- A new, empty repository from the first minute, commits from day one as proof, a list of what was brought along, and no design of that game in this file.

## How we work

- The maker plays and judges; they want to see pictures out of the game next to their own, and to hear plainly what is not done.
- Never invent that something is fun because a test passed. The tests prove that it works.
- Two skills for metroidvanias are to be followed closely. They belong to the maker and are never committed.
- Work goes to the branch, no pull request unless asked. The playable version is a private page, rebuilt with `web/build_first.sh`.
- Start: `godot -- --area=lowlight`. Prove a change: `--play=whole`, `--play=hell`, `--play=reach`, `--play=meet` (README, Tests). Photograph a place: `--play=tour`.
