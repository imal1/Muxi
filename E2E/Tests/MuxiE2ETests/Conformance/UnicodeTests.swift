import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// Text that is not ASCII. Once a character takes a different number of columns
/// in Muxi than on the host, every cursor move the host makes on that line lands
/// in the wrong place — the classic way an editor's line goes to pieces.
final class UnicodeTests: XCTestCase {
    func testLatin() throws { try assertRendersLikeOracle("café naïve ÆØÅ") }
    func testCJKIsTwoColumns() throws { try assertRendersLikeOracle("中文输入\(CSI)1;3Hx") }
    func testCJKCursorAddressing() throws { try assertRendersLikeOracle("你好世界\(CSI)1;5H改") }
    func testHangul() throws { try assertRendersLikeOracle("한국어 텍스트") }
    func testFullwidthForms() throws { try assertRendersLikeOracle("ＡＢＣ１２３") }
    func testWideCharacterAtMarginWraps() throws { try assertRendersLikeOracle(String(repeating: "a", count: 23) + "中") }
    func testWideCharactersFillRow() throws { try assertRendersLikeOracle(String(repeating: "汉", count: 13)) }
    func testOverwritingWideCharacterLeftHalf() throws { try assertRendersLikeOracle("中文\(CSI)1;1Hx") }
    func testDeletingIntoWideCharacter() throws { try assertRendersLikeOracle("a中文b\(CSI)1;1H\(CSI)P") }
    func testEmojiIsTwoColumns() throws { try assertRendersLikeOracle("ok 😀 done\(CSI)1;4Hx") }
    func testEmojiSequence() throws { try assertRendersLikeOracle("🎉🚀✅❌") }
    func testCombiningAcute() throws { try assertRendersLikeOracle("e\u{301}x\(CSI)1;2Hy") }
    func testZeroWidthSpace() throws { try assertRendersLikeOracle("a\u{200b}b") }
    func testBoxDrawing() throws { try assertRendersLikeOracle("┌──┐\r\n│ok│\r\n└──┘") }
    func testMixedWidthLine() throws { try assertRendersLikeOracle("ID 名前 Status ✓\r\n01 张三 ok\r\n02 李四 fail") }
    func testFourByteCharacter() throws { try assertRendersLikeOracle("𠀋𝄞x") }
}
