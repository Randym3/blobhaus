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

        /** Returns a function that leaves one report in the Blobhaus mailbox. `parentOf` maps each helper to its boss. */
        function makeReporter(directory, parentOf) {
          return (session, hook_event_name, details = {}) => {
            if (!isAppOpen()) return
            const parent = parentOf.get(session)
            const who = parent ? { session_id: parent, agent_id: session } : { session_id: session }
            const letter = join(house, "mailbox", `openCode.${randomUUID()}`)
            try {
              writeFileSync(letter, JSON.stringify({ ...who, hook_event_name, cwd: directory, ...details }), { mode: 0o600 })
              renameSync(letter, `${letter}.json`)
            } catch {}
          }
        }

        const describePermission = (action, resource) => ({
          tool_name: action,
          tool_input: { command: resource, path: resource },
        })

        /** OpenCode 2. */
        async function setup(ctx) {
          const directory = ctx.location.directory
          const parentOf = new Map()
          const ourSessions = new Set()
          const report = makeReporter(directory, parentOf)
          const isHelper = (session) => parentOf.has(session)

          const reactions = {
            "session.created": ({ sessionID, parentID }) => {
              if (parentID) parentOf.set(sessionID, parentID)
              report(sessionID, parentID ? "SubagentStart" : "SessionStart")
            },
            "session.execution.started": ({ sessionID }) => {
              if (!isHelper(sessionID)) report(sessionID, "UserPromptSubmit")
            },
            "session.execution.succeeded": ({ sessionID }) => report(sessionID, isHelper(sessionID) ? "SubagentStop" : "Stop"),
            "session.execution.interrupted": ({ sessionID }) => report(sessionID, isHelper(sessionID) ? "SubagentStop" : "Stop"),
            "session.execution.failed": ({ sessionID, error }) => report(sessionID, "StopFailure", { error: error?.type }),
            "session.deleted": ({ sessionID }) => report(sessionID, "SessionEnd"),
            "permission.asked": ({ sessionID, action, resources }) =>
              report(sessionID, "PermissionRequest", describePermission(action, resources?.[0])),
            "permission.replied": ({ sessionID }) => report(sessionID, "PermissionReplied"),
          }

          await ctx.session.hook("prompt", ({ sessionID }) => void ourSessions.add(sessionID))
          await ctx.tool.hook("execute.before", ({ tool, sessionID, input }) =>
            report(sessionID, "PreToolUse", { tool_name: tool, tool_input: input }))
          await ctx.tool.hook("execute.after", ({ tool, sessionID, input, status, result }) => {
            const hasFailed = status === "error" || Boolean(result?.metadata?.exit)
            report(sessionID, hasFailed ? "PostToolUseFailure" : "PostToolUse", { tool_name: tool, tool_input: input })
          })

          const unloading = new AbortController()
          async function followEvents() {
            for await (const { type, location, data } of ctx.event.subscribe({ signal: unloading.signal })) {
              if (type === "session.created" && location?.directory === directory) ourSessions.add(data.sessionID)
              if (ourSessions.has(data?.sessionID)) reactions[type]?.(data)
            }
          }
          followEvents().catch(() => {})

          return () => {
            unloading.abort()
            ourSessions.forEach((session) => report(session, "SessionEnd"))
          }
        }

        /** OpenCode 1. */
        async function server({ directory }) {
          const parentOf = new Map()
          const mainSessions = new Set()
          const send = makeReporter(directory, parentOf)
          const report = (session, ...details) => {
            if (!parentOf.has(session)) mainSessions.add(session)
            send(session, ...details)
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
              report(sessionID, "PermissionRequest", describePermission(permission, patterns?.[0])),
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

        export default { id: "blobhaus", setup, server }

        """#
}
