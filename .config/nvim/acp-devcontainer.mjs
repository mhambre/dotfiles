import { spawn } from "node:child_process";
import { existsSync } from "node:fs";
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { createInterface } from "node:readline";
import { StringDecoder } from "node:string_decoder";
import { randomUUID } from "node:crypto";

if (!existsSync("/.dockerenv")) {
    throw new Error("Tools ACP local access requires a Docker container");
}

const bridge = spawn("zip-ties-client", process.argv.slice(2), {
    stdio: ["pipe", "pipe", "inherit"],
});
const editor = createInterface({ input: process.stdin });
const agent = createInterface({ input: bridge.stdout });
const terminals = new Map();
const sessionDirectories = new Map();
const pendingSessions = new Map();

function send(stream, message) {
    stream.write(JSON.stringify(message) + "\n");
}

function workingDirectory(params) {
    return sessionDirectories.get(params.sessionId) ?? process.cwd();
}

function localPath(params, path) {
    return resolve(workingDirectory(params), path);
}

function createTerminal(params) {
    const terminalId = randomUUID();
    const limit = params.outputByteLimit ?? 1024 * 1024;
    if (!Number.isSafeInteger(limit) || limit < 0) {
        throw new Error("Invalid outputByteLimit");
    }
    const env = { ...process.env };
    for (const { name, value } of params.env ?? []) {
        env[name] = value;
    }
    const child = spawn(params.command, params.args ?? [], {
        cwd: localPath(params, params.cwd ?? "."),
        env,
        detached: true,
        stdio: ["ignore", "pipe", "pipe"],
    });
    const terminal = {
        child,
        sessionId: params.sessionId,
        output: Buffer.alloc(0),
        truncated: false,
        exitStatus: null,
    };
    terminals.set(terminalId, terminal);

    function append(text) {
        const output = Buffer.concat([terminal.output, Buffer.from(text)]);
        let start = Math.max(0, output.length - limit);
        if (start > 0) {
            terminal.truncated = true;
            while (start < output.length && (output[start] & 0xc0) === 0x80) {
                start++;
            }
        }
        terminal.output = Buffer.from(output.subarray(start));
    }

    for (const stream of [child.stdout, child.stderr]) {
        const decoder = new StringDecoder("utf8");
        stream.on("data", (chunk) => append(decoder.write(chunk)));
        stream.on("end", () => append(decoder.end()));
    }
    terminal.finished = new Promise((done) => {
        child.on("error", (error) => append(`${error.message}\n`));
        child.on("close", (code, signal) => {
            terminal.exitStatus = { exitCode: code != null && code < 0 ? 127 : code, signal };
            done(terminal.exitStatus);
        });
    });
    return { terminalId };
}

function getTerminal(params) {
    const terminal = terminals.get(params.terminalId);
    if (!terminal || terminal.sessionId !== params.sessionId) {
        throw new Error("Unknown terminal");
    }
    return terminal;
}

function killTerminal(terminal) {
    if (!terminal.exitStatus && terminal.child.pid) {
        try {
            process.kill(-terminal.child.pid, "SIGKILL");
        } catch (error) {
            if (error.code !== "ESRCH") throw error;
        }
    }
}

const handlers = {
    async "fs/read_text_file"(params) {
        const content = await readFile(localPath(params, params.path), "utf8");
        if (params.line == null && params.limit == null) return { content };
        const start = (params.line ?? 1) - 1;
        return { content: content.split("\n").slice(start, start + (params.limit ?? Infinity)).join("\n") };
    },
    async "fs/write_text_file"(params) {
        const path = localPath(params, params.path);
        await mkdir(dirname(path), { recursive: true });
        await writeFile(path, params.content, "utf8");
        return {};
    },
    "terminal/create": createTerminal,
    "terminal/output"(params) {
        const terminal = getTerminal(params);
        return {
            output: terminal.output.toString("utf8"),
            truncated: terminal.truncated,
            ...(terminal.exitStatus && { exitStatus: terminal.exitStatus }),
        };
    },
    "terminal/wait_for_exit"(params) {
        return getTerminal(params).finished;
    },
    async "terminal/kill"(params) {
        const terminal = getTerminal(params);
        killTerminal(terminal);
        await terminal.finished;
        return {};
    },
    async "terminal/release"(params) {
        const terminal = getTerminal(params);
        terminals.delete(params.terminalId);
        killTerminal(terminal);
        await terminal.finished;
        return {};
    },
};

editor.on("line", (line) => {
    let message;
    try {
        message = JSON.parse(line);
    } catch {
        bridge.stdin.write(line + "\n");
        return;
    }
    if (message.method === "initialize") {
        const caps = message.params.clientCapabilities ??= {};
        caps.fs = { ...caps.fs, readTextFile: true, writeTextFile: true };
        caps.terminal = true;
    }
    if (["session/new", "session/load"].includes(message.method)) {
        pendingSessions.set(message.id, message.params.cwd ?? process.cwd());
        if (message.params.sessionId) {
            sessionDirectories.set(message.params.sessionId, pendingSessions.get(message.id));
        }
    }
    send(bridge.stdin, message);
});

agent.on("line", async (line) => {
    let message;
    try {
        message = JSON.parse(line);
    } catch {
        process.stdout.write(line + "\n");
        return;
    }
    if (Object.hasOwn(handlers, message.method) && Object.hasOwn(message, "id")) {
        try {
            const result = await handlers[message.method](message.params);
            send(bridge.stdin, { jsonrpc: "2.0", id: message.id, result });
        } catch (error) {
            send(bridge.stdin, { jsonrpc: "2.0", id: message.id, error: { code: -32000, message: error.message } });
        }
        return;
    }
    if (pendingSessions.has(message.id) && !message.method) {
        if (message.result?.sessionId) {
            sessionDirectories.set(message.result.sessionId, pendingSessions.get(message.id));
        }
        pendingSessions.delete(message.id);
    }
    send(process.stdout, message);
});

let stopping = false;
function stop() {
    if (stopping) return;
    stopping = true;
    for (const terminal of terminals.values()) killTerminal(terminal);
    bridge.kill();
    editor.close();
    process.stdin.pause();
}

editor.on("close", stop);
bridge.on("error", (error) => {
    console.error(error.message);
    process.exitCode = 1;
    stop();
});
bridge.on("close", (code) => {
    process.exitCode = code ?? 1;
    stop();
});
bridge.stdin.on("error", stop);
process.stdout.on("error", stop);
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
    process.on(signal, stop);
}
