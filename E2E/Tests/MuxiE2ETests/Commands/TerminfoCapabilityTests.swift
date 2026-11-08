import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Every output capability the host's `xterm-256color` entry promises, as the
/// host's own `tput` spells it. ncurses programs — htop, mc, dialog, nano, less,
/// top — emit nothing but these strings, so a capability Muxi gets wrong is a
/// fault in every one of them at once.
///
/// Each runs against a screen already full of text, with the cursor in the
/// middle and a colour set, then prints a marker, so where the cursor ended up
/// and what the capability erased or moved both show.
final class TerminfoCapabilityTests: XCTestCase {
    private static let scene: String = {
        var text = "\u{1b}[H"
        for row in 0..<10 {
            text += "\u{1b}[\(row + 1);1H" + String((0..<30).map { col in
                Character(UnicodeScalar(UInt8(ascii: "a") + UInt8((row + col) % 26)))
            })
        }
        return text + "\u{1b}[5;12H\u{1b}[44m"
    }()

    private func tput(_ capability: String, _ parameters: [String]) throws -> [UInt8] {
        guard Command.exists("tput") else { throw XCTSkip("tput is not installed") }
        let result = try Command.run(["tput", "-T", "xterm-256color", capability] + parameters, check: false)
        guard result.status == 0 else {
            throw XCTSkip("xterm-256color here has no \(capability)")
        }
        return Array(result.stdout)
    }

    /// The scene with no colour set — for the reset strings, which begin with a
    /// soft reset (DECSTR). xterm clears attributes there and tmux does not, a
    /// difference `XtermPolicyTests` pins; with nothing set, the two agree.
    private static var plainScene: String { scene + "\u{1b}[0m" }

    private func check(_ capability: String, _ parameters: String..., marker: String = "X", plain: Bool = false, file: StaticString = #filePath, line: UInt = #line) throws {
        let bytes = Array((plain ? Self.plainScene : Self.scene).utf8) + (try tput(capability, parameters)) + Array(marker.utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10, file: file, line: line)
    }

