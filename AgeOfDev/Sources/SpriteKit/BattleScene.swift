import SpriteKit
import UIKit

// MARK: - Runtime Entities

final class UnitEntity {
    let id = UUID()
    let def: UnitDefinition
    let faction: Faction
    let rootNode: SKNode
    let hpFillNode: SKSpriteNode
    let bodyGroup: SKNode

    var hp: Double
    let maxHP: Double
    var attackTimer: Double = 0
    var slowTimer: Double = 0
    var slowFactor: Double = 1.0
    var walkPhase: Double = 0
    let damageMultiplier: Double
    let baseHPWidth: CGFloat

    init(def: UnitDefinition, faction: Faction, damageMultiplier: Double) {
        self.def = def
        self.faction = faction
        self.hp = def.hp
        self.maxHP = def.hp
        self.damageMultiplier = damageMultiplier

        let built = NodeFactory.makeUnitNode(def: def, faction: faction)
        self.rootNode = built.root
        self.hpFillNode = built.hpFill
        self.bodyGroup = built.bodyGroup
        self.baseHPWidth = built.hpFill.size.width
    }

    var x: CGFloat {
        get { rootNode.position.x }
        set { rootNode.position.x = newValue }
    }

    func updateHPBar() {
        let ratio = max(0, min(1, hp / maxHP))
        hpFillNode.size.width = baseHPWidth * CGFloat(ratio)
    }
}

final class ProjectileEntity {
    let node: SKNode
    let faction: Faction
    let damage: Double
    let splashRadius: CGFloat
    let slowFactor: Double
    let velocity: CGVector
    var lifeRemaining: Double = 2.4

    init(node: SKNode, faction: Faction, damage: Double, splashRadius: CGFloat, slowFactor: Double, velocity: CGVector) {
        self.node = node
        self.faction = faction
        self.damage = damage
        self.splashRadius = splashRadius
        self.slowFactor = slowFactor
        self.velocity = velocity
    }
}

// MARK: - Main SpriteKit Battle Scene

final class BattleScene: SKScene {

    // Battlefield geometry
    let worldWidth: CGFloat = 2300
    let worldHeight: CGFloat = 620
    let groundY: CGFloat = 155
    let playerBaseX: CGFloat = 145
    let enemyBaseX: CGFloat = 2155

    weak var viewModel: GameViewModel?

    private let cam = SKCameraNode()
    private var backgroundNode: SKNode?
    private var playerBaseNode: SKNode?
    private var enemyBaseNode: SKNode?
    private var playerTurretNodes: [SKNode?] = [nil, nil, nil, nil]
    private var enemyTurretNodes: [SKNode?] = [nil, nil, nil, nil]

    private var playerUnits: [UnitEntity] = []
    private var enemyUnits: [UnitEntity] = []
    private var projectiles: [ProjectileEntity] = []

    // Turret cooldowns
    private var playerTurretTimers: [Double] = [0, 0, 0, 0]
    private var enemyTurrets: [TurretDefinition?] = [nil, nil, nil, nil]
    private var enemyTurretTimers: [Double] = [0, 0, 0, 0]

    // Enemy AI state
    private var enemyGold: Double = 110
    private var enemyXP: Double = 0
    private var enemySpawnTimer: Double = 1.6
    private var enemySpecialTimer: Double = 32.0
    private var enemyTurretBuyTimer: Double = 18.0

    // Events & timing
    private var lastUpdateTime: TimeInterval = 0
    private var eventTimer: Double = 36.0
    private var activeEventTimeLeft: Double = 0
    private var coffeeRushActive: Bool = false
    private var stackOverflowDownActive: Bool = false
    private var uiSyncAccumulator: Double = 0

