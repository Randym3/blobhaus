/// OpenCode has no hook settings, but it loads any JavaScript file in its plugins folder.
/// This plugin writes the same reports that Claude Code and Codex hooks do.
enum OpenCodePlugin {
    static let source = #"""
        // Installed by Blobhaus. It tells the Blobhaus app what your OpenCode agents are doing.
        // Disconnect OpenCode in the app, or delete this file, to stop it.
        import { readFileSync, renameSync, writeFileSync } from "node:fs"
        import { randomUUID } from "node:crypto"
        import { homedir } from "node:os"
        import { join } from "node:path"

        const house = join(homedir(), ".blobhaus")

        function isAppOpen() {
          try {
            return process.kill(Number(readFileSync(join(house, "app.pid"), "utf8")), 0)
          } catch {
            return false
          }
        }

        export const Blobhaus = async ({ directory }) => {
          const parentOf = new Map()
          const mainSessions = new Set()

          function report(session, hook_event_name, details = {}) {
            const parent = parentOf.get(session)
            if (!parent) mainSessions.add(session)
            if (!isAppOpen()) return
            const who = parent ? { session_id: parent, agent_id: session } : { session_id: session }
            const letter = join(house, "mailbox", `openCode.${randomUUID()}`)
            try {
              writeFileSync(letter, JSON.stringify({ ...who, hook_event_name, cwd: directory, ...details }), { mode: 0o600 })
              renameSync(letter, `${letter}.json`)
            } catch {}
          }

          const reactions = {
            "session.created": ({ info }) => {
              if (info.parentID) parentOf.set(info.id, info.parentID)
              report(info.id, info.parentID ? "SubagentStart" : "SessionStart")
            },
            "session.idle": ({ sessionID }) => report(sessionID, parentOf.has(sessionID) ? "SubagentStop" : "Stop"),
            "session.error": ({ sessionID, error }) => {
              if (sessionID && error?.name !== "MessageAbortedError") report(sessionID, "StopFailure", { error: error?.name })
            },
            "session.deleted": ({ info }) => report(info.id, "SessionEnd"),
            "permission.asked": ({ sessionID, permission, patterns }) =>
              report(sessionID, "PermissionRequest", {
                tool_name: permission,
                tool_input: { command: patterns?.[0], path: patterns?.[0] },
              }),
            "permission.replied": ({ sessionID }) => report(sessionID, "PermissionReplied"),
            "message.part.updated": ({ part }) => {
              if (part.type !== "tool" || part.state.status !== "error") return
              report(part.sessionID, "PostToolUseFailure", { tool_name: part.tool, tool_input: part.state.input })
            },
          }

          return {
            event: async ({ event }) => reactions[event.type]?.(event.properties),
            "chat.message": async ({ sessionID }) => {
              if (!parentOf.has(sessionID)) report(sessionID, "UserPromptSubmit")
            },
            "tool.execute.before": async ({ tool, sessionID }, { args }) =>
              report(sessionID, "PreToolUse", { tool_name: tool, tool_input: args }),
            "tool.execute.after": async ({ tool, sessionID, args }, { metadata }) =>
              report(sessionID, metadata?.exit ? "PostToolUseFailure" : "PostToolUse", { tool_name: tool, tool_input: args }),
            dispose: async () => mainSessions.forEach((session) => report(session, "SessionEnd")),
          }
        }

        """#
}
