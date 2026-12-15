
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with TickerProviderStateMixin {
  bool _isDarkMode = true;
  bool _showAccountMenu = false;
  bool _showCreateProject = false;
  bool _projectNameError = false;

  int _selectedIndex = 0;

  final TextEditingController _projectController =
      TextEditingController();

  final List<String> _projects = [];

  late AnimationController _animationController;
  late AnimationController _clockController;

  late Animation<double> _floatAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Floating animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(
      begin: -4,
      end: 4,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.96,
      end: 1.05,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    // Rotating clock animation
    _clockController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  // THEME
  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
  }

  // NAVIGATION
  void _selectPage(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // ADD TASK
  void _addTask() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Add New Task'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // OPEN PROJECT CREATION
  void _openCreateProject() {
    _projectController.clear();

    setState(() {
      _projectNameError = false;
      _showAccountMenu = false;
      _showCreateProject = true;
    });
  }

  // CLOSE PROJECT CREATION
  void _closeCreateProject() {
    setState(() {
      _showCreateProject = false;
      _projectNameError = false;
    });

    _projectController.clear();
  }

  // CREATE PROJECT
  void _createProject() {
    final String projectName = _projectController.text.trim();

    if (projectName.isEmpty) {
      setState(() {
        _projectNameError = true;
      });
      return;
    }

    setState(() {
      _projects.add(projectName);
      _showCreateProject = false;
      _projectNameError = false;
    });

    _projectController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$projectName created successfully'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // CLOSE ACCOUNT MENU
  void _closeAccountMenu() {
    setState(() {
      _showAccountMenu = false;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _clockController.dispose();
    _projectController.dispose();
    super.dispose();
  }

  // COLORS
  Color get _backgroundColor => _isDarkMode
      ? const Color(0xFF101D40)
      : const Color(0xFFADD8F0);

  Color get _activeColor => _isDarkMode
      ? const Color(0xFF64D8FF)
      : const Color(0xFF075B9A);

  Color get _inactiveColor => _isDarkMode
      ? Colors.white60
      : const Color(0xFF53677F);

  Color get _textColor => _isDarkMode
      ? Colors.white
      : const Color(0xFF101D40);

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
                        'Trax Project',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: _textColor,
                        ),
                      ),

                      const SizedBox(width: 13),

                      // ADD PROJECT BUTTON
                      GestureDetector(
                        onTap: _openCreateProject,
                        child: AnimatedBuilder(
                          animation: _animationController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: 0.96 +
                                  (_animationController.value * 0.08),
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
                                color: Colors.white.withValues(
                                  alpha: 0.35,
                                ),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(
                                    alpha: 0.18,
                                  ),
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

                // TOP RIGHT: THEME BUTTON
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 0,
                      right: 5,
                    ),
                    child: AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(
                            0,
                            _floatAnimation.value,
                          ),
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
                              color: Colors.white.withValues(
                                alpha: 0.30,
                              ),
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

                // BOTTOM RIGHT: ACCOUNT BUTTON
                Positioned(
                  right: 18,
                  bottom: 22,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showCreateProject = false;
                        _showAccountMenu = true;
                      });
                    },
                    child: Container(
                      width: 49,
                      height: 49,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isDarkMode
                            ? const Color(0xFF1D3158)
                            : const Color(0xFFEAF6FF),
                        border: Border.all(
                          color: _activeColor.withValues(
                            alpha: 0.55,
                          ),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _activeColor.withValues(
                              alpha: 0.22,
                            ),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 27,
                        color: _textColor,
                      ),
                    ),
                  ),
                ),

                // CENTER ACCOUNT MENU
                if (_showAccountMenu)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _closeAccountMenu,
                      child: Container(
                        color: Colors.black.withValues(
                          alpha: 0.48,
                        ),
                        child: Center(
                          child: GestureDetector(
                            onTap: () {},
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0.85,
                                end: 1.0,
                              ),
                              duration: const Duration(
                                milliseconds: 300,
                              ),
                              curve: Curves.easeOutBack,
                              builder: (context, scale, child) {
                                return Transform.scale(
                                  scale: scale,
                                  child: child,
                                );
                              },
                              child: Container(
                                width: 290,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: _isDarkMode
                                      ? const Color(0xFF192A4D)
                                      : const Color(0xFFF5FAFF),
                                  borderRadius: BorderRadius.circular(
                                    23,
                                  ),
                                  border: Border.all(
                                    color: _activeColor.withValues(
                                      alpha: 0.30,
                                    ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 30,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [

                                    // PROFILE
                                    _buildAccountMenuItem(
                                      icon: Icons.person_outline_rounded,
                                      title: 'Profile',
                                      onTap: _closeAccountMenu,
                                    ),

                                    const SizedBox(height: 10),

                                    // LOGOUT
                                    _buildAccountMenuItem(
                                      icon: Icons.logout_rounded,
                                      title: 'Logout',
                                      isLogout: true,
                                      onTap: _closeAccountMenu,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // CENTER CREATE PROJECT PAGE
                if (_showCreateProject)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _closeCreateProject,
                      child: Container(
                        color: Colors.black.withValues(
                          alpha: 0.48,
                        ),
                        child: Center(
                          child: GestureDetector(
                            onTap: () {},
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0.85,
                                end: 1.0,
                              ),
                              duration: const Duration(
                                milliseconds: 300,
                              ),
                              curve: Curves.easeOutBack,
                              builder: (context, scale, child) {
                                return Transform.scale(
                                  scale: scale,
                                  child: child,
                                );
                              },
                              child: Container(
                                width: 310,
                                padding: const EdgeInsets.fromLTRB(
                                  23,
                                  27,
                                  23,
                                  23,
                                ),
                                decoration: BoxDecoration(
                                  color: _isDarkMode
                                      ? const Color(0xFF192A4D)
                                      : const Color(0xFFF5FAFF),
                                  borderRadius: BorderRadius.circular(
                                    24,
                                  ),
                                  border: Border.all(
                                    color: _activeColor.withValues(
                                      alpha: 0.30,
                                    ),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 30,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [

                                    // PAGE TITLE
                                    Text(
                                      'Name your project',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                        color: _textColor,
                                      ),
                                    ),

                                    const SizedBox(height: 25),

                                    // PROJECT NAME INPUT
                                    TextField(
                                      controller: _projectController,
                                      autofocus: true,
                                      maxLength: 10,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: _textColor,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Project name',
                                        hintStyle: TextStyle(
                                          color: _inactiveColor,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w400,
                                        ),
                                        counterText: '',
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        enabledBorder:
                                            UnderlineInputBorder(
                                          borderSide: BorderSide(
                                            color: _projectNameError
                                                ? Colors.redAccent
                                                : _inactiveColor,
                                            width: _projectNameError
                                                ? 2
                                                : 1,
                                          ),
                                        ),
                                        focusedBorder:
                                            UnderlineInputBorder(
                                          borderSide: BorderSide(
                                            color: _projectNameError
                                                ? Colors.redAccent
                                                : _activeColor,
                                            width: 2,
                                          ),
                                        ),
                                      ),
                                      onChanged: (value) {
                                        if (_projectNameError &&
                                            value.isNotEmpty) {
                                          setState(() {
                                            _projectNameError = false;
                                          });
                                        }
                                      },
                                      onSubmitted: (_) {
                                        _createProject();
                                      },
                                    ),

                                    const SizedBox(height: 27),

                                    // CREATE BUTTON
                                    SizedBox(
                                      width: double.infinity,
                                      height: 48,
                                      child: ElevatedButton(
                                        onPressed: _createProject,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _activeColor,
                                          foregroundColor: _isDarkMode
                                              ? const Color(0xFF101D40)
                                              : Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: const Text(
                                          'Create',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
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

        // BOTTOM NAVIGATION BAR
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

                  // TASKS
                  Expanded(
                    child: _buildNavItem(
                      index: 0,
                      label: 'Tasks',
                      icon: Icons.add_task_rounded,
                      onTap: () => _selectPage(0),
                      showPlus: true,
                    ),
                  ),

                  // ON PROGRESS
                  Expanded(
                    child: _buildNavItem(
                      index: 1,
                      label: 'On Progress',
                      icon: Icons.access_time_rounded,
                      onTap: () => _selectPage(1),
                      animatedClock: true,
                    ),
                  ),

                  // COMPLETED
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

  // NAVIGATION ITEM BUILDER
  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool showPlus = false,
    bool animatedClock = false,
  }) {
    final bool isSelected = _selectedIndex == index;

    final Color itemColor = isSelected
        ? _activeColor
        : _inactiveColor;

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

            // ICON AREA
            SizedBox(
              height: 35,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [

                  // ROTATING CLOCK
                  if (animatedClock)
                    AnimatedBuilder(
                      animation: _clockController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _clockController.value *
                              2 *
                              3.141592653589793,
                          child: child,
                        );
                      },
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 31,
                        color: itemColor,
                      ),
                    )

                  // NORMAL ICONS
                  else
                    Icon(
                      icon,
                      size: index == 0 ? 31 : 29,
                      color: itemColor,
                    ),

                  // GLOWING PLUS BUTTON
                  if (showPlus)
                    Positioned(
                      right: -15,
                      top: -5,
                      child: AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 0.90 +
                                (_animationController.value * 0.18),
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
                                  color: const Color(0xFFFFC857)
                                      .withValues(alpha: 0.65),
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

            // NAVIGATION TEXT
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected
                    ? FontWeight.w800
                    : FontWeight.w600,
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

            // ACTIVE INDICATOR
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

  // ACCOUNT MENU ITEM BUILDER
  Widget _buildAccountMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    final Color foregroundColor = isLogout
        ? const Color(0xFFFF7777)
        : _textColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            color: _isDarkMode
                ? Colors.white.withValues(alpha: 0.055)
                : const Color(0xFFE5F0FA),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 23,
                color: foregroundColor,
              ),
              const SizedBox(width: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: foregroundColor.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
