import Foundation
import SwiftReparto
import Testing

@testable import SwiftPersonaje

/// VE-6 (UD19, UD32): principal/minor tier from block and scene shares.
@Suite("Character tier (VE-6)")
struct CharacterTierTests {

  static let fixture = CharacterEvidenceTests.fixture

  @Test("Exactly 8% of blocks is principal, with under 15% of scenes")
  func exactlyEightPercentIsPrincipal() {
    // 8 of 100 blocks; 1 of 10 scenes (10%).
    let tier = CharacterTier.tier(
      memberBlocks: 8, totalBlocks: 100, memberScenes: 1, totalScenes: 10)
    #expect(tier == .principal)
    // 2 of 25 blocks is exactly 8% too.
    #expect(
      CharacterTier.tier(memberBlocks: 2, totalBlocks: 25, memberScenes: 1, totalScenes: 20)
        == .principal)
  }

  @Test("One block under 8% and under 15% of scenes is minor")
  func justUnderThresholdsIsMinor() {
    #expect(
      CharacterTier.tier(memberBlocks: 7, totalBlocks: 100, memberScenes: 1, totalScenes: 10)
        == .minor)
    // 2 of 26 blocks is 7.69%; 2 of 14 scenes is 14.28%.
    #expect(
      CharacterTier.tier(memberBlocks: 2, totalBlocks: 26, memberScenes: 2, totalScenes: 14)
        == .minor)
    #expect(
      CharacterTier.tier(memberBlocks: 0, totalBlocks: 0, memberScenes: 0, totalScenes: 0)
        == .minor)
  }

  @Test("Exactly 15% of scenes is principal, with under 8% of blocks")
  func exactlyFifteenPercentOfScenesIsPrincipal() {
    #expect(
      CharacterTier.tier(memberBlocks: 1, totalBlocks: 100, memberScenes: 3, totalScenes: 20)
        == .principal)
    #expect(
      CharacterTier.tier(memberBlocks: 1, totalBlocks: 100, memberScenes: 2, totalScenes: 14)
        == .minor)
  }

  @Test("A CAST.md role wins over the computed tier, even for TOBY in the fixture")
  func castRoleWins() async throws {
    let cast = try CastMarkdownParser().parse(
      fileURL: Self.fixture.appendingPathComponent("CAST.md"))
    let toby = try #require(cast.cast.first { $0.character == "TOBY" })
    #expect(toby.role == .supporting)

    let corpus = try await EvidenceCorpus.load(screenplays: CharacterEvidenceTests.episodes)
    let evidence = try await corpus.evidence(for: "TOBY")
    let counts = evidence.tierCounts(in: corpus)
    #expect(
      counts
        == CharacterTierCounts(memberBlocks: 1, totalBlocks: 31, memberScenes: 1, totalScenes: 11))
    #expect(evidence.tier(in: corpus) == .minor)
    #expect(evidence.tier(in: corpus, castRole: toby.role) == .principal)

    // A minor role beats a computed principal tier.
    #expect(
      CharacterTier.tier(
        memberBlocks: 50, totalBlocks: 100, memberScenes: 9, totalScenes: 10, castRole: .background)
        == .minor)

    // Members without a role are computed.
    let constable = try await corpus.evidence(for: "CONSTABLE")
    #expect(constable.tier(in: corpus) == .principal)
    let ned = try await corpus.evidence(for: "NED")
    #expect(ned.tier(in: corpus) == .minor)
  }

  @Test("Every principal CAST.md role, costar included, reports principal (UD32)")
  func principalRoles() {
    for role in CastRole.allCases {
      let tier = CharacterTier.tier(
        memberBlocks: 0, totalBlocks: 100, memberScenes: 0, totalScenes: 10, castRole: role)
      #expect(tier == (role.isPrincipal ? .principal : .minor), "\(role)")
    }
    // A costar with a computed minor share is still principal by role.
    #expect(
      CharacterTier.tier(
        memberBlocks: 1, totalBlocks: 100, memberScenes: 1, totalScenes: 100, castRole: .costar)
        == .principal)
    #expect(
      CharacterTier.tier(
        memberBlocks: 0, totalBlocks: 100, memberScenes: 0, totalScenes: 10, castRole: .underfive)
        == .minor)
  }

  @Test("Encodes \"principal\"; still decodes the old \"major\"")
  func codable() throws {
    let encoded = try JSONEncoder().encode([CharacterTier.principal, .minor])
    #expect(String(decoding: encoded, as: UTF8.self) == #"["principal","minor"]"#)

    let decoded = try JSONDecoder().decode(
      [CharacterTier].self, from: Data(#"["major","principal","minor"]"#.utf8))
    #expect(decoded == [.principal, .principal, .minor])
    #expect(CharacterTier(rawValue: "major") == .principal)
    #expect(CharacterTier.principal.rawValue == "principal")
    #expect(CharacterTier.allCases == [.principal, .minor])
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode([CharacterTier].self, from: Data(#"["lead"]"#.utf8))
    }
  }

  @Test("The deprecated .major alias is .principal")
  @available(*, deprecated)
  func majorAlias() {
    #expect(CharacterTier.major == .principal)
    let tier = CharacterTier.principal
    #expect(tier == .major)
    // `case .major:` still matches, as an expression pattern.
    switch tier {
    case .major: break
    default: Issue.record("case .major did not match .principal")
    }
  }

  @Test("A forced .MUSIC CONTINUES line adds no scene: the project has 11")
  func forcedLineAddsNoScene() async throws {
    let quayURL = CharacterEvidenceTests.episodes[0]
    let text = try String(contentsOf: quayURL, encoding: .utf8)
    let forced = text.components(separatedBy: "\n").filter { $0.hasPrefix(".MUSIC CONTINUES") }
    #expect(forced.count == 1)

    let corpus = try await EvidenceCorpus.load(screenplays: CharacterEvidenceTests.episodes)
    #expect(corpus.sceneCount == 11)
    #expect(corpus.dialogueBlockCount == 31)

    // Removing the forced line leaves the scene count as it was.
    let without = text.components(separatedBy: "\n").filter { !$0.hasPrefix(".MUSIC CONTINUES") }
      .joined(separator: "\n")
    #expect(
      SceneNumbering.numberedHeadings(in: without).count
        == SceneNumbering.numberedHeadings(in: text).count)
  }
}
