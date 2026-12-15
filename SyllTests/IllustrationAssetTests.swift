import SwiftUI
import UIKit
import XCTest
@testable import Syll

/// Every illustration the app names is in the asset catalog (gen.py ships them; a rename there must reach the enum).
final class IllustrationAssetTests: XCTestCase {
    func testEveryIllustrationLoads() {
        for art in Illustration.allCases {
            XCTAssertNotNil(UIImage(named: "Illustrations/\(art.rawValue)"), art.rawValue)
        }
    }

    /// Every moving picture has its Lottie file (gen.py ships them), drawn on a canvas of the SVG's proportions, so the
    /// still picture it rests on sits exactly where the SVG would.
    func testEveryMotionLoads() throws {
        XCTAssertFalse(Illustration.moving.contains(.jarSpot), "Home's jar stays still")
        for art in Illustration.moving {
            let size = try XCTUnwrap(art.motionSize, art.rawValue)
            let image = try XCTUnwrap(UIImage(named: "Illustrations/\(art.rawValue)"), art.rawValue)
            XCTAssertEqual(size.width / size.height, image.size.width / image.size.height,
                           accuracy: 0.01, art.rawValue)
        }
    }

    /// Set TEST_RUNNER_ILLUSTRATION_DUMP to a folder to get each asset as the app renders it (CoreSVG), for checking
    /// clip paths, opacity and arcs against the browser render.
    @MainActor
    func testDumpRenders() throws {
        guard let dir = ProcessInfo.processInfo.environment["ILLUSTRATION_DUMP"] else { throw XCTSkip("no dump folder") }
        for art in Illustration.allCases {
            let image = try XCTUnwrap(UIImage(named: "Illustrations/\(art.rawValue)"))
            let size = CGSize(width: 300, height: 300 * image.size.height / image.size.width)
            let png = UIGraphicsImageRenderer(size: size).pngData { ctx in
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
                image.draw(in: CGRect(origin: .zero, size: size))
            }
            try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(art.rawValue).png"))
        }
        // The shared views, laid out as on screen.
        let layouts: [(String, AnyView)] = [
            ("layout-spots", AnyView(HStack(spacing: 12) {
                ForEach([Illustration.reviewCards, .newWordBox, .newMeaning, .weakWords, .speaking, .stampBookSpot, .calendar], id: \.self) {
                    SpotTile(art: $0)
                }
            }.padding())),
            ("layout-status", AnyView(StatusScreen(title: "Couldn’t start the session", message: Text("Message"),
                                                   art: .crashedPlane) {
                PrimaryButton(title: "Try again") {}
            }.frame(width: 390, height: 700))),
        ]
        for (name, view) in layouts {
            let renderer = ImageRenderer(content: view.background(Color.white))
            renderer.scale = 2
            let png = try XCTUnwrap(renderer.uiImage?.pngData())
            try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }
}
