import Foundation
import SwiftUI
import UIKit

// MARK: - Faction & Difficulty

enum Faction: String, Codable, Equatable {
    case player
    case enemy
}

enum Difficulty: String, CaseIterable, Identifiable {
    case intern = "인턴 (쉬움)"
    case senior = "시니어 (보통)"
    case tenX = "10x 엔지니어 (어려움)"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .intern: return "여유롭게 시대를 진화하며 즐기는 입문 모드"
        case .senior: return "균형 잡힌 AI와 치열한 기술 패권 경쟁"
        case .tenX: return "적 서버가 무자비하게 스케일아웃합니다"
        }
    }

    var enemyIncomeMultiplier: Double {
        switch self {
        case .intern: return 0.78
        case .senior: return 1.0
        case .tenX: return 1.32
        }
    }

    var enemySpawnInterval: Double {
        switch self {
        case .intern: return 4.6
        case .senior: return 3.4
        case .tenX: return 2.4
        }
    }

    var enemyBaseHPMultiplier: Double {
        switch self {
        case .intern: return 0.85
        case .senior: return 1.0
        case .tenX: return 1.25
        }
    }

    var accentColor: Color {
        switch self {
        case .intern: return .green
        case .senior: return .cyan
        case .tenX: return .orange
        }
    }
}

// MARK: - Era Definition (5 Eras)

enum Era: Int, CaseIterable, Identifiable, Comparable {
    case punchCard = 0     // 1시대: 천공카드 & 진공관
    case terminalC = 1     // 2시대: 터미널 & C/Unix
    case webDotCom = 2     // 3시대: 웹 1.0 & 닷컴 버블
    case cloudMSA = 3      // 4시대: 클라우드 & 데브옵스
    case aiSingularity = 4 // 5시대: AI & 특이점

    var id: Int { rawValue }

    static func < (lhs: Era, rhs: Era) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var next: Era? {
        Era(rawValue: rawValue + 1)
    }

    var shortName: String {
        switch self {
        case .punchCard: return "1. 천공카드"
        case .terminalC: return "2. 터미널·C"
        case .webDotCom: return "3. 웹 1.0"
        case .cloudMSA: return "4. 클라우드"
        case .aiSingularity: return "5. AI 특이점"
        }
    }

    var fullName: String {
        switch self {
        case .punchCard: return "천공카드 & 진공관 시대"
        case .terminalC: return "터미널 & C/Unix 시대"
        case .webDotCom: return "웹 1.0 & 닷컴 버블 시대"
        case .cloudMSA: return "클라우드 & 데브옵스 시대"
        case .aiSingularity: return "AI & 특이점 시대"
        }
    }

    var years: String {
        switch self {
        case .punchCard: return "1940s–1960s"
        case .terminalC: return "1970s–1980s"
        case .webDotCom: return "1990s–2000s"
        case .cloudMSA: return "2010s–2020s"
        case .aiSingularity: return "2025s–미래"
        }
    }

    var baseName: String {
        switch self {
        case .punchCard: return "지하실 ENIAC 캐비닛"
        case .terminalC: return "메인프레임 터미널 성채"
        case .webDotCom: return "닷컴 스타트업 사무실"
        case .cloudMSA: return "하이퍼스케일 데이터센터"
        case .aiSingularity: return "양자 AI 모노리스 코어"
        }
    }

    /// Commit XP required to evolve FROM this era to the next era
    var evolveCostXP: Int {
        switch self {
        case .punchCard: return 120
        case .terminalC: return 380
        case .webDotCom: return 1050
        case .cloudMSA: return 2600
        case .aiSingularity: return 0
        }
    }

    /// Bonus base max HP added on evolving into this era
    var baseHPBonus: Double {
        switch self {
        case .punchCard: return 500
        case .terminalC: return 450
        case .webDotCom: return 900
        case .cloudMSA: return 1700
        case .aiSingularity: return 3000
        }
    }

    /// Passive caffeine income per second
    var passiveIncomePerSec: Double {
        switch self {
        case .punchCard: return 4.5
        case .terminalC: return 10.0
        case .webDotCom: return 22.0
        case .cloudMSA: return 48.0
        case .aiSingularity: return 105.0
        }
    }

