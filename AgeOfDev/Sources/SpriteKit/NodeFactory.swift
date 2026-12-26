import SpriteKit
import UIKit

enum NodeFactory {

    // MARK: - Era Background Layer

    static func makeBackground(worldWidth: CGFloat, worldHeight: CGFloat, groundY: CGFloat, era: Era) -> SKNode {
        let container = SKNode()
        container.name = "eraBackground"
        container.zPosition = -100

        // Gradient sky using vertical color bands (fast & crisp)
        let skyHeight = worldHeight - groundY
        let steps = 12
        let top = era.skyTopColor
        let bottom = era.skyBottomColor
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 1
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 1
        top.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        bottom.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)

        let bandH = (skyHeight / CGFloat(steps)) + 2
        for i in 0..<steps {
            let t = CGFloat(i) / CGFloat(steps - 1)
            let c = UIColor(
                red: r2 + (r1 - r2) * t,
                green: g2 + (g1 - g2) * t,
                blue: b2 + (b1 - b2) * t,
                alpha: 1
            )
            let band = SKSpriteNode(color: c, size: CGSize(width: worldWidth + 400, height: bandH))
            band.anchorPoint = CGPoint(x: 0.5, y: 0)
            band.position = CGPoint(x: worldWidth / 2, y: groundY + CGFloat(i) * (skyHeight / CGFloat(steps)))
            container.addChild(band)
        }

        // Era-specific skyline / ambience
        let accentUIColor = UIColor(era.themeColor)
        let silhouetteCount = 18
        let spacing = worldWidth / CGFloat(silhouetteCount)
        for i in 0..<silhouetteCount {
            let x = CGFloat(i) * spacing + spacing * 0.5
            let h = CGFloat(55 + ((i * 37) % 110))
            let w = CGFloat(44 + ((i * 23) % 46))

            let pillar = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: era == .aiSingularity ? 6 : 2)
            pillar.fillColor = era.skyTopColor.withAlphaComponent(0.75)
            pillar.strokeColor = accentUIColor.withAlphaComponent(0.18)
            pillar.lineWidth = 1.2
            pillar.position = CGPoint(x: x, y: groundY + h / 2)
            pillar.zPosition = 2
            container.addChild(pillar)