    // Touch drag camera
    private var lastTouchX: CGFloat?

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 1)
        scaleMode = .aspectFill

        if cam.parent == nil {
            addChild(cam)
            camera = cam
        }
        cam.position = CGPoint(x: min(worldWidth * 0.28, size.width * 0.55), y: worldHeight * 0.48)

        bindViewModel()
        rebuildWorld()
    }

    private func bindViewModel() {
        guard let vm = viewModel else { return }
        vm.onEvolvePlayer = { [weak self] newEra in
            self?.handlePlayerEvolve(to: newEra)
        }
        vm.onTriggerPlayerSpecial = { [weak self] era in
            self?.fireSpecial(faction: .player, era: era)
        }
        vm.onTurretsChanged = { [weak self] in
            self?.syncPlayerTurretNodes()
        }
        vm.onJumpCamera = { [weak self] normalized in
            self?.jumpCamera(normalized: normalized)
        }
        vm.onResetBattle = { [weak self] _ in
            self?.resetBattle()
        }
    }

    func resetBattle() {
        for u in playerUnits { u.rootNode.removeFromParent() }
        for u in enemyUnits { u.rootNode.removeFromParent() }
        for p in projectiles { p.node.removeFromParent() }
        playerUnits.removeAll()
        enemyUnits.removeAll()
        projectiles.removeAll()

        enemyGold = 110
        enemyXP = 0
        enemySpawnTimer = 1.5
        enemySpecialTimer = 34.0
        enemyTurretBuyTimer = 16.0
        enemyTurrets = [nil, nil, nil, nil]
        enemyTurretTimers = [0, 0, 0, 0]
        playerTurretTimers = [0, 0, 0, 0]

        eventTimer = 34.0
        activeEventTimeLeft = 0
        coffeeRushActive = false
        stackOverflowDownActive = false
        lastUpdateTime = 0

        rebuildWorld()
        jumpCamera(normalized: 0.0)
    }

    private func rebuildWorld() {
        let pEra = viewModel?.playerEra ?? .punchCard
        let eEra = viewModel?.enemyEra ?? .punchCard

        backgroundNode?.removeFromParent()
        let bg = NodeFactory.makeBackground(worldWidth: worldWidth, worldHeight: worldHeight, groundY: groundY, era: pEra)
        addChild(bg)
        backgroundNode = bg

        rebuildBase(faction: .player, era: pEra)
        rebuildBase(faction: .enemy, era: eEra)
        syncPlayerTurretNodes()
        syncEnemyTurretNodes()
    }

    private func rebuildBase(faction: Faction, era: Era) {
        if faction == .player {
            playerBaseNode?.removeFromParent()
            let node = NodeFactory.makeBaseNode(faction: .player, era: era)
            node.position = CGPoint(x: playerBaseX, y: groundY)
            node.zPosition = 10
            addChild(node)
            playerBaseNode = node
        } else {
            enemyBaseNode?.removeFromParent()
            let node = NodeFactory.makeBaseNode(faction: .enemy, era: era)
            node.position = CGPoint(x: enemyBaseX, y: groundY)
            node.zPosition = 10
            addChild(node)
            enemyBaseNode = node
        }
    }

    private func turretPosition(faction: Faction, slot: Int) -> CGPoint {
        let baseX = (faction == .player) ? playerBaseX + 34 : enemyBaseX - 34
        let y = groundY + 46 + CGFloat(slot) * 34
        return CGPoint(x: baseX, y: y)
    }

    private func syncPlayerTurretNodes() {
        guard let vm = viewModel else { return }
        for i in 0..<4 {
            playerTurretNodes[i]?.removeFromParent()
            playerTurretNodes[i] = nil
            if i < vm.unlockedTurretSlots, let def = vm.installedTurrets[i] {
                let node = NodeFactory.makeTurretNode(def: def, faction: .player)
                node.position = turretPosition(faction: .player, slot: i)
                node.zPosition = 20
                addChild(node)
                playerTurretNodes[i] = node
            }
        }
    }

    private func syncEnemyTurretNodes() {
        for i in 0..<4 {
            enemyTurretNodes[i]?.removeFromParent()
            enemyTurretNodes[i] = nil
            if let def = enemyTurrets[i] {
                let node = NodeFactory.makeTurretNode(def: def, faction: .enemy)
                node.position = turretPosition(faction: .enemy, slot: i)
                node.zPosition = 20
                addChild(node)
                enemyTurretNodes[i] = node
            }
        }
    }

    private func handlePlayerEvolve(to era: Era) {
        backgroundNode?.removeFromParent()
        let bg = NodeFactory.makeBackground(worldWidth: worldWidth, worldHeight: worldHeight, groundY: groundY, era: era)
        addChild(bg)
        backgroundNode = bg
        rebuildBase(faction: .player, era: era)
        spawnFloatingText("ERA UP! \(era.shortName)", at: CGPoint(x: playerBaseX + 30, y: groundY + 215), color: UIColor(era.themeColor), size: 18)
        shakeCamera(intensity: 7, duration: 0.3)
    }

    // MARK: - Camera Controls

    private func clampCameraX(_ x: CGFloat) -> CGFloat {
        let halfW = max(240, size.width * 0.5)
        let minX = min(worldWidth * 0.5, halfW - 30)
        let maxX = max(worldWidth * 0.5, worldWidth - halfW + 30)
        return max(minX, min(maxX, x))
    }

    func jumpCamera(normalized: CGFloat) {
        let halfW = max(240, size.width * 0.5)
        let minX = min(worldWidth * 0.5, halfW - 30)
        let maxX = max(worldWidth * 0.5, worldWidth - halfW + 30)
        let targetX = minX + (maxX - minX) * max(0, min(1, normalized))
        cam.run(SKAction.moveTo(x: targetX, duration: 0.25))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        lastTouchX = touch.location(in: view).x
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let prevX = lastTouchX else { return }
        let curX = touch.location(in: view).x
        let dx = (prevX - curX) * 1.45
        lastTouchX = curX
        cam.position.x = clampCameraX(cam.position.x + dx)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchX = nil
    }

    // MARK: - Main Game Loop

    override func update(_ currentTime: TimeInterval) {
        guard let vm = viewModel else { return }
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let rawDt = min(0.05, max(0, currentTime - lastUpdateTime))
        lastUpdateTime = currentTime

        guard vm.isInBattle, !vm.isPaused, vm.battleResult == nil else { return }
        let dt = rawDt * vm.gameSpeed

        // 1. Passive income & timers
        let incomeMult: Double = coffeeRushActive ? 1.5 : 1.0
        vm.playerGold += vm.playerEra.passiveIncomePerSec * incomeMult * dt
        vm.elapsedTime += dt

        if vm.specialCooldownRemaining > 0 {
            vm.specialCooldownRemaining = max(0, vm.specialCooldownRemaining - dt)
        }
        if vm.cleanCodeBuffRemaining > 0 {
            vm.cleanCodeBuffRemaining = max(0, vm.cleanCodeBuffRemaining - dt)
        }
        if vm.bugCrashRemaining > 0 {
            vm.bugCrashRemaining = max(0, vm.bugCrashRemaining - dt)
        }
        if !vm.isOverclockActive && vm.techDebt > 0 {
            vm.techDebt = max(0, vm.techDebt - 2.2 * dt)
        }

        // 2. Random Battlefield Events
        updateEvents(dt: dt, vm: vm)

        // 3. Player Unit Queue
        updatePlayerQueue(dt: dt, vm: vm)

        // 4. Enemy AI
        updateEnemyAI(dt: dt, vm: vm)

        // 5. Units Movement & Combat
        updateUnits(dt: dt, faction: .player, vm: vm)
        updateUnits(dt: dt, faction: .enemy, vm: vm)

        // 6. Turrets
        updateTurrets(dt: dt, vm: vm)

        // 7. Projectiles
        updateProjectiles(dt: dt, vm: vm)

        // 8. Check Victory / Defeat
        checkWinLoss(vm: vm)

        uiSyncAccumulator += dt
        if uiSyncAccumulator > 0.1 {
            uiSyncAccumulator = 0
        }
    }

    // MARK: - Production Queue

    private func updatePlayerQueue(dt: Double, vm: GameViewModel) {
        guard !vm.unitQueue.isEmpty else { return }
        vm.unitQueue[0].remainingTime -= dt
        if vm.unitQueue[0].remainingTime <= 0 {
            let item = vm.unitQueue.removeFirst()
            let mult = vm.cleanCodeBuffRemaining > 0 ? 1.15 : 1.0
            spawnUnit(def: item.definition, faction: .player, damageMultiplier: mult)
        }
    }

    private func spawnUnit(def: UnitDefinition, faction: Faction, damageMultiplier: Double = 1.0, atX: CGFloat? = nil) {
        let entity = UnitEntity(def: def, faction: faction, damageMultiplier: damageMultiplier)
        let startX = atX ?? (faction == .player ? playerBaseX + 74 : enemyBaseX - 74)
        entity.rootNode.position = CGPoint(x: startX, y: groundY)
        entity.rootNode.zPosition = 30
        addChild(entity.rootNode)

        if faction == .player {
            playerUnits.append(entity)
        } else {
            enemyUnits.append(entity)
        }
    }

    // MARK: - Enemy AI

    private func updateEnemyAI(dt: Double, vm: GameViewModel) {
        let diff = vm.difficulty
        enemyGold += vm.enemyEra.passiveIncomePerSec * diff.enemyIncomeMultiplier * dt
        enemyXP += (2.6 + Double(vm.enemyEra.rawValue) * 3.8) * diff.enemyIncomeMultiplier * dt

        // Era evolution check
        if let nextEra = vm.enemyEra.next, enemyXP >= Double(vm.enemyEra.evolveCostXP) * 1.08 {
            vm.enemyEra = nextEra
            let bonus = nextEra.baseHPBonus * diff.enemyBaseHPMultiplier
            vm.enemyBaseMaxHP += bonus
            vm.enemyBaseHP = min(vm.enemyBaseMaxHP, vm.enemyBaseHP + bonus * 0.8)
            rebuildBase(faction: .enemy, era: nextEra)
            spawnFloatingText("적 시대 진화! \(nextEra.shortName)", at: CGPoint(x: enemyBaseX - 40, y: groundY + 215), color: .systemRed, size: 16)
        }

        // Enemy turret building
        enemyTurretBuyTimer -= dt
        if enemyTurretBuyTimer <= 0 {
            enemyTurretBuyTimer = 22.0
            let turrets = vm.enemyEra.turrets
            let maxSlots = min(3, vm.enemyEra.rawValue + 1)
            for slot in 0..<maxSlots {
                if enemyTurrets[slot] == nil, let chosen = turrets.first, enemyGold >= Double(chosen.cost) * 1.1 {
                    enemyGold -= Double(chosen.cost)
                    enemyTurrets[slot] = chosen
                    syncEnemyTurretNodes()
                    break
                }
            }
        }

        // Enemy unit spawning
        enemySpawnTimer -= dt
        if enemySpawnTimer <= 0 && enemyUnits.count < 14 {
            enemySpawnTimer = diff.enemySpawnInterval * Double.random(in: 0.78...1.18)
            let eraUnits = vm.enemyEra.units
            // Pick affordable unit biased by battlefield need
            let affordable = eraUnits.filter { Double($0.cost) <= enemyGold }
            if let chosen = chooseEnemyUnit(from: affordable) {
                enemyGold -= Double(chosen.cost)
                spawnUnit(def: chosen, faction: .enemy)
            }
        }

        // Enemy special when player pushes close
        enemySpecialTimer -= dt
        if enemySpecialTimer <= 0 {
            let playerNearEnemy = playerUnits.contains { $0.x > enemyBaseX - 650 }
            if playerNearEnemy && playerUnits.count >= 3 {
                enemySpecialTimer = vm.enemyEra.specialCooldown * 1.25
                fireSpecial(faction: .enemy, era: vm.enemyEra)
            } else {
                enemySpecialTimer = 5.0
            }
        }
    }

    private func chooseEnemyUnit(from affordable: [UnitDefinition]) -> UnitDefinition? {
        guard !affordable.isEmpty else { return nil }
        let roll = Int.random(in: 0..<100)
        if roll < 22, let tank = affordable.first(where: { $0.role == .tank }) {
            return tank
        } else if roll < 58, let ranged = affordable.first(where: { $0.role == .ranged }) {
            return ranged
        } else {
            return affordable.first
        }
    }

    // MARK: - Unit Movement & Combat

    private func updateUnits(dt: Double, faction: Faction, vm: GameViewModel) {
        let allies = (faction == .player) ? playerUnits : enemyUnits
        let enemies = (faction == .player) ? enemyUnits : playerUnits
        let dir: CGFloat = (faction == .player) ? 1 : -1
        let targetBaseX = (faction == .player) ? enemyBaseX - 68 : playerBaseX + 68

        // Sort front-to-back so allies queue behind one another cleanly
        let sorted = allies.sorted { faction == .player ? $0.x > $1.x : $0.x < $1.x }

        for (index, unit) in sorted.enumerated() {
            if unit.slowTimer > 0 {
                unit.slowTimer -= dt
                if unit.slowTimer <= 0 { unit.slowFactor = 1.0 }
            }
            if unit.attackTimer > 0 {
                let speedPenalty = (stackOverflowDownActive && unit.def.role == .ranged) ? 0.72 : 1.0
                unit.attackTimer -= dt * speedPenalty
            }

            // Find closest enemy in front
            var targetEnemy: UnitEntity? = nil
            var minDist = CGFloat.greatestFiniteMagnitude
            for e in enemies {
                let d = (e.x - unit.x) * dir
                if d >= -10 && d < minDist {
                    minDist = d
                    targetEnemy = e
                }
            }

            let distToBase = (targetBaseX - unit.x) * dir
            let inRangeOfEnemy = (targetEnemy != nil && minDist <= unit.def.range)
            let inRangeOfBase = (distToBase <= unit.def.range)

            if inRangeOfEnemy || inRangeOfBase {
                // Attack!
                if unit.attackTimer <= 0 {
                    unit.attackTimer = unit.def.attackCooldown
                    performUnitAttack(unit: unit, target: inRangeOfEnemy ? targetEnemy : nil, hitBase: !inRangeOfEnemy && inRangeOfBase, vm: vm)
                }
            } else {
                // Check spacing with ally directly in front
                var blockedByAlly = false
                if index > 0 {
                    let frontAlly = sorted[index - 1]
                    let gap = (frontAlly.x - unit.x) * dir
                    let desiredGap = (unit.def.bodyWidth + frontAlly.def.bodyWidth) * 0.52 + 4
                    if gap < desiredGap {
                        blockedByAlly = true
                    }
                }

                if !blockedByAlly {
                    let moveDist = unit.def.speed * CGFloat(unit.slowFactor) * CGFloat(dt)
                    unit.x += moveDist * dir
                    unit.walkPhase += dt * 10
                    unit.bodyGroup.position.y = abs(sin(unit.walkPhase)) * 3.5
                }
            }
        }

        // Remove dead units
        cleanupDeadUnits(vm: vm)
    }

    private func performUnitAttack(unit: UnitEntity, target: UnitEntity?, hitBase: Bool, vm: GameViewModel) {
        let dir: CGFloat = (unit.faction == .player) ? 1 : -1
        let dmg = unit.def.damage * unit.damageMultiplier

        // Attack lunge animation
        let lunge = SKAction.sequence([
            SKAction.moveBy(x: dir * 6, y: 0, duration: 0.06),
            SKAction.moveBy(x: -dir * 6, y: 0, duration: 0.08)
        ])
        unit.bodyGroup.run(lunge)

        if unit.def.projectile != .none {
            // Spawn projectile
            let pNode = NodeFactory.makeProjectileNode(style: unit.def.projectile, faction: unit.faction)
            pNode.position = CGPoint(x: unit.x + dir * 18, y: groundY + unit.def.bodyHeight * 0.55)
            pNode.zPosition = 45
            addChild(pNode)

            let proj = ProjectileEntity(
                node: pNode,
                faction: unit.faction,
                damage: dmg,
                splashRadius: unit.def.splashRadius,
                slowFactor: 1.0,
                velocity: CGVector(dx: dir * 420, dy: 0)
            )
            projectiles.append(proj)
            AudioManager.shared.playSFX(unit.def.era.rawValue >= 3 ? .laser : .hit)
        } else {
            // Instant melee strike
            if let enemy = target {
                applyDamage(dmg, to: enemy, splash: unit.def.splashRadius, faction: unit.faction)
                AudioManager.shared.playSFX(.hit)
            } else if hitBase {
                applyBaseDamage(dmg, targetFaction: unit.faction == .player ? .enemy : .player, vm: vm)
                AudioManager.shared.playSFX(.hit)
            }
        }
    }

    private func applyDamage(_ dmg: Double, to target: UnitEntity, splash: CGFloat, faction: Faction) {
        target.hp -= dmg
        target.updateHPBar()
        flashNode(target.bodyGroup)

        if splash > 0 {
            let group = (faction == .player) ? enemyUnits : playerUnits
            for other in group where other.id != target.id {
                if abs(other.x - target.x) <= splash {
                    other.hp -= dmg * 0.65
                    other.updateHPBar()
                    flashNode(other.bodyGroup)
                }
            }
            spawnBurst(at: CGPoint(x: target.x, y: groundY + 26), color: .systemOrange, count: 6)
        }
    }

    private func applyBaseDamage(_ dmg: Double, targetFaction: Faction, vm: GameViewModel) {
        if targetFaction == .enemy {
            vm.enemyBaseHP = max(0, vm.enemyBaseHP - dmg)
            if let base = enemyBaseNode { flashNode(base) }
            spawnBurst(at: CGPoint(x: enemyBaseX - 55, y: groundY + 60), color: .systemOrange, count: 5)
        } else {
            vm.playerBaseHP = max(0, vm.playerBaseHP - dmg)
            if let base = playerBaseNode { flashNode(base) }
            spawnBurst(at: CGPoint(x: playerBaseX + 55, y: groundY + 60), color: .systemRed, count: 5)
        }
    }

    private func cleanupDeadUnits(vm: GameViewModel) {
        var newPods: [(Faction, CGFloat)] = []

        playerUnits.removeAll { u in
            if u.hp <= 0 {
                enemyGold += Double(u.def.rewardGold) * 0.85
                enemyXP += Double(u.def.rewardXP) * 0.8
                if u.def.splitsOnDeath {
                    newPods.append((.player, u.x - 12))
                    newPods.append((.player, u.x + 12))
                }
                spawnBurst(at: CGPoint(x: u.x, y: groundY + 24), color: .cyan, count: 8)
                u.rootNode.removeFromParent()
                return true
            }
            return false
        }

        enemyUnits.removeAll { u in
            if u.hp <= 0 {
                vm.playerGold += Double(u.def.rewardGold)
                vm.playerXP += u.def.rewardXP
                vm.totalCommitsEarned += u.def.rewardXP
                vm.unitsDefeated += 1
                spawnFloatingText("+\(u.def.rewardGold)☕", at: CGPoint(x: u.x, y: groundY + u.def.bodyHeight + 22), color: .systemYellow, size: 12)
                if u.def.splitsOnDeath {
                    newPods.append((.enemy, u.x - 12))
                    newPods.append((.enemy, u.x + 12))
                }
                spawnBurst(at: CGPoint(x: u.x, y: groundY + 24), color: .systemRed, count: 8)
                u.rootNode.removeFromParent()
                return true
            }
            return false
        }

        for (fac, posX) in newPods {
            spawnUnit(def: UnitCatalog.k8sMiniPod, faction: fac, atX: posX)
        }
    }

    // MARK: - Turrets

    private func updateTurrets(dt: Double, vm: GameViewModel) {
        // Player turrets
        for i in 0..<vm.unlockedTurretSlots {
            guard let def = vm.installedTurrets[i] else { continue }
            playerTurretTimers[i] -= dt
            if playerTurretTimers[i] <= 0 {
                if let target = closestEnemy(from: playerBaseX, maxRange: def.range, in: enemyUnits) {
                    playerTurretTimers[i] = def.fireRate
                    fireTurret(def: def, from: turretPosition(faction: .player, slot: i), at: target, faction: .player)
                }
            }
        }

        // Enemy turrets
        for i in 0..<4 {
            guard let def = enemyTurrets[i] else { continue }
            enemyTurretTimers[i] -= dt
            if enemyTurretTimers[i] <= 0 {
                if let target = closestEnemy(from: enemyBaseX, maxRange: def.range, in: playerUnits) {
                    enemyTurretTimers[i] = def.fireRate
                    fireTurret(def: def, from: turretPosition(faction: .enemy, slot: i), at: target, faction: .enemy)
                }
            }
        }
    }

    private func closestEnemy(from originX: CGFloat, maxRange: CGFloat, in list: [UnitEntity]) -> UnitEntity? {
        var best: UnitEntity? = nil
        var bestDist = maxRange
        for u in list {
            let d = abs(u.x - originX)
            if d <= bestDist {
                bestDist = d
                best = u
            }
        }
        return best
    }

    private func fireTurret(def: TurretDefinition, from origin: CGPoint, at target: UnitEntity, faction: Faction) {
        let targetPt = CGPoint(x: target.x, y: groundY + target.def.bodyHeight * 0.5)
        let dx = targetPt.x - origin.x
        let dy = targetPt.y - origin.y
        let dist = max(1, hypot(dx, dy))
        let speed: CGFloat = 520

        let pNode = NodeFactory.makeProjectileNode(style: def.projectile, faction: faction)
        pNode.position = origin
        pNode.zPosition = 46
        addChild(pNode)

        let proj = ProjectileEntity(
            node: pNode,
            faction: faction,
            damage: def.damage,
            splashRadius: def.splashRadius,
            slowFactor: def.slowFactor,
            velocity: CGVector(dx: (dx / dist) * speed, dy: (dy / dist) * speed)
        )
        projectiles.append(proj)
        AudioManager.shared.playSFX(.laser)
    }

    // MARK: - Projectiles

    private func updateProjectiles(dt: Double, vm: GameViewModel) {
        var remaining: [ProjectileEntity] = []

        for p in projectiles {
            p.lifeRemaining -= dt
            p.node.position.x += p.velocity.dx * CGFloat(dt)
            p.node.position.y += p.velocity.dy * CGFloat(dt)

            var hit = false
            let targets = (p.faction == .player) ? enemyUnits : playerUnits

            for t in targets {
                let hitW = max(18, t.def.bodyWidth * 0.65)
                if abs(p.node.position.x - t.x) <= hitW && p.node.position.y <= groundY + t.def.bodyHeight + 16 {
                    applyDamage(p.damage, to: t, splash: p.splashRadius, faction: p.faction)
                    if p.slowFactor < 1.0 {
                        t.slowFactor = min(t.slowFactor, p.slowFactor)
                        t.slowTimer = 2.6
                    }
                    hit = true
                    break
                }
            }

            // Check enemy/player base hit
            if !hit {
                if p.faction == .player && p.node.position.x >= enemyBaseX - 65 {
                    applyBaseDamage(p.damage, targetFaction: .enemy, vm: vm)
                    hit = true
                } else if p.faction == .enemy && p.node.position.x <= playerBaseX + 65 {
                    applyBaseDamage(p.damage, targetFaction: .player, vm: vm)
                    hit = true
                }
            }

            if hit || p.lifeRemaining <= 0 || p.node.position.y < groundY - 12 {
                p.node.removeFromParent()
            } else {
                remaining.append(p)
            }
        }
        projectiles = remaining
    }

    // MARK: - Era Special Abilities

    private func fireSpecial(faction: Faction, era: Era) {
        let targets = (faction == .player) ? enemyUnits : playerUnits
        let accent = UIColor(era.themeColor)
        shakeCamera(intensity: 11, duration: 0.45)

        // Dramatic sky flash
        let flash = SKSpriteNode(color: accent.withAlphaComponent(0.32), size: CGSize(width: worldWidth, height: worldHeight))
        flash.position = CGPoint(x: worldWidth / 2, y: worldHeight / 2)
        flash.zPosition = 80
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.55), .removeFromParent()]))

        // Visual rain / beams across battlefield
        let strikeCount = 14
        for i in 0..<strikeCount {
            let x = CGFloat(240) + CGFloat(i) * ((worldWidth - 480) / CGFloat(strikeCount - 1))
            let delay = Double(i) * 0.045

            let strike: SKNode
            switch era {
            case .punchCard:
                let meteor = SKLabelNode(text: i % 2 == 0 ? "💡" : "🪲")
                meteor.fontSize = 26
                strike = meteor
            case .terminalC:
                let arrow = SKLabelNode(fontNamed: "Menlo-Bold")
                arrow.text = "0x00"
                arrow.fontSize = 15
                arrow.fontColor = .systemGreen
                strike = arrow
            case .webDotCom:
                let y2k = SKLabelNode(fontNamed: "Menlo-Bold")
                y2k.text = "1900"
                y2k.fontSize = 18
                y2k.fontColor = .cyan
                strike = y2k
            case .cloudMSA:
                let bomb = SKLabelNode(fontNamed: "Menlo-Bold")
                bomb.text = "500 ERR"
                bomb.fontSize = 15
                bomb.fontColor = .systemOrange
                strike = bomb
            case .aiSingularity:
                let beam = SKSpriteNode(color: .systemPurple, size: CGSize(width: 14, height: worldHeight))
                beam.position = CGPoint(x: x, y: worldHeight / 2)
                beam.zPosition = 75
                addChild(beam)
                beam.run(.sequence([
                    .wait(forDuration: delay),
                    .fadeAlpha(to: 1.0, duration: 0.06),
                    .scaleX(to: 2.2, duration: 0.14),
                    .fadeOut(withDuration: 0.35),
                    .removeFromParent()
                ]))
                continue
            }

            strike.position = CGPoint(x: x, y: worldHeight + 40)
            strike.zPosition = 75
            addChild(strike)
            strike.run(.sequence([
                .wait(forDuration: delay),
                .moveTo(y: groundY + 18, duration: 0.35),
                .run { [weak self] in
                    self?.spawnBurst(at: CGPoint(x: x, y: (self?.groundY ?? 155) + 18), color: accent, count: 6)
                },
                .removeFromParent()
            ]))
        }

        // Apply area damage to all opposing units
        let dmg = era.specialDamage
        for u in targets {
            u.hp -= dmg
            u.updateHPBar()
            flashNode(u.bodyGroup)
            if era == .webDotCom {
                u.slowFactor = 0.45
                u.slowTimer = 3.0
            }
        }
        AudioManager.shared.playSFX(.explosion)
    }

    // MARK: - Random Battlefield Events

    private func updateEvents(dt: Double, vm: GameViewModel) {
        if activeEventTimeLeft > 0 {
            activeEventTimeLeft -= dt
            if activeEventTimeLeft <= 0 {
                coffeeRushActive = false
                stackOverflowDownActive = false
                vm.activeEventBanner = nil
            }
        }

        eventTimer -= dt
        guard eventTimer <= 0 else { return }
        eventTimer = Double.random(in: 34...48)

        let roll = Int.random(in: 0..<4)
        let event: BattlefieldEvent
        switch roll {
        case 0:
            let bonus = (vm.playerEra.rawValue + 1) * 90
            vm.playerGold += Double(bonus)
            event = BattlefieldEvent(
                title: "💰 시리즈 A 투자 유치!",
                subtitle: "보너스 예산 +\(bonus)☕ 즉시 지급!",
                accent: .yellow,
                duration: 6.0,
                kind: .seriesAFunding(goldBonus: bonus)
            )
        case 1:
            coffeeRushActive = true
            event = BattlefieldEvent(
                title: "☕ 카페인 러시 타임!",
                subtitle: "10초간 자동 예산 수급 속도 +50%!",
                accent: .cyan,
                duration: 10.0,
                kind: .coffeeRush
            )
        case 2:
            stackOverflowDownActive = true
            event = BattlefieldEvent(
                title: "🔥 스택오버플로우 서버 다운!",
                subtitle: "8초간 양측 원거리 유닛 공격 속도 감소",
                accent: .orange,
                duration: 8.0,
                kind: .stackOverflowDown
            )
        default:
            vm.techDebt = max(0, vm.techDebt - 25)
            let xpBonus = (vm.playerEra.rawValue + 1) * 35
            vm.playerXP += xpBonus
            vm.totalCommitsEarned += xpBonus
            event = BattlefieldEvent(
                title: "✨ 해커톤 스프린트 성공!",
                subtitle: "기술 부채 -25% & 커밋 +\(xpBonus) XP!",
                accent: .green,
                duration: 6.5,
                kind: .cleanCodeSprint
            )
        }

        vm.activeEventBanner = event
        activeEventTimeLeft = event.duration
        AudioManager.shared.playSFX(.turretBuild)
    }

    // MARK: - Win / Loss

    private func checkWinLoss(vm: GameViewModel) {
        if vm.enemyBaseHP <= 0 && vm.battleResult == nil {
            vm.battleResult = .victory
            AudioManager.shared.playSFX(.victory)
            AudioManager.shared.stopBGM()
            shakeCamera(intensity: 16, duration: 0.7)
            spawnBurst(at: CGPoint(x: enemyBaseX, y: groundY + 90), color: .cyan, count: 32)
            enemyBaseNode?.run(.fadeOut(withDuration: 0.5))
        } else if vm.playerBaseHP <= 0 && vm.battleResult == nil {
            vm.battleResult = .defeat
            AudioManager.shared.playSFX(.defeat)
            AudioManager.shared.stopBGM()
            shakeCamera(intensity: 16, duration: 0.7)
            spawnBurst(at: CGPoint(x: playerBaseX, y: groundY + 90), color: .systemBlue, count: 32)
            playerBaseNode?.run(.fadeOut(withDuration: 0.5))
        }
    }

    // MARK: - VFX Helpers

    private func flashNode(_ node: SKNode) {
        node.removeAction(forKey: "hitFlash")
        let flash = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.45, duration: 0.05),
            SKAction.fadeAlpha(to: 1.0, duration: 0.08)
        ])
        node.run(flash, withKey: "hitFlash")
    }

    private func spawnBurst(at point: CGPoint, color: UIColor, count: Int) {
        for _ in 0..<count {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4.5))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = point
            dot.zPosition = 60
            addChild(dot)

            let dx = CGFloat.random(in: -38...38)
            let dy = CGFloat.random(in: -12...46)
            dot.run(.sequence([
                .group([
                    .moveBy(x: dx, y: dy, duration: 0.32),
                    .fadeOut(withDuration: 0.32),
                    .scale(to: 0.1, duration: 0.32)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func spawnFloatingText(_ text: String, at point: CGPoint, color: UIColor, size: CGFloat) {
        let lbl = SKLabelNode(fontNamed: "Menlo-Bold")
        lbl.text = text
        lbl.fontSize = size
        lbl.fontColor = color
        lbl.position = point
        lbl.zPosition = 70
        addChild(lbl)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: 28, duration: 0.75),
                .fadeOut(withDuration: 0.75)
            ]),
            .removeFromParent()
        ]))
    }

    private func shakeCamera(intensity: CGFloat, duration: Double) {
        let steps = 8
        var actions: [SKAction] = []
        let stepDur = duration / Double(steps)
        for _ in 0..<steps {
            let dx = CGFloat.random(in: -intensity...intensity)
            let dy = CGFloat.random(in: -intensity * 0.6...intensity * 0.6)
            actions.append(SKAction.moveBy(x: dx, y: dy, duration: stepDur / 2))
            actions.append(SKAction.moveBy(x: -dx, y: -dy, duration: stepDur / 2))
        }
        cam.run(SKAction.sequence(actions))
    }
}
