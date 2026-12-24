# Blobhaus

A Mac app that shows your coding agents as little round blobs in a cozy office. Start Claude Code, Codex, or OpenCode in any terminal and a blob walks in.

| What the agent does | What its blob does |
| --- | --- |
| Edits files or runs commands | Types at a desk |
| Reads, searches, or browses | Reads at the bookshelf |
| Waits for its helpers, or needs your answer | Sits at the meeting table |
| Fails a command or an edit | A roach appears, and the blob chases it with a broom |
| Passes the same command later | The blob squashes the roach |
| Finishes its turn | Naps in the lounge |
| Ends the session | Walks out the door |

The room is drawn in gray outlines. Only blobs, roaches, and calls for attention have a color. Every blob is the same round outline with two eyes, with its own name and color. Code sprinkles out of the laptop while it types. Helpers (subagents) get blobs too.

The sidebar says the same in words: who needs you, who is working on what, and what happened lately. Pick an agent there to point out its blob and see only its steps. At the bottom are Settings and the switch between the dark room and the light one.

## Memory

Your agents share one memory. What Claude Code learns today, Codex and OpenCode know tomorrow. It has three tiers:

| Tier | What it holds | When an agent sees it |
| --- | --- | --- |
| Brief | One short page: the most useful memories, and how the last sessions ended | When it starts, and again after its context was compacted |
| Memories | One preference, decision, fix, or fact each | In the brief, or with a request that they fit |
| Exchanges | What you asked and how the agent answered, word for word | With a request that they fit, or when it looks one up |

Agents save a memory by ending a reply with a line such as `Remember (decision): Prices are stored in cents.` You can do the same: start a line with `Remember:`. A newer memory can replace an older one, and the old wording is kept as history. Preferences hold for every project. Everything else stays with its repository, including its subfolders and worktrees.

Command-Y shows every memory, so you can pin, change, or delete it. The memory starts turned off. The switch there turns it on or off for all agents. Restart agents that are already running after turning it on.

Search works in two ways at once, and what does well in both comes first:

- **By words**, with SQLite's full-text search. Best for names, such as a file or a library.
- **By meaning**, with a small language model inside the app (BGE small, 34 MB, MIT license). "How do customers hear from us" finds a note about the newsletter. Long answers are cut into pieces, and each is found on its own.

The model puts the right note among the first few, but not always first. That is why the chat gets up to ten notes and picks what fits, while agents in their own windows are only shown what fits for sure. The first time, working out the meaning of everything that is already saved can take a few minutes in the background. `Tools/make_meaning_model.py` makes the model's file.

**Privacy.** The memory is one file on your Mac, `~/.blobhaus/memory.sqlite`, with a daily copy next to it. Blobhaus sends it nowhere, but what an agent is shown goes to that agent's model, like the rest of its conversation. Something you told Claude Code can therefore reach OpenAI through Codex. Common kinds of keys and passwords are removed before anything is saved, though no filter catches all of them. It keeps saving while the app is closed.

## Go outside

Press Command-G and Mochi walks out the front door. Two games wait there, and the sidebar has the switch. The turn-based one is the default. Both share the same enemies, all of them things that make a software engineer's life hard. The games never name them, so players get to work out the jokes. [ENEMIES.md](ENEMIES.md) says who is who. So does Admin > Enemy List in the app.

### Turn-based RPG

Pick a class, walk the map, and fight in turns. There are two worlds with seven stops each: stages, a camp with a shop, and towers with a boss. Winning the last tower of world 1 opens the bridge to world 2.

| Class | Good at | First skill, last skill |
| --- | --- | --- |
| Knight | Health and blocking | Power Strike, Earthsplitter |
| Mage | Fire, ice, and lightning, and most enemies are weak to one of them | Fireball, Meteor |
| Rogue | More turns, critical hits, stealing | Triple Cut, Thousand Cuts |

- **Turns.** Everyone's TURN gauge fills with time. When yours is full, time stands still until you choose: Attack, Skills, Items, Defend, or Run.
- **Three bars.** Red is health. Blue is mana, for spells, and comes back with items, by defending, with a new level, and on the map. Yellow is energy, for special moves, and comes back every turn and with every well-timed press.
- **Blocking.** A circle flashes around you once, just before an enemy's hit lands. Press Space when you see it. Luck decides whether that stops half of the hit or all of it, and Knights are luckiest. There is one try for each hit, so hammering the key doesn't work. The same press makes your own hits harder. In a quick row of hits only the first has a circle, and the rest go by rhythm.
- **Running.** It works about half of the time, and more often with every try. Afterward you blink for three seconds, and nobody can touch you. Bosses don't let you run.
- **Growing.** The top is level 20. Each class has eight skills and learns them by itself on the way. A new level fills health and mana. Every class keeps its own level, and C on the map changes class.
- **Things.** Potions and other items come from chests, camps, and stealing. Camps also sell better weapons and armor.

