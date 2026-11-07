# Check Chinese IME composition in the terminal on a device

Status: needs-info

## Problem

`TerminalView` adopts `UIKeyInput`, not `UITextInput`, so it has no marked text. What iOS does with a pinyin or zhuyin keyboard in front of such a view — whether the candidate bar appears, whether composed text arrives as one `insertText` or several, whether the raw Latin letters leak through first — is not something the bench can see: it starts at `insertText`. Everything after that point is now covered (`VimScenarioTests.testChineseTextAndCursorAcrossWideCharacters`, `NanoScenarioTests.testChineseEditing`, `ShellScenarioTests.testChineseInputAndBackspace`, `LiveSSHTests.testCookedModeBackspaceErasesAWholeChineseCharacter`).

## Needs

A device session typing 中文 with the system pinyin keyboard into vim insert mode and into the shell, noting what reaches the host (`cat -v` in the shell shows it). If letters arrive before the composed characters, the view needs `UITextInput` with a marked-text range that is shown locally and never written until committed.

## Comments
