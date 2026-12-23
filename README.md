# Blobhaus

A Mac app that shows your coding agents as little round blobs in an ASCII office. Start Claude Code, Codex, or OpenCode in any terminal and a blob walks in.

| What the agent does | What its blob does |
| --- | --- |
| Edits files or runs commands | Types at a desk |
| Reads, searches, or browses | Reads at the bookshelf |
| Waits for its helpers, or needs your answer | Sits at the meeting table |
| Fails a command or an edit | A roach appears, and the blob chases it with a broom |
| Passes the same command later | The blob squashes the roach |
| Finishes its turn | Naps in the lounge |
| Ends the session | Walks out the door |

Every blob is the same ball with two eyes, with its own name and color. Code sprinkles out of the laptop while it types. Helpers (subagents) get blobs too.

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

Search works by words, with SQLite's full-text search. It doesn't know that "mail" and "email" mean the same, so agents are told to add other names for a thing when they save it, and to try several words when they look something up. Apple's built-in sentence model was tried for searching by meaning, but it ranked wrong memories above right ones.

**Privacy.** The memory is one file on your Mac, `~/.blobhaus/memory.sqlite`, with a daily copy next to it. Blobhaus sends it nowhere, but what an agent is shown goes to that agent's model, like the rest of its conversation. Something you told Claude Code can therefore reach OpenAI through Codex. Common kinds of keys and passwords are removed before anything is saved, though no filter catches all of them. It keeps saving while the app is closed.

## Go outside

Press Command-G and Mochi walks out the front door with a sword. Outside are four small screens: Backlog Fields, Legacy Woods, Dependency Swamp, and Production Cave. Each has two waves of enemies and a boss, all of them things that make a software engineer's life hard. [ENEMIES.md](ENEMIES.md) lists all of them. So does Admin > Enemy List in the app.

| Key | What it does |
| --- | --- |
| WASD or arrows | Move |
| Space | Swing the sword |
| F | Fireball, costs focus |
| E | Lightning that jumps between enemies, costs more focus |
| Shift | Dash, and nothing can hurt you while you do |
| H | Go home right away and keep all gold |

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

## Add your subscriptions

Type `ChatGPT`, `Claude`, or `OpenCode` in the window that opens the first time, then press Return. Command-K brings it back later. Pressing Return without typing adds every tool already on your Mac.

If a tool is missing, Blobhaus opens Terminal and runs its official installer. If you are signed out, it opens the tool's own sign-in page. Blobhaus never sees a password or token, and never talks to a model.

- **Claude Code** uses your Claude subscription. Blobhaus adds hooks to `~/.claude/settings.json`.
- **Codex** uses your ChatGPT subscription. Blobhaus adds hooks to `~/.codex/hooks.json`. Codex asks you to approve new hooks: type `/hooks` in Codex once and trust them.
- **OpenCode** uses whichever model you set up there. Blobhaus adds `~/.config/opencode/plugins/blobhaus.js`. It works with OpenCode 2, and with OpenCode 1 from version 1.18.29.

Restart any agent that was already running. The first time it changes a settings file, Blobhaus saves a copy next to it ending in `.before-blobhaus`. Pressing Remove takes out what was added. With OpenCode 2, a blob whose session ended naps for up to half an hour before it leaves, because OpenCode keeps running in the background.

Press Command-N to start an agent. It opens in Terminal, so you can talk to it there.

## How it works

```
agent's hook -> ~/.blobhaus/mailbox -> HookReport -> AgentEvent -> World -> AsciiCanvas -> window
```

- `Sources/BlobhausCore` is the office: who is at work (`Crew`), where things stand (`Room`), how blobs and roaches move (`World`), and how it all looks (`Art`). `Game` is the world outside: its `Rules`, its `Play`, and its `Art`. It has no Mac code, so it also runs and gets tested on Linux.
- `Sources/BlobhausMemory` is the shared memory. `MemoryStore` is the only type that knows how it is stored. `Sources/blobhaus-memory` is the small program that agents run to reach it.
- `Sources/BlobhausConnections` is the only part that knows the agents' tools: their hook formats, settings files, and commands.
- `Sources/Blobhaus` is the Mac window.

Hook reports contain what your agent is working on. They stay in a folder only you can read, and each is deleted as soon as it is read. While the app is closed, agents write no reports, only to the memory.

To change the look, edit the drawings in `Sources/BlobhausCore/Art`. Every color of the dark room and the light one is in `Palette.swift`. To change names and blob colors, edit `Persona.swift`. To move furniture, edit `FloorPlan.swift`. The tests check that every seat can still be reached.

The tests need the full Xcode app, or Linux with Swift, `libsqlite3-dev` and `zsh`.

```sh
swift test
swift run blobhaus-frames 60 15 | python3 Tools/render_frames.py /tmp/frames
```

The second command turns the demo into pictures. It needs Python with Pillow. Add `day` after the two numbers for the light room, or `game` before them for a game that plays itself. After changing an enemy in `Bestiary.swift`, run `swift run blobhaus-frames enemies > ENEMIES.md`.

## Why it stays light

The game moves in fixed steps of 1/60 second and draws 30 pictures a second, the room 15. Backgrounds are painted once and reused. There can never be more than 14 enemies, 40 shots, 24 pieces of loot, and 48 effects at a time. Nothing is drawn while the window is hidden, and time lost to a hiccup is dropped, not caught up on.

## Known limits

- After you approve a Claude Code permission, the blob stays at the table until that command finishes, because Claude Code sends no "approved" event.
- Codex hooks don't say whether a command failed, so Blobhaus looks it up in the Codex session log. That format is undocumented and could change.
- More than eight agents working at desks have to share them.
- Whether a memory gets saved is up to the agent. If it forgets, the exchange can still be found by its words.
- An agent that goes silent for 30 minutes leaves. It comes back with its next step.
