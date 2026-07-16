import Foundation
import SwiftUI
import UIKit

enum GPX {
    /// Standard GPX 1.1 track for a drive.
    static func document(for drive: Drive) -> String {
        let formatter = ISO8601DateFormatter()
        let points = drive.decodedRoute()
        var lines: [String] = []
        lines.append(#"<?xml version="1.0" encoding="UTF-8"?>"#)
        lines.append(#"<gpx version="1.1" creator="Karva" xmlns="http://www.topografix.com/GPX/1/1">"#)
        lines.append("  <trk>")
        lines.append("    <name>\(escape(drive.title))</name>")
        lines.append("    <trkseg>")
        for p in points {
            let time = formatter.string(from: drive.startDate.addingTimeInterval(p.timeOffset))
            lines.append(#"      <trkpt lat="\#(p.latitude)" lon="\#(p.longitude)"><time>\#(time)</time></trkpt>"#)
        }
        lines.append("    </trkseg>")
        lines.append("  </trk>")
        lines.append("</gpx>")
        return lines.joined(separator: "\n")
    }

    /// Writes the GPX to a temp file and returns its URL for sharing.
    static func temporaryFile(for drive: Drive) -> URL? {
        let name = drive.title
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
            .lowercased()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(name.isEmpty ? "drive" : name)
            .appendingPathExtension("gpx")
        do {
            try document(for: drive).write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

/// UIKit share sheet for file URLs.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
