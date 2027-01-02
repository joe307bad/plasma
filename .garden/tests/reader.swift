// What VoiceOver finds in an iPhone app, and what it does there, through XCUITest: it reads the system's own accessibility
// tree, and taps and types in the simulator, which takes nobody's screen or keyboard. One test runs for as long as the
// suite does and does what the file ASK in the folder READER says, a line at a time; each answer is a file, `answer-N`:
//   open ARGUMENT<tab>...   starts the app afresh
//   tree                    every element: depth, kind, name, value, hint, traits, where it is, and whether it is enabled
//   press NAME              taps the element with this name
//   set NAME<tab>VALUE      types in the field with this name, where `\n` is Return
//   swipe NAME<tab>WAY      swipes over it: left, right or up
//   drag X Y<tab>X Y        a finger put down at one place, moved to another and lifted, in points
//   flick X Y<tab>X Y       the same, moved at once and fast
//   turn WAY                turns the iPhone: `sideways` or `upright`
//   picture PATH            the whole screen
//   audit                   Apple's own accessibility audit of this screen: a line for each fault
import XCTest

final class Reader: XCTestCase {
    let app = XCUIApplication(bundleIdentifier: "com.joebad.plasmatour")

    func testObey() throws {
        continueAfterFailure = true
        let folder = ProcessInfo.processInfo.environment["READER"]!
        var done = 0
        while true {
            let asked = ((try? String(contentsOfFile: folder + "/ask", encoding: .utf8)) ?? "").components(separatedBy: "\n").dropLast()
            guard asked.count > done else { usleep(50_000); continue }
            let line = asked[done]; done += 1
            if line == "quit" { return }
            let space = line.firstIndex(of: " ") ?? line.endIndex
            let rest = space == line.endIndex ? "" : String(line[line.index(after: space)...])
            let answer = obey(String(line[..<space]), rest.components(separatedBy: "\t"))
            try answer.write(toFile: folder + "/answer-\(done)", atomically: true, encoding: .utf8)
        }
    }

    func obey(_ what: String, _ said: [String]) -> String {
        switch what {
        case "open":
            app.terminate()
            app.launchArguments = said.filter { $0 != "" }
            app.launch()
            return app.wait(for: .runningForeground, timeout: 20) ? "yes" : "no"
        case "tree":
            guard let all = try? app.snapshot() else { return "no" }
            var out: [String] = []
            walk(all, 0, &out)
            return out.joined(separator: "\n")
        case "press", "swipe":
            guard let e = named(said[0]) else { return "no" }
            if what == "press" { e.tap() } else if said[1] == "left" { e.swipeLeft() } else if said[1] == "right" { e.swipeRight() } else { e.swipeUp() }
            return "yes"
        case "set":
            guard let e = named(said[0], fields: true) else { return "no" }
            e.tap()
            e.typeText(said[1].replacingOccurrences(of: "\\n", with: "\n"))
            return "yes"
        case "drag", "flick":
            let places = said.map { s -> XCUICoordinate in
                let n = s.split(separator: " ").compactMap { Double($0) }
                return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: n[0], dy: n[1]))
            }
            // Held at its end, so that nothing goes on by itself.
            let quick = what == "flick"
            places[0].press(forDuration: quick ? 0 : 0.15, thenDragTo: places[1], withVelocity: quick ? .fast : .slow, thenHoldForDuration: 0.3)
            return "yes"
        case "turn":
            XCUIDevice.shared.orientation = said[0] == "sideways" ? .landscapeLeft : .portrait
            usleep(1_200_000)
            return "yes"
        case "picture":
            return (try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: said[0]))) == nil ? "no" : "yes"
        case "audit":
            var found: [String] = []
            do {
                try app.performAccessibilityAudit { i in
                    found.append("\(i.auditType.rawValue)\t\(i.compactDescription)\t\(i.element?.label ?? "")\t\(i.element?.frame ?? .zero)")
                    return true
                }
            } catch { return "no: \(error)" }
            return found.joined(separator: "\n")
        default: return "no"
        }
    }

    /// The one on top, which is the last: a sheet is over its page.
    func named(_ name: String, fields: Bool = false) -> XCUIElement? {
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).allElementsBoundByIndex
        let fits = all.filter { e in
            let field = [.textField, .secureTextField, .textView, .searchField].contains(e.elementType)
            return fields ? field : !field && e.elementType != .other
        }
        // Words that say what a field or a button is come before it, and aren't what is meant.
        // What is further down is scrolled to when it is tapped, as VoiceOver does when it goes on.
        let pressed = fits.filter { $0.elementType != .staticText }
        return pressed.last { $0.isHittable } ?? pressed.last ?? fits.last
    }

    func walk(_ e: XCUIElementSnapshot, _ depth: Int, _ out: inout [String]) {
        func line(_ s: Any?) -> String { s == nil ? "" : "\(s!)".replacingOccurrences(of: "\n", with: "|").replacingOccurrences(of: "\t", with: " ") }
        let f = e.frame
        out.append([String(depth), kind(e.elementType), line(e.label), line(e.value), line(e.placeholderValue), e.isSelected ? "selected" : "",
                    "\(Int(f.minX)) \(Int(f.minY)) \(Int(f.width)) \(Int(f.height))", e.isEnabled ? "1" : "0"].joined(separator: "\t"))
        for c in e.children { walk(c, depth + 1, &out) }
    }
    func kind(_ t: XCUIElement.ElementType) -> String {
        switch t {
        case .application: "Application"; case .window: "Window"; case .button: "Button"; case .staticText: "StaticText"; case .image: "Image"
        case .textField: "TextField"; case .secureTextField: "SecureTextField"; case .textView: "TextView"; case .searchField: "SearchField"
        case .switch: "Switch"; case .slider: "Slider"; case .stepper: "Stepper"; case .segmentedControl: "SegmentedControl"; case .cell: "Cell"
        case .table: "Table"; case .scrollView: "ScrollView"; case .navigationBar: "NavigationBar"; case .tabBar: "TabBar"; case .datePicker: "DatePicker"
        case .alert: "Alert"; case .sheet: "Sheet"; case .progressIndicator: "ProgressIndicator"; case .keyboard: "Keyboard"; case .key: "Key"; case .other: "Other"
        default: "Kind\(t.rawValue)"
        }
    }
}
