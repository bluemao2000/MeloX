import SwiftUI

/// Line fitting for the iOS 16 attributed-string renderer.
///
/// The former `Text.Layout`-based drawing scale/transform (used by the
/// iOS 18 `TextRenderer` to shrink over-wide lines at draw time) has no
/// iOS 16 equivalent: text now wraps through the builders' Core Text
/// line-break planning instead of being scaled down. Only the width
/// validation helper remains.
enum LyricLineFitting {
    static func validWidth(_ width: CGFloat?) -> CGFloat? {
        guard let width, width.isFinite, width > 0 else {
            return nil
        }
        return width
    }
}
