import Foundation

struct LinkBytes {
    var rx: UInt64 = 0
    var tx: UInt64 = 0
}

struct SpeedSnapshot {
    let links: [UInt16: LinkBytes]
    let time: TimeInterval

    func delta(from old: SpeedSnapshot) -> LinkBytes {
        var delta = LinkBytes()
        for (index, now) in links {
            guard let previous = old.links[index] else { continue }
            if now.rx >= previous.rx { delta.rx += now.rx - previous.rx }
            if now.tx >= previous.tx { delta.tx += now.tx - previous.tx }
        }
        return delta
    }
}
