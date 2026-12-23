/// The little a poster in a grid or shelf needs to know about a title.
public struct MediaSummary: Identifiable, Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable {
        case movie
        case show
    }

    public let id: String
    public var kind: Kind
    public var title: String
    public var year: Int?
    public var summary: String

    public init(id: String, kind: Kind, title: String, year: Int?, summary: String) {
        self.id = id
        self.kind = kind
        self.title = title
        self.year = year
        self.summary = summary
    }
}
