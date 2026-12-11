import Foundation

enum AnnotationScript {
    static let world = InjectedScriptWorld.lumen

    static let applyItemsArgumentName = "items"

    static let helpers = PageScriptFile.source(named: "annotation-helpers")

    static let captureJS = helpers + "\n" + PageScriptFile.source(named: "annotation-capture")

    static let applyFunctionBody = helpers + "\n" + PageScriptFile.source(named: "annotation-apply")
}
