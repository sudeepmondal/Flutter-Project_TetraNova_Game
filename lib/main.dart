import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Set preferred orientations to portrait only
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) {
    runApp(ClassicTetrisGame());
  });
}

class ClassicTetrisGame extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Classic Tetris',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: TetrisHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TetrisHomePage extends StatefulWidget {
  @override
  _TetrisHomePageState createState() => _TetrisHomePageState();
}

class _TetrisHomePageState extends State<TetrisHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 20),
            Text(
              'CLASSIC TETRIS',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2.0,
              ),
            ),
            SizedBox(height: 40),
            Image.asset(
              'assets/tetris_logo.png', // You'll need to add this asset
              width: 200,
              height: 200,
            ),
            SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => TetrisGame()),
                );
              },
              child: Text(
                'START GAME',
                style: TextStyle(fontSize: 20),
              ),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15), backgroundColor: Colors.blueAccent,
              ),
            ),
            SizedBox(height: 20),
            TextButton(
              onPressed: () {
                // Show instructions dialog
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return AlertDialog(
                      title: Text('How to Play'),
                      content: SingleChildScrollView(
                        child: Text(
                          '• Use left/right arrows to move the tetromino\n'
                              '• Use up arrow to rotate\n'
                              '• Use down arrow to soft drop\n'
                              '• Swipe down for hard drop\n'
                              '• Clear lines to earn points\n'
                              '• Game speeds up as you level up\n'
                              '• Game over when blocks reach the top',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text('OK'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: Text(
                'HOW TO PLAY',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TetrisGame extends StatefulWidget {
  @override
  _TetrisGameState createState() => _TetrisGameState();
}

class _TetrisGameState extends State<TetrisGame> {
  // Game constants
  static const int rowCount = 20;
  static const int colCount = 10;
  static const double blockSize = 20.0;

  // Game state
  List<List<Color>> grid = List.generate(rowCount, (i) => List.filled(colCount, Colors.transparent));
  Tetromino? currentPiece;
  int score = 0;
  int level = 1;
  int linesCleared = 0;
  bool isPaused = false;
  bool gameOver = false;
  Timer? gameTimer;

  // Tetromino definitions
  final Map<TetrominoType, List<List<int>>> shapes = {
    TetrominoType.I: [
      [0, 0, 0, 0],
      [1, 1, 1, 1],
      [0, 0, 0, 0],
      [0, 0, 0, 0],
    ],
    TetrominoType.J: [
      [1, 0, 0],
      [1, 1, 1],
      [0, 0, 0],
    ],
    TetrominoType.L: [
      [0, 0, 1],
      [1, 1, 1],
      [0, 0, 0],
    ],
    TetrominoType.O: [
      [1, 1],
      [1, 1],
    ],
    TetrominoType.S: [
      [0, 1, 1],
      [1, 1, 0],
      [0, 0, 0],
    ],
    TetrominoType.T: [
      [0, 1, 0],
      [1, 1, 1],
      [0, 0, 0],
    ],
    TetrominoType.Z: [
      [1, 1, 0],
      [0, 1, 1],
      [0, 0, 0],
    ],
  };

  final Map<TetrominoType, Color> colors = {
    TetrominoType.I: Colors.cyan,
    TetrominoType.J: Colors.blue,
    TetrominoType.L: Colors.orange,
    TetrominoType.O: Colors.yellow,
    TetrominoType.S: Colors.green,
    TetrominoType.T: Colors.purple,
    TetrominoType.Z: Colors.red,
  };

  @override
  void initState() {
    super.initState();
    startGame();
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    super.dispose();
  }

  void startGame() {
    grid = List.generate(rowCount, (i) => List.filled(colCount, Colors.transparent));
    score = 0;
    level = 1;
    linesCleared = 0;
    isPaused = false;
    gameOver = false;
    spawnPiece();
    startTimer();
  }

  void startTimer() {
    const duration = Duration(milliseconds: 500); // Initial speed
    gameTimer = Timer.periodic(duration, (Timer timer) {
      if (!isPaused && !gameOver) {
        moveDown();
      }
    });
  }

  void spawnPiece() {
    Random rand = Random();
    TetrominoType type = TetrominoType.values[rand.nextInt(TetrominoType.values.length)];
    List<List<int>> shape = shapes[type]!;
    Color color = colors[type]!;

    int startX = (colCount - shape[0].length) ~/ 2;
    int startY = 0;

    setState(() {
      currentPiece = Tetromino(type, shape, startX, startY, color);
    });

    // Check if game is over (new piece can't be placed)
    if (!isValidPosition(currentPiece!)) {
      gameTimer?.cancel();
      setState(() {
        gameOver = true;
      });
    }
  }

  bool isValidPosition(Tetromino piece) {
    for (int y = 0; y < piece.shape.length; y++) {
      for (int x = 0; x < piece.shape[y].length; x++) {
        if (piece.shape[y][x] == 1) {
          int boardX = piece.x + x;
          int boardY = piece.y + y;

          if (boardX < 0 || boardX >= colCount || boardY >= rowCount) {
            return false;
          }

          if (boardY >= 0 && grid[boardY][boardX] != Colors.transparent) {
            return false;
          }
        }
      }
    }
    return true;
  }

  void placePiece() {
    for (int y = 0; y < currentPiece!.shape.length; y++) {
      for (int x = 0; x < currentPiece!.shape[y].length; x++) {
        if (currentPiece!.shape[y][x] == 1) {
          int boardY = currentPiece!.y + y;
          if (boardY >= 0) {
            grid[boardY][currentPiece!.x + x] = currentPiece!.color;
          }
        }
      }
    }
    checkLines();
    spawnPiece();
  }

  void checkLines() {
    int lines = 0;
    for (int y = rowCount - 1; y >= 0; y--) {
      bool isLineComplete = true;
      for (int x = 0; x < colCount; x++) {
        if (grid[y][x] == Colors.transparent) {
          isLineComplete = false;
          break;
        }
      }

      if (isLineComplete) {
        lines++;
        // Remove the line and move everything down
        for (int ny = y; ny > 0; ny--) {
          grid[ny] = List.from(grid[ny - 1]);
        }
        grid[0] = List.filled(colCount, Colors.transparent);
        y++; // Check the same row again
      }
    }

    if (lines > 0) {
      linesCleared += lines;
      // Update score based on lines cleared
      int points = 0;
      switch (lines) {
        case 1: points = 100 * level; break;
        case 2: points = 300 * level; break;
        case 3: points = 500 * level; break;
        case 4: points = 800 * level; break;
      }

      // Update level every 10 lines
      level = (linesCleared ~/ 10) + 1;

      setState(() {
        score += points;
      });

      // Adjust game speed based on level
      gameTimer?.cancel();
      int speed = max(100, 500 - (level - 1) * 50); // Speed increases with level
      gameTimer = Timer.periodic(Duration(milliseconds: speed), (Timer timer) {
        if (!isPaused && !gameOver) {
          moveDown();
        }
      });
    }
  }

  void moveDown() {
    if (currentPiece != null) {
      setState(() {
        currentPiece!.y += 1;
        if (!isValidPosition(currentPiece!)) {
          currentPiece!.y -= 1;
          placePiece();
        }
      });
    }
  }

  void moveLeft() {
    if (currentPiece != null) {
      setState(() {
        currentPiece!.x -= 1;
        if (!isValidPosition(currentPiece!)) {
          currentPiece!.x += 1;
        }
      });
    }
  }

  void moveRight() {
    if (currentPiece != null) {
      setState(() {
        currentPiece!.x += 1;
        if (!isValidPosition(currentPiece!)) {
          currentPiece!.x -= 1;
        }
      });
    }
  }

  void rotate() {
    if (currentPiece != null) {
      setState(() {
        // Transpose and reverse rows to rotate 90 degrees clockwise
        List<List<int>> newShape = List.generate(
          currentPiece!.shape[0].length,
              (i) => List.generate(
            currentPiece!.shape.length,
                (j) => currentPiece!.shape[currentPiece!.shape.length - 1 - j][i],
          ),
        );

        List<List<int>> oldShape = currentPiece!.shape;
        currentPiece!.shape = newShape;

        if (!isValidPosition(currentPiece!)) {
          currentPiece!.shape = oldShape;
        }
      });
    }
  }

  void hardDrop() {
    if (currentPiece != null) {
      setState(() {
        while (isValidPosition(currentPiece!)) {
          currentPiece!.y += 1;
        }
        currentPiece!.y -= 1;
        placePiece();
      });
    }
  }

  void togglePause() {
    setState(() {
      isPaused = !isPaused;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            // Score and controls section
            Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SCORE: $score',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      Text(
                        'LEVEL: $level',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      Text(
                        'LINES: $linesCleared',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, color: Colors.white),
                        onPressed: togglePause,
                      ),
                      IconButton(
                        icon: Icon(Icons.restart_alt, color: Colors.white),
                        onPressed: () {
                          gameTimer?.cancel();
                          startGame();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Game board
            Expanded(
              child: Center(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white30, width: 2),
                    color: Colors.black,
                  ),
                  child: CustomPaint(
                    size: Size(colCount * blockSize, rowCount * blockSize),
                    painter: TetrisPainter(grid: grid, currentPiece: currentPiece),
                  ),
                ),
              ),
            ),

            // Game controls
            Padding(
              padding: EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // Left button
                  GestureDetector(
                    onTap: moveLeft,
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blueAccent.withOpacity(0.7),
                      ),
                      child: Icon(Icons.arrow_left, color: Colors.white, size: 36),
                    ),
                  ),

                  // Rotate button
                  GestureDetector(
                    onTap: rotate,
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blueAccent.withOpacity(0.7),
                      ),
                      child: Icon(Icons.rotate_right, color: Colors.white, size: 36),
                    ),
                  ),

                  // Right button
                  GestureDetector(
                    onTap: moveRight,
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blueAccent.withOpacity(0.7),
                      ),
                      child: Icon(Icons.arrow_right, color: Colors.white, size: 36),
                    ),
                  ),

                  // Down button (hard drop)
                  GestureDetector(
                    onTap: hardDrop,
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blueAccent.withOpacity(0.7),
                      ),
                      child: Icon(Icons.arrow_drop_down, color: Colors.white, size: 36),
                    ),
                  ),
                ],
              ),
            ),

            // Game over overlay
            if (gameOver)
              Positioned.fill(
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'GAME OVER',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 20),
                        Text(
                          'Final Score: $score',
                          style: TextStyle(fontSize: 24, color: Colors.white),
                        ),
                        SizedBox(height: 30),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => TetrisGame()),
                            );
                          },
                          child: Text('PLAY AGAIN'),
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TetrisPainter extends CustomPainter {
  final List<List<Color>> grid;
  final Tetromino? currentPiece;

  TetrisPainter({required this.grid, this.currentPiece});

  @override
  void paint(Canvas canvas, Size size) {
    final double blockWidth = size.width / _TetrisGameState.colCount;
    final double blockHeight = size.height / _TetrisGameState.rowCount;

    // Draw grid background
    final Paint backgroundPaint = Paint()
      ..color = Colors.grey[900]!;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), backgroundPaint);

    // Draw grid lines
    final Paint gridPaint = Paint()
      ..color = Colors.grey[800]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    for (int i = 0; i <= _TetrisGameState.colCount; i++) {
      canvas.drawLine(
        Offset(i * blockWidth, 0),
        Offset(i * blockWidth, size.height),
        gridPaint,
      );
    }

    for (int i = 0; i <= _TetrisGameState.rowCount; i++) {
      canvas.drawLine(
        Offset(0, i * blockHeight),
        Offset(size.width, i * blockHeight),
        gridPaint,
      );
    }

    // Draw placed blocks
    for (int y = 0; y < _TetrisGameState.rowCount; y++) {
      for (int x = 0; x < _TetrisGameState.colCount; x++) {
        if (grid[y][x] != Colors.transparent) {
          drawBlock(canvas, x, y, grid[y][x], blockWidth, blockHeight);
        }
      }
    }

    // Draw current piece
    if (currentPiece != null) {
      for (int y = 0; y < currentPiece!.shape.length; y++) {
        for (int x = 0; x < currentPiece!.shape[y].length; x++) {
          if (currentPiece!.shape[y][x] == 1) {
            int boardX = currentPiece!.x + x;
            int boardY = currentPiece!.y + y;

            if (boardY >= 0) {
              drawBlock(canvas, boardX, boardY, currentPiece!.color, blockWidth, blockHeight);
            }
          }
        }
      }
    }
  }

  void drawBlock(Canvas canvas, int x, int y, Color color, double width, double height) {
    final Paint blockPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final Paint highlightPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    // Draw main block
    canvas.drawRect(
      Rect.fromLTWH(x * width, y * height, width, height),
      blockPaint,
    );

    // Draw highlight (top and left edges)
    canvas.drawRect(
      Rect.fromPoints(
        Offset(x * width, y * height),
        Offset(x * width + 2, y * height + height),
      ),
      highlightPaint,
    );

    canvas.drawRect(
      Rect.fromPoints(
        Offset(x * width, y * height),
        Offset(x * width + width, y * height + 2),
      ),
      highlightPaint,
    );

    // Draw shadow (bottom and right edges)
    canvas.drawRect(
      Rect.fromPoints(
        Offset(x * width + width - 2, y * height),
        Offset(x * width + width, y * height + height),
      ),
      shadowPaint,
    );

    canvas.drawRect(
      Rect.fromPoints(
        Offset(x * width, y * height + height - 2),
        Offset(x * width + width, y * height + height),
      ),
      shadowPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}

class Tetromino {
  TetrominoType type;
  List<List<int>> shape;
  int x;
  int y;
  Color color;

  Tetromino(this.type, this.shape, this.x, this.y, this.color);
}

enum TetrominoType { I, J, L, O, S, T, Z }