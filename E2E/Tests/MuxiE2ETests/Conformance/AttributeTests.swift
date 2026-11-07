import XCTest
@testable import Muxi
@testable import MuxiE2EKit

/// SGR. Editors carry meaning in attributes: vim's status line and visual
/// selection, nano's title and help bars, and less's prompt are all reverse
/// video, and search hits and syntax are colour.
final class AttributeTests: XCTestCase {
    func testBold() throws { try assertRendersLikeOracle("a\(CSI)1mb\(CSI)22mc") }
    func testReverse() throws { try assertRendersLikeOracle("a\(CSI)7mstatus line\(CSI)27mb") }
    func testReverseBlankCells() throws { try assertRendersLikeOracle("\(CSI)7m\(CSI)2;1H          \(CSI)0m") }
    func testReverseOverColours() throws { try assertRendersLikeOracle("\(CSI)31;42;7mx\(CSI)0m") }
    func testUnderline() throws { try assertRendersLikeOracle("a\(CSI)4mlink\(CSI)24mb") }
    func testDim() throws { try assertRendersLikeOracle("a\(CSI)2mfaint\(CSI)22mb", options: dimOptions) }
    func testItalic() throws { try assertRendersLikeOracle("a\(CSI)3mslant\(CSI)23mb", options: italicOptions) }
    func testResetAll() throws { try assertRendersLikeOracle("\(CSI)1;4;7;31;42mx\(CSI)0my\(CSI)mz") }
    func testEmptyParameterResets() throws { try assertRendersLikeOracle("\(CSI)1;31mx\(CSI);32my") }
    func testBoldOffAlsoClearsDim() throws { try assertRendersLikeOracle("\(CSI)1;2mx\(CSI)22my", options: dimOptions) }

    func testStandardForeground() throws { try assertRendersLikeOracle((30...37).map { "\(CSI)\($0)m\($0)" }.joined()) }
    func testStandardBackground() throws { try assertRendersLikeOracle((40...47).map { "\(CSI)\($0)m\($0)" }.joined()) }
    func testBrightForeground() throws { try assertRendersLikeOracle((90...97).map { "\(CSI)\($0)m\($0)" }.joined()) }
    func testBrightBackground() throws { try assertRendersLikeOracle((100...107).map { "\(CSI)\($0)m\($0 - 100)" }.joined()) }
    func testDefaultColours() throws { try assertRendersLikeOracle("\(CSI)31;41mx\(CSI)39my\(CSI)49mz") }
    func test256Foreground() throws { try assertRendersLikeOracle("\(CSI)38;5;196mred\(CSI)38;5;21mblue\(CSI)38;5;244mgrey") }
    func test256Background() throws { try assertRendersLikeOracle("\(CSI)48;5;22m green \(CSI)0m") }
    func testTrueColourMapsToNearestPaletteEntry() throws { try assertRendersLikeOracle("\(CSI)38;2;255;0;0mR\(CSI)38;2;0;95;135mT\(CSI)48;2;30;30;30mG\(CSI)0m") }
    func testTrueColourThenMoreParameters() throws { try assertRendersLikeOracle("\(CSI)38;2;1;2;3;1mbold\(CSI)0m") }
    func testColonSubparameters256() throws { try assertRendersLikeOracle("\(CSI)38:5:196mred\(CSI)0m") }
    func testColonSubparametersTrueColour() throws { try assertRendersLikeOracle("\(CSI)38:2::255:0:0mred\(CSI)0m") }
    // vim asks for curly underlines with `4:3`; read as 43 it paints the text yellow.
    func testCurlyUnderlineIsNotAColour() throws { try assertRendersLikeOracle("\(CSI)4:3mspell\(CSI)4:0mok") }
    func testUnderlineColourIsIgnored() throws { try assertRendersLikeOracle("\(CSI)58;5;196mtext\(CSI)59m") }
    func testManyParameters() throws { try assertRendersLikeOracle("\(CSI)0;1;4;7;31;44;22;24;27;39;49mplain") }
    func testAttributesSurviveLineFeed() throws { try assertRendersLikeOracle("\(CSI)33mone\r\ntwo\(CSI)0m") }
    func testAttributesOnWideCharacters() throws { try assertRendersLikeOracle("\(CSI)7m中文\(CSI)0m") }

    // Not part of what Muxi draws, so they are only checked not to disturb the rest.
    func testBlinkConcealStrikeDoNotDisturb() throws { try assertRendersLikeOracle("\(CSI)5;8;9mx\(CSI)25;28;29my") }
    // A private-prefixed `m` is xterm's modifyOtherKeys, which vim sends on
    // startup — it is not a style change.
    func testModifyOtherKeysIsNotSGR() throws { try assertRendersLikeOracle("a\(CSI)>4;2mb\(CSI)>4mc") }

    private var dimOptions: CompareOptions {
        var options = CompareOptions()
        options.styleFields.insert(.dim)
        return options
    }

    private var italicOptions: CompareOptions {
        var options = CompareOptions()
        options.styleFields.insert(.italic)
        return options
    }
}
