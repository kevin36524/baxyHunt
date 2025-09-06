//
//  GameScene.swift
//  baxyhunt Shared
//
//  Created by Kevin Patel on 9/5/25.
//

import SpriteKit

class AbacusBead: SKShapeNode {
    let column: Int
    let isHeaven: Bool
    let position_index: Int
    var isActive: Bool = false {
        didSet {
            updateAppearance()
        }
    }
    
    init(column: Int, isHeaven: Bool, positionIndex: Int) {
        self.column = column
        self.isHeaven = isHeaven
        self.position_index = positionIndex
        
        super.init()
        
        let beadWidth: CGFloat = isHeaven ? 50 : 45
        let beadHeight: CGFloat = isHeaven ? 28 : 25
        
        let bead = SKShapeNode(ellipseOf: CGSize(width: beadWidth, height: beadHeight))
        bead.fillColor = isHeaven ? .systemRed : .systemOrange
        bead.strokeColor = .black
        bead.lineWidth = 1.5
        
        let highlight = SKShapeNode(ellipseOf: CGSize(width: beadWidth * 0.6, height: beadHeight * 0.4))
        highlight.fillColor = .white
        highlight.strokeColor = .clear
        highlight.alpha = 0.3
        highlight.position = CGPoint(x: -beadWidth * 0.1, y: beadHeight * 0.1)
        
        addChild(bead)
        addChild(highlight)
        updateAppearance()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func updateAppearance() {
        // Keep solid color - no transparency changes
        alpha = 1.0
        
        // Visual positioning for active/inactive state
        if isHeaven {
            // Heaven bead: move closer to or away from divider
            if isActive {
                position.y = position.y < 0 ? position.y : position.y - 20  // Move towards center
            } else {
                position.y = position.y > 20 ? position.y : position.y + 20  // Move away from center
            }
        }
    }
}

class AbacusColumn {
    let columnIndex: Int
    let heavenBead: AbacusBead
    let earthBeads: [AbacusBead]
    let rodNode: SKShapeNode
    let dividerNode: SKShapeNode
    let centerDot: SKShapeNode
    
    init(columnIndex: Int, position: CGPoint) {
        self.columnIndex = columnIndex
        
        let rodHeight: CGFloat = 220
        let rodWidth: CGFloat = 3
        self.rodNode = SKShapeNode(rectOf: CGSize(width: rodWidth, height: rodHeight), cornerRadius: rodWidth/2)
        rodNode.fillColor = .systemBrown
        rodNode.strokeColor = .black
        rodNode.lineWidth = 0.5
        rodNode.position = position
        
        let dividerWidth: CGFloat = 50
        let dividerHeight: CGFloat = 6
        self.dividerNode = SKShapeNode(rectOf: CGSize(width: dividerWidth, height: dividerHeight), cornerRadius: dividerHeight/2)
        dividerNode.fillColor = .systemBrown
        dividerNode.strokeColor = .black
        dividerNode.lineWidth = 0.5
        dividerNode.position = CGPoint(x: position.x, y: position.y + 20)
        
        self.centerDot = SKShapeNode(circleOfRadius: 3)
        centerDot.fillColor = .black
        centerDot.strokeColor = .clear
        centerDot.position = CGPoint(x: position.x, y: position.y + 20)
        
        self.heavenBead = AbacusBead(column: columnIndex, isHeaven: true, positionIndex: 0)
        heavenBead.position = CGPoint(x: position.x, y: position.y + 80 + 15)  // Default to "inactive" position
        
        self.earthBeads = (0..<4).map { index in
            let bead = AbacusBead(column: columnIndex, isHeaven: false, positionIndex: index)
            let baseY: CGFloat = position.y - 20 - CGFloat(index * 28)
            bead.position = CGPoint(x: position.x, y: baseY - 10)  // Default to "inactive" position
            return bead
        }
    }
    
