// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import Foundation

extension UniversalPlayerViewModel {
    /// The Info card's tags: the file and the tracks playing now.
    var playingTags: DetailTags? {
        guard let media = metadata.Media?.first, let part = media.Part?.first else { return nil }
        return DetailTags(playing: PlexMediaMapper.mediaSource(media, part, serverURL: serverURL, authToken: authToken),
                          layer: aetherPlayer?.detailsHost.enhancementLayer,
                          audio: audioTracks.first { $0.id == currentAudioTrackId },
                          subtitles: SubtitlePick(chosenSubtitleTrackId), in: subtitleTracks)
    }
}
