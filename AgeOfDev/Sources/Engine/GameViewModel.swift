import Foundation
import SwiftUI
import Combine

enum HUDTab: String, CaseIterable {
    case units = "유닛"
    case turrets = "포탑"
    case tech = "기술부채"
}

struct QueuedUnit: Identifiable {
    let id = UUID()
    let definition: UnitDefinition
    let totalTime: Double
    var remainingTime: Double
}

@MainActor
final class GameViewModel: ObservableObject {
    // MARK: - Screen & Match State
    @Published var isInBattle: Bool = false
    @Published var difficulty: Difficulty = .senior
    @Published var isPaused: Bool = false
    @Published var gameSpeed: Double = 1.0
    @Published var battleResult: BattleResult? = nil
    @Published var selectedTab: HUDTab = .units
    @Published var isMuted: Bool = false

    // MARK: - Player Resources & Era
    @Published var playerEra: Era = .punchCard
    @Published var playerGold: Double = 120
    @Published var playerXP: Int = 0
    @Published var playerBaseHP: Double = 500
    @Published var playerBaseMaxHP: Double = 500

    // MARK: - Enemy State
    @Published var enemyEra: Era = .punchCard
    @Published var enemyBaseHP: Double = 500
    @Published var enemyBaseMaxHP: Double = 500

    // MARK: - Tech Debt & Overclock System
    @Published var techDebt: Double = 0 // 0...100
    @Published var isOverclockActive: Bool = false
    @Published var cleanCodeBuffRemaining: Double = 0
    @Published var bugCrashRemaining: Double = 0

    // MARK: - Production Queue & Turrets
    @Published var unitQueue: [QueuedUnit] = []
    @Published var unlockedTurretSlots: Int = 1 // max 4
    @Published var installedTurrets: [TurretDefinition?] = [nil, nil, nil, nil]
    @Published var selectedTurretSlot: Int = 0

    // MARK: - Special Ability
    @Published var specialCooldownRemaining: Double = 0

    // MARK: - Events & Stats
    @Published var activeEventBanner: BattlefieldEvent? = nil
    @Published var elapsedTime: Double = 0
    @Published var unitsDefeated: Int = 0
    @Published var totalCommitsEarned: Int = 0

    // MARK: - Camera & Scene Hooks
    var onEvolvePlayer: ((Era) -> Void)?
    var onTriggerPlayerSpecial: ((Era) -> Void)?
    var onTurretsChanged: (() -> Void)?
    var onJumpCamera: ((CGFloat) -> Void)? // 0.0 = player base, 0.5 = mid, 1.0 = enemy base
    var onResetBattle: ((Difficulty) -> Void)?

    // MARK: - Computed Properties

    var maxQueueCount: Int { 5 }

    var nextSlotUnlockCost: Int? {
        switch unlockedTurretSlots {
        case 1: return 140
        case 2: return 420
        case 3: return 1100
        default: return nil
        }
    }

    var canEvolve: Bool {
        guard let _ = playerEra.next else { return false }
        return playerXP >= playerEra.evolveCostXP && battleResult == nil
    }

    var evolveProgress: Double {
        guard playerEra.evolveCostXP > 0 else { return 1.0 }
        return min(1.0, Double(playerXP) / Double(playerEra.evolveCostXP))
    }

    var canUseSpecial: Bool {
        specialCooldownRemaining <= 0 && battleResult == nil
    }

    var refactorCost: Int {
        max(40, Int(Double(playerEra.rawValue + 1) * 75))
    }

    func effectiveUnitCost(for def: UnitDefinition) -> Int {
        if isOverclockActive {
            return max(5, Int(Double(def.cost) * 0.72))
        }
        return def.cost
    }

    func effectiveTrainTime(for def: UnitDefinition) -> Double {
        var t = def.trainTime
        if isOverclockActive { t *= 0.65 }
        if bugCrashRemaining > 0 { t *= 1.8 }
        return max(0.4, t)
    }

    // MARK: - Match Lifecycle