    func addToNode(_ node: SKNode) {
        node.addChild(rodNode)
        node.addChild(dividerNode)
        node.addChild(centerDot)
        node.addChild(heavenBead)
        earthBeads.forEach { node.addChild($0) }
    }
    
    func getValue() -> Int {
        let heavenValue = heavenBead.isActive ? 5 : 0
        let earthValue = earthBeads.filter { $0.isActive }.count
        return heavenValue + earthValue
    }
    
    func updateBeadPositions() {
        let activeEarthBeads = earthBeads.filter { $0.isActive }.count
        
        for (index, bead) in earthBeads.enumerated() {
            if index < activeEarthBeads {
                bead.isActive = true
            } else {
                bead.isActive = false
            }
        }
    }
    
    func toggleHeavenBead() {
        heavenBead.isActive.toggle()
        
        // Move heaven bead based on active state with smooth animation
        let baseY: CGFloat = rodNode.position.y + 80
        let targetY: CGFloat = heavenBead.isActive ? baseY - 15 : baseY + 15
        
        let moveAction = SKAction.moveTo(y: targetY, duration: 0.1)
        moveAction.timingMode = .easeOut
        heavenBead.run(moveAction)
    }
    
    func setEarthBeadCount(_ count: Int) {
        let clampedCount = max(0, min(4, count))
        for (index, bead) in earthBeads.enumerated() {
            bead.isActive = index < clampedCount
            
            // Move active beads towards center, inactive beads away with smooth animation
            let baseY: CGFloat = rodNode.position.y - 20 - CGFloat(index * 28)
            let targetY: CGFloat = bead.isActive ? baseY + 10 : baseY - 10
            
            let moveAction = SKAction.moveTo(y: targetY, duration: 0.1)
            moveAction.timingMode = .easeOut
            bead.run(moveAction)
        }
    }
}

class GameScene: SKScene {
    
    private var abacusColumns: [AbacusColumn] = []
    private let numberOfColumns = 5
    private var abacusContainer: SKNode?
    
    // HUD Elements
    private var scoreLabel: SKLabelNode?
    private var streakLabel: SKLabelNode?
    private var timerLabel: SKLabelNode?
    private var startNextButton: SKShapeNode?
    private var startNextButtonLabel: SKLabelNode?
    private var pauseButton: SKShapeNode?
    
    // Game State
    private var score: Int = 0
    private var streak: Int = 0
    private var timeRemaining: TimeInterval = 60.0
    private var gameTimer: Timer?
    private var isGameStarted: Bool = false
    
    class func newGameScene() -> GameScene {
        let scene = GameScene()
        scene.scaleMode = .aspectFill
        return scene
    }
    
    override func didMove(to view: SKView) {
        self.anchorPoint = CGPoint(x: 0, y: 0)
        setupAbacus()
        setupHUD()
    }
    
    private func setupAbacus() {
        backgroundColor = SKColor(red: 0.95, green: 0.95, blue: 0.9, alpha: 1.0)
        
        abacusContainer = SKNode()
        abacusContainer!.position = CGPoint(x: size.width / 2, y: size.height * 0.25)
        addChild(abacusContainer!)
        
        let frameWidth: CGFloat = 320
        let frameHeight: CGFloat = 300
        let frame = SKShapeNode(rectOf: CGSize(width: frameWidth, height: frameHeight), cornerRadius: 15)
        frame.fillColor = SKColor(red: 0.4, green: 0.2, blue: 0.1, alpha: 1.0)
        frame.strokeColor = .black
        frame.lineWidth = 3
        frame.position = CGPoint(x: 0, y: 0)
        abacusContainer!.addChild(frame)
        
        let columnSpacing: CGFloat = 55
        let totalWidth = CGFloat(numberOfColumns - 1) * columnSpacing
        let startX = -totalWidth / 2
        let abacusY: CGFloat = 0
        
        for i in 0..<numberOfColumns {
            let columnX = startX + CGFloat(i) * columnSpacing
            let columnPosition = CGPoint(x: columnX, y: abacusY)
            
            let column = AbacusColumn(columnIndex: i, position: columnPosition)
            column.addToNode(abacusContainer!)
            abacusColumns.append(column)
        }
        
        print("Scene size: \(size)")
        print("Abacus container position: \(abacusContainer!.position)")
    }
    