    var specialName: String {
        switch self {
        case .punchCard: return "진공관 폭주"
        case .terminalC: return "세그폴트 화살비"
        case .webDotCom: return "Y2K 대재앙"
        case .cloudMSA: return "금요일 5시 배포"
        case .aiSingularity: return "sudo rm -rf /"
        }
    }

    var specialDescription: String {
        switch self {
        case .punchCard: return "과열된 진공관과 나방 떼가 전장에 쏟아집니다."
        case .terminalC: return "하늘에서 NULL 포인터 화살비가 내려 적을 관통합니다."
        case .webDotCom: return "시계가 1900년으로 초기화되며 모든 적에게 충격파!"
        case .cloudMSA: return "500 Error 폭격기가 적 전선을 융단폭격합니다."
        case .aiSingularity: return "궤도 양자 레이저로 적 전선 전체를 초기화합니다."
        }
    }

    var specialCooldown: Double {
        switch self {
        case .punchCard: return 28
        case .terminalC: return 32
        case .webDotCom: return 36
        case .cloudMSA: return 40
        case .aiSingularity: return 45
        }
    }

    var specialDamage: Double {
        switch self {
        case .punchCard: return 75
        case .terminalC: return 165
        case .webDotCom: return 360
        case .cloudMSA: return 780
        case .aiSingularity: return 1750
        }
    }

    var themeColor: Color {
        switch self {
        case .punchCard: return Color(red: 0.86, green: 0.65, blue: 0.35)
        case .terminalC: return Color(red: 0.22, green: 0.90, blue: 0.45)
        case .webDotCom: return Color(red: 0.32, green: 0.64, blue: 0.98)
        case .cloudMSA: return Color(red: 0.20, green: 0.82, blue: 0.95)
        case .aiSingularity: return Color(red: 0.78, green: 0.36, blue: 1.0)
        }
    }

    var skyTopColor: UIColor {
        switch self {
        case .punchCard: return UIColor(red: 0.16, green: 0.12, blue: 0.09, alpha: 1)
        case .terminalC: return UIColor(red: 0.03, green: 0.10, blue: 0.06, alpha: 1)
        case .webDotCom: return UIColor(red: 0.08, green: 0.14, blue: 0.26, alpha: 1)
        case .cloudMSA: return UIColor(red: 0.05, green: 0.11, blue: 0.18, alpha: 1)
        case .aiSingularity: return UIColor(red: 0.11, green: 0.04, blue: 0.20, alpha: 1)
        }
    }

    var skyBottomColor: UIColor {
        switch self {
        case .punchCard: return UIColor(red: 0.29, green: 0.21, blue: 0.14, alpha: 1)
        case .terminalC: return UIColor(red: 0.06, green: 0.20, blue: 0.11, alpha: 1)
        case .webDotCom: return UIColor(red: 0.16, green: 0.26, blue: 0.42, alpha: 1)
        case .cloudMSA: return UIColor(red: 0.09, green: 0.22, blue: 0.32, alpha: 1)
        case .aiSingularity: return UIColor(red: 0.22, green: 0.08, blue: 0.36, alpha: 1)
        }
    }

    var groundColor: UIColor {
        switch self {
        case .punchCard: return UIColor(red: 0.25, green: 0.20, blue: 0.15, alpha: 1)
        case .terminalC: return UIColor(red: 0.07, green: 0.14, blue: 0.09, alpha: 1)
        case .webDotCom: return UIColor(red: 0.18, green: 0.21, blue: 0.27, alpha: 1)
        case .cloudMSA: return UIColor(red: 0.11, green: 0.15, blue: 0.20, alpha: 1)
        case .aiSingularity: return UIColor(red: 0.12, green: 0.07, blue: 0.22, alpha: 1)
        }
    }

    var units: [UnitDefinition] {
        UnitCatalog.units(for: self)
    }

    var turrets: [TurretDefinition] {
        TurretCatalog.turrets(for: self)
    }
}

// MARK: - Unit Definition

enum UnitRole: String {
    case melee = "근접"
    case ranged = "원거리"
    case tank = "중장갑"
}

