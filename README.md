# Blobhaus

A Mac app that shows your coding agents as little round blobs in a dim 3D office. Start Claude Code, Codex, or OpenCode in any terminal and a blob walks in.

| What the agent does | What its blob does |
| --- | --- |
| Edits files or runs commands | Types at a desk |
| Reads, searches, or browses | Reads at the bookshelf |
| Waits for its helpers, or needs your answer | Sits at the meeting table |
| Fails a command or an edit | A roach appears, and the blob chases it with a broom |
| Passes the same command later | The blob squashes the roach |
| Finishes its turn | Naps in the lounge |
| Ends the session | Walks out the door |

Every blob is the same ball with two eyes, with its own name and shade of green. Code sprinkles out of the laptop while it types. Helpers (subagents) get blobs too.

The sidebar says the same in words: who needs you, who is working on what, and what happened lately. Pick an agent there to point out its blob and see only its steps. At the bottom are Settings and the switch between the dark room and the light one.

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
agent's hook -> ~/.blobhaus/mailbox -> HookReport -> AgentEvent -> World -> StageScene -> window
```

- `Sources/BlobhausCore` is the office: who is at work (`Crew`), where things stand (`Room`), how blobs and roaches move (`World`), and which picture goes where in each frame (`Stage`). It has no Mac code, so it also runs and gets tested on Linux.
- `Sources/BlobhausConnections` is the only part that knows the agents' tools: their hook formats, settings files, and commands.
- `Sources/Blobhaus` is the Mac window.

Hook reports contain what your agent is working on. They stay in a folder only you can read, and each is deleted as soon as it is read. Agents write nothing while the app is closed.

## How the art works

The pictures in `Resources/Art` are 3D models, rendered ahead of time with Blender. The app only stacks them, so it stays light. The models are Python code in `Tools/art`: `room.py` builds the furniture, `characters.py` builds the blobs and roaches, and `studio.py` has the camera and lights.

The floor plan and the blobs' colors come from Swift: `FloorPlan.swift` and `Persona.swift`. After changing those or a model, render the art again. This takes about half an hour, and needs Python 3.13:

```sh
pip install bpy pillow
Tools/art/bake.sh
```

To render only a part, name it, such as `Tools/art/bake.sh critters manifest`.

The tests need the full Xcode app.

```sh
swift test
swift run blobhaus-frames demo 60 30 | python3 Tools/render_demo.py /tmp/frames
```

The second command turns the demo into pictures. It needs Python with Pillow, and the DejaVu font. Add `day` after the two numbers for the light room.

## Known limits

- After you approve a Claude Code permission, the blob stays at the table until that command finishes, because Claude Code sends no "approved" event.
- Codex hooks don't say whether a command failed, so Blobhaus looks it up in the Codex session log. That format is undocumented and could change.
- More than eight agents working at desks have to share them.
- An agent that goes silent for 30 minutes leaves. It comes back with its next step.
