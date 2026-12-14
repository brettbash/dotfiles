import Carbon
import Foundation

let src = TISCopyInputSourceForLanguage("en" as CFString)!.takeRetainedValue()
let cur = TISCopyCurrentKeyboardLayoutInputSource().takeRetainedValue()
let dataPtr = TISGetInputSourceProperty(cur, kTISPropertyUnicodeKeyLayoutData)!
let data = Unmanaged<CFData>.fromOpaque(dataPtr).takeUnretainedValue() as Data
_ = src
let kbType = UInt32(LMGetKbdType())

let shift = UInt32(shiftKey >> 8), opt = UInt32(optionKey >> 8)
let caps = UInt32(alphaLock >> 8), ctrl = UInt32(controlKey >> 8)
let states: [UInt32] = [0, shift, caps, opt, shift | opt, caps | opt, ctrl]

func tr(_ code: UInt16, _ mod: UInt32, _ dead: inout UInt32) -> String {
    var len = 0
    var chars = [UniChar](repeating: 0, count: 8)
    data.withUnsafeBytes { raw in
        let ptr = raw.baseAddress!.assumingMemoryBound(to: UCKeyboardLayout.self)
        _ = UCKeyTranslate(ptr, code, UInt16(kUCKeyActionDown), mod, kbType, 0, &dead, 8, &len, &chars)
    }
    return String(utf16CodeUnits: chars, count: len)
}

func esc(_ s: String) -> String {
    var out = ""
    for u in s.utf16 {
        if u >= 0x20 && u < 0x7f && !"&<>\"'".utf16.contains(u) { out += String(UnicodeScalar(u)!) }
        else { out += String(format: "&#x%04X;", u) }
    }
    return out
}

var base = [[String]](repeating: [String](repeating: "", count: 128), count: states.count)
var deadOf = [[UInt32]](repeating: [UInt32](repeating: 0, count: 128), count: states.count)
var deadStates: [UInt32] = []
for (si, m) in states.enumerated() {
    for c in 0..<128 {
        var d: UInt32 = 0
        base[si][c] = tr(UInt16(c), m, &d)
        deadOf[si][c] = d
        if d != 0 && !deadStates.contains(d) { deadStates.append(d) }
    }
}
func sname(_ d: UInt32) -> String { "dead\(deadStates.firstIndex(of: d)! + 1)" }

var terms: [UInt32: String] = [:]
var comp: [UInt32: [Int: [Int: String]]] = [:]
for d in deadStates {
    var dd = d
    terms[d] = tr(49, 0, &dd)
    for si in 0..<6 {
        for c in 0..<128 where deadOf[si][c] == 0 {
            var x = d
            let r = tr(UInt16(c), states[si], &x)
            if r != terms[d]! + base[si][c] && !r.isEmpty {
                comp[d, default: [:]][si, default: [:]][c] = r
            }
        }
    }
}

base[4][25] = "9"

var actions: [String] = []
var x = """
<?xml version="1.1" encoding="UTF-8"?>
<!DOCTYPE keyboard SYSTEM "file://localhost/System/Library/DTDs/KeyboardLayout.dtd">
<keyboard group="126" id="-7531" name="U.S. Brett" maxout="2">
\t<layouts>
\t\t<layout first="0" last="17" modifiers="mods" mapSet="ansi"/>
\t</layouts>
\t<modifierMap id="mods" defaultIndex="0">
\t\t<keyMapSelect mapIndex="0"><modifier keys="command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="1"><modifier keys="anyShift caps? command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="2"><modifier keys="caps command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="3"><modifier keys="anyOption command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="4"><modifier keys="anyShift anyOption caps? command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="5"><modifier keys="caps anyOption command?"/></keyMapSelect>
\t\t<keyMapSelect mapIndex="6"><modifier keys="anyControl anyShift? anyOption? caps? command?"/></keyMapSelect>
\t</modifierMap>
\t<keyMapSet id="ansi">

"""
for si in 0..<states.count {
    x += "\t\t<keyMap index=\"\(si)\">\n"
    for c in 0..<128 {
        let hasComp = si < 6 && deadStates.contains { comp[$0]?[si]?[c] != nil }
        if deadOf[si][c] != 0 || hasComp {
            let id = "a\(si)_\(c)"
            var a = "\t\t<action id=\"\(id)\">\n"
            if deadOf[si][c] != 0 { a += "\t\t\t<when state=\"none\" next=\"\(sname(deadOf[si][c]))\"/>\n" }
            else { a += "\t\t\t<when state=\"none\" output=\"\(esc(base[si][c]))\"/>\n" }
            for d in deadStates { if let r = comp[d]?[si]?[c] { a += "\t\t\t<when state=\"\(sname(d))\" output=\"\(esc(r))\"/>\n" } }
            a += "\t\t</action>\n"
            actions.append(a)
            x += "\t\t\t<key code=\"\(c)\" action=\"\(id)\"/>\n"
        } else {
            x += "\t\t\t<key code=\"\(c)\" output=\"\(esc(base[si][c]))\"/>\n"
        }
    }
    x += "\t\t</keyMap>\n"
}
x += "\t</keyMapSet>\n\t<actions>\n" + actions.joined() + "\t</actions>\n\t<terminators>\n"
for d in deadStates { x += "\t\t<when state=\"\(sname(d))\" output=\"\(esc(terms[d]!))\"/>\n" }
x += "\t</terminators>\n</keyboard>\n"
try! x.write(toFile: CommandLine.arguments[1], atomically: true, encoding: .utf8)
print("dead states:", deadStates.count, "actions:", actions.count)
