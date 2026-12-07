import XCTest
@testable import Catinder

/// R-28: each fixture cat gets its own tint; unknown IDs fall back to a neutral color.
@MainActor
final class CatAppearanceTests: XCTestCase {
    func testTheThreeFixtureCatsHaveDistinctColors() async {
        let colors = FixtureCatService.cats.map { CatAppearance.tintColor(forCatID: $0.id) }
        XCTAssertEqual(colors, [.systemOrange, .systemGray, .systemBrown])
        XCTAssertEqual(Set(colors).count, 3, "three different colors")
    }

    func testUnknownCatUsesTheFallbackColor() async {
        XCTAssertEqual(CatAppearance.tintColor(forCatID: "tom"), .secondaryLabel)
    }
}
