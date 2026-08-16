//
//  ScriptWidgetElementTagGif.swift
//  WigPlay
//
//  GIF support without third-party dependencies. Widgets cannot run continuous
//  animations, so we render the first frame via ImageIO — enough to preview the
//  image the user attached. The original SDWebImage/ClockHandRotationKit-based
//  animated arc effect is intentionally dropped to keep WigPlay dependency-free.
//

#if !os(macOS)
import Foundation
import SwiftUI
import ImageIO

class ScriptWidgetElementTagGif {
    static func buildView(_ element: ScriptWidgetRuntimeElement, _ context: ScriptWidgetElementContext) -> AnyView {

        if let file = element.getPropString("file") {
            if let path = context.package.getGifFile(file) {
                return AnyView(
                    Group {
                        if let image = Self.firstFrame(of: path) {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                        } else {
                            Text("gif invalid")
                        }
                    }
                    .modifier(ScriptWidgetAttributeImageModifier(element, context))
                    .modifier(ScriptWidgetAttributeFontModifier(element))
                    .modifier(ScriptWidgetAttributeGeneralModifier(element, context))
                )
            } else {
                return AnyView(
                    Text("file not found")
                        .modifier(ScriptWidgetAttributeImageModifier(element, context))
                        .modifier(ScriptWidgetAttributeFontModifier(element))
                        .modifier(ScriptWidgetAttributeGeneralModifier(element, context))
                )
            }
        }

        // default
        return AnyView(
            Text("file not specified")
                .modifier(ScriptWidgetAttributeImageModifier(element, context))
                .modifier(ScriptWidgetAttributeFontModifier(element))
                .modifier(ScriptWidgetAttributeGeneralModifier(element, context))
        )
    }

    /// Decode the first frame of a GIF using ImageIO (no third-party image libs).
    static func firstFrame(of url: URL) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        guard CGImageSourceGetCount(source) > 0 else { return nil }
        guard let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
#endif
