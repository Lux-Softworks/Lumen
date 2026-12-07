import Foundation

@MainActor
final class DockScrollLink {
    weak var dock: DockViewController?

    func pageScrolled(to offset: Double, by delta: Double, maxOffset: Double, isDragging: Bool) {
        dock?.pageScrolled(to: offset, by: delta, maxOffset: maxOffset, isDragging: isDragging)
    }

    func pageReleased(velocity: Double, at offset: Double) {
        dock?.pageReleased(velocity: velocity, at: offset)
    }
}