| Key | What it does |
| --- | --- |
| Arrows or WASD | Walk, and move the cursor |
| Space, Return, J, or a click | Choose, block, and hit harder |
| Escape | Back |
| I | Your bag, your gear, and your skills |
| C | Change class, on the map |
| N | The notebook, on the map |
| H | Go home |

If you faint, you go back to the map without half of the gold from that stage, and keep your experience. The game saves after every fight and purchase. On hard, enemies hit much harder and the moment to block is shorter. The numbers are in `FoeBook.swift`, `HeroClass.swift`, `Skill.swift`, `Stage.swift`, and `Difficulty.swift`.

The game has its own title screen, with three saved stories, a notebook, and settings.

**The Crooked Light.** Everyone in the workroom gets a slip of paper with their work on it. Mochi's is blank. Then a light blinks on a mountain, long, long, long, short, and Mochi goes to ask it what it means. The story is told in 21 short scenes between the stops, and in 12 notebook pages. One question at the end is yours to answer. Space goes on, Escape skips a scene, and N on the map opens the notebook, where you can watch every scene again.

**Locked chests.** Every stage has one, next to the open chest:

| Lock | How it opens |
| --- | --- |
| Three pins | Stop each one while it is in the light |
| A blinking gem | Repeat what it blinks, with the left arrow for short and the right arrow for long |
| No keyhole | Costs a spark |

No mistake means half again as much gold. A mistake never locks you out. Four of the chests hold charms, which make you stronger for good.

**Your agents are part of it.** Every time an agent finishes a job in the workroom, Mochi gets a letter from that blob and a spark. A light shows in the real workroom's window: far away while Mochi is on the road, and on the sill once Mochi is home.

**Settings.** Music, sounds, how fast words appear, whether scenes go on by themselves, whether they show at all, and whether the screen shakes. They are saved with your stories in `~/.blobhaus`.

**Sound.** All music and sounds are computed by `Tools/make_sounds.py`, from formulas and notes written down in `Tools/sounds`. Nothing is recorded or borrowed. The gunfights have no sound yet.

### Gunfights

Here Mochi has a revolver and a sword. Four small screens follow each other, each with two waves of enemies and a boss.

| Key | What it does |
| --- | --- |
| WASD or arrows | Move |
| Mouse | Aim. Without a mouse, the revolver aims at the nearest enemy |
| Click or J | Shoot. The hammer clicks, and a moment later the shot goes off and hits at once |
| R | Reload. Happens by itself when the six chambers are empty |
| Space | Swing the sword |
| F | Fireball, costs focus |
| E | Lightning that jumps between enemies, costs more focus |
| Shift | Dash, and nothing can hurt you while you do |
| H | Go home right away and keep all gold |

**Cover.** Boulders, crates, and servers stop everything that flies. Press up against one and stand still to duck. When you shoot or cast a spell you lean out, and for that moment you can be hit. Bosses crush cover when they walk into it.

**Hackers** are evil blobs, one kind in each place, and they fight by the same rules: they run to cover, duck, lean out, and aim. A red line shows where they aim. It locks and blinks just before the shot, and that is the time to step aside or duck.

**Hard and easy.** Hard is the default. The sidebar has the switch, and it counts from the next trip on. On hard:

- Enemies are a third quicker, rest less between attacks, hit a little harder, and bring friends. They run to where you are going, not to where you are.
- Some carry a blue shield. Nothing hurts them until it breaks, and then they are stunned for a moment. The sword breaks shields twice as fast as anything else. A shield comes back after six quiet seconds.
- Bosses charge. A red lane shows where, and the last blink is your cue to step aside. At half health a boss gets its shield back, once.
- Enemies drop half again as much gold, and fewer hearts.

The numbers are in `Difficulty.swift`.

If you faint, you lose half of the gold from that trip. Your agents keep working while you play, and a line on top tells you when one needs you. The game pauses by itself when you click elsewhere.

Command-B opens the shop. Gold buys better gear. A little gold a day, or an ad, buys credits, and credits buy passes for bigger models.

**What is real and what is not.** The game, the shop, the prices, and the daily limits work. The ad is a sample that nobody pays for, and a pass doesn't open a model yet. To make those real:

- Everything about credits has to move to a server: `trade`, `earnFromAd`, and `redeem` in `Wallet.swift`. The saved game is a file on the player's Mac, and anyone can edit it.
- `SampleAd.swift` is where a real ad goes. The ad network has to tell the server that an ad was watched. The app's word is not enough.
- The server calls the models with its own API keys. A personal Claude or ChatGPT subscription can't be shared with players.