    private func setupHUD() {
        // Score label - positioned below safe area
        scoreLabel = SKLabelNode(fontNamed: "Arial-Bold")
        scoreLabel!.text = "SCORE: 0000"
        scoreLabel!.fontSize = 18
        scoreLabel!.fontColor = .black
        scoreLabel!.position = CGPoint(x: 20, y: size.height - 120)
        scoreLabel!.horizontalAlignmentMode = .left
        addChild(scoreLabel!)
        
        // Streak label
        streakLabel = SKLabelNode(fontNamed: "Arial-Bold")
        streakLabel!.text = "STREAK: x1"
        streakLabel!.fontSize = 18
        streakLabel!.fontColor = .black
        streakLabel!.position = CGPoint(x: size.width * 0.5, y: size.height - 120)
        streakLabel!.horizontalAlignmentMode = .center
        addChild(streakLabel!)
        
        // Timer label
        timerLabel = SKLabelNode(fontNamed: "Arial-Bold")
        timerLabel!.text = "TIME: 01:00"
        timerLabel!.fontSize = 18
        timerLabel!.fontColor = .black
        timerLabel!.position = CGPoint(x: size.width - 20, y: size.height - 120)
        timerLabel!.horizontalAlignmentMode = .right
        addChild(timerLabel!)
        
        // Pause button
        pauseButton = SKShapeNode(rectOf: CGSize(width: 50, height: 30), cornerRadius: 6)
        pauseButton!.fillColor = .lightGray
        pauseButton!.strokeColor = .black
        pauseButton!.lineWidth = 2
        pauseButton!.position = CGPoint(x: size.width - 30, y: size.height - 160)
        pauseButton!.name = "pauseButton"
        addChild(pauseButton!)
        
        let pauseLabel = SKLabelNode(fontNamed: "Arial-Bold")
        pauseLabel.text = "||"
        pauseLabel.fontSize = 16
        pauseLabel.fontColor = .black
        pauseLabel.verticalAlignmentMode = .center
        pauseButton!.addChild(pauseLabel)
        
        // Start/Next button - positioned just above abacus
        // Abacus is at size.height * 0.25, so button goes just above it
        startNextButton = SKShapeNode(rectOf: CGSize(width: 160, height: 40), cornerRadius: 10)
        startNextButton!.fillColor = .systemGreen
        startNextButton!.strokeColor = .black
        startNextButton!.lineWidth = 2
        startNextButton!.position = CGPoint(x: size.width * 0.5, y: size.height * 0.25 + 180)
        startNextButton!.name = "startNextButton"
        addChild(startNextButton!)
        
        startNextButtonLabel = SKLabelNode(fontNamed: "Arial-Bold")
        startNextButtonLabel!.text = "START"
        startNextButtonLabel!.fontSize = 20
        startNextButtonLabel!.fontColor = .white
        startNextButtonLabel!.verticalAlignmentMode = .center
        startNextButton!.addChild(startNextButtonLabel!)
    }
    
    func getTotalAbacusValue() -> Int {
        var total = 0
        for (index, column) in abacusColumns.enumerated() {
            let placeValue = Int(pow(10.0, Double(numberOfColumns - 1 - index)))
            total += column.getValue() * placeValue
        }
        return total
    }
    
    override func update(_ currentTime: TimeInterval) {
    }
}

#if os(iOS) || os(tvOS)
// Touch-based event handling
extension GameScene {
    
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        
        print("Touch at: \(location)")
        handleTouch(at: location)
    }
    
    
    private func handleTouch(at location: CGPoint) {
        let touchedNodes = nodes(at: location)
        
        for node in touchedNodes {
            // Handle button touches
            if let nodeName = node.name {
                switch nodeName {
                case "startNextButton":
                    handleStartNextButtonTouch()
                    return
                case "pauseButton":
                    handlePauseButtonTouch()
                    return
                default:
                    break
                }
            }
            
            if let bead = node as? AbacusBead {
                handleBeadTouch(bead, touchLocation: location)
                return
            }
            if let bead = node.parent as? AbacusBead {
                handleBeadTouch(bead, touchLocation: location)
                return
            }
        }
        
        checkForColumnTouch(at: location)
    }
    
