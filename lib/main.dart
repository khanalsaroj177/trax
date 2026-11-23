import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with TickerProviderStateMixin {
  bool _isDarkMode = true;
  int _selectedIndex = 0;

  late AnimationController _animationController;
  late AnimationController _clockController;

  late Animation<double> _floatAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Original floating moon animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -4, end: 4).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // Continuously rotating clock animation
    _clockController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  void _selectPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _addTask() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Add New Task'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _clockController.dispose();
    super.dispose();
  }

  Color get _backgroundColor =>
      _isDarkMode ? const Color(0xFF101D40) : const Color(0xFFADD8F0);

  Color get _activeColor =>
      _isDarkMode ? const Color(0xFF64D8FF) : const Color(0xFF075B9A);

  Color get _inactiveColor =>
      _isDarkMode ? Colors.white60 : const Color(0xFF53677F);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: _backgroundColor,

        body: AnimatedContainer(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
          color: _backgroundColor,

          child: SafeArea(
            child: Stack(
              children: [
                // TOP LEFT: PROJECT HEADER
                Positioned(
                  top: 5,
                  left: 18,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // PROJECT TITLE
                      Text(
                        'Project',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF101D40),
                        ),
                      ),

                      const SizedBox(width: 13),

                      // ANIMATED ADD PROJECT BUTTON
                      GestureDetector(
                        onTap: () {
                          // Add new project function will be added later.
                        },
                        child: AnimatedBuilder(
                          animation: _animationController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: 0.96 + (_animationController.value * 0.08),
                              child: child,
                            );
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _backgroundColor,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              size: 27,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main page content
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 0, right: 5),

                    // Original floating moon animation
                    child: AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, _floatAnimation.value),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: child,
                          ),
                        );
                      },

                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.30),
                              blurRadius: 18,
                              spreadRadius: 3,
                            ),
                          ],
                        ),

                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _toggleTheme,
                            child: const Center(
                              child: Icon(
                                Icons.dark_mode_outlined,
                                size: 25,
                                color: Color(0xFF101D40),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom navigation bar
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: _isDarkMode
                ? const Color(0xFF0B1530)
                : const Color(0xFFEAF6FF),

            border: Border(
              top: BorderSide(
                color: _isDarkMode
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
                width: 1,
              ),
            ),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),

          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 78,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // LEFT: TASKS
                  Expanded(
                    child: _buildNavItem(
                      index: 0,
                      label: 'Tasks',
                      icon: Icons.add_task_rounded,
                      onTap: () => _selectPage(0),
                      showPlus: true,
                    ),
                  ),

                  // MIDDLE: ON PROGRESS
                  Expanded(
                    child: _buildNavItem(
                      index: 1,
                      label: 'On Progress',
                      icon: Icons.access_time_rounded,
                      onTap: () => _selectPage(1),
                      animatedClock: true,
                    ),
                  ),

                  // RIGHT: COMPLETED
                  Expanded(
                    child: _buildNavItem(
                      index: 2,
                      label: 'Completed',
                      icon: Icons.check_circle_rounded,
                      onTap: () => _selectPage(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Navigation item builder
  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool showPlus = false,
    bool animatedClock = false,
  }) {
    final bool isSelected = _selectedIndex == index;

    final Color itemColor = isSelected ? _activeColor : _inactiveColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 7),

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon area
            SizedBox(
              height: 35,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,

                children: [
                  // Rotating clock
                  if (animatedClock)
                    AnimatedBuilder(
                      animation: _clockController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _clockController.value * 2 * 3.141592653589793,
                          child: child,
                        );
                      },
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 31,
                        color: itemColor,
                      ),
                    )
                  // Normal navigation icons
                  else
                    Icon(icon, size: index == 0 ? 31 : 29, color: itemColor),

                  // Glowing plus sign beside Tasks
                  if (showPlus)
                    Positioned(
                      right: -15,
                      top: -5,
                      child: AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 0.90 + (_animationController.value * 0.18),
                            child: child,
                          );
                        },
                        child: GestureDetector(
                          onTap: _addTask,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFC857),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFFFFC857,
                                  ).withValues(alpha: 0.65),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              size: 19,
                              color: Color(0xFF101D40),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 5),

            // Navigation text
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: itemColor,
                letterSpacing: 0.2,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.visible,
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 3),

            // Active selection indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isSelected ? 17 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: itemColor,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
