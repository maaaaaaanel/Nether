// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  PlaybackInputCoordinator.swift
//  Rivulet
//
//  Deduplicates and coalesces input events before dispatching to a playback target.
//

import Foundation

final class PlaybackInputCoordinator {
    @MainActor weak var target: PlaybackInputTarget?

    private var lastAction: PlaybackInputAction?
    private var lastActionSource: PlaybackInputSource = .unknown
    private var lastActionAt = Date.distantPast
    /// Nether: when the last Play/Pause had been carried out, from a button press and from the system's command.
    private var transportPressDoneAt = Date.distantPast
    private var transportCommandDoneAt = Date.distantPast
    /// The same, from anywhere.
    private var transportDoneAt = Date.distantPast

    private var pendingSeekSeconds: TimeInterval = 0
    private var pendingSeekSource: PlaybackInputSource = .unknown
    private var seekCoalesceTimer: Timer?

    deinit {
        seekCoalesceTimer?.invalidate()
    }

    @MainActor
    func handle(action received: PlaybackInputAction, source: PlaybackInputSource) {
        guard let target else { return }
        let action = pauseMeansPlay(received, source: source, target: target) ? .play : received
        PlaybackInputTelemetry.shared.recordReceived(
            action: action,
            source: source,
            isScrubbing: target.isScrubbingForInput
        )

        switch action {
        case .stepSeek(let forward):
            let delta = InputConfig.tapSeekDelta(forward: forward)
            handleRelativeSeek(delta, source: source, target: target)

        case .jumpSeek(let forward):
            let delta = forward ? InputConfig.jumpSeekSeconds : -InputConfig.jumpSeekSeconds
            handleRelativeSeek(delta, source: source, target: target)

        default:
            flushPendingSeekIfNeeded()
            dispatch(action: action, source: source, target: target)
        }
    }

    @MainActor
    func invalidate() {
        PlaybackInputTelemetry.shared.flushSessionSummary(reason: "coordinator_invalidate")
        seekCoalesceTimer?.invalidate()
        seekCoalesceTimer = nil
        pendingSeekSeconds = 0
        lastAction = nil
        lastActionSource = .unknown
        lastActionAt = .distantPast
        transportPressDoneAt = .distantPast
        transportCommandDoneAt = .distantPast
        transportDoneAt = .distantPast
        target = nil
    }