enum ProjectileStyle {
    case none
    case vacuumTube
    case floppyDisk
    case javaOrb
    case dockerBox
    case llmBeam
    case laserBolt
    case slowPopup
    case splashMortar
}

struct UnitDefinition: Identifiable, Hashable {
    let id: String
    let era: Era
    let slotIndex: Int // 0: melee, 1: ranged, 2: tank
    let name: String
    let shortTag: String
    let role: UnitRole
    let cost: Int
    let hp: Double
    let damage: Double
    let range: CGFloat
    let speed: CGFloat
    let attackCooldown: Double
    let trainTime: Double
    let rewardGold: Int
    let rewardXP: Int
    let bodyWidth: CGFloat
    let bodyHeight: CGFloat
    let iconSymbol: String
    let projectile: ProjectileStyle
    let splitsOnDeath: Bool
    let splashRadius: CGFloat
    let flavorText: String
}

enum UnitCatalog {
    static let all: [UnitDefinition] = [
        // 1시대: 천공카드 & 진공관
        UnitDefinition(
            id: "u_1_melee", era: .punchCard, slotIndex: 0,
            name: "주판 타격대", shortTag: "주판", role: .melee,
            cost: 15, hp: 70, damage: 13, range: 36, speed: 58, attackCooldown: 0.95,
            trainTime: 1.3, rewardGold: 18, rewardXP: 14,
            bodyWidth: 28, bodyHeight: 42, iconSymbol: "🧮", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "펀치카드 뭉치와 주판으로 물리 디버깅을 수행합니다."
        ),
        UnitDefinition(
            id: "u_1_ranged", era: .punchCard, slotIndex: 1,
            name: "진공관 투척수", shortTag: "진공관", role: .ranged,
            cost: 28, hp: 50, damage: 14, range: 175, speed: 52, attackCooldown: 1.25,
            trainTime: 1.7, rewardGold: 32, rewardXP: 22,
            bodyWidth: 26, bodyHeight: 40, iconSymbol: "💡", projectile: .vacuumTube,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "뜨겁게 달궈진 진공관을 던져 적 회로를 태웁니다."
        ),
        UnitDefinition(
            id: "u_1_tank", era: .punchCard, slotIndex: 2,
            name: "어셈블리 거인", shortTag: "ASM", role: .tank,
            cost: 75, hp: 210, damage: 28, range: 44, speed: 38, attackCooldown: 1.45,
            trainTime: 2.8, rewardGold: 85, rewardXP: 52,
            bodyWidth: 42, bodyHeight: 58, iconSymbol: "📼", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "MOV, JMP를 외치며 자기테이프 릴을 굴리고 돌진합니다."
        ),

        // 2시대: 터미널 & C/Unix
        UnitDefinition(
            id: "u_2_melee", era: .terminalC, slotIndex: 0,
            name: "C 포인터 검사", shortTag: "*ptr", role: .melee,
            cost: 48, hp: 155, damage: 30, range: 42, speed: 66, attackCooldown: 0.88,
            trainTime: 1.5, rewardGold: 55, rewardXP: 38,
            bodyWidth: 30, bodyHeight: 44, iconSymbol: "🗡️", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "날카로운 메모리 주소 포인터로 적을 찌릅니다."
        ),
        UnitDefinition(
            id: "u_2_ranged", era: .terminalC, slotIndex: 1,
            name: "플로피 궁수", shortTag: "3.5\"", role: .ranged,
            cost: 75, hp: 105, damage: 31, range: 205, speed: 56, attackCooldown: 1.15,
            trainTime: 1.9, rewardGold: 84, rewardXP: 52,
            bodyWidth: 28, bodyHeight: 42, iconSymbol: "💾", projectile: .floppyDisk,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "5.25인치 플로피 디스크를 표창처럼 날립니다."
        ),
        UnitDefinition(
            id: "u_2_tank", era: .terminalC, slotIndex: 2,
            name: "커널 펭귄 기병", shortTag: "Linux", role: .tank,
            cost: 185, hp: 430, damage: 58, range: 50, speed: 52, attackCooldown: 1.30,
            trainTime: 3.1, rewardGold: 205, rewardXP: 115,
            bodyWidth: 48, bodyHeight: 56, iconSymbol: "🐧", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "CRT 모니터를 방패 삼아 펭귄을 타고 돌격합니다."
        ),

        // 3시대: 웹 1.0 & 닷컴 버블
        UnitDefinition(
            id: "u_3_melee", era: .webDotCom, slotIndex: 0,
            name: "PHP 야근 전사", shortTag: "PHP", role: .melee,
            cost: 115, hp: 330, damage: 64, range: 42, speed: 70, attackCooldown: 0.82,
            trainTime: 1.6, rewardGold: 130, rewardXP: 85,
            bodyWidth: 30, bodyHeight: 46, iconSymbol: "⌨️", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "컵라면과 기계식 키보드를 들고 무지성 돌격합니다."
        ),
        UnitDefinition(
            id: "u_3_ranged", era: .webDotCom, slotIndex: 1,
            name: "자바 JVM 마법사", shortTag: "Java", role: .ranged,
            cost: 165, hp: 225, damage: 70, range: 225, speed: 54, attackCooldown: 1.25,
            trainTime: 2.1, rewardGold: 185, rewardXP: 115,
            bodyWidth: 30, bodyHeight: 46, iconSymbol: "☕", projectile: .javaOrb,
            splitsOnDeath: false, splashRadius: 34,
            flavorText: "묵직한 가비지 컬렉션 구체로 범위 피해를 줍니다."
        ),
        UnitDefinition(
            id: "u_3_tank", era: .webDotCom, slotIndex: 2,
            name: "IE6 철갑 전차", shortTag: "IE6", role: .tank,
            cost: 420, hp: 960, damage: 115, range: 64, speed: 34, attackCooldown: 1.50,
            trainTime: 3.5, rewardGold: 465, rewardXP: 245,
            bodyWidth: 56, bodyHeight: 54, iconSymbol: "🌐", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "극도로 느리지만 절대 죽지 않는 레거시 호환성 전차."
        ),

        // 4시대: 클라우드 & 데브옵스
        UnitDefinition(
            id: "u_4_melee", era: .cloudMSA, slotIndex: 0,
            name: "풀스택 용병", shortTag: "Full", role: .melee,
            cost: 265, hp: 690, damage: 135, range: 48, speed: 78, attackCooldown: 0.78,
            trainTime: 1.7, rewardGold: 295, rewardXP: 180,
            bodyWidth: 32, bodyHeight: 48, iconSymbol: "💻", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "프론트·백·인프라까지 혼자 다 막는 올라운더."
        ),
        UnitDefinition(
            id: "u_4_ranged", era: .cloudMSA, slotIndex: 1,
            name: "도커 컨테이너 포병", shortTag: "Docker", role: .ranged,
            cost: 385, hp: 480, damage: 155, range: 250, speed: 58, attackCooldown: 1.15,
            trainTime: 2.2, rewardGold: 430, rewardXP: 255,
            bodyWidth: 34, bodyHeight: 46, iconSymbol: "🐳", projectile: .dockerBox,
            splitsOnDeath: false, splashRadius: 48,
            flavorText: "컨테이너 박스를 투하해 강력한 범위 피해를 입힙니다."
        ),
        UnitDefinition(
            id: "u_4_tank", era: .cloudMSA, slotIndex: 2,
            name: "K8s 오토스케일 전차", shortTag: "K8s", role: .tank,
            cost: 960, hp: 1850, damage: 240, range: 70, speed: 46, attackCooldown: 1.35,
            trainTime: 3.8, rewardGold: 1050, rewardXP: 520,
            bodyWidth: 58, bodyHeight: 60, iconSymbol: "☸️", projectile: .none,
            splitsOnDeath: true, splashRadius: 0,
            flavorText: "파괴 시 미니 파드(Pod) 유닛 2기로 자동 복구 분열!"
        ),

        // 5시대: AI & 특이점
        UnitDefinition(
            id: "u_5_melee", era: .aiSingularity, slotIndex: 0,
            name: "프롬프트 사이보그", shortTag: "Prompt", role: .melee,
            cost: 620, hp: 1480, damage: 300, range: 56, speed: 88, attackCooldown: 0.72,
            trainTime: 1.8, rewardGold: 680, rewardXP: 380,
            bodyWidth: 34, bodyHeight: 50, iconSymbol: "⚡", projectile: .none,
            splitsOnDeath: false, splashRadius: 0,
            flavorText: "말 한마디로 코드 검기를 생성해 전선을 베어냅니다."
        ),
        UnitDefinition(
            id: "u_5_ranged", era: .aiSingularity, slotIndex: 1,
            name: "LLM 에이전트 드론", shortTag: "Agent", role: .ranged,
            cost: 920, hp: 1050, damage: 340, range: 290, speed: 68, attackCooldown: 1.0,
            trainTime: 2.3, rewardGold: 980, rewardXP: 520,
            bodyWidth: 34, bodyHeight: 46, iconSymbol: "🤖", projectile: .llmBeam,
            splitsOnDeath: false, splashRadius: 42,
            flavorText: "다중 추론 빔으로 적 전열을 초정밀 타격합니다."
        ),
        UnitDefinition(
            id: "u_5_tank", era: .aiSingularity, slotIndex: 2,
            name: "AGI GPU 거신", shortTag: "AGI", role: .tank,
            cost: 2400, hp: 4600, damage: 560, range: 115, speed: 48, attackCooldown: 1.25,
            trainTime: 4.5, rewardGold: 2600, rewardXP: 1100,
            bodyWidth: 66, bodyHeight: 74, iconSymbol: "🧠", projectile: .llmBeam,
            splitsOnDeath: false, splashRadius: 56,
            flavorText: "수냉식 GPU 클러스터를 탑재한 궁극의 특이점 병기."
        )
    ]