    private func handleBeadTouch(_ bead: AbacusBead, touchLocation: CGPoint) {
        let column = abacusColumns[bead.column]
        
        if bead.isHeaven {
            column.toggleHeavenBead()
        } else {
            let tappedIndex = bead.position_index
            let currentEarthCount = column.earthBeads.filter { $0.isActive }.count
            
            if bead.isActive {
                column.setEarthBeadCount(tappedIndex)
            } else {
                column.setEarthBeadCount(tappedIndex + 1)
            }
        }
        
        print("Bead touched - Column: \(bead.column), Heaven: \(bead.isHeaven), Index: \(bead.position_index)")
        print("Column value: \(column.getValue())")
        print("🧮 Total Abacus Value: \(getTotalAbacusValue())")
    }
    
    private func checkForColumnTouch(at location: CGPoint) {
        // Removed fallback column touch handling - only direct bead touches are allowed
    }
    
    private func handleStartNextButtonTouch() {
        if !isGameStarted {
            startGame()
        } else {
            // Handle next button logic (will be implemented in Phase 3)
            print("Next button pressed")
        }
    }
    
    private func handlePauseButtonTouch() {
        // Pause functionality will be expanded later
        print("Pause button pressed")
    }
    
    private func startGame() {
        isGameStarted = true
        startNextButtonLabel?.text = "NEXT"
        startCountdown()
    }
    
    private func startCountdown() {
        var countdown = 3
        let countdownLabel = SKLabelNode(fontNamed: "Arial-Bold")
        countdownLabel.fontSize = 72
        countdownLabel.fontColor = .red
        countdownLabel.position = CGPoint(x: size.width * 0.5, y: size.height * 0.6)
        countdownLabel.text = "\(countdown)"
        addChild(countdownLabel)
        
        let countdownAction = SKAction.sequence([
            SKAction.wait(forDuration: 1.0),
            SKAction.run {
                countdown -= 1
                if countdown > 0 {
                    countdownLabel.text = "\(countdown)"
                } else {
                    countdownLabel.text = "GO!"
                }
            }
        ])
        
        let finalAction = SKAction.sequence([
            SKAction.repeat(countdownAction, count: 3),
            SKAction.wait(forDuration: 1.0),
            SKAction.run {
                countdownLabel.removeFromParent()
                self.startGameTimer()
            }
        ])
        
        run(finalAction)
    }
    
    private func startGameTimer() {
        gameTimer?.invalidate()
        timeRemaining = 60.0
        updateTimerDisplay()
        
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            self.timeRemaining -= 1.0
            self.updateTimerDisplay()
            
            if self.timeRemaining <= 0 {
                self.endGame()
            }
        }
    }
    
    private func updateTimerDisplay() {
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        timerLabel?.text = String(format: "TIME: %02d:%02d", minutes, seconds)
    }
    
    private func updateScoreDisplay() {
        scoreLabel?.text = String(format: "SCORE: %04d", score)
    }
    
    private func updateStreakDisplay() {
        let multiplier = 1 + (streak / 3)
        streakLabel?.text = "STREAK: x\(multiplier)"
    }
    
    private func endGame() {
        gameTimer?.invalidate()
        gameTimer = nil
        isGameStarted = false
        startNextButtonLabel?.text = "START"
        print("Game ended! Final score: \(score)")
    }
}
#endif

#if os(OSX)
// Mouse-based event handling
extension GameScene {
    
    override func mouseDown(with event: NSEvent) {
        let location = event.location(in: self)
        handleTouch(at: location)
    }
}
#endif