    @MainActor
    private func handleRelativeSeek(_ delta: TimeInterval, source: PlaybackInputSource, target: PlaybackInputTarget) {
        let canonical = PlaybackInputAction.seekRelative(seconds: delta)
        if isDuplicate(canonical, source: source, crossSourceOnly: true) {
            PlaybackInputTelemetry.shared.recordDeduped(
                action: canonical,
                source: source,
                window: InputConfig.actionDedupeWindow,
                crossSourceOnly: true
            )
            return
        }
        recordDispatchedAction(canonical, source: source)

        if target.isScrubbingForInput {
            target.handleInputAction(canonical, source: source)
            return
        }

        pendingSeekSeconds += delta
        pendingSeekSource = source

        seekCoalesceTimer?.invalidate()
        seekCoalesceTimer = Timer.scheduledTimer(withTimeInterval: InputConfig.seekCoalesceInterval, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.flushPendingSeekIfNeeded()
            }
        }
    }

    @MainActor
    private func flushPendingSeekIfNeeded() {
        guard pendingSeekSeconds != 0 else { return }
        guard let target else {
            pendingSeekSeconds = 0
            return
        }

        let seconds = pendingSeekSeconds
        pendingSeekSeconds = 0
        seekCoalesceTimer?.invalidate()
        seekCoalesceTimer = nil

        target.handleInputAction(.seekRelative(seconds: seconds), source: pendingSeekSource)
        PlaybackInputTelemetry.shared.recordCoalescedSeek(totalSeconds: seconds, source: pendingSeekSource)
    }

    @MainActor
    private func dispatch(action: PlaybackInputAction, source: PlaybackInputSource, target: PlaybackInputTarget) {
        if isDuplicateTransportCommand(action, source: source) {
            PlaybackInputTelemetry.shared.recordDeduped(
                action: action,
                source: source,
                window: InputConfig.transportDedupeWindow,
                crossSourceOnly: false
            )
            return
        }

        // A directional hold fires .scrubNudge from two detectors (GameController
        // + UIKit long-press) at the same ~0.4s threshold. Coalesce that
        // cross-source pair over a wider window so one hold is one nudge; a
        // deliberate same-source re-click still bumps because it shares a source.
        if isScrubNudge(action),
           isDuplicate(action, source: source, crossSourceOnly: true, window: InputConfig.scrubNudgeDedupeWindow) {
            PlaybackInputTelemetry.shared.recordDeduped(
                action: action,
                source: source,
                window: InputConfig.scrubNudgeDedupeWindow,
                crossSourceOnly: true
            )
            return
        }

        if shouldDedupe(action), isDuplicate(action, source: source) {
            PlaybackInputTelemetry.shared.recordDeduped(
                action: action,
                source: source,
                window: InputConfig.actionDedupeWindow,
                crossSourceOnly: false
            )
            return
        }

        recordDispatchedAction(action, source: source)
        target.handleInputAction(action, source: source)
        // Read after the action: starting playback can hold the main thread, and the echo waits behind it.
        if isTransportCommand(action) {
            transportDoneAt = Date()
            if source == .irPress { transportPressDoneAt = Date() }
            if source == .mpRemoteCommand { transportCommandDoneAt = Date() }
        }
    }

    @MainActor
    private func shouldDedupe(_ action: PlaybackInputAction) -> Bool {
        switch action {
        case .seekAbsolute, .scrubRelative:
            return false
        default:
            return true
        }
    }

    @MainActor
    private func isDuplicate(
        _ action: PlaybackInputAction,
        source: PlaybackInputSource,
        crossSourceOnly: Bool = false,
        window: TimeInterval = InputConfig.actionDedupeWindow
    ) -> Bool {
        guard lastAction == action else { return false }
        if crossSourceOnly, lastActionSource == source { return false }
        return Date().timeIntervalSince(lastActionAt) < window
    }

    @MainActor
    private func isDuplicateTransportCommand(_ action: PlaybackInputAction, source: PlaybackInputSource) -> Bool {
        // Nether: one press can arrive both ways, in either order.
        let otherCopyAt: Date? = switch source {
        case .mpRemoteCommand: transportPressDoneAt
        case .irPress: transportCommandDoneAt
        default: nil
        }
        if isTransportCommand(action), let otherCopyAt,
           Date().timeIntervalSince(otherCopyAt) < InputConfig.transportEchoWindow {
            return true
        }
        guard isTransportCommand(action), let lastAction, isTransportCommand(lastAction) else {
            return false
        }

        let elapsed = Date().timeIntervalSince(lastActionAt)
        return elapsed < InputConfig.transportDedupeWindow
    }

    /// Nether: see `InputConfig.pauseMeansPlayWindow`. Outside it a pause stays a pause: the system also sends one by
    /// itself, for example when headphones disconnect.
    @MainActor
    private func pauseMeansPlay(_ action: PlaybackInputAction, source: PlaybackInputSource, target: PlaybackInputTarget) -> Bool {
        guard action == .pause, source == .mpRemoteCommand, target.isPausedForInput else { return false }
        return Date().timeIntervalSince(transportDoneAt) < InputConfig.pauseMeansPlayWindow
    }

    private func isTransportCommand(_ action: PlaybackInputAction) -> Bool {
        switch action {
        case .play, .pause, .playPause:
            return true
        default:
            return false
        }
    }

    private func isScrubNudge(_ action: PlaybackInputAction) -> Bool {
        if case .scrubNudge = action { return true }
        return false
    }

    @MainActor
    private func recordDispatchedAction(_ action: PlaybackInputAction, source: PlaybackInputSource) {
        lastAction = action
        lastActionSource = source
        lastActionAt = Date()
    }
}