    /// Mini Pod spawned when K8s tank dies
    static let k8sMiniPod = UnitDefinition(
        id: "u_4_pod", era: .cloudMSA, slotIndex: 0,
        name: "K8s 미니 파드", shortTag: "Pod", role: .melee,
        cost: 0, hp: 360, damage: 85, range: 38, speed: 84, attackCooldown: 0.72,
        trainTime: 0, rewardGold: 60, rewardXP: 40,
        bodyWidth: 24, bodyHeight: 30, iconSymbol: "📦", projectile: .none,
        splitsOnDeath: false, splashRadius: 0,
        flavorText: "오토스케일로 긴급 복구된 미니 파드."
    )

    static func units(for era: Era) -> [UnitDefinition] {
        all.filter { $0.era == era }.sorted { $0.slotIndex < $1.slotIndex }
    }
}

// MARK: - Turret Definition

struct TurretDefinition: Identifiable, Hashable {
    let id: String
    let era: Era
    let tier: Int // 0, 1, 2
    let name: String
    let cost: Int
    let damage: Double
    let range: CGFloat
    let fireRate: Double // seconds between shots
    let projectile: ProjectileStyle
    let slowFactor: Double // 1.0 = no slow, 0.65 = 35% slow
    let splashRadius: CGFloat
    let iconSymbol: String
}

