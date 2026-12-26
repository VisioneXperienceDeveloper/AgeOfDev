import SwiftUI

struct TitleMenuView: View {
    @ObservedObject var viewModel: GameViewModel
    @State private var selectedDifficulty: Difficulty = .senior
    @State private var showCodex: Bool = false

    var body: some View {
        ZStack {
            // Cyber dark gradient backdrop
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.07, blue: 0.12),
                    Color(red: 0.09, green: 0.06, blue: 0.18),
                    Color(red: 0.04, green: 0.11, blue: 0.16)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Subtle code matrix backdrop decoration
            GeometryReader { geo in
                HStack(spacing: 36) {
                    ForEach(0..<10, id: \.self) { idx in
                        Text(idx % 2 == 0 ? "01\n10\nMOV\nJMP\n*ptr\n500\nAGI" : "git\npush\nnpm\nK8s\nLLM\nsudo\nrm")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.cyan.opacity(0.08))
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()

            HStack(spacing: 28) {
                // Left: Title & Era Timeline
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Text("AGE OF WAR PARODY")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.cyan.opacity(0.18))
                            .foregroundStyle(.cyan)
                            .clipShape(Capsule())

                        Text("v1.0 iOS")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("공대시대")
                            .font(.system(size: 46, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.cyan, .white, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )

                        Text("Age of Dev — 천공카드에서 AI 특이점까지")
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                    }

                    // 5-Era progression badges
                    HStack(spacing: 6) {
                        ForEach(Era.allCases) { era in
                            VStack(spacing: 2) {
                                Text("ERA \(era.rawValue + 1)")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundStyle(era.themeColor)
                                Text(era.shortName.dropFirst(3))
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(era.themeColor.opacity(0.14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(era.themeColor.opacity(0.45), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }

                    HStack(spacing: 12) {
                        Button {
                            showCodex = true
                        } label: {
                            Label("시대 & 유닛 도감", systemImage: "book.closed.fill")
                                .font(.system(size: 13, weight: .bold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(.white.opacity(0.1))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }

                        Button {
                            viewModel.toggleMute()
                        } label: {
                            Image(systemName: viewModel.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 14, weight: .bold))
                                .padding(10)
                                .background(.white.opacity(0.1))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Right: Difficulty Picker & Start Button
                VStack(spacing: 12) {
                    Text("난이도 선택")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(Difficulty.allCases) { diff in
                        Button {
                            selectedDifficulty = diff
                            AudioManager.shared.playSFX(.uiClick)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(diff.rawValue)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text(diff.subtitle)
                                        .font(.system(size: 11))
                                        .foregroundStyle(.white.opacity(0.65))
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: selectedDifficulty == diff ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedDifficulty == diff ? diff.accentColor : .white.opacity(0.3))
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(selectedDifficulty == diff ? diff.accentColor.opacity(0.18) : .white.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(selectedDifficulty == diff ? diff.accentColor : .white.opacity(0.12), lineWidth: 1.5)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    Button {
                        viewModel.startNewGame(difficulty: selectedDifficulty)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                            Text("프로덕션 전쟁 시작")
                                .font(.system(size: 16, weight: .black))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            LinearGradient(colors: [.cyan, .blue, .purple], startPoint: .leading, endPoint: .trailing)
                        )
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .shadow(color: .cyan.opacity(0.35), radius: 10, y: 4)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
                .frame(width: 310)
                .background(.ultraThinMaterial.opacity(0.28))
                .background(Color.black.opacity(0.35))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 18)
        }
        .sheet(isPresented: $showCodex) {
            CodexSheetView()
        }
    }
}

struct CodexSheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Era.allCases) { era in
                    Section {
                        ForEach(era.units) { u in
                            HStack(spacing: 12) {
                                Text(u.iconSymbol)
                                    .font(.system(size: 26))
                                    .frame(width: 38)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(u.name).font(.headline)
                                        Text("[\(u.role.rawValue)]")
                                            .font(.caption.bold())
                                            .foregroundStyle(era.themeColor)
                                        Spacer()
                                        Text("☕ \(u.cost)")
                                            .font(.caption.monospaced().bold())
                                            .foregroundStyle(.yellow)
                                    }
                                    Text(u.flavorText)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("HP \(Int(u.hp))  •  ATK \(Int(u.damage))  •  사거리 \(Int(u.range))")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        HStack {
                            Image(systemName: "bolt.fill").foregroundStyle(era.themeColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("필살기: \(era.specialName)").font(.subheadline.bold())
                                Text(era.specialDescription).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("ERA \(era.rawValue + 1): \(era.fullName) (\(era.years))")
                    }
                }
            }
            .navigationTitle("공대시대 도감")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
}