The prices are placeholders in `ModelTier.swift` and `Upgrade.swift`.

## Build it

You need macOS 14 or newer and Xcode 16 or newer, or its free command line tools.

```sh
./build.sh
```

This makes `dist/Blobhaus.app` and opens it. Press Command-D to watch a pretend work day first.

## Play in a browser or on a phone

The turn-based game also runs as a web page. It is the same Swift code, compiled to WebAssembly, so a change to the game changes both. The agent room, tasks, chat, and gunfights stay in the Mac app.

```sh
Web/build.sh
node Web/test.js 1
```

The first command makes `dist/web`, a folder for any web server, and `dist/Blobhaus.html`, the same page as one file. The second lets the computer play it from the first scene to the last, and fails if it doesn't get there.

- **Phone.** Hold it sideways. The left thumb steers, the round button on the right does what it says, and everything on the picture can be tapped. When the screen is locked upright, the page turns itself.
- **Computer.** The same keys as in the Mac app.
- **Saves** stay in the browser. Where the page is a Claude artifact, they also go to your own private storage there, so your phone and your computer share one story. They are separate from the Mac app's.

`Sources/BlobhausWeb` hands pictures to the page as rows of numbers, and `Web/painter.js` draws them. `Buttons.swift` says what each screen offers on a touch screen.

## Add your subscriptions

Type `ChatGPT`, `Claude`, or `OpenCode` in the window that opens the first time, then press Return. Command-K brings it back later. Pressing Return without typing adds every tool already on your Mac.

If a tool is missing, Blobhaus opens Terminal and runs its official installer. If you are signed out, it opens the tool's own sign-in page. Blobhaus never sees a password or token, and never talks to a model.

- **Claude Code** uses your Claude subscription. Blobhaus adds hooks to `~/.claude/settings.json`.
- **Codex** uses your ChatGPT subscription. Blobhaus adds hooks to `~/.codex/hooks.json`. Codex asks you to approve new hooks: type `/hooks` in Codex once and trust them.
- **OpenCode** uses whichever model you set up there. Blobhaus adds `~/.config/opencode/plugins/blobhaus.js`. It works with OpenCode 2, and with OpenCode 1 from version 1.18.29.

Restart any agent that was already running. The first time it changes a settings file, Blobhaus saves a copy next to it ending in `.before-blobhaus`. Pressing Remove takes out what was added. With OpenCode 2, a blob whose session ended naps for up to half an hour before it leaves, because OpenCode keeps running in the background.

## Talk to your agents

Press Command-J for the chat, choose a project, and say what you want. One agent leads. It answers questions itself, and hands work to the others:

1. **The lead reads** your message, the project's files, and what the memory knows about it. It can't change files or run commands.
2. **It splits the work** into up to six pieces and rates each as light, standard, or deep. That decides the model, so a rename doesn't use up your best one. Pieces that don't depend on each other run at the same time, three at most.
3. **Every piece works in its own copy.** Finished pieces come together in the team's copy, and later pieces start from there. If two clash, the agent combines them.
4. **The lead looks at the results** and hands out what is missing, or sums up. Then you review everything at once and press Keep, as with a single task.

If a model isn't in your subscription, or a limit is used up, the same tool's usual model steps in, and then the next tool. You can write while the team works. The lead sees it in its next turn.

Each project has one endless conversation. Every turn, the lead gets the latest messages plus whatever fits from the memory, and it can look up more. So nothing gets too long, and any tool can take over the lead. This needs the memory turned on. Without it, the chat knows only its latest messages.

The models for each level are in Settings. OpenCode has no sandbox, so it gets pieces only if you allow that in the chat's options. As the lead, it can only read.

## Give an agent a task

Press Command-N, say what needs doing, choose the project folder, and press Start. "Whoever is free" picks the tool with the least to do, and prefers the ones with a sandbox.

1. **The agent gets its own copy** of the project, including changes you haven't committed. You can keep working, and several agents can work on the same project.
2. **You read the result** next to the room: what the agent says, and every changed file line by line. Write back if you want something different.
3. **Keep Changes** puts the work into your project, combined with whatever you changed meanwhile. Nothing is committed, that stays your decision. **Undo** takes it out again. **Discard** deletes the copy.

If you and the agent changed the same lines, nothing is saved, and you can ask the agent to combine both versions.

Nobody is there to answer permission questions, so the agent works freely, but inside its copy:

| | Commands can change files outside the copy | Commands can use the internet |
| --- | --- | --- |
| Claude Code | No, its sandbox blocks that | Only package registries and GitHub, if you allow downloads |
| Codex | No, its sandbox blocks that | Everything, if you allow downloads |
| OpenCode | Yes, it has no sandbox | Yes |

The copy comes with `node_modules` and `.env` files. Other things that git ignores, such as build folders, are left out. Copies are in `~/.blobhaus/tasks`.

"Open in Terminal" starts the agent the old way: in the project itself, in a window where you can talk to it and it asks for permission.

## How it works

```
agent's hook -> ~/.blobhaus/mailbox -> HookReport -> AgentEvent -> World -> PictureFrame -> window
keys and mouse -> Controls -> Quest or Adventure -> PictureFrame -> window
```

A `PictureFrame` is a still backdrop, drawn once and kept, and a `Picture` of everything that moves on top of it. A `Picture` is a list of shaded shapes, lines, soft light, and a few letters. Draw things that stand up with a `Figure`: it gives every part a dark edge and light from the top left.

- `Sources/BlobhausCore` is the office: who is at work (`Crew`), where things stand (`Room`), how blobs and roaches move (`World`), and how it all looks (`Art`). `Game` is the world outside with the gunfights: its `Rules`, its `Play`, and its `Art`. `Adventure` is the turn-based game, in the same three parts. It borrows the enemies, the places, and the brushes from `Game`. It has no Mac code, so it also runs and gets tested on Linux.
- `Sources/BlobhausMemory` is the shared memory. `MemoryStore` is the only type that knows how it is stored. `Sources/blobhaus-memory` is the small program that agents run to reach it.
- `Sources/BlobhausConnections` is the only part that knows the agents' tools: their hook formats, settings files, and commands.
- `Sources/BlobhausTasks` runs tasks: the private copies (`WorkingCopy`), the changes to review (`Patch`), and the way from request to kept change (`TaskDesk`).
- `Sources/BlobhausChat` is the chat: what the lead is told (`Briefing`) and answers (`LeadReply`), who does which piece (`Shift`), and the way from message to result (`ChatDesk`).
- `Sources/Blobhaus` is the Mac window.

Hook reports contain what your agent is working on. They stay in a folder only you can read, and each is deleted as soon as it is read. While the app is closed, agents write no reports, only to the memory.

To change the look, edit the drawings in `Sources/BlobhausCore/Art`. How colorful everything is, from places to health bars, is in `Calm.swift`. Every color of the dark room and the light one is in `Palette.swift`, and those of the world outside are in `Tone.swift`. To change names and blob colors, edit `Persona.swift`. To move furniture, edit `FloorPlan.swift`. The tests check that every seat can still be reached.

The tests need the full Xcode app, or Linux with Swift, `libsqlite3-dev`, `libopenblas-dev` and `zsh`.

```sh
swift test
swift run blobhaus-frames 60 15 | python3 Tools/render_frames.py /tmp/frames
```

The second command turns the demo into pictures. It needs Python with `skia-python`. Add `day` after the two numbers for the light room, `game` before them for gunfights that play themselves, or `adventure` for the turn-based game. After changing an enemy in `Bestiary.swift`, run `swift run blobhaus-frames enemies > ENEMIES.md`.

## Why it stays light

The game moves in fixed steps of 1/60 second and draws 60 pictures a second, or 30 on a Mac that can't keep up. The room draws 15. Walls, floors, trees and hills are drawn once and reused, and so are soft light and everything that looks the same in each picture, such as desks, rocks and menu boxes (see `Brush.stamp`). While the camera stands still, only the parts of the screen where something moves are drawn again. There can never be more than 14 enemies, 40 shots, 24 pieces of loot, and 90 effects at a time, and a turn-based fight never has more than 3 enemies and 60 effects. Nothing is drawn while the window is hidden, and time lost to a hiccup is dropped, not caught up on.

## Known limits

- When you quit Blobhaus, agents working on tasks stop. Their work so far is still there next time, and writing to them continues it. If Blobhaus crashes, they may go on in the background.
- A task needs git 2.38 or newer, which Xcode 15 and its command line tools have. Submodules are empty in the copy.
- In a big repository, choosing a subfolder keeps the agent's commands to that subfolder.
- After you approve a Claude Code permission, the blob stays at the table until that command finishes, because Claude Code sends no "approved" event.
- Codex hooks don't say whether a command failed, so Blobhaus looks it up in the Codex session log. That format is undocumented and could change.
- More than eight agents working at desks have to share them.
- Whether a memory gets saved is up to the agent. If it forgets, the exchange can still be found.
- Finding by meaning works in English. Other languages are found by their words.
- An agent that goes silent for 30 minutes leaves. It comes back with its next step.
