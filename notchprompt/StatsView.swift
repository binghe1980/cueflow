//
//  StatsView.swift
//  Cueflow
//
//  Rehearsal stats view with Swift Charts pace trend visualization and
//  individual session deletion. Local-only, never uploaded.
//

import AppKit
import Charts
import SwiftUI

struct StatsView: View {
    @ObservedObject private var store = StatsStore.shared
    @ObservedObject private var lm = LocalizationManager.shared
    @State private var confirmingClear = false

    private var chartSessions: [RehearsalSession] {
        Array(store.sessions.prefix(12).reversed())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if store.sessions.isEmpty {
                    emptyState
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        latestCard
                        totalsCard
                            .frame(width: 240)
                    }
                    if chartSessions.count >= 2 {
                        paceTrendCard
                    }
                    recentList
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 520, minHeight: 480)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lm.l(.statsTitle)).font(.title2.weight(.semibold))
                Text(lm.l(.statsSubtitle)).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if !store.sessions.isEmpty {
                Button(role: .destructive) { confirmingClear = true } label: {
                    Label(lm.l(.statsClear), systemImage: "trash")
                }
                .confirmationDialog(lm.l(.statsClearConfirmTitle), isPresented: $confirmingClear) {
                    Button(lm.l(.statsClear), role: .destructive) { store.clearAll() }
                    Button(lm.l(.statsCancel), role: .cancel) {}
                } message: {
                    Text(lm.l(.statsClearConfirmMsg))
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 38))
                .foregroundStyle(.secondary.opacity(0.7))
            Text(lm.l(.statsEmpty))
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }

    @ViewBuilder
    private var latestCard: some View {
        if let s = store.latest {
            GroupBox(lm.l(.statsThisSession)) {
                HStack(spacing: 0) {
                    metric(lm.l(.statsDuration), TimeFormat.clock(s.duration))
                    Divider().frame(height: 36)
                    metric(lm.l(.statsWords), "\(s.words)")
                    Divider().frame(height: 36)
                    metric(lm.l(.statsAvgSpeed), "\(Int(s.avgWordsPerMin)) \(lm.l(.statsWordsPerMin))")
                    Divider().frame(height: 36)
                    metric(lm.l(.statsCompletion), "\(Int(s.completion * 100))%")
                }
                .padding(.vertical, 8)
            }
        }
    }

    private var totalsCard: some View {
        GroupBox(lm.l(.statsTotals)) {
            HStack(spacing: 0) {
                metric(lm.l(.statsTotalSessions), "\(store.totalSessions)")
                Divider().frame(height: 36)
                metric(lm.l(.statsTotalTime), TimeFormat.clock(store.totalDuration))
            }
            .padding(.vertical, 8)
        }
    }

    private var paceTrendCard: some View {
        GroupBox(lm.l(.statsTrendTitle)) {
            Chart {
                ForEach(Array(chartSessions.enumerated()), id: \.element.id) { idx, session in
                    BarMark(
                        x: .value("Session", "#\(idx + 1)"),
                        y: .value(lm.l(.statsAvgSpeed), max(10, Int(session.avgWordsPerMin)))
                    )
                    .foregroundStyle(
                        session.reachedEnd
                            ? Color.green.gradient
                            : Color.accentColor.gradient
                    )
                    .cornerRadius(5)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            .frame(height: 140)
            .padding(.top, 6)
            .padding(.horizontal, 4)
        }
    }

    private var recentList: some View {
        GroupBox(lm.l(.statsRecent)) {
            VStack(spacing: 0) {
                ForEach(store.sessions.prefix(30)) { s in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.scriptTitle).font(.subheadline.weight(.medium)).lineLimit(1)
                            Text(Self.dateFormatter.string(from: s.startedAt))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(TimeFormat.clock(s.duration))
                            .font(.callout.monospacedDigit())
                        Text("\(Int(s.avgWordsPerMin)) \(lm.l(.statsWordsPerMin))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 78, alignment: .trailing)
                        if s.reachedEnd {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green).font(.caption)
                        } else {
                            Text("\(Int(s.completion * 100))%")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.tertiary)
                        }
                        Button {
                            store.delete(id: s.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .help(lm.l(.libDelete))
                    }
                    .padding(.vertical, 7)
                    if s.id != store.sessions.prefix(30).last?.id { Divider() }
                }
            }
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title3.weight(.semibold).monospacedDigit())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f
    }()
}

@MainActor
final class StatsWindowController: NSWindowController {
    init() {
        let hosting = NSHostingController(rootView: StatsView())
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 560),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L(.winStatsTitle)
        window.contentViewController = hosting
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 500, height: 480)
        window.level = .normal
        window.setFrameAutosaveName("CueflowStatsWindow")
        window.center()
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }
}
