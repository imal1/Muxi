import Foundation

/// Runs a program to completion and hands back what it printed. The bench drives
/// tmux, sshd and the editors through this, never through a shell string, so a
/// test's own text never has to survive quoting.
public enum Command {
    public struct Result {
        public var status: Int32
        public var stdout: Data
        public var stderr: Data

        public var text: String { String(decoding: stdout, as: UTF8.self) }
        public var errorText: String { String(decoding: stderr, as: UTF8.self) }
    }

    public struct Failure: Error, CustomStringConvertible {
        public var arguments: [String]
        public var result: Result

        public var description: String {
            "`\(arguments.joined(separator: " "))` exited \(result.status): \(result.errorText)"
        }
    }

    @discardableResult
    public static func run(_ arguments: [String], input: Data? = nil, check: Bool = true) throws -> Result {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = arguments
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        let inPipe = Pipe()
        process.standardInput = inPipe
        try process.run()
        if let input {
            inPipe.fileHandleForWriting.write(input)
        }
        try? inPipe.fileHandleForWriting.close()
        // Read both pipes before waiting, or a chatty child fills one and blocks.
        var stdout = Data()
        var stderr = Data()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global().async {
            stdout = out.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }
        stderr = err.fileHandleForReading.readDataToEndOfFile()
        group.wait()
        process.waitUntilExit()
        let result = Result(status: process.terminationStatus, stdout: stdout, stderr: stderr)
        if check, result.status != 0 {
            throw Failure(arguments: arguments, result: result)
        }
        return result
    }

    /// For a program that leaves a daemon behind — the first tmux command starts
    /// its server. Foundation's `Process` learns that a child has exited when a
    /// socket the child inherited closes, and a daemonised grandchild inherits it
    /// too and holds it open for as long as it runs, so `waitUntilExit` never
    /// returns. Spawned directly and reaped with `waitpid`, the wait is for the
    /// child alone.
    public static func runDetached(_ arguments: [String]) throws {
        let argv: [UnsafeMutablePointer<CChar>?] = (["env"] + arguments).map { strdup($0) } + [nil]
        defer { argv.forEach { free($0) } }
        var pid: pid_t = 0
        let status = posix_spawn(&pid, "/usr/bin/env", nil, nil, argv, environ)
        guard status == 0 else {
            throw Failure(arguments: arguments, result: Result(status: status, stdout: Data(), stderr: Data("posix_spawn failed".utf8)))
        }
        var exitStatus: Int32 = 0
        while waitpid(pid, &exitStatus, 0) == -1, errno == EINTR {}
        let code = (exitStatus >> 8) & 0xff
        if code != 0 {
            throw Failure(arguments: arguments, result: Result(status: code, stdout: Data(), stderr: Data()))
        }
    }

    public static func exists(_ program: String) -> Bool {
        (try? run(["sh", "-c", "command -v \(program)"], check: false).status) == 0
    }
}