    // Cursor motion.
    func test_cup() throws { try check("cup", "7", "3") }
    func test_home() throws { try check("home") }
    func test_cuu1() throws { try check("cuu1") }
    func test_cud1() throws { try check("cud1") }
    func test_cuf1() throws { try check("cuf1") }
    func test_cub1() throws { try check("cub1") }
    func test_cuu() throws { try check("cuu", "3") }
    func test_cud() throws { try check("cud", "3") }
    func test_cuf() throws { try check("cuf", "6") }
    func test_cub() throws { try check("cub", "6") }
    func test_hpa() throws { try check("hpa", "20") }
    func test_vpa() throws { try check("vpa", "8") }
    func test_cr() throws { try check("cr") }
    func test_ind() throws { try check("ind") }
    func test_ri() throws { try check("ri") }
    func test_indn() throws { try check("indn", "3") }
    func test_rin() throws { try check("rin", "3") }
    func test_sc_rc() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("sc", [])) + Array("\u{1b}[1;1Hmoved".utf8) + (try tput("rc", [])) + Array("X".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_ht() throws { try check("ht") }
    func test_cbt() throws { try check("cbt") }
    func test_hts_tbc() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("tbc", [])) + Array("\u{1b}[5;5H".utf8) + (try tput("hts", [])) + Array("\r\t".utf8) + Array("X".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Erasing — with a background colour set, which `bce` says erasing keeps.
    func test_clear() throws { try check("clear") }
    func test_ed() throws { try check("ed") }
    func test_el() throws { try check("el") }
    func test_el1() throws { try check("el1") }
    func test_ech() throws { try check("ech", "5") }

    // Inserting and deleting.
    func test_ich() throws { try check("ich", "4") }
    func test_dch() throws { try check("dch", "4") }
    func test_dch1() throws { try check("dch1") }
    func test_il() throws { try check("il", "2") }
    func test_il1() throws { try check("il1") }
    func test_dl() throws { try check("dl", "2") }
    func test_dl1() throws { try check("dl1") }
    func test_smir_rmir() throws { try check("smir", marker: "INS") }
    func test_rmir() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smir", [])) + Array("in".utf8) + (try tput("rmir", [])) + Array("ov".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Scroll region.
    func test_csr() throws { try check("csr", "2", "6") }
    func test_csr_then_scroll() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("csr", ["2", "6"])) + Array("\u{1b}[7;1H\n\nX".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_csr_then_reverse_scroll() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("csr", ["2", "6"])) + Array("\u{1b}[3;1H".utf8) + (try tput("ri", [])) + (try tput("ri", [])) + Array("X".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Screens and modes.
    func test_smcup() throws { try check("smcup") }
    func test_smcup_rmcup() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smcup", [])) + Array("\u{1b}[2;2Hfull screen".utf8) + (try tput("rmcup", [])) + Array("X".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_smkx() throws { try check("smkx") }
    func test_rmkx() throws { try check("rmkx") }
    func test_civis() throws { try check("civis") }
    func test_cnorm() throws { try check("cnorm") }
    func test_cvvis() throws { try check("cvvis") }
    func test_smam_rmam() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("rmam", [])) + Array(String(repeating: "R", count: 40).utf8) + (try tput("smam", [])) + Array("\r\n".utf8) + Array(String(repeating: "S", count: 40).utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_flash() throws { try check("flash") }
    func test_bel() throws { try check("bel") }

    // Attributes.
    func test_bold() throws { try check("bold", marker: "bold") }
    func test_dim() throws {
        var options = CompareOptions()
        options.styleFields.insert(.dim)
        let bytes = Array(Self.scene.utf8) + (try tput("dim", [])) + Array("dim".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10, options: options)
    }
    func test_sitm_ritm() throws {
        var options = CompareOptions()
        options.styleFields.insert(.italic)
        let bytes = Array(Self.scene.utf8) + (try tput("sitm", [])) + Array("it".utf8) + (try tput("ritm", [])) + Array("up".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10, options: options)
    }
    func test_smul_rmul() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smul", [])) + Array("ul".utf8) + (try tput("rmul", [])) + Array("no".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_rev() throws { try check("rev", marker: "reversed") }
    func test_smso_rmso() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smso", [])) + Array("standout".utf8) + (try tput("rmso", [])) + Array("plain".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_blink() throws { try check("blink", marker: "blink") }
    func test_invis() throws { try check("invis", marker: "hidden") }
    func test_smxx_rmxx() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smxx", [])) + Array("struck".utf8) + (try tput("rmxx", [])) + Array("ok".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_sgr0() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("bold", [])) + (try tput("rev", [])) + (try tput("sgr0", [])) + Array("plain".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_sgr_all_attributes() throws { try check("sgr", "1", "1", "1", "1", "0", "1", "0", "0", "0", marker: "sgr") }
    func test_sgr_with_line_drawing() throws { try check("sgr", "0", "0", "0", "0", "0", "0", "0", "0", "1", marker: "lqqk") }
    func test_setaf_basic() throws { try check("setaf", "1", marker: "red") }
    func test_setaf_bright() throws { try check("setaf", "12", marker: "bright") }
    func test_setaf_256() throws { try check("setaf", "208", marker: "orange") }
    func test_setab_basic() throws { try check("setab", "2", marker: "green") }
    func test_setab_256() throws { try check("setab", "238", marker: "grey") }
    func test_op() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("setaf", ["3"])) + (try tput("op", [])) + Array("default".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Line drawing.
    func test_smacs_rmacs() throws {
        let bytes = Array(Self.scene.utf8) + (try tput("smacs", [])) + Array("lqqqk\r\nx   x\r\nmqqqj".utf8) + (try tput("rmacs", [])) + Array(" ok".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }
    func test_acs_every_character() throws {
        let acsc = String(decoding: try tput("acsc", []), as: UTF8.self)
        let characters = stride(from: 0, to: acsc.count, by: 2).map { String(acsc[acsc.index(acsc.startIndex, offsetBy: $0)]) }.joined()
        let bytes = Array(Self.scene.utf8) + (try tput("smacs", [])) + Array(characters.utf8) + (try tput("rmacs", [])) + Array("|".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Initialisation and reset, as `reset` and `tput init` send them.
    func test_is2() throws { try check("is2", plain: true) }
    func test_rs1() throws { try check("rs1") }
    func test_rs2() throws { try check("rs2", plain: true) }
    func test_rs2_restores_modes() throws {
        let bytes = Array(Self.plainScene.utf8) + Array("\u{1b}[4h\u{1b}[2;5r".utf8) + (try tput("rs2", [])) + Array("\u{1b}[3;3Hab\u{1b}[3;3HZ".utf8)
        try assertRendersLikeOracle(bytes, cols: 30, rows: 10)
    }

    // Queries a program sends: the oracle answers on the program's behalf, so
    // what is checked here is that they draw nothing.
    func test_u7_cursor_position_query() throws { try check("u7") }
    func test_u9_attributes_query() throws { try check("u9") }
}