    func runDemoSequenceIfRequested() {
        guard CommandLine.arguments.contains("-demoPlay") else { return }
        Task { @MainActor [weak self] in
            // 1. Show title screen briefly
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard let self else { return }
            self.startNewGame(difficulty: .senior)
            self.playerGold = 240
            self.specialCooldownRemaining = 0

            // 2. Era 1: Spawn melee, ranged, tank + build turret
            try? await Task.sleep(nanoseconds: 700_000_000)
            let era1Units = Era.punchCard.units
            self.enqueueUnit(era1Units[0])
            self.enqueueUnit(era1Units[1])
            self.enqueueUnit(era1Units[2])
            self.selectedTab = .turrets
            if let t0 = Era.punchCard.turrets.first {
                self.playerGold += Double(t0.cost)
                self.buildTurret(t0)
            }
            try? await Task.sleep(nanoseconds: 600_000_000)
            self.selectedTab = .units
            self.onJumpCamera?(0.42)

            // 3. Let Era 1 clash happen, then fire Era 1 Special
            try? await Task.sleep(nanoseconds: 3_500_000_000)
            self.triggerSpecial()

            // 4. Evolve to Era 2 (Terminal & C) + spawn Kernel Penguin Cavalry
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            self.playerXP = Era.punchCard.evolveCostXP + 20
            self.playerGold += 400
            self.onJumpCamera?(0.15)
            self.evolveEra()
            let era2Units = Era.terminalC.units
            self.enqueueUnit(era2Units[0])
            self.enqueueUnit(era2Units[1])
            self.enqueueUnit(era2Units[2])

            // 5. Pan to frontline battle
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            self.onJumpCamera?(0.52)

            // 6. Evolve to Era 4 (Cloud & MSA) + Docker & K8s + Friday 5PM Special
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            self.playerXP = Era.terminalC.evolveCostXP + 50
            self.evolveEra()
            self.playerXP = Era.webDotCom.evolveCostXP + 50
            self.evolveEra()
            self.playerGold += 1900
            let era4Units = Era.cloudMSA.units
            self.enqueueUnit(era4Units[0])
            self.enqueueUnit(era4Units[1])
            self.enqueueUnit(era4Units[2])
            self.specialCooldownRemaining = 0
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            self.triggerSpecial()

            // 7. Evolve to Era 5 (AI Singularity) + AGI Mech + sudo rm -rf /
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            self.playerXP = Era.cloudMSA.evolveCostXP + 100
            self.evolveEra()
            self.playerGold += 4500
            let era5Units = Era.aiSingularity.units
            self.enqueueUnit(era5Units[0])
            self.enqueueUnit(era5Units[1])
            self.enqueueUnit(era5Units[2])
            self.onJumpCamera?(0.68)
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            self.specialCooldownRemaining = 0
            self.triggerSpecial()
        }
    }

    func startNewGame(difficulty: Difficulty) {
        self.difficulty = difficulty
        self.isPaused = false
        self.gameSpeed = 1.0
        self.battleResult = nil
        self.selectedTab = .units

        self.playerEra = .punchCard
        self.playerGold = 120
        self.playerXP = 0
        self.playerBaseMaxHP = Era.punchCard.baseHPBonus
        self.playerBaseHP = playerBaseMaxHP

        self.enemyEra = .punchCard
        self.enemyBaseMaxHP = Era.punchCard.baseHPBonus * difficulty.enemyBaseHPMultiplier
        self.enemyBaseHP = enemyBaseMaxHP

        self.techDebt = 0
        self.isOverclockActive = false
        self.cleanCodeBuffRemaining = 0
        self.bugCrashRemaining = 0

        self.unitQueue = []
        self.unlockedTurretSlots = 1
        self.installedTurrets = [nil, nil, nil, nil]
        self.selectedTurretSlot = 0

        self.specialCooldownRemaining = 6.0
        self.activeEventBanner = nil
        self.elapsedTime = 0
        self.unitsDefeated = 0
        self.totalCommitsEarned = 0

        self.isInBattle = true
        AudioManager.shared.startBGM(for: .punchCard)
        onResetBattle?(difficulty)
    }

    func returnToMenu() {
        isInBattle = false
        isPaused = false
        battleResult = nil
        AudioManager.shared.stopBGM()
    }

    func toggleMute() {
        isMuted.toggle()
        AudioManager.shared.isMuted = isMuted
    }

    func toggleSpeed() {
        gameSpeed = (gameSpeed == 1.0) ? 2.0 : 1.0
        AudioManager.shared.playSFX(.uiClick)
    }

