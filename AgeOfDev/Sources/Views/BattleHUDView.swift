import SwiftUI

struct BattleHUDView: View {
    @ObservedObject var vm: GameViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topStatusBar
                if let banner = vm.activeEventBanner {
                    eventToast(banner)
                        .padding(.top, 6)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                Spacer()
                bottomControlDock
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            // Pause Overlay
            if vm.isPaused && vm.battleResult == nil {
                pauseOverlay
            }

            // Victory / Defeat Overlay
            if let result = vm.battleResult {
                resultOverlay(result)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.activeEventBanner)
    }

    // MARK: - Top Bar

    private var topStatusBar: some View {
        HStack(spacing: 10) {
            // Player Base HP & Era
            baseHPPanel(
                title: "아군 (\(vm.playerEra.shortName))",
                hp: vm.playerBaseHP,
                maxHP: vm.playerBaseMaxHP,
                color: .cyan,
                alignLeading: true
            )

            // Center Resources & Quick Camera
            HStack(spacing: 10) {
                resourcePill(icon: "☕", value: "\(Int(vm.playerGold))", color: .yellow)
                resourcePill(icon: "XP", value: "\(vm.playerXP)", color: .green)

                // Quick camera jump buttons
                HStack(spacing: 3) {
                    camButton("본진", 0.0)
                    camButton("전선", 0.5)
                    camButton("적진", 1.0)
                }

                // Speed, Mute, Pause
                Button { vm.toggleSpeed() } label: {
                    Text(vm.gameSpeed > 1.5 ? "2x" : "1x")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .frame(width: 28, height: 26)
                        .background(vm.gameSpeed > 1.5 ? Color.orange.opacity(0.85) : Color.white.opacity(0.15))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                Button { vm.toggleMute() } label: {
                    Image(systemName: vm.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.15))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }

                Button { vm.isPaused.toggle() } label: {
                    Image(systemName: vm.isPaused ? "play.fill" : "pause.fill")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 26, height: 26)
                        .background(Color.white.opacity(0.15))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.68))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.15), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // Enemy Base HP & Era
            baseHPPanel(
                title: "적군 (\(vm.enemyEra.shortName))",
                hp: vm.enemyBaseHP,
                maxHP: vm.enemyBaseMaxHP,
                color: .red,
                alignLeading: false
            )
        }
    }

    private func baseHPPanel(title: String, hp: Double, maxHP: Double, color: Color, alignLeading: Bool) -> some View {
        VStack(alignment: alignLeading ? .leading : .trailing, spacing: 3) {
            HStack(spacing: 4) {
                if !alignLeading { Spacer() }
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(Int(hp))/\(Int(maxHP))")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(color)
                if alignLeading { Spacer() }
            }
            GeometryReader { geo in
                ZStack(alignment: alignLeading ? .leading : .trailing) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.15))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(color)
                        .frame(width: geo.size.width * max(0, min(1, hp / max(1, maxHP))))
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(maxWidth: 158)
        .background(Color.black.opacity(0.68))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.45), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func resourcePill(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(icon)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 12, weight: .black, design: .monospaced))
                .foregroundStyle(.white)
        }
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func camButton(_ label: String, _ norm: CGFloat) -> some View {
        Button {
            vm.onJumpCamera?(norm)
        } label: {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.14))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
    }

    private func eventToast(_ banner: BattlefieldEvent) -> some View {
        HStack(spacing: 8) {
            Text(banner.title)
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(banner.accent)
            Text(banner.subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.82))
        .overlay(Capsule().stroke(banner.accent.opacity(0.75), lineWidth: 1.5))
        .clipShape(Capsule())
    }

    // MARK: - Bottom Control Dock

    private var bottomControlDock: some View {
        HStack(spacing: 10) {
            // Left: Tab Switcher
            VStack(spacing: 4) {
                ForEach(HUDTab.allCases, id: \.self) { tab in
                    Button {
                        vm.selectedTab = tab
                        AudioManager.shared.playSFX(.uiClick)
                    } label: {
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: .bold))
                            .frame(width: 62, height: 22)
                            .background(vm.selectedTab == tab ? vm.playerEra.themeColor : Color.white.opacity(0.1))
                            .foregroundStyle(vm.selectedTab == tab ? .black : .white)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }
            }

            // Center: Active Tab Panel
            Group {
                switch vm.selectedTab {
                case .units:
                    unitProductionPanel
                case .turrets:
                    turretControlPanel
                case .tech:
                    techDebtPanel
                }
            }
            .frame(maxWidth: .infinity)

            // Right: Evolve & Special Buttons
            HStack(spacing: 8) {
                evolveButton
                specialButton
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.78))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.18), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Unit Tab

    private var unitProductionPanel: some View {
        HStack(spacing: 8) {
            ForEach(vm.playerEra.units) { def in
                let cost = vm.effectiveUnitCost(for: def)
                let canAfford = vm.playerGold >= Double(cost) && vm.unitQueue.count < vm.maxQueueCount && vm.bugCrashRemaining <= 0
                Button {
                    vm.enqueueUnit(def)
                } label: {
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Text(def.iconSymbol).font(.system(size: 16))
                            Text(def.shortTag)
                                .font(.system(size: 11, weight: .black, design: .monospaced))
                                .foregroundStyle(.white)
                        }
                        Text(def.name)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                            .lineLimit(1)
                        Text("☕ \(cost)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(canAfford ? .yellow : .red.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)
                    .background(canAfford ? vm.playerEra.themeColor.opacity(0.18) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(canAfford ? vm.playerEra.themeColor.opacity(0.7) : .white.opacity(0.12), lineWidth: 1.2)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .disabled(!canAfford)
            }

            // Production Queue Indicator
            VStack(alignment: .leading, spacing: 4) {
                Text("대기열 \(vm.unitQueue.count)/\(vm.maxQueueCount)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))

                HStack(spacing: 3) {
                    ForEach(0..<vm.maxQueueCount, id: \.self) { idx in
                        if idx < vm.unitQueue.count {
                            Text(vm.unitQueue[idx].definition.iconSymbol)
                                .font(.system(size: 12))
                                .frame(width: 20, height: 20)
                                .background(Color.cyan.opacity(0.25))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        } else {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.white.opacity(0.08))
                                .frame(width: 20, height: 20)
                        }
                    }
                }

                // Current unit progress bar
                if let first = vm.unitQueue.first {
                    let progress = 1.0 - (first.remainingTime / max(0.01, first.totalTime))
                    ProgressView(value: max(0, min(1, progress)))
                        .tint(.cyan)
                        .frame(width: 112)
                } else {
                    Text(vm.bugCrashRemaining > 0 ? "CRASH \(Int(ceil(vm.bugCrashRemaining)))s" : "IDLE")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(vm.bugCrashRemaining > 0 ? .red : .white.opacity(0.4))
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 68)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 9))
        }
    }

    // MARK: - Turret Tab

    private var turretControlPanel: some View {
        HStack(spacing: 8) {
            // Slot Selector
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { idx in
                        let unlocked = idx < vm.unlockedTurretSlots
                        let selected = vm.selectedTurretSlot == idx
                        Button {
                            if unlocked { vm.selectedTurretSlot = idx }
                        } label: {
                            Text(unlocked ? (vm.installedTurrets[idx]?.iconSymbol ?? "S\(idx + 1)") : "🔒")
                                .font(.system(size: 11, weight: .bold))
                                .frame(width: 28, height: 28)
                                .background(selected ? Color.cyan.opacity(0.35) : Color.white.opacity(unlocked ? 0.12 : 0.04))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color.cyan : .clear, lineWidth: 1.5))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .disabled(!unlocked)
                    }
                }

                HStack(spacing: 4) {
                    if let unlockCost = vm.nextSlotUnlockCost {
                        Button {
                            vm.unlockNextTurretSlot()
                        } label: {
                            Text("+슬롯 ☕\(unlockCost)")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 5)
                                .background(vm.playerGold >= Double(unlockCost) ? Color.green.opacity(0.35) : Color.white.opacity(0.08))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                    }
                    if vm.installedTurrets[vm.selectedTurretSlot] != nil {
                        Button {
                            vm.sellSelectedTurret()
                        } label: {
                            Text("철거")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 5)
                                .background(Color.red.opacity(0.4))
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                    }
                }
            }

            // Current Era Turrets
            ForEach(vm.playerEra.turrets) { def in
                let canAfford = vm.playerGold >= Double(def.cost)
                Button {
                    vm.buildTurret(def)
                } label: {
                    VStack(spacing: 2) {
                        Text(def.iconSymbol).font(.system(size: 16))
                        Text(def.name)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("☕ \(def.cost)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(canAfford ? .yellow : .red.opacity(0.8))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 68)
                    .background(canAfford ? Color.white.opacity(0.11) : Color.white.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(canAfford ? Color.cyan.opacity(0.5) : .white.opacity(0.1), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .disabled(!canAfford)
            }
        }
    }

    // MARK: - Tech Debt Tab

    private var techDebtPanel: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("기술 부채 (Tech Debt)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                    Text("\(Int(vm.techDebt))%")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(vm.techDebt > 70 ? .red : .orange)
                }
                ProgressView(value: vm.techDebt / 100.0)
                    .tint(vm.techDebt > 70 ? .red : .orange)
                Text(vm.cleanCodeBuffRemaining > 0
                     ? "✨ 클린코드 버프 활성 (공격력 +15%, \(Int(vm.cleanCodeBuffRemaining))s)"
                     : "100% 도달 시 5.5초 생산 마비!")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(vm.cleanCodeBuffRemaining > 0 ? .green : .white.opacity(0.65))
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background(Color.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 9))

            // Overclock toggle
            Button {
                vm.toggleOverclock()
            } label: {
                VStack(spacing: 3) {
                    Text(vm.isOverclockActive ? "🔥 야근 ON" : "⚡ 야근 모드")
                        .font(.system(size: 11, weight: .black))
                    Text("비용-28% 속도+35%")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("부채 +12%/유닛")
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundStyle(.orange)
                }
                .frame(width: 112, height: 68)
                .background(vm.isOverclockActive ? Color.orange.opacity(0.42) : Color.white.opacity(0.1))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(vm.isOverclockActive ? Color.orange : .white.opacity(0.2), lineWidth: 1.5))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }

            // Refactor button
            Button {
                vm.performRefactor()
            } label: {
                VStack(spacing: 3) {
                    Text("🧹 리팩토링")
                        .font(.system(size: 11, weight: .black))
                    Text("부채 초기화+버프")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.85))
                    Text("☕ \(vm.refactorCost)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.yellow)
                }
                .frame(width: 106, height: 68)
                .background(vm.playerGold >= Double(vm.refactorCost) ? Color.green.opacity(0.32) : Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.green.opacity(0.6), lineWidth: 1.2))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
            .disabled(vm.playerGold < Double(vm.refactorCost))
        }
    }

    // MARK: - Evolve & Special Buttons

    private var evolveButton: some View {
        Button {
            vm.evolveEra()
        } label: {
            VStack(spacing: 3) {
                if let next = vm.playerEra.next {
                    Text("⬆️ 시대 진화")
                        .font(.system(size: 11, weight: .black))
                    Text(next.shortName)
                        .font(.system(size: 9, weight: .bold))
                        .lineLimit(1)
                    Text("\(vm.playerXP)/\(vm.playerEra.evolveCostXP) XP")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(vm.canEvolve ? .black : .green)
                } else {
                    Text("🌟 MAX ERA")
                        .font(.system(size: 11, weight: .black))
                    Text("특이점 도달")
                        .font(.system(size: 9))
                }
            }
            .frame(width: 92, height: 68)
            .background(vm.canEvolve ? Color.green : Color.white.opacity(0.08))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(vm.canEvolve ? Color.white : Color.green.opacity(0.45), lineWidth: vm.canEvolve ? 2 : 1))
            .foregroundStyle(vm.canEvolve ? .black : .white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .disabled(!vm.canEvolve)
    }

    private var specialButton: some View {
        Button {
            vm.triggerSpecial()
        } label: {
            VStack(spacing: 3) {
                Text("☄️ 필살기")
                    .font(.system(size: 11, weight: .black))
                Text(vm.playerEra.specialName)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
                if vm.canUseSpecial {
                    Text("READY!")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundStyle(.yellow)
                } else {
                    Text("\(Int(ceil(vm.specialCooldownRemaining)))s")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
            .frame(width: 92, height: 68)
            .background(vm.canUseSpecial ? vm.playerEra.themeColor.opacity(0.45) : Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(vm.canUseSpecial ? vm.playerEra.themeColor : .white.opacity(0.15), lineWidth: vm.canUseSpecial ? 2 : 1))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .disabled(!vm.canUseSpecial)
    }

    // MARK: - Pause & Result Overlays

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("일시정지 (PAUSED)")
                    .font(.system(size: 24, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)

                HStack(spacing: 12) {
                    Button("계속하기") { vm.isPaused = false }
                        .buttonStyle(.borderedProminent)
                        .tint(.cyan)
                    Button("다시 시작") { vm.startNewGame(difficulty: vm.difficulty) }
                        .buttonStyle(.bordered)
                        .tint(.orange)
                    Button("메인 메뉴") { vm.returnToMenu() }
                        .buttonStyle(.bordered)
                        .tint(.red)
                }
            }
            .padding(24)
            .background(Color(red: 0.08, green: 0.10, blue: 0.15))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.cyan.opacity(0.5), lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func resultOverlay(_ result: BattleResult) -> some View {
        ZStack {
            if result == .defeat {
                // Iconic BSOD (Blue Screen of Death) parody
                Color(red: 0.0, green: 0.36, blue: 0.72).opacity(0.95).ignoresSafeArea()
            } else {
                Color.black.opacity(0.82).ignoresSafeArea()
            }

            VStack(spacing: 14) {
                if result == .victory {
                    Text("🚀 IPO 달성! VICTORY")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.cyan)
                    Text("적 프로덕션 서버에 `sudo rm -rf /` 완료!")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.9))
                } else {
                    Text(":(")
                        .font(.system(size: 48, weight: .light, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("FATAL ERROR: KERNEL PANIC (BSOD)")
                        .font(.system(size: 22, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("아군 프로덕션 서버가 다운되었습니다. 롤백 후 재도전하세요.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.9))
                }

                HStack(spacing: 20) {
                    statBox("최종 시대", vm.playerEra.shortName)
                    statBox("처치 유닛", "\(vm.unitsDefeated)기")
                    statBox("누적 커밋", "\(vm.totalCommitsEarned) XP")
                    statBox("전투 시간", formatTime(vm.elapsedTime))
                }
                .padding(.vertical, 8)

                HStack(spacing: 14) {
                    Button {
                        vm.startNewGame(difficulty: vm.difficulty)
                    } label: {
                        Text("다시 도전")
                            .font(.system(size: 15, weight: .bold))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .background(.white)
                            .foregroundStyle(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    Button {
                        vm.returnToMenu()
                    } label: {
                        Text("메인 메뉴")
                            .font(.system(size: 15, weight: .bold))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.18))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            .padding(26)
        }
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
            Text(value)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.28))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func formatTime(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