            // Decorative LED / window dots
            let rows = max(2, Int(h / 24))
            for r in 0..<rows {
                let led = SKShapeNode(rectOf: CGSize(width: w * 0.62, height: 3), cornerRadius: 1)
                led.fillColor = accentUIColor.withAlphaComponent((i + r) % 3 == 0 ? 0.35 : 0.12)
                led.strokeColor = .clear
                led.position = CGPoint(x: 0, y: -h / 2 + 14 + CGFloat(r) * 20)
                pillar.addChild(led)
            }
        }

        // Subtle grid lines for cyber eras
        if era.rawValue >= Era.terminalC.rawValue {
            let gridNode = SKNode()
            gridNode.zPosition = 3
            for x in stride(from: CGFloat(0), through: worldWidth, by: 120) {
                let line = SKShapeNode(rectOf: CGSize(width: 1, height: skyHeight))
                line.fillColor = accentUIColor.withAlphaComponent(0.06)
                line.strokeColor = .clear
                line.position = CGPoint(x: x, y: groundY + skyHeight / 2)
                gridNode.addChild(line)
            }
            container.addChild(gridNode)
        }

        // Ground deck
        let ground = SKSpriteNode(color: era.groundColor, size: CGSize(width: worldWidth + 400, height: groundY + 120))
        ground.anchorPoint = CGPoint(x: 0.5, y: 1)
        ground.position = CGPoint(x: worldWidth / 2, y: groundY)
        ground.zPosition = 5
        container.addChild(ground)

        // Glowing lane border strip
        let strip = SKSpriteNode(color: accentUIColor.withAlphaComponent(0.75), size: CGSize(width: worldWidth + 400, height: 3))
        strip.position = CGPoint(x: worldWidth / 2, y: groundY)
        strip.zPosition = 6
        container.addChild(strip)

        // Circuit dashes along the battlefield floor
        for x in stride(from: CGFloat(120), through: worldWidth - 120, by: 160) {
            let dash = SKShapeNode(rectOf: CGSize(width: 48, height: 3), cornerRadius: 1.5)
            dash.fillColor = accentUIColor.withAlphaComponent(0.28)
            dash.strokeColor = .clear
            dash.position = CGPoint(x: x, y: groundY - 14)
            dash.zPosition = 6
            container.addChild(dash)
        }

        return container
    }

    // MARK: - Base Visual

    static func makeBaseNode(faction: Faction, era: Era) -> SKNode {
        let root = SKNode()
        let isPlayer = (faction == .player)
        let primaryColor: UIColor = isPlayer
            ? UIColor(red: 0.16, green: 0.55, blue: 0.92, alpha: 1)
            : UIColor(red: 0.88, green: 0.24, blue: 0.28, alpha: 1)
        let eraAccent = UIColor(era.themeColor)

        let width: CGFloat = 138
        let height: CGFloat = 165 + CGFloat(era.rawValue) * 14

        // Main fortress body
        let body = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: era == .aiSingularity ? 14 : 6)
        body.fillColor = UIColor(red: 0.10, green: 0.12, blue: 0.16, alpha: 1)
        body.strokeColor = primaryColor
        body.lineWidth = 3.5
        body.position = CGPoint(x: 0, y: height / 2)
        root.addChild(body)

        // Server rack stripes / architectural details
        let stripeCount = 4 + era.rawValue
        for i in 0..<stripeCount {
            let y = -height / 2 + 22 + CGFloat(i) * ((height - 44) / CGFloat(max(1, stripeCount)))
            let rack = SKShapeNode(rectOf: CGSize(width: width - 26, height: 10), cornerRadius: 2)
            rack.fillColor = UIColor(white: 0.18, alpha: 1)
            rack.strokeColor = eraAccent.withAlphaComponent(0.45)
            rack.lineWidth = 1
            rack.position = CGPoint(x: 0, y: y)
            body.addChild(rack)

            // Blinking server LED
            let led = SKShapeNode(circleOfRadius: 2.5)
            led.fillColor = (i % 2 == 0) ? eraAccent : primaryColor
            led.strokeColor = .clear
            led.position = CGPoint(x: (width - 40) * (isPlayer ? 0.45 : -0.45), y: 0)
            rack.addChild(led)
            let blink = SKAction.repeatForever(SKAction.sequence([
                SKAction.fadeAlpha(to: 0.25, duration: 0.4 + Double(i % 3) * 0.25),
                SKAction.fadeAlpha(to: 1.0, duration: 0.4 + Double(i % 3) * 0.25)
            ]))
            led.run(blink)
        }

        // Roof antenna / quantum core
        let roof = SKShapeNode(rectOf: CGSize(width: width * 0.72, height: 18), cornerRadius: 4)
        roof.fillColor = primaryColor.withAlphaComponent(0.35)
        roof.strokeColor = eraAccent
        roof.lineWidth = 2
        roof.position = CGPoint(x: 0, y: height + 9)
        root.addChild(roof)

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = isPlayer ? "PROD-ALLY" : "PROD-ENEMY"
        label.fontSize = 10
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: height + 9)
        root.addChild(label)

        // Era badge on base
        let eraBadge = SKLabelNode(fontNamed: "Menlo-Bold")
        eraBadge.text = "ERA \(era.rawValue + 1)"
        eraBadge.fontSize = 11
        eraBadge.fontColor = eraAccent
        eraBadge.position = CGPoint(x: 0, y: height + 26)
        root.addChild(eraBadge)

        return root
    }

    // MARK: - Unit Visual

    static func makeUnitNode(def: UnitDefinition, faction: Faction) -> (root: SKNode, hpFill: SKSpriteNode, bodyGroup: SKNode) {
        let root = SKNode()
        let isPlayer = (faction == .player)
        let dir: CGFloat = isPlayer ? 1 : -1

        let factionColor: UIColor = isPlayer
            ? UIColor(red: 0.20, green: 0.68, blue: 1.0, alpha: 1)
            : UIColor(red: 1.0, green: 0.30, blue: 0.34, alpha: 1)
        let eraColor = UIColor(def.era.themeColor)

        let bodyGroup = SKNode()
        root.addChild(bodyGroup)

        // Shadow
        let shadow = SKShapeNode(ellipseOf: CGSize(width: def.bodyWidth * 1.15, height: 8))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.35)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: 2)
        root.addChild(shadow)

        // Body silhouette based on role
        let cornerRadius: CGFloat = (def.role == .tank) ? 8 : 6
        let torso = SKShapeNode(rectOf: CGSize(width: def.bodyWidth, height: def.bodyHeight), cornerRadius: cornerRadius)
        torso.fillColor = UIColor(red: 0.13, green: 0.15, blue: 0.20, alpha: 1)
        torso.strokeColor = factionColor
        torso.lineWidth = (def.role == .tank) ? 3.0 : 2.2
        torso.position = CGPoint(x: 0, y: def.bodyHeight / 2 + 4)
        bodyGroup.addChild(torso)

        // Era accent visor / trim
        let visor = SKShapeNode(rectOf: CGSize(width: def.bodyWidth * 0.65, height: 6), cornerRadius: 2)
        visor.fillColor = eraColor
        visor.strokeColor = .clear
        visor.position = CGPoint(x: dir * (def.bodyWidth * 0.16), y: def.bodyHeight * 0.28)
        torso.addChild(visor)

        // Role-specific weapon / treads
        if def.role == .tank {
            // Treads / wheels
            for offset in [-def.bodyWidth * 0.3, def.bodyWidth * 0.3] {
                let wheel = SKShapeNode(circleOfRadius: 6)
                wheel.fillColor = UIColor(white: 0.22, alpha: 1)
                wheel.strokeColor = eraColor
                wheel.lineWidth = 1.5
                wheel.position = CGPoint(x: offset, y: 6)
                bodyGroup.addChild(wheel)
            }
        } else if def.role == .melee {
            // Forward melee weapon / blade
            let weapon = SKShapeNode(rectOf: CGSize(width: 14, height: 4), cornerRadius: 1.5)
            weapon.fillColor = eraColor
            weapon.strokeColor = .white
            weapon.lineWidth = 0.8
            weapon.position = CGPoint(x: dir * (def.bodyWidth * 0.62), y: def.bodyHeight * 0.52)
            bodyGroup.addChild(weapon)
        } else {
            // Ranged emitter
            let emitter = SKShapeNode(circleOfRadius: 4.5)
            emitter.fillColor = eraColor
            emitter.strokeColor = .white
            emitter.lineWidth = 1
            emitter.position = CGPoint(x: dir * (def.bodyWidth * 0.56), y: def.bodyHeight * 0.56)
            bodyGroup.addChild(emitter)
        }

        // Emoji/Icon emblem inside body
        let icon = SKLabelNode(text: def.iconSymbol)
        icon.fontSize = (def.role == .tank) ? 24 : 17
        icon.verticalAlignmentMode = .center
        icon.position = CGPoint(x: 0, y: -2)
        torso.addChild(icon)

        // Short tag underneath visor
        let tag = SKLabelNode(fontNamed: "Menlo-Bold")
        tag.text = def.shortTag
        tag.fontSize = 8
        tag.fontColor = .white.withAlphaComponent(0.9)
        tag.position = CGPoint(x: 0, y: -def.bodyHeight / 2 + 5)
        torso.addChild(tag)

        // HP bar
        let barW: CGFloat = max(28, def.bodyWidth)
        let hpBg = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.65), size: CGSize(width: barW, height: 5))
        hpBg.position = CGPoint(x: 0, y: def.bodyHeight + 13)
        root.addChild(hpBg)

        let hpFill = SKSpriteNode(color: isPlayer ? .systemGreen : .systemRed, size: CGSize(width: barW - 2, height: 3))
        hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpFill.position = CGPoint(x: -(barW - 2) / 2, y: 0)
        hpBg.addChild(hpFill)

        return (root, hpFill, bodyGroup)
    }

    // MARK: - Turret Visual

    static func makeTurretNode(def: TurretDefinition, faction: Faction) -> SKNode {
        let root = SKNode()
        let isPlayer = (faction == .player)
        let dir: CGFloat = isPlayer ? 1 : -1
        let accent = UIColor(def.era.themeColor)

        let mount = SKShapeNode(rectOf: CGSize(width: 28, height: 22), cornerRadius: 5)
        mount.fillColor = UIColor(red: 0.14, green: 0.17, blue: 0.24, alpha: 1)
        mount.strokeColor = accent
        mount.lineWidth = 2
        root.addChild(mount)

        let barrel = SKShapeNode(rectOf: CGSize(width: 18 + CGFloat(def.tier) * 4, height: 6), cornerRadius: 2)
        barrel.fillColor = accent
        barrel.strokeColor = .white
        barrel.lineWidth = 0.8
        barrel.position = CGPoint(x: dir * 13, y: 2)
        barrel.name = "barrel"
        root.addChild(barrel)

        let icon = SKLabelNode(text: def.iconSymbol)
        icon.fontSize = 13
        icon.verticalAlignmentMode = .center
        mount.addChild(icon)

        return root
    }

    // MARK: - Projectile Visual

    static func makeProjectileNode(style: ProjectileStyle, faction: Faction) -> SKNode {
        let isPlayer = (faction == .player)
        let fallbackColor: UIColor = isPlayer ? .cyan : .orange

        switch style {
        case .vacuumTube:
            let node = SKShapeNode(circleOfRadius: 5)
            node.fillColor = .systemYellow
            node.strokeColor = .systemOrange
            node.lineWidth = 1.5
            return node
        case .floppyDisk:
            let node = SKShapeNode(rectOf: CGSize(width: 10, height: 10), cornerRadius: 1.5)
            node.fillColor = .systemGreen
            node.strokeColor = .white
            node.lineWidth = 1
            node.run(.repeatForever(.rotate(byAngle: .pi * 4, duration: 0.5)))
            return node
        case .javaOrb:
            let node = SKShapeNode(circleOfRadius: 7)
            node.fillColor = UIColor.systemOrange.withAlphaComponent(0.9)
            node.strokeColor = .white
            node.lineWidth = 1.5
            return node
        case .dockerBox:
            let node = SKShapeNode(rectOf: CGSize(width: 14, height: 10), cornerRadius: 2)
            node.fillColor = .systemBlue
            node.strokeColor = .cyan
            node.lineWidth = 1.5
            return node
        case .llmBeam:
            let node = SKShapeNode(rectOf: CGSize(width: 22, height: 4), cornerRadius: 2)
            node.fillColor = isPlayer ? .systemPurple : .systemPink
            node.strokeColor = .white
            node.lineWidth = 1
            return node
        case .laserBolt:
            let node = SKShapeNode(rectOf: CGSize(width: 16, height: 3.5), cornerRadius: 1.5)
            node.fillColor = fallbackColor
            node.strokeColor = .white
            node.lineWidth = 0.8
            return node
        case .slowPopup:
            let node = SKShapeNode(rectOf: CGSize(width: 12, height: 9), cornerRadius: 1.5)
            node.fillColor = .systemTeal
            node.strokeColor = .white
            node.lineWidth = 1.2
            return node
        case .splashMortar:
            let node = SKShapeNode(circleOfRadius: 7.5)
            node.fillColor = .systemRed
            node.strokeColor = .yellow
            node.lineWidth = 2
            return node
        case .none:
            let node = SKShapeNode(circleOfRadius: 4)
            node.fillColor = fallbackColor
            return node
        }
    }
}