    // MARK: - Player Actions

    func enqueueUnit(_ def: UnitDefinition) {
        guard battleResult == nil, !isPaused else { return }
        guard bugCrashRemaining <= 0 else {
            AudioManager.shared.playSFX(.error)
            return
        }
        guard unitQueue.count < maxQueueCount else { return }
        let cost = effectiveUnitCost(for: def)
        guard playerGold >= Double(cost) else {
            AudioManager.shared.playSFX(.error)
            return
        }

        playerGold -= Double(cost)
        let trainTime = effectiveTrainTime(for: def)
        unitQueue.append(QueuedUnit(definition: def, totalTime: trainTime, remainingTime: trainTime))

        if isOverclockActive {
            techDebt = min(100, techDebt + 12)
            if techDebt >= 100 {
                triggerTechDebtCrash()
            }
        }
        AudioManager.shared.playSFX(.unitQueue)
    }

    func toggleOverclock() {
        guard battleResult == nil else { return }
        isOverclockActive.toggle()
        AudioManager.shared.playSFX(.uiClick)
    }

    func performRefactor() {
        guard battleResult == nil else { return }
        guard techDebt > 0 || cleanCodeBuffRemaining <= 0 else { return }
        guard playerGold >= Double(refactorCost) else {
            AudioManager.shared.playSFX(.error)
            return
        }
        playerGold -= Double(refactorCost)
        techDebt = 0
        bugCrashRemaining = 0
        isOverclockActive = false
        cleanCodeBuffRemaining = 18.0
        AudioManager.shared.playSFX(.evolve)
    }

    private func triggerTechDebtCrash() {
        isOverclockActive = false
        bugCrashRemaining = 5.5
        techDebt = 65
        AudioManager.shared.playSFX(.error)
        activeEventBanner = BattlefieldEvent(
            title: "⚠️ 기술 부채 폭발! (Production Crash)",
            subtitle: "5.5초간 신규 유닛 생산 중단 — 리팩토링이 필요합니다!",
            accent: .red,
            duration: 5.5,
            kind: .stackOverflowDown
        )
    }

    func unlockNextTurretSlot() {
        guard let cost = nextSlotUnlockCost, playerGold >= Double(cost), unlockedTurretSlots < 4 else {
            AudioManager.shared.playSFX(.error)
            return
        }
        playerGold -= Double(cost)
        unlockedTurretSlots += 1
        selectedTurretSlot = unlockedTurretSlots - 1
        AudioManager.shared.playSFX(.turretBuild)
        onTurretsChanged?()
    }

    func buildTurret(_ def: TurretDefinition) {
        guard selectedTurretSlot < unlockedTurretSlots else { return }
        guard playerGold >= Double(def.cost) else {
            AudioManager.shared.playSFX(.error)
            return
        }
        // Refund 50% if replacing existing turret
        if let existing = installedTurrets[selectedTurretSlot] {
            playerGold += Double(existing.cost) * 0.5
        }
        playerGold -= Double(def.cost)
        installedTurrets[selectedTurretSlot] = def
        AudioManager.shared.playSFX(.turretBuild)
        onTurretsChanged?()
    }

    func sellSelectedTurret() {
        guard selectedTurretSlot < unlockedTurretSlots,
              let existing = installedTurrets[selectedTurretSlot] else { return }
        playerGold += Double(existing.cost) * 0.6
        installedTurrets[selectedTurretSlot] = nil
        AudioManager.shared.playSFX(.uiClick)
        onTurretsChanged?()
    }

    func evolveEra() {
        guard canEvolve, let nextEra = playerEra.next else { return }
        playerEra = nextEra
        let bonus = nextEra.baseHPBonus
        playerBaseMaxHP += bonus
        playerBaseHP = min(playerBaseMaxHP, playerBaseHP + bonus * 0.85)
        specialCooldownRemaining = min(specialCooldownRemaining, 4.0)
        AudioManager.shared.playSFX(.evolve)
        AudioManager.shared.startBGM(for: nextEra)
        onEvolvePlayer?(nextEra)
    }

    func triggerSpecial() {
        guard canUseSpecial else { return }
        specialCooldownRemaining = playerEra.specialCooldown
        AudioManager.shared.playSFX(.special)
        onTriggerPlayerSpecial?(playerEra)
    }
}
