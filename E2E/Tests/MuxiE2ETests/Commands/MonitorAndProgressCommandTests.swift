import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Programs that repaint in place: process monitors, `watch`, and progress bars.
/// They lean on carriage return, erase-to-end-of-line, relative cursor motion
/// and full-screen ncurses drawing more than anything else does.
final class MonitorAndProgressCommandTests: XCTestCase {
    func testTopAndItsKeys() throws {
        try requireProgram("top")
        let s = try bashSession(cols: 100, rows: 30)
        s.run("top -d 60")
        try s.waitFor("Tasks:")
        assertScreensMatch(s, CompareOptions(), "top")
        s.send(.type("1"))
        assertScreensMatch(s, CompareOptions(), "per-CPU summary")
        s.send(.type("c"))
        assertScreensMatch(s, CompareOptions(), "full command lines")
        s.send(.type("q"))
        assertScreensMatch(s, CompareOptions(), "back at the shell")
    }

    func testTopRedrawsAfterResize() throws {
        try requireProgram("top")
        let s = try bashSession(cols: 100, rows: 30)
        s.run("top -d 60")
        try s.waitFor("Tasks:")
        try s.resize(cols: 70, rows: 20)
        s.pump(quiet: 0.5)
        assertScreensMatch(s, CompareOptions(), "top at 70x20")
        s.send(.type("q"))
    }

    func testHtopAndItsFunctionKeys() throws {
        try requireProgram("htop")
        let s = try bashSession(cols: 100, rows: 30)
        s.run("htop -d 600")
        try s.waitFor("F10")
        assertScreensMatch(s, CompareOptions(), "htop")
        s.send(.key(.down), .key(.down), .key(.down))
        assertScreensMatch(s, CompareOptions(), "moved the selection")
        s.send(.key(.function(5)))
        assertScreensMatch(s, CompareOptions(), "tree view")
        s.send(.key(.function(2)))
        assertScreensMatch(s, CompareOptions(), "setup screen")
        s.send(.key(.escape))
        s.send(.key(.function(10)), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "back at the shell")
    }

    func testWatchRepaints() throws {
        try requireProgram("watch")
        let s = try bashSession()
        s.run("watch -n 0.5 'echo ticking; printf \"%s\\n\" 中文 ok'")
        try s.waitFor("ticking")
        s.pump(quiet: 0.2, timeout: 1.5)
        assertScreensMatch(s, CompareOptions(), "watch")
        s.send(.ctrl("c"), quiet: 0.3)
        assertScreensMatch(s, CompareOptions(), "after leaving watch")
    }

    func testNcduBrowser() throws {
        try requireProgram("ncdu")
        let s = try bashSession(files: ["tree/a/1.bin": String(repeating: "x", count: 50_000), "tree/b/2.bin": String(repeating: "y", count: 20_000), "tree/c.txt": "z"])
        s.run("ncdu --color dark tree")
        try s.waitFor("Total disk usage")
        assertScreensMatch(s, CompareOptions(), "ncdu")
        s.send(.key(.down), .key(.enter))
        assertScreensMatch(s, CompareOptions(), "into a directory")
        s.send(.type("q"))
    }

    /// pip, apt, curl and every download bar: `\r`, the bar, `ESC [ K`.
    func testCarriageReturnProgressBars() throws {
        let script = """
        import sys, time
        for i in range(0, 101, 5):
            bar = "#" * (i // 5) + " " * (20 - i // 5)
            sys.stdout.write(f"\\rDownloading [{bar}] {i:3d}%\\x1b[K"); sys.stdout.flush(); time.sleep(0.005)
        sys.stdout.write("\\n")
        for line in range(3):
            sys.stdout.write(f"task {line}: [          ]\\n")
        for step in range(11):
            for line in range(3):
                up = 3 - line
                sys.stdout.write(f"\\x1b[{up}A\\rtask {line}: [{'=' * step}{' ' * (10 - step)}] 进度\\x1b[{up}B")
            sys.stdout.flush(); time.sleep(0.005)
        print("\\rdone")
        """
        let s = try bashSession(files: ["progress.py": script])
        s.run("python3 progress.py", quiet: 0.4)
        assertScreensMatch(s)
    }

    func testPvProgressBar() throws {
        try requireProgram("pv")
        let s = try bashSession()
        s.run("head -c 3000000 /dev/zero > big.bin; clear")
        s.run("pv -f -w 70 -L 6m big.bin > /dev/null", quiet: 0.5)
        try s.waitFor("100%")
        s.pump(quiet: 0.3)
        assertScreensMatch(s)
    }

    func testCurlProgressBar() throws {
        try requireProgram("curl")
        let s = try bashSession()
        s.run("head -c 2000000 /dev/zero > big.bin; clear")
        s.run("curl -# -o /dev/null file://$PWD/big.bin", quiet: 0.4)
        try s.waitFor("100")
        assertScreensMatch(s)
    }

    func testDialogGauge() throws {
        try requireProgram("dialog")
        let s = try bashSession()
        s.run("(for i in 10 40 70 100; do echo $i; sleep 0.1; done) | dialog --gauge 'Installing 安装' 8 50 0; clear; echo gauge-done", quiet: 0.4)
        try s.waitFor("gauge-done")
        assertScreensMatch(s)
    }
}