enum TurretCatalog {
    static let all: [TurretDefinition] = [
        // 1시대
        TurretDefinition(id: "t_1_0", era: .punchCard, tier: 0, name: "버그 채집기", cost: 80, damage: 14, range: 300, fireRate: 1.25, projectile: .vacuumTube, slowFactor: 1.0, splashRadius: 0, iconSymbol: "🪲"),
        TurretDefinition(id: "t_1_1", era: .punchCard, tier: 1, name: "천공카드 포탑", cost: 160, damage: 24, range: 350, fireRate: 1.05, projectile: .vacuumTube, slowFactor: 1.0, splashRadius: 0, iconSymbol: "🃏"),
        TurretDefinition(id: "t_1_2", era: .punchCard, tier: 2, name: "고압 진공관포", cost: 300, damage: 42, range: 400, fireRate: 1.15, projectile: .splashMortar, slowFactor: 1.0, splashRadius: 38, iconSymbol: "⚡"),

        // 2시대
        TurretDefinition(id: "t_2_0", era: .terminalC, tier: 0, name: "도트 프린터포", cost: 220, damage: 34, range: 340, fireRate: 0.90, projectile: .floppyDisk, slowFactor: 1.0, splashRadius: 0, iconSymbol: "🖨️"),
        TurretDefinition(id: "t_2_1", era: .terminalC, tier: 1, name: "56k 모뎀 음파탑", cost: 420, damage: 48, range: 390, fireRate: 1.05, projectile: .slowPopup, slowFactor: 0.68, splashRadius: 0, iconSymbol: "📡"),
        TurretDefinition(id: "t_2_2", era: .terminalC, tier: 2, name: "메인프레임 냉각포", cost: 720, damage: 95, range: 440, fireRate: 1.20, projectile: .splashMortar, slowFactor: 0.80, splashRadius: 44, iconSymbol: "❄️"),

        // 3시대
        TurretDefinition(id: "t_3_0", era: .webDotCom, tier: 0, name: "팝업 광고 포탑", cost: 520, damage: 68, range: 370, fireRate: 0.92, projectile: .slowPopup, slowFactor: 0.62, splashRadius: 0, iconSymbol: "🪟"),
        TurretDefinition(id: "t_3_1", era: .webDotCom, tier: 1, name: "플래시 레이저", cost: 920, damage: 115, range: 430, fireRate: 0.85, projectile: .laserBolt, slowFactor: 1.0, splashRadius: 0, iconSymbol: "✨"),
        TurretDefinition(id: "t_3_2", era: .webDotCom, tier: 2, name: "ActiveX 방화벽", cost: 1450, damage: 210, range: 480, fireRate: 1.15, projectile: .splashMortar, slowFactor: 0.72, splashRadius: 52, iconSymbol: "🛡️"),

        // 4시대
        TurretDefinition(id: "t_4_0", era: .cloudMSA, tier: 0, name: "DDoS 자동 방어포", cost: 1150, damage: 155, range: 420, fireRate: 0.65, projectile: .laserBolt, slowFactor: 1.0, splashRadius: 0, iconSymbol: "🔥"),
        TurretDefinition(id: "t_4_1", era: .cloudMSA, tier: 1, name: "CI/CD 기관포", cost: 1950, damage: 245, range: 470, fireRate: 0.58, projectile: .dockerBox, slowFactor: 1.0, splashRadius: 34, iconSymbol: "⚙️"),
        TurretDefinition(id: "t_4_2", era: .cloudMSA, tier: 2, name: "AWS 과금 박격포", cost: 3100, damage: 460, range: 540, fireRate: 1.25, projectile: .splashMortar, slowFactor: 0.75, splashRadius: 68, iconSymbol: "💸"),

        // 5시대
        TurretDefinition(id: "t_5_0", era: .aiSingularity, tier: 0, name: "양자 암호 빔", cost: 2600, damage: 370, range: 470, fireRate: 0.55, projectile: .llmBeam, slowFactor: 1.0, splashRadius: 0, iconSymbol: "🔮"),
        TurretDefinition(id: "t_5_1", era: .aiSingularity, tier: 1, name: "환각 교란 타워", cost: 4300, damage: 520, range: 520, fireRate: 0.72, projectile: .slowPopup, slowFactor: 0.50, splashRadius: 54, iconSymbol: "🌀"),
        TurretDefinition(id: "t_5_2", era: .aiSingularity, tier: 2, name: "스타링크 궤도포", cost: 6800, damage: 980, range: 600, fireRate: 1.05, projectile: .llmBeam, slowFactor: 1.0, splashRadius: 78, iconSymbol: "🛰️")
    ]

    static func turrets(for era: Era) -> [TurretDefinition] {
        all.filter { $0.era == era }.sorted { $0.tier < $1.tier }
    }
}

// MARK: - Random Battlefield Events

struct BattlefieldEvent: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let accent: Color
    let duration: Double
    let kind: Kind

    enum Kind: Equatable {
        case seriesAFunding(goldBonus: Int)
        case coffeeRush // +50% passive income
        case stackOverflowDown // ranged attack slower for both
        case cleanCodeSprint // -25% tech debt + XP bonus
    }
}

// MARK: - Battle Result

enum BattleResult: Equatable {
    case victory
    case defeat
}
